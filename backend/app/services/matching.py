from __future__ import annotations

from datetime import datetime, timedelta, timezone
from typing import Any

from sqlalchemy.orm import Session

from app.core.deps import get_setting_value
from app.models import (
    Booking,
    BookingStatusHistory,
    Service,
    User,
    WorkerAvailability,
    WorkerLocation,
    WorkerProfile,
    WorkerService,
)
from app.services.geo import estimate_eta_minutes, haversine_km
from app.services.notifications import create_and_dispatch_notification


def find_eligible_workers_for_booking(
    db: Session,
    *,
    service_id: str,
    latitude: float,
    longitude: float,
    radius_km: float,
) -> list[dict[str, Any]]:
    """Find online, verified, available workers offering the requested service within radius_km."""
    rows = (
        db.query(WorkerProfile, User, WorkerAvailability, WorkerLocation)
        .join(User, User.id == WorkerProfile.user_id)
        .join(WorkerAvailability, WorkerAvailability.worker_profile_id == WorkerProfile.id)
        .join(WorkerLocation, WorkerLocation.worker_profile_id == WorkerProfile.id)
        .join(WorkerService, WorkerService.worker_profile_id == WorkerProfile.id)
        .filter(
            User.is_active.is_(True),
            User.role == "worker",
            WorkerProfile.verification_status == "verified",
            WorkerAvailability.is_online.is_(True),
            WorkerAvailability.status == "available",
            WorkerService.service_id == service_id,
            WorkerService.is_active.is_(True),
        )
        .all()
    )

    eligible: list[dict[str, Any]] = []
    for wp, user, avail, loc in rows:
        dist = haversine_km(latitude, longitude, loc.latitude, loc.longitude)
        effective_radius = min(radius_km, wp.service_radius_km or radius_km)
        if dist <= effective_radius:
            eligible.append(
                {
                    "worker_user_id": user.id,
                    "worker_profile_id": wp.id,
                    "full_name": user.full_name,
                    "phone": user.phone,
                    "experience_years": wp.experience_years,
                    "service_area": wp.service_area,
                    "rating_avg": wp.rating_avg,
                    "rating_count": wp.rating_count,
                    "total_completed_jobs": wp.total_completed_jobs,
                    "distance_km": dist,
                    "eta_minutes": estimate_eta_minutes(dist),
                    "latitude": loc.latitude,
                    "longitude": loc.longitude,
                }
            )

    eligible.sort(key=lambda w: (w["distance_km"], -w["rating_avg"]))
    return eligible


async def dispatch_booking_to_nearby_workers(db: Session, booking: Booking) -> list[dict[str, Any]]:
    service = db.query(Service).filter(Service.id == booking.service_id).first()
    workers = find_eligible_workers_for_booking(
        db,
        service_id=booking.service_id,
        latitude=booking.service_lat,
        longitude=booking.service_lng,
        radius_km=booking.matching_radius_km,
    )
    for w in workers:
        await create_and_dispatch_notification(
            db,
            user_id=w["worker_user_id"],
            title=f"New {service.name if service else 'Service'} Request Nearby",
            body=f"₹{booking.customer_proposed_labour_price} offer • {w['distance_km']} km away",
            notification_type="radar_request",
            reference_type="booking",
            reference_id=booking.id,
            data={
                "booking_id": booking.id,
                "booking_code": booking.booking_code,
                "service_name": service.name if service else "",
                "proposed_price": str(booking.customer_proposed_labour_price),
                "distance_km": w["distance_km"],
                "eta_minutes": w["eta_minutes"],
            },
            ws_event="booking.radar_new",
        )
    return workers


async def run_matching_retries_and_expirations(db: Session) -> dict[str, int]:
    """Retry open bookings by expanding radius or expire them after max retries."""
    now = datetime.now(timezone.utc)
    max_retries = int(get_setting_value(db, "max_matching_retries", 3))
    expiry_seconds = int(get_setting_value(db, "request_expiry_seconds", 300))

    open_bookings = (
        db.query(Booking)
        .filter(
            Booking.worker_id.is_(None),
            Booking.status.in_(["pending", "matching", "negotiating"]),
            Booking.expires_at.isnot(None),
            Booking.expires_at <= now,
        )
        .all()
    )

    retried = 0
    expired = 0
    for b in open_bookings:
        if b.matching_attempt_count < max_retries:
            b.matching_attempt_count += 1
            b.matching_radius_km = round(min(b.matching_radius_km + 2.5, 15.0), 1)
            b.expires_at = now + timedelta(seconds=expiry_seconds)
            db.add(
                BookingStatusHistory(
                    booking_id=b.id,
                    from_status=b.status,
                    to_status=b.status,
                    reason=f"Matching retry #{b.matching_attempt_count} expanded to {b.matching_radius_km} km",
                )
            )
            await dispatch_booking_to_nearby_workers(db, b)
            retried += 1
        else:
            prev = b.status
            b.status = "expired"
            db.add(
                BookingStatusHistory(
                    booking_id=b.id,
                    from_status=prev,
                    to_status="expired",
                    reason="No worker accepted within maximum matching retries.",
                )
            )
            await create_and_dispatch_notification(
                db,
                user_id=b.customer_id,
                title="Booking Request Expired",
                body=f"No nearby partner accepted {b.booking_code}. You can resubmit anytime.",
                notification_type="booking_expired",
                reference_type="booking",
                reference_id=b.id,
                ws_event="booking.status_changed",
            )
            expired += 1

    db.commit()
    return {"retried": retried, "expired": expired}
