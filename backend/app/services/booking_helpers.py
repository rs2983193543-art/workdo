from __future__ import annotations

import secrets
from datetime import datetime, timedelta, timezone
from decimal import Decimal
from typing import Any, Optional

from sqlalchemy.orm import Session

from app.core.deps import get_setting_value
from app.core.security import (
    decrypt_pin,
    encrypt_pin,
    generate_4_digit_pin,
    hash_secret_token,
)
from app.models import (
    Booking,
    MaterialOrder,
    Payment,
    PickupToken,
    Service,
    ServiceCategory,
    User,
    WorkerLocation,
    WorkerProfile,
)
from app.services.geo import estimate_eta_minutes, haversine_km


def generate_booking_code() -> str:
    now = datetime.now(timezone.utc)
    suffix = secrets.token_hex(2).upper()
    num = secrets.randbelow(9000) + 1000
    return f"WD-{now.year}-{num}{suffix}"


def generate_order_code() -> str:
    num = secrets.randbelow(90000) + 10000
    return f"MO-{num}"


def generate_pickup_token_code() -> str:
    num = secrets.randbelow(900000) + 100000
    return f"PKP-{num}"


def assign_job_pin(db: Session, booking: Booking) -> str:
    """Generate a fresh 4-digit job-start PIN, hash it for verification, and encrypt it for customer view."""
    ttl_minutes = int(get_setting_value(db, "job_pin_ttl_minutes", 240))
    pin = generate_4_digit_pin()
    booking.job_pin_hash = hash_secret_token(pin, salt=booking.id)
    booking.job_pin_encrypted = encrypt_pin(pin)
    booking.job_pin_expires_at = datetime.now(timezone.utc) + timedelta(minutes=ttl_minutes)
    booking.job_pin_attempts = 0
    booking.job_pin_locked_until = None
    return pin


def build_payment_summary(db: Session, booking: Booking) -> dict[str, Any]:
    payments = db.query(Payment).filter(Payment.booking_id == booking.id).all()
    by_component: dict[str, dict[str, Any]] = {}
    online_due = Decimal("0.00")
    online_paid = Decimal("0.00")
    labour_amount = booking.agreed_labour_price or booking.customer_proposed_labour_price
    labour_status = "pending"

    for p in payments:
        by_component[p.component] = {
            "id": p.id,
            "component": p.component,
            "amount": float(p.amount),
            "payment_method": p.payment_method,
            "status": p.status,
            "paid_at": p.paid_at.isoformat() if p.paid_at else None,
        }
        if p.component in ("material", "platform_fee", "additional_material"):
            if p.status == "paid":
                online_paid += Decimal(p.amount)
            else:
                online_due += Decimal(p.amount)
        elif p.component == "labour":
            labour_amount = Decimal(p.amount)
            labour_status = p.status

    return {
        "material_amount": float(booking.material_total_amount),
        "platform_fee_amount": float(booking.platform_fee_amount),
        "labour_amount": float(labour_amount),
        "online_paid_amount": float(online_paid),
        "online_due_amount": float(online_due),
        "labour_status": labour_status,
        "components": list(by_component.values()),
    }


