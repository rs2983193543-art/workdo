from __future__ import annotations

from datetime import datetime, timedelta, timezone
from decimal import Decimal
from typing import Optional

from fastapi import APIRouter, Depends, File, Form, HTTPException, Request, UploadFile, status
from sqlalchemy import or_, update
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.deps import get_current_user, get_setting_value, record_audit_log, require_roles
from app.models import (
    Address,
    Booking,
    BookingAttachment,
    BookingOffer,
    BookingStatusHistory,
    Complaint,
    CustomerProfile,
    HardwareShop,
    Inventory,
    MaterialOrder,
    MaterialOrderItem,
    Payment,
    PickupToken,
    Product,
    Review,
    Service,
    ServiceCategory,
    User,
    VoiceNote,
    WorkerAvailability,
    WorkerProfile,
)
from app.schemas.booking import (
    BookingCancelIn,
    BookingCreateIn,
    ComplaintCreateIn,
    OfferCreateIn,
    ReviewCreateIn,
)
from app.services.booking_helpers import (
    assign_job_pin,
    generate_booking_code,
    generate_order_code,
    generate_pickup_token_code,
    serialize_booking_detail,
)
from app.services.matching import dispatch_booking_to_nearby_workers
from app.services.notifications import create_and_dispatch_notification
from app.services.storage import ALLOWED_AUDIO_MIME, ALLOWED_IMAGE_MIME, save_upload_file
from app.services.ws_manager import ws_manager

router = APIRouter(prefix="/bookings", tags=["Bookings, Media & Negotiation"])


def _get_accessible_booking(db: Session, booking_id: str, user: User) -> Booking:
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found.")
    if user.role in ("admin", "shop_staff"):
        return booking
    if booking.customer_id == user.id or booking.worker_id == user.id:
        return booking
    raise HTTPException(status_code=403, detail="You do not have access to this booking.")


