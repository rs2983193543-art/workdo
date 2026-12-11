from __future__ import annotations

from datetime import datetime, timedelta, timezone
from decimal import Decimal
from typing import Optional

from fastapi import APIRouter, Depends, File, Form, HTTPException, Request, UploadFile, status
from sqlalchemy import func, update
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.deps import get_setting_value, record_audit_log, require_roles
from app.core.rate_limiter import rate_limiter
from app.core.security import verify_secret_token
from app.models import (
    Booking,
    BookingOffer,
    BookingStatusHistory,
    Payment,
    PickupToken,
    Service,
    User,
    WorkerAvailability,
    WorkerDocument,
    WorkerLocation,
    WorkerProfile,
    WorkerService,
)
from app.schemas.worker import (
    CompleteJobIn,
    VerifyPinIn,
    WorkerAvailabilityIn,
    WorkerCounterOfferIn,
    WorkerLocationIn,
    WorkerRegisterIn,
)
from app.services.booking_helpers import assign_job_pin, serialize_booking_detail
from app.services.geo import estimate_eta_minutes, haversine_km
from app.services.notifications import create_and_dispatch_notification
from app.services.razorpay_service import build_upi_deep_link
from app.services.storage import ALLOWED_DOC_MIME, save_upload_file
from app.services.ws_manager import ws_manager

router = APIRouter(prefix="/worker", tags=["Worker Workflows"])


def _get_worker_profile(db: Session, user: User) -> WorkerProfile:
    wp = db.query(WorkerProfile).filter(WorkerProfile.user_id == user.id).first()
    if not wp:
        raise HTTPException(status_code=404, detail="Worker profile not registered yet. Complete worker onboarding first.")
    return wp


@router.post("/register")
def register_worker_profile(
    body: WorkerRegisterIn,
    request: Request,
    current_user: User = Depends(require_roles("worker", "customer")),
    db: Session = Depends(get_db),
):
    services = db.query(Service).filter(Service.id.in_(body.service_ids), Service.is_active.is_(True)).all()
    if len(services) != len(set(body.service_ids)):
        raise HTTPException(status_code=400, detail="One or more selected services are invalid.")

    current_user.full_name = body.full_name
    if current_user.role == "customer":
        current_user.role = "worker"

    masked_acc = None
    if body.bank_account_number:
        tail = body.bank_account_number[-4:]
        masked_acc = f"XXXX-XXXX-{tail}"

    wp = db.query(WorkerProfile).filter(WorkerProfile.user_id == current_user.id).first()
    if not wp:
        wp = WorkerProfile(
            user_id=current_user.id,
            bio=body.bio,
            experience_years=body.experience_years,
            service_area=body.service_area,
            home_address=body.home_address,
            service_radius_km=body.service_radius_km,
            verification_status="pending",
            bank_account_holder=body.bank_account_holder,
            bank_account_number_masked=masked_acc,
            bank_ifsc=body.bank_ifsc,
            upi_id=body.upi_id,
        )
        db.add(wp)
        db.flush()
        db.add(WorkerAvailability(worker_profile_id=wp.id, is_online=False, status="offline"))
        db.add(
            WorkerLocation(
                worker_profile_id=wp.id,
                latitude=body.latitude if body.latitude is not None else 26.2183,
                longitude=body.longitude if body.longitude is not None else 78.1828,
                area_name=body.service_area,
            )
        )
    else:
        wp.bio = body.bio
        wp.experience_years = body.experience_years
        wp.service_area = body.service_area
        wp.home_address = body.home_address
        wp.service_radius_km = body.service_radius_km
        if body.bank_account_holder is not None:
            wp.bank_account_holder = body.bank_account_holder
        if masked_acc is not None:
            wp.bank_account_number_masked = masked_acc
        if body.bank_ifsc is not None:
            wp.bank_ifsc = body.bank_ifsc
        if body.upi_id is not None:
            wp.upi_id = body.upi_id

    db.query(WorkerService).filter(WorkerService.worker_profile_id == wp.id).delete()
    for svc in services:
        db.add(WorkerService(worker_profile_id=wp.id, service_id=svc.id, is_active=True))

    record_audit_log(
        db,
        actor=current_user,
        action="worker.registered",
        resource_type="worker_profile",
        resource_id=wp.id,
        details={"service_area": wp.service_area, "skills_count": len(services)},
        request=request,
    )
    db.commit()
    db.refresh(wp)
    return {
        "worker_profile_id": wp.id,
        "verification_status": wp.verification_status,
        "service_area": wp.service_area,
        "skills": [{"id": s.id, "name": s.name} for s in services],
    }