def serialize_booking_detail(db: Session, booking: Booking, viewer: User) -> dict[str, Any]:
    customer = db.query(User).filter(User.id == booking.customer_id).first()
    worker = db.query(User).filter(User.id == booking.worker_id).first() if booking.worker_id else None
    worker_profile = (
        db.query(WorkerProfile).filter(WorkerProfile.user_id == booking.worker_id).first()
        if booking.worker_id
        else None
    )
    service = db.query(Service).filter(Service.id == booking.service_id).first()
    category = db.query(ServiceCategory).filter(ServiceCategory.id == booking.category_id).first()

    # Security: NEVER expose job_pin to workers, public, or after job_started/completed
    visible_pin: Optional[str] = None
    if (
        viewer.id == booking.customer_id
        and booking.job_pin_encrypted
        and booking.status in ("worker_assigned", "material_pickup_pending", "worker_on_the_way", "arrived")
    ):
        visible_pin = decrypt_pin(booking.job_pin_encrypted)

    worker_live_loc = None
    if worker_profile:
        loc = (
            db.query(WorkerLocation)
            .filter(WorkerLocation.worker_profile_id == worker_profile.id)
            .first()
        )
        if loc:
            dist = haversine_km(booking.service_lat, booking.service_lng, loc.latitude, loc.longitude)
            worker_live_loc = {
                "latitude": loc.latitude,
                "longitude": loc.longitude,
                "heading": loc.heading,
                "speed_kmh": loc.speed_kmh,
                "area_name": loc.area_name,
                "distance_km": dist,
                "eta_minutes": estimate_eta_minutes(dist),
                "updated_at": loc.updated_at.isoformat(),
            }

    pickup_info = None
    latest_order = (
        db.query(MaterialOrder)
        .filter(MaterialOrder.booking_id == booking.id)
        .order_by(MaterialOrder.created_at.desc())
        .first()
    )
    if latest_order and latest_order.pickup_token:
        pt: PickupToken = latest_order.pickup_token
        pickup_info = {
            "token_code": pt.token_code,
            "qr_payload": pt.qr_payload,
            "status": pt.status,
            "order_code": latest_order.order_code,
            "total_amount": float(latest_order.total_amount),
            "verified_at": pt.verified_at.isoformat() if pt.verified_at else None,
            "items": [
                {
                    "product_id": i.product_id,
                    "name": i.product_name_snapshot,
                    "unit": i.unit_snapshot,
                    "quantity": i.quantity,
                    "unit_price": float(i.unit_price),
                    "line_total": float(i.line_total),
                }
                for i in latest_order.items
            ],
        }

    # Resolve offer author names
    offer_user_ids = {o.offered_by_user_id for o in booking.offers}
    offer_users = (
        {u.id: u.full_name for u in db.query(User).filter(User.id.in_(offer_user_ids)).all()}
        if offer_user_ids
        else {}
    )

    return {
        "id": booking.id,
        "booking_code": booking.booking_code,
        "customer_id": booking.customer_id,
        "customer_name": customer.full_name if customer else None,
        "customer_phone": customer.phone if customer else None,
        "worker_id": booking.worker_id,
        "worker_name": worker.full_name if worker else None,
        "worker_phone": worker.phone if worker else None,
        "worker_rating": worker_profile.rating_avg if worker_profile else None,
        "service_id": booking.service_id,
        "service_name": service.name if service else None,
        "category_id": booking.category_id,
        "category_mode": category.mode_type if category else None,
        "service_address_snapshot": booking.service_address_snapshot,
        "service_lat": booking.service_lat,
        "service_lng": booking.service_lng,
        "status": booking.status,
        "problem_description": booking.problem_description,
        "written_instructions": booking.written_instructions,
        "preferred_time": booking.preferred_time,
        "scheduled_at": booking.scheduled_at,
        "customer_proposed_labour_price": booking.customer_proposed_labour_price,
        "agreed_labour_price": booking.agreed_labour_price,
        "material_total_amount": booking.material_total_amount,
        "platform_fee_amount": booking.platform_fee_amount,
        "discount_amount": booking.discount_amount,
        "total_payable_amount": booking.total_payable_amount,
        "matching_radius_km": booking.matching_radius_km,
        "matching_attempt_count": booking.matching_attempt_count,
        "expires_at": booking.expires_at,
        "cancelled_by": booking.cancelled_by,
        "cancellation_reason": booking.cancellation_reason,
        "completed_at": booking.completed_at,
        "completion_notes": booking.completion_notes,
        "created_at": booking.created_at,
        "updated_at": booking.updated_at,
        "job_pin": visible_pin,
        "attachments": booking.attachments,
        "voice_notes": booking.voice_notes,
        "offers": [
            {
                "id": o.id,
                "booking_id": o.booking_id,
                "offered_by_user_id": o.offered_by_user_id,
                "offered_by_name": offer_users.get(o.offered_by_user_id),
                "offered_by_role": o.offered_by_role,
                "round_number": o.round_number,
                "offered_labour_price": o.offered_labour_price,
                "message": o.message,
                "status": o.status,
                "responded_at": o.responded_at,
                "created_at": o.created_at,
            }
            for o in booking.offers
        ],
        "status_history": booking.status_history,
        "worker_live_location": worker_live_loc,
        "pickup_token": pickup_info,
        "payment_summary": build_payment_summary(db, booking),
    }
