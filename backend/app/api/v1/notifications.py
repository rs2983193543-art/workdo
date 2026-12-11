from __future__ import annotations

from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.deps import get_current_user, require_roles
from app.models import FavouriteWorker, Notification, User, WorkerProfile

router = APIRouter(tags=["Notifications & Favourites"])


@router.get("/notifications")
def list_notifications(
    unread_only: bool = False,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    q = db.query(Notification).filter(Notification.user_id == current_user.id)
    if unread_only:
        q = q.filter(Notification.is_read.is_(False))
    rows = q.order_by(Notification.created_at.desc()).limit(100).all()
    return [
        {
            "id": n.id,
            "title": n.title,
            "body": n.body,
            "notification_type": n.notification_type,
            "reference_type": n.reference_type,
            "reference_id": n.reference_id,
            "data": n.data_json,
            "is_read": n.is_read,
            "read_at": n.read_at,
            "created_at": n.created_at,
        }
        for n in rows
    ]


@router.post("/notifications/{notification_id}/read")
def mark_notification_read(
    notification_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    notif = (
        db.query(Notification)
        .filter(Notification.id == notification_id, Notification.user_id == current_user.id)
        .first()
    )
    if not notif:
        raise HTTPException(status_code=404, detail="Notification not found.")
    notif.is_read = True
    notif.read_at = datetime.now(timezone.utc)
    db.commit()
    return {"message": "Marked as read."}


@router.get("/customers/favourites")
def list_favourites(
    current_user: User = Depends(require_roles("customer")),
    db: Session = Depends(get_db),
):
    rows = (
        db.query(FavouriteWorker, User, WorkerProfile)
        .join(User, User.id == FavouriteWorker.worker_id)
        .join(WorkerProfile, WorkerProfile.user_id == User.id)
        .filter(FavouriteWorker.customer_id == current_user.id)
        .all()
    )
    return [
        {
            "worker_user_id": u.id,
            "full_name": u.full_name,
            "service_area": wp.service_area,
            "experience_years": wp.experience_years,
            "rating_avg": wp.rating_avg,
            "total_completed_jobs": wp.total_completed_jobs,
        }
        for _fav, u, wp in rows
    ]


@router.post("/customers/favourites/{worker_user_id}", status_code=201)
def add_favourite(
    worker_user_id: str,
    current_user: User = Depends(require_roles("customer")),
    db: Session = Depends(get_db),
):
    worker = db.query(User).filter(User.id == worker_user_id, User.role == "worker").first()
    if not worker:
        raise HTTPException(status_code=404, detail="Worker not found.")
    existing = (
        db.query(FavouriteWorker)
        .filter(FavouriteWorker.customer_id == current_user.id, FavouriteWorker.worker_id == worker_user_id)
        .first()
    )
    if not existing:
        db.add(FavouriteWorker(customer_id=current_user.id, worker_id=worker_user_id))
        db.commit()
    return {"message": "Added to favourites.", "worker_user_id": worker_user_id}


@router.delete("/customers/favourites/{worker_user_id}")
def remove_favourite(
    worker_user_id: str,
    current_user: User = Depends(require_roles("customer")),
    db: Session = Depends(get_db),
):
    db.query(FavouriteWorker).filter(
        FavouriteWorker.customer_id == current_user.id,
        FavouriteWorker.worker_id == worker_user_id,
    ).delete()
    db.commit()
    return {"message": "Removed from favourites."}