@router.post("", status_code=status.HTTP_201_CREATED)
async def create_booking(
    body: BookingCreateIn,
    request: Request,
    current_user: User = Depends(require_roles("customer")),
    db: Session = Depends(get_db),
):
    service_row = (
        db.query(Service, ServiceCategory)
        .join(ServiceCategory, ServiceCategory.id == Service.category_id)
        .filter(Service.id == body.service_id, Service.is_active.is_(True))
        .first()
    )
    if not service_row:
        raise HTTPException(status_code=404, detail="Requested service not found.")
    service, category = service_row

    addr_snapshot = body.service_address_snapshot or {}
    if body.address_id:
        addr = (
            db.query(Address)
            .filter(Address.id == body.address_id, Address.user_id == current_user.id)
            .first()
        )
        if not addr:
            raise HTTPException(status_code=404, detail="Selected address not found.")
        addr_snapshot = {
            "label": addr.label,
            "address_line1": addr.address_line1,
            "address_line2": addr.address_line2,
            "landmark": addr.landmark,
            "city": addr.city,
            "state": addr.state,
            "postal_code": addr.postal_code,
        }
    elif not addr_snapshot:
        addr_snapshot = {"label": "Pinned Location", "address_line1": "Selected GPS Location"}

    fees_cfg = get_setting_value(db, "platform_fees", {})
    platform_fee = Decimal(str(fees_cfg.get(category.mode_type, category.base_platform_fee)))
    matching_radius = float(get_setting_value(db, "matching_radius_km", 5.0))
    expiry_seconds = int(get_setting_value(db, "request_expiry_seconds", 300))

    now = datetime.now(timezone.utc)
    booking = Booking(
        booking_code=generate_booking_code(),
        customer_id=current_user.id,
        service_id=service.id,
        category_id=category.id,
        address_id=body.address_id,
        service_address_snapshot=addr_snapshot,
        service_lat=body.service_lat,
        service_lng=body.service_lng,
        status="matching",
        problem_description=body.problem_description,
        written_instructions=body.written_instructions,
        preferred_time=body.preferred_time,
        scheduled_at=body.scheduled_at,
        customer_proposed_labour_price=body.customer_proposed_labour_price,
        material_total_amount=Decimal("0.00"),
        platform_fee_amount=platform_fee,
        discount_amount=Decimal("0.00"),
        total_payable_amount=platform_fee + body.customer_proposed_labour_price,
        matching_radius_km=matching_radius,
        matching_attempt_count=1,
        expires_at=now + timedelta(seconds=expiry_seconds),
    )
    db.add(booking)
    db.flush()

    # Record initial customer offer round 1
    db.add(
        BookingOffer(
            booking_id=booking.id,
            offered_by_user_id=current_user.id,
            offered_by_role="customer",
            round_number=1,
            offered_labour_price=body.customer_proposed_labour_price,
            message="Initial booking labour offer",
            status="pending",
            expires_at=booking.expires_at,
        )
    )

    material_total = Decimal("0.00")
    if body.materials:
        shop = (
            db.query(HardwareShop).filter(HardwareShop.id == body.shop_id, HardwareShop.is_active.is_(True)).first()
            if body.shop_id
            else db.query(HardwareShop).filter(HardwareShop.is_active.is_(True)).first()
        )
        if not shop:
            raise HTTPException(status_code=404, detail="Active Hardware Hub shop not found.")

        order = MaterialOrder(
            order_code=generate_order_code(),
            booking_id=booking.id,
            shop_id=shop.id,
            customer_id=current_user.id,
            order_type="initial",
            total_amount=Decimal("0.00"),
            status="pending_payment",
        )
        db.add(order)
        db.flush()

        for item in body.materials:
            prod = db.query(Product).filter(Product.id == item.product_id, Product.is_active.is_(True)).first()
            if not prod:
                raise HTTPException(status_code=404, detail=f"Hardware product {item.product_id} not found.")

            # Atomic stock check & deduction preventing race-condition overselling
            res = db.execute(
                update(Inventory)
                .where(Inventory.product_id == prod.id, Inventory.available_stock >= item.quantity)
                .values(
                    available_stock=Inventory.available_stock - item.quantity,
                    reserved_stock=Inventory.reserved_stock + item.quantity,
                )
            )
            if res.rowcount == 0:
                db.rollback()
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail=f"Insufficient stock for '{prod.name}'.",
                )

            line_total = Decimal(prod.selling_price) * item.quantity
            material_total += line_total
            db.add(
                MaterialOrderItem(
                    material_order_id=order.id,
                    product_id=prod.id,
                    product_name_snapshot=prod.name,
                    unit_snapshot=prod.unit,
                    quantity=item.quantity,
                    unit_price=prod.selling_price,
                    line_total=line_total,
                )
            )

        order.total_amount = material_total
        token_code = generate_pickup_token_code()
        db.add(
            PickupToken(
                material_order_id=order.id,
                booking_id=booking.id,
                shop_id=shop.id,
                token_code=token_code,
                qr_payload=f"WORKDO:PICKUP:{order.order_code}:{token_code}",
                status="generated",
                expires_at=now + timedelta(hours=24),
            )
        )

    booking.material_total_amount = material_total
    booking.total_payable_amount = material_total + platform_fee + body.customer_proposed_labour_price

    # Create separated payment ledger entries
    db.add(
        Payment(
            booking_id=booking.id,
            payer_user_id=current_user.id,
            component="platform_fee",
            amount=platform_fee,
            payment_method="razorpay",
            status="pending",
            idempotency_key=f"init-pf-{booking.id}",
            notes="Workdo platform facilitation fee",
        )
    )
    if material_total > 0:
        db.add(
            Payment(
                booking_id=booking.id,
                payer_user_id=current_user.id,
                component="material",
                amount=material_total,
                payment_method="razorpay",
                status="pending",
                idempotency_key=f"init-mat-{booking.id}",
                notes="Hardware Hub initial material order",
            )
        )
    db.add(
        Payment(
            booking_id=booking.id,
            payer_user_id=current_user.id,
            component="labour",
            amount=body.customer_proposed_labour_price,
            payment_method="cash",
            status="pending",
            idempotency_key=f"init-lab-{booking.id}",
            notes="Worker labour charges (Cash or Direct UPI)",
        )
    )

    db.add(
        BookingStatusHistory(
            booking_id=booking.id,
            from_status=None,
            to_status="matching",
            changed_by_user_id=current_user.id,
            reason="Booking created and matching radar activated.",
        )
    )
    cp = db.query(CustomerProfile).filter(CustomerProfile.user_id == current_user.id).first()
    if cp:
        cp.total_bookings += 1

    record_audit_log(
        db,
        actor=current_user,
        action="booking.created",
        resource_type="booking",
        resource_id=booking.id,
        details={"booking_code": booking.booking_code, "material_total": float(material_total)},
        request=request,
    )
    db.commit()
    db.refresh(booking)

    matched_workers = await dispatch_booking_to_nearby_workers(db, booking)
    db.commit()

    detail = serialize_booking_detail(db, booking, current_user)
    detail["notified_workers_count"] = len(matched_workers)
    return detail


