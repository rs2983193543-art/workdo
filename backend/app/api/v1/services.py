from __future__ import annotations

from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import or_
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.deps import get_setting_value
from app.models import Service, ServiceCategory, User, WorkerAvailability, WorkerLocation, WorkerProfile, WorkerService
from app.services.geo import estimate_eta_minutes, haversine_km

router = APIRouter(tags=["Services & Discovery"])


@router.get("/services/categories")
def list_categories(db: Session = Depends(get_db)):
    cats = (
        db.query(ServiceCategory)
        .filter(ServiceCategory.is_active.is_(True))
        .order_by(ServiceCategory.sort_order.asc())
        .all()
    )
    return [
        {
            "id": c.id,
            "slug": c.slug,
            "name": c.name,
            "mode_type": c.mode_type,
            "description": c.description,
            "icon_name": c.icon_name,
            "base_platform_fee": float(c.base_platform_fee),
            "sort_order": c.sort_order,
        }
        for c in cats
    ]


@router.get("/services")
def list_services(
    category_slug: Optional[str] = None,
    search: Optional[str] = None,
    popular: Optional[bool] = None,
    db: Session = Depends(get_db),
):
    q = (
        db.query(Service, ServiceCategory)
        .join(ServiceCategory, ServiceCategory.id == Service.category_id)
        .filter(Service.is_active.is_(True), ServiceCategory.is_active.is_(True))
    )
    if category_slug:
        q = q.filter(ServiceCategory.slug == category_slug.lower())
    if popular is True:
        q = q.filter(Service.is_popular.is_(True))
    if search:
        term = f"%{search.strip()}%"
        q = q.filter(or_(Service.name.ilike(term), Service.description.ilike(term)))

    rows = q.order_by(Service.is_popular.desc(), Service.name.asc()).all()
    return [
        {
            "id": s.id,
            "category_id": s.category_id,
            "category_slug": c.slug,
            "category_mode": c.mode_type,
            "platform_fee": float(c.base_platform_fee),
            "name": s.name,
            "slug": s.slug,
            "description": s.description,
            "icon_name": s.icon_name,
            "base_price_min": float(s.base_price_min),
            "base_price_max": float(s.base_price_max),
            "estimated_duration_mins": s.estimated_duration_mins,
            "requires_materials": s.requires_materials,
            "is_popular": s.is_popular,
        }
        for s, c in rows
    ]


@router.get("/services/{service_id}")
def get_service_detail(service_id: str, db: Session = Depends(get_db)):
    row = (
        db.query(Service, ServiceCategory)
        .join(ServiceCategory, ServiceCategory.id == Service.category_id)
        .filter(Service.id == service_id)
        .first()
    )
    if not row:
        raise HTTPException(status_code=404, detail="Service not found.")
    s, c = row
    nearby_count = (
        db.query(WorkerService)
        .join(WorkerProfile, WorkerProfile.id == WorkerService.worker_profile_id)
        .join(WorkerAvailability, WorkerAvailability.worker_profile_id == WorkerProfile.id)
        .filter(
            WorkerService.service_id == s.id,
            WorkerService.is_active.is_(True),
            WorkerProfile.verification_status == "verified",
            WorkerAvailability.is_online.is_(True),
            WorkerAvailability.status == "available",
        )
        .count()
    )
    return {
        "id": s.id,
        "category_id": s.category_id,
        "category_slug": c.slug,
        "category_mode": c.mode_type,
        "platform_fee": float(c.base_platform_fee),
        "name": s.name,
        "slug": s.slug,
        "description": s.description,
        "icon_name": s.icon_name,
        "base_price_min": float(s.base_price_min),
        "base_price_max": float(s.base_price_max),
        "estimated_duration_mins": s.estimated_duration_mins,
        "requires_materials": s.requires_materials,
        "is_popular": s.is_popular,
        "available_workers_count": nearby_count,
    }


@router.get("/workers/nearby")
def get_nearby_workers(
    latitude: float = Query(..., ge=-90, le=90),
    longitude: float = Query(..., ge=-180, le=180),
    radius_km: Optional[float] = Query(default=None, ge=0.5, le=25.0),
    category_slug: Optional[str] = None,
    service_id: Optional[str] = None,
    db: Session = Depends(get_db),
):
    effective_radius = radius_km or float(get_setting_value(db, "matching_radius_km", 5.0))
    q = (
        db.query(WorkerProfile, User, WorkerAvailability, WorkerLocation)
        .join(User, User.id == WorkerProfile.user_id)
        .join(WorkerAvailability, WorkerAvailability.worker_profile_id == WorkerProfile.id)
        .join(WorkerLocation, WorkerLocation.worker_profile_id == WorkerProfile.id)
        .filter(
            User.is_active.is_(True),
            User.role == "worker",
            WorkerProfile.verification_status == "verified",
            WorkerAvailability.is_online.is_(True),
            WorkerAvailability.status == "available",
        )
    )
    if service_id:
        q = q.join(WorkerService, WorkerService.worker_profile_id == WorkerProfile.id).filter(
            WorkerService.service_id == service_id, WorkerService.is_active.is_(True)
        )
    elif category_slug:
        q = (
            q.join(WorkerService, WorkerService.worker_profile_id == WorkerProfile.id)
            .join(Service, Service.id == WorkerService.service_id)
            .join(ServiceCategory, ServiceCategory.id == Service.category_id)
            .filter(ServiceCategory.slug == category_slug.lower(), WorkerService.is_active.is_(True))
        )

    rows = q.distinct().all()
    results = []
    for wp, u, avail, loc in rows:
        dist = haversine_km(latitude, longitude, loc.latitude, loc.longitude)
        if dist <= effective_radius:
            skills = [
                ws.service.name
                for ws in wp.worker_services
                if ws.is_active and ws.service is not None
            ]
            results.append(
                {
                    "worker_user_id": u.id,
                    "worker_profile_id": wp.id,
                    "full_name": u.full_name,
                    "avatar_url": u.avatar_url,
                    "experience_years": wp.experience_years,
                    "service_area": wp.service_area,
                    "rating_avg": wp.rating_avg,
                    "rating_count": wp.rating_count,
                    "total_completed_jobs": wp.total_completed_jobs,
                    "distance_km": dist,
                    "eta_minutes": estimate_eta_minutes(dist),
                    "latitude": loc.latitude,
                    "longitude": loc.longitude,
                    "skills": skills,
                }
            )
    results.sort(key=lambda x: (x["distance_km"], -x["rating_avg"]))
    return results