@router.post("/documents", status_code=status.HTTP_201_CREATED)
async def upload_worker_document(
    doc_type: str = Form(...),
    document_number_masked: Optional[str] = Form(default=None),
    file: UploadFile = File(...),
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    if doc_type not in ("aadhaar", "pan", "police_verification", "skill_certificate", "selfie"):
        raise HTTPException(status_code=400, detail="Unsupported document type.")
    wp = _get_worker_profile(db, current_user)
    saved = await save_upload_file(file, folder=f"workers/{wp.id}/kyc", allowed_mime_types=ALLOWED_DOC_MIME)
    doc = WorkerDocument(
        worker_profile_id=wp.id,
        doc_type=doc_type,
        document_number_masked=document_number_masked,
        file_url=str(saved["file_url"]),
        storage_key=str(saved["storage_key"]),
        mime_type=str(saved["mime_type"]),
        verification_status="pending",
    )
    db.add(doc)
    if wp.verification_status in ("pending", "rejected"):
        wp.verification_status = "under_review"
    db.commit()
    db.refresh(doc)
    return doc


@router.get("/dashboard")
def get_worker_dashboard(
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    wp = db.query(WorkerProfile).filter(WorkerProfile.user_id == current_user.id).first()
    if not wp:
        return {
            "registered": False,
            "verification_status": "unregistered",
            "availability": {"is_online": False, "status": "offline"},
            "stats": {"today_jobs": 0, "upcoming_jobs": 0, "completed_jobs": 0, "today_earnings": 0.0, "total_earnings": 0.0},
            "active_bookings": [],
            "documents": [],
            "skills": [],
        }

    avail = db.query(WorkerAvailability).filter(WorkerAvailability.worker_profile_id == wp.id).first()
    loc = db.query(WorkerLocation).filter(WorkerLocation.worker_profile_id == wp.id).first()

    now = datetime.now(timezone.utc)
    today_start = now.replace(hour=0, minute=0, second=0, microsecond=0)

    bookings = (
        db.query(Booking)
        .filter(Booking.worker_id == current_user.id)
        .order_by(Booking.created_at.desc())
        .all()
    )
    active_statuses = {"worker_assigned", "material_pickup_pending", "worker_on_the_way", "arrived", "job_started"}
    active_bookings = [serialize_booking_detail(db, b, current_user) for b in bookings if b.status in active_statuses]
    completed_bookings = [b for b in bookings if b.status == "job_completed"]
    today_completed = [
        b for b in completed_bookings if b.completed_at and b.completed_at.replace(tzinfo=timezone.utc) >= today_start
    ]
    today_earnings = sum(float(b.agreed_labour_price or b.customer_proposed_labour_price) for b in today_completed)
    total_earnings = sum(float(b.agreed_labour_price or b.customer_proposed_labour_price) for b in completed_bookings)

    skills = [
        {"id": ws.service.id, "name": ws.service.name}
        for ws in wp.worker_services
        if ws.is_active and ws.service is not None
    ]

    return {
        "registered": True,
        "worker_profile": {
            "id": wp.id,
            "bio": wp.bio,
            "experience_years": wp.experience_years,
            "service_area": wp.service_area,
            "service_radius_km": wp.service_radius_km,
            "verification_status": wp.verification_status,
            "rejection_reason": wp.rejection_reason,
            "rating_avg": wp.rating_avg,
            "rating_count": wp.rating_count,
            "total_completed_jobs": wp.total_completed_jobs,
            "upi_id": wp.upi_id,
        },
        "availability": {
            "is_online": avail.is_online if avail else False,
            "status": avail.status if avail else "offline",
            "current_booking_id": avail.current_booking_id if avail else None,
        },
        "location": {
            "latitude": loc.latitude,
            "longitude": loc.longitude,
            "area_name": loc.area_name,
        }
        if loc
        else None,
        "stats": {
            "today_jobs": len(today_completed) + len(active_bookings),
            "upcoming_jobs": len([b for b in bookings if b.status in ("worker_assigned", "material_pickup_pending")]),
            "completed_jobs": wp.total_completed_jobs,
            "today_earnings": round(today_earnings, 2),
            "total_earnings": round(total_earnings, 2),
        },
        "active_bookings": active_bookings,
        "documents": [
            {
                "id": d.id,
                "doc_type": d.doc_type,
                "verification_status": d.verification_status,
                "file_url": d.file_url,
                "review_notes": d.review_notes,
            }
            for d in wp.documents
        ],
        "skills": skills,
    }


@router.post("/availability")
def update_availability(
    body: WorkerAvailabilityIn,
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    wp = _get_worker_profile(db, current_user)
    if body.is_online and wp.verification_status != "verified":
        raise HTTPException(
            status_code=403,
            detail=f"Cannot go online while verification status is '{wp.verification_status}'.",
        )
    avail = db.query(WorkerAvailability).filter(WorkerAvailability.worker_profile_id == wp.id).first()
    if not avail:
        avail = WorkerAvailability(worker_profile_id=wp.id)
        db.add(avail)
    avail.is_online = body.is_online
    avail.status = body.status or ("available" if body.is_online else "offline")
    if body.is_online:
        avail.last_online_at = datetime.now(timezone.utc)
    db.commit()
    return {"is_online": avail.is_online, "status": avail.status}


@router.post("/location")
async def update_worker_location(
    body: WorkerLocationIn,
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    wp = _get_worker_profile(db, current_user)
    loc = db.query(WorkerLocation).filter(WorkerLocation.worker_profile_id == wp.id).first()
    if not loc:
        loc = WorkerLocation(worker_profile_id=wp.id, latitude=body.latitude, longitude=body.longitude)
        db.add(loc)
    loc.latitude = body.latitude
    loc.longitude = body.longitude
    loc.heading = body.heading
    loc.speed_kmh = body.speed_kmh
    loc.accuracy_meters = body.accuracy_meters
    if body.area_name:
        loc.area_name = body.area_name
    db.commit()

    active_bookings = (
        db.query(Booking)
        .filter(
            Booking.worker_id == current_user.id,
            Booking.status.in_(["worker_assigned", "material_pickup_pending", "worker_on_the_way", "arrived"]),
        )
        .all()
    )
    for b in active_bookings:
        dist = haversine_km(b.service_lat, b.service_lng, body.latitude, body.longitude)
        eta = estimate_eta_minutes(dist)
        await ws_manager.broadcast_booking_event(
            b.id,
            [b.customer_id],
            "worker.location_updated",
            {
                "booking_id": b.id,
                "worker_id": current_user.id,
                "latitude": body.latitude,
                "longitude": body.longitude,
                "heading": body.heading,
                "speed_kmh": body.speed_kmh,
                "distance_km": dist,
                "eta_minutes": eta,
            },
        )
        if b.status == "worker_on_the_way" and dist <= 0.4:
            await ws_manager.send_to_user(
                b.customer_id,
                "worker.approaching",
                {"booking_id": b.id, "booking_code": b.booking_code, "distance_km": dist, "eta_minutes": eta},
            )
    return {"latitude": loc.latitude, "longitude": loc.longitude, "updated_at": loc.updated_at}


@router.get("/radar")
def get_nearby_radar_requests(
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    wp = _get_worker_profile(db, current_user)
    if wp.verification_status != "verified":
        return []
    avail = db.query(WorkerAvailability).filter(WorkerAvailability.worker_profile_id == wp.id).first()
    if not avail or not avail.is_online:
        return []
    loc = db.query(WorkerLocation).filter(WorkerLocation.worker_profile_id == wp.id).first()
    if not loc:
        return []

    skill_service_ids = [ws.service_id for ws in wp.worker_services if ws.is_active]
    if not skill_service_ids:
        return []

    default_radius = float(get_setting_value(db, "matching_radius_km", 5.0))
    now = datetime.now(timezone.utc)
    open_bookings = (
        db.query(Booking)
        .filter(
            Booking.worker_id.is_(None),
            Booking.status.in_(["pending", "matching", "negotiating"]),
            Booking.service_id.in_(skill_service_ids),
        )
        .order_by(Booking.created_at.desc())
        .all()
    )

    radar = []
    for b in open_bookings:
        if b.expires_at:
            exp = b.expires_at if b.expires_at.tzinfo else b.expires_at.replace(tzinfo=timezone.utc)
            if exp < now:
                continue
        dist = haversine_km(loc.latitude, loc.longitude, b.service_lat, b.service_lng)
        allowed_radius = max(b.matching_radius_km or default_radius, wp.service_radius_km or default_radius)
        if dist <= allowed_radius:
            item = serialize_booking_detail(db, b, current_user)
            item["distance_km"] = dist
            item["eta_minutes"] = estimate_eta_minutes(dist)
            radar.append(item)
    radar.sort(key=lambda x: x["distance_km"])
    return radar


@router.post("/bookings/{booking_id}/accept")
async def accept_radar_booking(
    booking_id: str,
    request: Request,
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    wp = _get_worker_profile(db, current_user)
    if wp.verification_status != "verified":
        raise HTTPException(status_code=403, detail="Only verified workers can accept bookings.")
    avail = db.query(WorkerAvailability).filter(WorkerAvailability.worker_profile_id == wp.id).first()
    if not avail or not avail.is_online or avail.status != "available":
        raise HTTPException(status_code=400, detail="Worker must be online and available to accept a booking.")

    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found.")
    has_skill = (
        db.query(WorkerService)
        .filter(
            WorkerService.worker_profile_id == wp.id,
            WorkerService.service_id == booking.service_id,
            WorkerService.is_active.is_(True),
        )
        .first()
    )
    if not has_skill:
        raise HTTPException(status_code=403, detail="Worker is not registered for this service category.")

    next_status = "material_pickup_pending" if booking.material_total_amount > 0 else "worker_assigned"
    # Atomic conditional update prevents concurrent double acceptance
    res = db.execute(
        update(Booking)
        .where(
            Booking.id == booking.id,
            Booking.worker_id.is_(None),
            Booking.status.in_(["pending", "matching", "negotiating"]),
        )
        .values(
            worker_id=current_user.id,
            agreed_labour_price=booking.customer_proposed_labour_price,
            status=next_status,
        )
    )
    if res.rowcount == 0:
        db.rollback()
        raise HTTPException(status_code=409, detail="Booking was already accepted by another worker.")

    db.refresh(booking)
    pin = assign_job_pin(db, booking)
    now = datetime.now(timezone.utc)

    db.query(BookingOffer).filter(
        BookingOffer.booking_id == booking.id,
        BookingOffer.offered_by_role == "customer",
        BookingOffer.status == "pending",
    ).update({"status": "accepted", "responded_at": now})

    db.query(PickupToken).filter(PickupToken.booking_id == booking.id).update({"worker_id": current_user.id})
    avail.status = "busy"
    avail.current_booking_id = booking.id

    db.add(
        BookingStatusHistory(
            booking_id=booking.id,
            from_status="matching",
            to_status=next_status,
            changed_by_user_id=current_user.id,
            reason=f"Accepted by worker {current_user.full_name} at proposed price ₹{booking.customer_proposed_labour_price}",
        )
    )
    record_audit_log(
        db,
        actor=current_user,
        action="worker.booking_accepted",
        resource_type="booking",
        resource_id=booking.id,
        request=request,
    )
    db.commit()

    await create_and_dispatch_notification(
        db,
        user_id=booking.customer_id,
        title="Partner Assigned to Your Booking",
        body=f"{current_user.full_name} accepted {booking.booking_code}. Your 4-digit job-start PIN is {pin}.",
        notification_type="worker_assigned",
        reference_type="booking",
        reference_id=booking.id,
        data={"booking_id": booking.id, "worker_name": current_user.full_name, "status": next_status},
        ws_event="booking.status_changed",
    )
    db.commit()
    return serialize_booking_detail(db, booking, current_user)


@router.post("/bookings/{booking_id}/counter-offer", status_code=status.HTTP_201_CREATED)
async def worker_counter_offer(
    booking_id: str,
    body: WorkerCounterOfferIn,
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    wp = _get_worker_profile(db, current_user)
    if wp.verification_status != "verified":
        raise HTTPException(status_code=403, detail="Only verified workers can counter-bid.")

    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking or booking.status not in ("pending", "matching", "negotiating"):
        raise HTTPException(status_code=400, detail="Booking is not open for bidding.")

    max_round = max((o.round_number for o in booking.offers), default=0)
    prev = booking.status
    booking.status = "negotiating"
    offer = BookingOffer(
        booking_id=booking.id,
        offered_by_user_id=current_user.id,
        offered_by_role="worker",
        round_number=max_round + 1,
        offered_labour_price=body.offered_labour_price,
        message=body.message,
        status="pending",
    )
    db.add(offer)
    if prev != "negotiating":
        db.add(
            BookingStatusHistory(
                booking_id=booking.id,
                from_status=prev,
                to_status="negotiating",
                changed_by_user_id=current_user.id,
                reason="Worker submitted counter-bid.",
            )
        )
    db.commit()
    db.refresh(offer)

    await create_and_dispatch_notification(
        db,
        user_id=booking.customer_id,
        title="Counter-Offer Received",
        body=f"{current_user.full_name} offered ₹{body.offered_labour_price} for {booking.booking_code}.",
        notification_type="counter_offer",
        reference_type="booking",
        reference_id=booking.id,
        data={"booking_id": booking.id, "offer_id": offer.id, "price": str(body.offered_labour_price)},
        ws_event="booking.offer_received",
    )
    db.commit()
    return offer


@router.post("/bookings/{booking_id}/reject")
def worker_reject_radar_request(
    booking_id: str,
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found.")
    record_audit_log(
        db,
        actor=current_user,
        action="worker.radar_rejected",
        resource_type="booking",
        resource_id=booking.id,
    )
    db.commit()
    return {"message": "Request dismissed from your radar.", "booking_id": booking.id}


@router.post("/bookings/{booking_id}/en-route")
async def mark_worker_en_route(
    booking_id: str,
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id, Booking.worker_id == current_user.id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Assigned booking not found.")
    if booking.status == "material_pickup_pending":
        raise HTTPException(
            status_code=400,
            detail="Hardware Hub pickup verification is required before traveling to customer.",
        )
    if booking.status != "worker_assigned":
        raise HTTPException(status_code=400, detail=f"Cannot start navigation from '{booking.status}'.")

    booking.status = "worker_on_the_way"
    db.add(
        BookingStatusHistory(
            booking_id=booking.id,
            from_status="worker_assigned",
            to_status="worker_on_the_way",
            changed_by_user_id=current_user.id,
            reason="Worker started navigation to customer location.",
        )
    )
    db.commit()
    await create_and_dispatch_notification(
        db,
        user_id=booking.customer_id,
        title="Partner is On the Way",
        body=f"{current_user.full_name} is en route for {booking.booking_code}.",
        notification_type="worker_on_the_way",
        reference_type="booking",
        reference_id=booking.id,
        ws_event="booking.status_changed",
    )
    db.commit()
    return serialize_booking_detail(db, booking, current_user)


@router.post("/bookings/{booking_id}/arrive")
async def mark_worker_arrived(
    booking_id: str,
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id, Booking.worker_id == current_user.id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Assigned booking not found.")
    if booking.status not in ("worker_assigned", "worker_on_the_way"):
        raise HTTPException(status_code=400, detail=f"Cannot mark arrived in '{booking.status}' status.")

    prev = booking.status
    booking.status = "arrived"
    db.add(
        BookingStatusHistory(
            booking_id=booking.id,
            from_status=prev,
            to_status="arrived",
            changed_by_user_id=current_user.id,
            reason="Worker arrived at customer location.",
        )
    )
    db.commit()

    await create_and_dispatch_notification(
        db,
        user_id=booking.customer_id,
        title="Partner Arrived",
        body=f"{current_user.full_name} has arrived. Share your 4-digit job-start PIN to begin.",
        notification_type="worker_arrived",
        reference_type="booking",
        reference_id=booking.id,
        ws_event="booking.status_changed",
    )
    db.commit()
    return serialize_booking_detail(db, booking, current_user)


@router.post("/bookings/{booking_id}/verify-pin")
async def verify_job_start_pin(
    booking_id: str,
    body: VerifyPinIn,
    request: Request,
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    rate_limiter.check(f"pin_verify:{current_user.id}:{booking_id}", limit=10, window_seconds=60)
    booking = db.query(Booking).filter(Booking.id == booking_id, Booking.worker_id == current_user.id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Assigned booking not found.")
    if booking.status not in ("worker_assigned", "worker_on_the_way", "arrived"):
        raise HTTPException(status_code=400, detail=f"Cannot verify PIN in '{booking.status}' status.")
    if not booking.job_pin_hash:
        raise HTTPException(status_code=400, detail="Job PIN has not been generated for this booking.")

    now = datetime.now(timezone.utc)
    if booking.job_pin_locked_until:
        locked_until = (
            booking.job_pin_locked_until
            if booking.job_pin_locked_until.tzinfo
            else booking.job_pin_locked_until.replace(tzinfo=timezone.utc)
        )
        if locked_until > now:
            raise HTTPException(status_code=429, detail="PIN verification temporarily locked due to failed attempts.")

    if booking.job_pin_expires_at:
        exp = (
            booking.job_pin_expires_at
            if booking.job_pin_expires_at.tzinfo
            else booking.job_pin_expires_at.replace(tzinfo=timezone.utc)
        )
        if exp < now:
            raise HTTPException(status_code=400, detail="Job-start PIN has expired. Ask customer/admin to regenerate.")

    max_attempts = int(get_setting_value(db, "job_pin_max_attempts", 5))
    if booking.job_pin_attempts >= max_attempts:
        booking.job_pin_locked_until = now + timedelta(minutes=15)
        db.commit()
        raise HTTPException(status_code=429, detail="Maximum PIN verification attempts exceeded. Locked for 15 minutes.")

    booking.job_pin_attempts += 1
    if not verify_secret_token(body.pin, booking.job_pin_hash, salt=booking.id):
        if booking.job_pin_attempts >= max_attempts:
            booking.job_pin_locked_until = now + timedelta(minutes=15)
        db.commit()
        remaining = max(0, max_attempts - booking.job_pin_attempts)
        raise HTTPException(status_code=400, detail=f"Incorrect 4-digit PIN. {remaining} attempts remaining.")

    prev = booking.status
    booking.status = "job_started"
    booking.job_pin_verified_at = now
    wp = _get_worker_profile(db, current_user)
    db.query(WorkerAvailability).filter(WorkerAvailability.worker_profile_id == wp.id).update(
        {"status": "on_job", "current_booking_id": booking.id}
    )
    db.add(
        BookingStatusHistory(
            booking_id=booking.id,
            from_status=prev,
            to_status="job_started",
            changed_by_user_id=current_user.id,
            reason="4-digit job-start PIN verified securely.",
        )
    )
    record_audit_log(
        db,
        actor=current_user,
        action="booking.pin_verified",
        resource_type="booking",
        resource_id=booking.id,
        request=request,
    )
    db.commit()

    await create_and_dispatch_notification(
        db,
        user_id=booking.customer_id,
        title="Job Started",
        body=f"PIN verified. Work has started on {booking.booking_code}.",
        notification_type="job_started",
        reference_type="booking",
        reference_id=booking.id,
        ws_event="booking.status_changed",
    )
    db.commit()
    return serialize_booking_detail(db, booking, current_user)


@router.post("/bookings/{booking_id}/complete")
async def complete_job(
    booking_id: str,
    body: CompleteJobIn,
    request: Request,
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id, Booking.worker_id == current_user.id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Assigned booking not found.")
    if booking.status != "job_started":
        raise HTTPException(status_code=400, detail="Job must be in 'job_started' status before completion.")

    now = datetime.now(timezone.utc)
    booking.status = "job_completed"
    booking.completed_at = now
    booking.completion_notes = body.completion_notes

    wp = _get_worker_profile(db, current_user)
    wp.total_completed_jobs += 1
    db.query(WorkerAvailability).filter(WorkerAvailability.worker_profile_id == wp.id).update(
        {"status": "available", "current_booking_id": None}
    )

    labour_payment = (
        db.query(Payment)
        .filter(Payment.booking_id == booking.id, Payment.component == "labour")
        .first()
    )
    labour_amount = booking.agreed_labour_price or booking.customer_proposed_labour_price
    if labour_payment:
        labour_payment.payment_method = body.labour_payment_method
        labour_payment.amount = labour_amount
        if body.labour_paid:
            labour_payment.status = "paid"
            labour_payment.paid_at = now

    db.add(
        BookingStatusHistory(
            booking_id=booking.id,
            from_status="job_started",
            to_status="job_completed",
            changed_by_user_id=current_user.id,
            reason=f"Job completed. Labour payment method: {body.labour_payment_method}",
        )
    )
    record_audit_log(
        db,
        actor=current_user,
        action="booking.completed",
        resource_type="booking",
        resource_id=booking.id,
        details={"labour_payment_method": body.labour_payment_method, "labour_paid": body.labour_paid},
        request=request,
    )
    db.commit()

    upi_link = None
    if body.labour_payment_method == "upi_direct" and wp.upi_id:
        upi_link = build_upi_deep_link(
            payee_vpa=wp.upi_id,
            payee_name=current_user.full_name,
            amount_inr=Decimal(labour_amount),
            transaction_ref=booking.booking_code,
            note=f"WORKDO Labour {booking.booking_code}",
        )

    await create_and_dispatch_notification(
        db,
        user_id=booking.customer_id,
        title="Job Completed",
        body=f"{booking.booking_code} marked completed. Please review your partner.",
        notification_type="job_completed",
        reference_type="booking",
        reference_id=booking.id,
        data={"upi_link": upi_link},
        ws_event="booking.status_changed",
    )
    db.commit()

    detail = serialize_booking_detail(db, booking, current_user)
    detail["upi_link"] = upi_link
    return detail


@router.get("/earnings")
def get_worker_earnings(
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    wp = _get_worker_profile(db, current_user)
    now = datetime.now(timezone.utc)
    today_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
    month_start = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)

    completed = (
        db.query(Booking)
        .filter(Booking.worker_id == current_user.id, Booking.status == "job_completed")
        .order_by(Booking.completed_at.desc())
        .all()
    )
    booking_ids = [b.id for b in completed]
    labour_payments = (
        {
            p.booking_id: p
            for p in db.query(Payment)
            .filter(Payment.booking_id.in_(booking_ids), Payment.component == "labour")
            .all()
        }
        if booking_ids
        else {}
    )

    total_earnings = 0.0
    today_earnings = 0.0
    monthly_earnings = 0.0
    cash_total = 0.0
    upi_total = 0.0
    history = []

    for b in completed:
        amt = float(b.agreed_labour_price or b.customer_proposed_labour_price)
        lp = labour_payments.get(b.id)
        method = lp.payment_method if lp else "cash"
        total_earnings += amt
        if method == "upi_direct":
            upi_total += amt
        else:
            cash_total += amt
        if b.completed_at:
            comp_dt = b.completed_at if b.completed_at.tzinfo else b.completed_at.replace(tzinfo=timezone.utc)
            if comp_dt >= today_start:
                today_earnings += amt
            if comp_dt >= month_start:
                monthly_earnings += amt
        history.append(
            {
                "booking_id": b.id,
                "booking_code": b.booking_code,
                "amount": amt,
                "payment_method": method,
                "payment_status": lp.status if lp else "pending",
                "completed_at": b.completed_at,
            }
        )

    return {
        "total_completed_jobs": wp.total_completed_jobs,
        "total_labour_earnings": round(total_earnings, 2),
        "today_earnings": round(today_earnings, 2),
        "monthly_earnings": round(monthly_earnings, 2),
        "cash_payments_total": round(cash_total, 2),
        "upi_payments_total": round(upi_total, 2),
        "history": history,
    }