@router.get("")
def list_bookings(
    status_filter: Optional[str] = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    q = db.query(Booking)
    if current_user.role == "customer":
        q = q.filter(Booking.customer_id == current_user.id)
    elif current_user.role == "worker":
        q = q.filter(Booking.worker_id == current_user.id)
    if status_filter:
        q = q.filter(Booking.status == status_filter)
    rows = q.order_by(Booking.created_at.desc()).all()
    return [serialize_booking_detail(db, b, current_user) for b in rows]


@router.get("/{booking_id}")
def get_booking(
    booking_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = _get_accessible_booking(db, booking_id, current_user)
    return serialize_booking_detail(db, booking, current_user)


@router.post("/{booking_id}/attachments", status_code=status.HTTP_201_CREATED)
async def upload_booking_attachment(
    booking_id: str,
    attachment_type: str = Form(default="problem_photo"),
    file: UploadFile = File(...),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = _get_accessible_booking(db, booking_id, current_user)
    if attachment_type not in ("problem_photo", "completion_photo"):
        raise HTTPException(status_code=400, detail="attachment_type must be problem_photo or completion_photo.")
    if attachment_type == "completion_photo" and current_user.id != booking.worker_id and current_user.role != "admin":
        raise HTTPException(status_code=403, detail="Only assigned worker can upload completion photos.")

    saved = await save_upload_file(file, folder=f"bookings/{booking.id}/photos", allowed_mime_types=ALLOWED_IMAGE_MIME)
    att = BookingAttachment(
        booking_id=booking.id,
        uploaded_by_user_id=current_user.id,
        attachment_type=attachment_type,
        file_url=str(saved["file_url"]),
        storage_key=str(saved["storage_key"]),
        mime_type=str(saved["mime_type"]),
        file_size_bytes=int(saved["file_size_bytes"]),
    )
    db.add(att)
    db.commit()
    db.refresh(att)
    return att


@router.post("/{booking_id}/voice-notes", status_code=status.HTTP_201_CREATED)
async def upload_voice_note(
    booking_id: str,
    duration_seconds: int = Form(...),
    file: UploadFile = File(...),
    current_user: User = Depends(require_roles("customer")),
    db: Session = Depends(get_db),
):
    booking = _get_accessible_booking(db, booking_id, current_user)
    if booking.customer_id != current_user.id:
        raise HTTPException(status_code=403, detail="Only booking customer can upload voice notes.")
    if duration_seconds <= 0 or duration_seconds > 15:
        raise HTTPException(status_code=400, detail="Voice note duration must be between 1 and 15 seconds.")

    saved = await save_upload_file(file, folder=f"bookings/{booking.id}/voice", allowed_mime_types=ALLOWED_AUDIO_MIME)
    vn = VoiceNote(
        booking_id=booking.id,
        user_id=current_user.id,
        file_url=str(saved["file_url"]),
        storage_key=str(saved["storage_key"]),
        mime_type=str(saved["mime_type"]),
        duration_seconds=duration_seconds,
        file_size_bytes=int(saved["file_size_bytes"]),
    )
    db.add(vn)
    db.commit()
    db.refresh(vn)
    return vn


@router.post("/{booking_id}/offers", status_code=status.HTTP_201_CREATED)
async def submit_offer(
    booking_id: str,
    body: OfferCreateIn,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found.")
    if booking.status not in ("matching", "negotiating", "pending"):
        raise HTTPException(status_code=400, detail=f"Negotiation closed in status '{booking.status}'.")

    if current_user.role == "customer":
        if booking.customer_id != current_user.id:
            raise HTTPException(status_code=403, detail="Forbidden.")
    elif current_user.role == "worker":
        wp = db.query(WorkerProfile).filter(WorkerProfile.user_id == current_user.id).first()
        if not wp or wp.verification_status != "verified":
            raise HTTPException(status_code=403, detail="Only verified workers can submit counter-offers.")
    else:
        raise HTTPException(status_code=403, detail="Only customer or worker can negotiate.")

    max_round = max((o.round_number for o in booking.offers), default=0)
    prev_status = booking.status
    booking.status = "negotiating"
    offer = BookingOffer(
        booking_id=booking.id,
        offered_by_user_id=current_user.id,
        offered_by_role=current_user.role,
        round_number=max_round + 1,
        offered_labour_price=body.offered_labour_price,
        message=body.message,
        status="pending",
    )
    db.add(offer)
    if prev_status != "negotiating":
        db.add(
            BookingStatusHistory(
                booking_id=booking.id,
                from_status=prev_status,
                to_status="negotiating",
                changed_by_user_id=current_user.id,
                reason="Price negotiation active.",
            )
        )
    db.commit()
    db.refresh(offer)

    target_user_id = booking.customer_id if current_user.role == "worker" else booking.worker_id
    if target_user_id:
        await create_and_dispatch_notification(
            db,
            user_id=target_user_id,
            title="New Price Offer Received",
            body=f"₹{body.offered_labour_price} proposed for booking {booking.booking_code}",
            notification_type="offer_received",
            reference_type="booking",
            reference_id=booking.id,
            data={"booking_id": booking.id, "offer_id": offer.id, "price": str(body.offered_labour_price)},
            ws_event="booking.offer_received",
        )
        db.commit()
    return offer


@router.post("/{booking_id}/offers/{offer_id}/accept")
async def accept_offer(
    booking_id: str,
    offer_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found.")
    offer = (
        db.query(BookingOffer)
        .filter(BookingOffer.id == offer_id, BookingOffer.booking_id == booking.id)
        .first()
    )
    if not offer or offer.status != "pending":
        raise HTTPException(status_code=400, detail="Offer is no longer pending.")
    if offer.offered_by_user_id == current_user.id:
        raise HTTPException(status_code=400, detail="You cannot accept your own offer.")

    if current_user.role == "customer":
        if booking.customer_id != current_user.id:
            raise HTTPException(status_code=403, detail="Forbidden.")
        assigned_worker_id = offer.offered_by_user_id
    elif current_user.role == "worker":
        wp = db.query(WorkerProfile).filter(WorkerProfile.user_id == current_user.id).first()
        if not wp or wp.verification_status != "verified":
            raise HTTPException(status_code=403, detail="Worker must be verified.")
        assigned_worker_id = current_user.id
    else:
        raise HTTPException(status_code=403, detail="Forbidden.")

    next_status = "material_pickup_pending" if booking.material_total_amount > 0 else "worker_assigned"
    res = db.execute(
        update(Booking)
        .where(
            Booking.id == booking.id,
            Booking.worker_id.is_(None),
            Booking.status.in_(["pending", "matching", "negotiating"]),
        )
        .values(
            worker_id=assigned_worker_id,
            agreed_labour_price=offer.offered_labour_price,
            total_payable_amount=booking.material_total_amount + booking.platform_fee_amount + offer.offered_labour_price,
            status=next_status,
        )
    )
    if res.rowcount == 0:
        db.rollback()
        raise HTTPException(status_code=409, detail="Booking was already accepted by another worker.")

    now = datetime.now(timezone.utc)
    offer.status = "accepted"
    offer.responded_at = now
    db.query(BookingOffer).filter(
        BookingOffer.booking_id == booking.id, BookingOffer.id != offer.id, BookingOffer.status == "pending"
    ).update({"status": "superseded", "responded_at": now})

    db.refresh(booking)
    assign_job_pin(db, booking)

    # Update labour payment amount & worker availability
    db.query(Payment).filter(Payment.booking_id == booking.id, Payment.component == "labour").update(
        {"amount": offer.offered_labour_price}
    )
    db.query(PickupToken).filter(PickupToken.booking_id == booking.id).update({"worker_id": assigned_worker_id})

    wp = db.query(WorkerProfile).filter(WorkerProfile.user_id == assigned_worker_id).first()
    if wp:
        db.query(WorkerAvailability).filter(WorkerAvailability.worker_profile_id == wp.id).update(
            {"status": "busy", "current_booking_id": booking.id}
        )

    db.add(
        BookingStatusHistory(
            booking_id=booking.id,
            from_status="negotiating",
            to_status=next_status,
            changed_by_user_id=current_user.id,
            reason=f"Offer ₹{offer.offered_labour_price} accepted.",
        )
    )
    db.commit()

    await create_and_dispatch_notification(
        db,
        user_id=booking.customer_id,
        title="Worker Confirmed",
        body=f"Offer ₹{offer.offered_labour_price} accepted for {booking.booking_code}.",
        notification_type="booking_confirmed",
        reference_type="booking",
        reference_id=booking.id,
        ws_event="booking.status_changed",
    )
    await create_and_dispatch_notification(
        db,
        user_id=assigned_worker_id,
        title="Booking Assigned to You",
        body=f"Proceed for {booking.booking_code} at ₹{offer.offered_labour_price}.",
        notification_type="booking_assigned",
        reference_type="booking",
        reference_id=booking.id,
        ws_event="booking.status_changed",
    )
    db.commit()
    return serialize_booking_detail(db, booking, current_user)


@router.post("/{booking_id}/offers/{offer_id}/reject")
async def reject_offer(
    booking_id: str,
    offer_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found.")
    offer = (
        db.query(BookingOffer)
        .filter(BookingOffer.id == offer_id, BookingOffer.booking_id == booking.id)
        .first()
    )
    if not offer or offer.status != "pending":
        raise HTTPException(status_code=400, detail="Offer is not pending.")
    if current_user.role == "customer" and booking.customer_id != current_user.id:
        raise HTTPException(status_code=403, detail="Forbidden.")

    offer.status = "rejected"
    offer.responded_at = datetime.now(timezone.utc)
    db.commit()
    await ws_manager.send_to_user(
        offer.offered_by_user_id,
        "booking.offer_rejected",
        {"booking_id": booking.id, "offer_id": offer.id},
    )
    return {"message": "Offer rejected.", "offer_id": offer.id}


@router.post("/{booking_id}/cancel")
async def cancel_booking(
    booking_id: str,
    body: BookingCancelIn,
    request: Request,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = _get_accessible_booking(db, booking_id, current_user)
    if booking.status in ("job_started", "job_completed", "cancelled"):
        raise HTTPException(status_code=400, detail=f"Cannot cancel booking in '{booking.status}' status.")

    prev = booking.status
    booking.status = "cancelled"
    booking.cancelled_by = current_user.role
    booking.cancellation_reason = body.reason

    # Release reserved stock if materials not yet picked up
    orders = (
        db.query(MaterialOrder)
        .filter(MaterialOrder.booking_id == booking.id, MaterialOrder.status.in_(["pending_payment", "paid", "ready_for_pickup"]))
        .all()
    )
    for ord_rec in orders:
        ord_rec.status = "cancelled"
        for item in ord_rec.items:
            db.execute(
                update(Inventory)
                .where(Inventory.product_id == item.product_id, Inventory.reserved_stock >= item.quantity)
                .values(
                    available_stock=Inventory.available_stock + item.quantity,
                    reserved_stock=Inventory.reserved_stock - item.quantity,
                )
            )
        db.query(PickupToken).filter(PickupToken.material_order_id == ord_rec.id).update({"status": "cancelled"})

    if booking.worker_id:
        wp = db.query(WorkerProfile).filter(WorkerProfile.user_id == booking.worker_id).first()
        if wp:
            db.query(WorkerAvailability).filter(WorkerAvailability.worker_profile_id == wp.id).update(
                {"status": "available", "current_booking_id": None}
            )

    db.add(
        BookingStatusHistory(
            booking_id=booking.id,
            from_status=prev,
            to_status="cancelled",
            changed_by_user_id=current_user.id,
            reason=body.reason,
        )
    )
    record_audit_log(
        db,
        actor=current_user,
        action="booking.cancelled",
        resource_type="booking",
        resource_id=booking.id,
        details={"reason": body.reason},
        request=request,
    )
    db.commit()

    notify_targets = [u for u in [booking.customer_id, booking.worker_id] if u and u != current_user.id]
    await ws_manager.broadcast_booking_event(
        booking.id,
        notify_targets,
        "booking.status_changed",
        {"booking_id": booking.id, "status": "cancelled", "reason": body.reason},
    )
    return serialize_booking_detail(db, booking, current_user)


@router.post("/{booking_id}/reviews", status_code=status.HTTP_201_CREATED)
def submit_review(
    booking_id: str,
    body: ReviewCreateIn,
    current_user: User = Depends(require_roles("customer")),
    db: Session = Depends(get_db),
):
    booking = _get_accessible_booking(db, booking_id, current_user)
    if booking.customer_id != current_user.id:
        raise HTTPException(status_code=403, detail="Forbidden.")
    if booking.status != "job_completed" or not booking.worker_id:
        raise HTTPException(status_code=400, detail="Only completed jobs can be reviewed.")
    if db.query(Review).filter(Review.booking_id == booking.id).first():
        raise HTTPException(status_code=409, detail="Booking already reviewed.")

    review = Review(
        booking_id=booking.id,
        customer_id=current_user.id,
        worker_id=booking.worker_id,
        rating=body.rating,
        comment=body.comment,
        tags=body.tags,
    )
    db.add(review)

    wp = db.query(WorkerProfile).filter(WorkerProfile.user_id == booking.worker_id).first()
    if wp:
        total_score = wp.rating_avg * wp.rating_count + body.rating
        wp.rating_count += 1
        wp.rating_avg = round(total_score / wp.rating_count, 2)

    db.commit()
    db.refresh(review)
    return review


@router.post("/{booking_id}/complaints", status_code=status.HTTP_201_CREATED)
def submit_complaint(
    booking_id: str,
    body: ComplaintCreateIn,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = _get_accessible_booking(db, booking_id, current_user)
    against_id = booking.worker_id if current_user.id == booking.customer_id else booking.customer_id
    comp = Complaint(
        booking_id=booking.id,
        raised_by_user_id=current_user.id,
        against_user_id=against_id,
        category=body.category,
        subject=body.subject,
        description=body.description,
        priority=body.priority,
    )
    db.add(comp)
    db.commit()
    db.refresh(comp)
    return comp
