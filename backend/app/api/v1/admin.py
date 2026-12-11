from __future__ import annotations

from datetime import datetime, timezone
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy import func
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.deps import record_audit_log, require_admin_permission
from app.models import (
    AuditLog,
    Booking,
    BookingStatusHistory,
    Complaint,
    HardwareShop,
    Inventory,
    MaterialOrder,
    Payment,
    PickupToken,
    PlatformSetting,
    Product,
    Service,
    ServiceCategory,
    User,
    WorkerAvailability,
    WorkerDocument,
    WorkerProfile,
)
from app.schemas.admin import (
    AdminAssignWorkerIn,
    ComplaintPatchIn,
    PlatformSettingsPatchIn,
    ServiceCategoryCreateIn,
    ServiceCreateIn,
    ServicePatchIn,
    UserStatusPatchIn,
    WorkerVerifyDecisionIn,
)
from app.schemas.hardware import ProductCreateIn, StockUpdateIn
from app.services.booking_helpers import assign_job_pin, serialize_booking_detail
from app.services.matching import run_matching_retries_and_expirations
from app.services.notifications import create_and_dispatch_notification

router = APIRouter(prefix="/admin", tags=["Admin Operations & Analytics"])


@router.get("/analytics")
def get_admin_analytics(
    current_user: User = Depends(require_admin_permission("analytics:read")),
    db: Session = Depends(get_db),
):
    total_customers = db.query(User).filter(User.role == "customer").count()
    total_workers = db.query(User).filter(User.role == "worker").count()
    pending_verifications = (
        db.query(WorkerProfile)
        .filter(WorkerProfile.verification_status.in_(["pending", "under_review"]))
        .count()
    )
    active_bookings = (
        db.query(Booking)
        .filter(
            Booking.status.in_(
                [
                    "pending",
                    "matching",
                    "negotiating",
                    "worker_assigned",
                    "material_pickup_pending",
                    "worker_on_the_way",
                    "arrived",
                    "job_started",
                ]
            )
        )
        .count()
    )
    completed_bookings = db.query(Booking).filter(Booking.status == "job_completed").count()
    cancelled_bookings = db.query(Booking).filter(Booking.status == "cancelled").count()

    paid_payments = db.query(Payment).filter(Payment.status == "paid").all()
    platform_revenue = sum(float(p.amount) for p in paid_payments if p.component == "platform_fee")
    material_revenue = sum(float(p.amount) for p in paid_payments if p.component in ("material", "additional_material"))
    labour_volume = sum(float(p.amount) for p in paid_payments if p.component == "labour")

    # Category breakdown
    category_counts = (
        db.query(ServiceCategory.mode_type, func.count(Booking.id))
        .join(Booking, Booking.category_id == ServiceCategory.id)
        .group_by(ServiceCategory.mode_type)
        .all()
    )

    status_counts = (
        db.query(Booking.status, func.count(Booking.id))
        .group_by(Booking.status)
        .all()
    )

    return {
        "kpis": {
            "total_customers": total_customers,
            "total_workers": total_workers,
            "pending_verifications": pending_verifications,
            "active_bookings": active_bookings,
            "completed_bookings": completed_bookings,
            "cancelled_bookings": cancelled_bookings,
            "platform_revenue": round(platform_revenue, 2),
            "material_revenue": round(material_revenue, 2),
            "labour_volume": round(labour_volume, 2),
            "gross_volume": round(platform_revenue + material_revenue + labour_volume, 2),
        },
        "bookings_by_mode": [{"mode": m, "count": c} for m, c in category_counts],
        "bookings_by_status": [{"status": s, "count": c} for s, c in status_counts],
        "revenue_breakdown": [
            {"component": "Platform Fees", "amount": round(platform_revenue, 2)},
            {"component": "Hardware Hub", "amount": round(material_revenue, 2)},
            {"component": "Worker Labour", "amount": round(labour_volume, 2)},
        ],
    }


@router.get("/users")
def list_users(
    role: Optional[str] = None,
    current_user: User = Depends(require_admin_permission("users:manage")),
    db: Session = Depends(get_db),
):
    q = db.query(User)
    if role:
        q = q.filter(User.role == role)
    users = q.order_by(User.created_at.desc()).all()
    return [
        {
            "id": u.id,
            "phone": u.phone,
            "email": u.email,
            "full_name": u.full_name,
            "role": u.role,
            "is_active": u.is_active,
            "is_phone_verified": u.is_phone_verified,
            "created_at": u.created_at,
        }
        for u in users
    ]


@router.patch("/users/{user_id}/status")
def patch_user_status(
    user_id: str,
    body: UserStatusPatchIn,
    request: Request,
    current_user: User = Depends(require_admin_permission("users:manage")),
    db: Session = Depends(get_db),
):
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found.")
    user.is_active = body.is_active
    record_audit_log(
        db,
        actor=current_user,
        action="admin.user_status_changed",
        resource_type="user",
        resource_id=user.id,
        details={"is_active": body.is_active},
        request=request,
    )
    db.commit()
    return {"id": user.id, "is_active": user.is_active}


@router.get("/workers/verifications")
def list_worker_verifications(
    status_filter: Optional[str] = None,
    current_user: User = Depends(require_admin_permission("workers:verify")),
    db: Session = Depends(get_db),
):
    q = db.query(WorkerProfile, User).join(User, User.id == WorkerProfile.user_id)
    if status_filter:
        q = q.filter(WorkerProfile.verification_status == status_filter)
    rows = q.order_by(WorkerProfile.created_at.desc()).all()
    return [
        {
            "worker_profile_id": wp.id,
            "user_id": u.id,
            "full_name": u.full_name,
            "phone": u.phone,
            "experience_years": wp.experience_years,
            "service_area": wp.service_area,
            "verification_status": wp.verification_status,
            "rejection_reason": wp.rejection_reason,
            "upi_id": wp.upi_id,
            "rating_avg": wp.rating_avg,
            "total_completed_jobs": wp.total_completed_jobs,
            "skills": [ws.service.name for ws in wp.worker_services if ws.service],
            "documents": [
                {
                    "id": d.id,
                    "doc_type": d.doc_type,
                    "document_number_masked": d.document_number_masked,
                    "file_url": d.file_url,
                    "verification_status": d.verification_status,
                }
                for d in wp.documents
            ],
        }
        for wp, u in rows
    ]


@router.post("/workers/{worker_profile_id}/verify")
async def verify_worker(
    worker_profile_id: str,
    body: WorkerVerifyDecisionIn,
    request: Request,
    current_user: User = Depends(require_admin_permission("workers:verify")),
    db: Session = Depends(get_db),
):
    wp = db.query(WorkerProfile).filter(WorkerProfile.id == worker_profile_id).first()
    if not wp:
        raise HTTPException(status_code=404, detail="Worker profile not found.")
    now = datetime.now(timezone.utc)
    wp.verification_status = body.decision
    wp.rejection_reason = body.rejection_reason if body.decision in ("rejected", "suspended") else None
    if body.decision == "verified":
        wp.verified_by_admin_id = current_user.id
        wp.verified_at = now
        for d in wp.documents:
            d.verification_status = body.document_decisions.get(d.id, "approved")
            d.reviewed_by_admin_id = current_user.id
            d.reviewed_at = now
    else:
        db.query(WorkerAvailability).filter(WorkerAvailability.worker_profile_id == wp.id).update(
            {"is_online": False, "status": "offline"}
        )

    record_audit_log(
        db,
        actor=current_user,
        action="admin.worker_verification",
        resource_type="worker_profile",
        resource_id=wp.id,
        details={"decision": body.decision, "reason": body.rejection_reason},
        request=request,
    )
    db.commit()

    await create_and_dispatch_notification(
        db,
        user_id=wp.user_id,
        title=f"Verification {body.decision.title()}",
        body="Your WORKDO partner KYC status was updated." if body.decision == "verified" else (body.rejection_reason or "Please review your submitted KYC documents."),
        notification_type="kyc_update",
        reference_type="worker_profile",
        reference_id=wp.id,
        ws_event="worker.verification_updated",
    )
    db.commit()
    return {"worker_profile_id": wp.id, "verification_status": wp.verification_status}


@router.get("/categories")
def admin_list_categories(
    current_user: User = Depends(require_admin_permission("catalog:manage")),
    db: Session = Depends(get_db),
):
    cats = db.query(ServiceCategory).order_by(ServiceCategory.sort_order.asc()).all()
    svcs = db.query(Service).order_by(Service.name.asc()).all()
    return {"categories": cats, "services": svcs}


@router.post("/categories", status_code=status.HTTP_201_CREATED)
def admin_create_category(
    body: ServiceCategoryCreateIn,
    request: Request,
    current_user: User = Depends(require_admin_permission("catalog:manage")),
    db: Session = Depends(get_db),
):
    if db.query(ServiceCategory).filter(ServiceCategory.slug == body.slug).first():
        raise HTTPException(status_code=409, detail="Category slug already exists.")
    cat = ServiceCategory(**body.model_dump())
    db.add(cat)
    record_audit_log(
        db,
        actor=current_user,
        action="admin.category_created",
        resource_type="service_category",
        details={"slug": body.slug},
        request=request,
    )
    db.commit()
    db.refresh(cat)
    return cat


@router.post("/services", status_code=status.HTTP_201_CREATED)
def admin_create_service(
    body: ServiceCreateIn,
    request: Request,
    current_user: User = Depends(require_admin_permission("catalog:manage")),
    db: Session = Depends(get_db),
):
    if db.query(Service).filter(Service.slug == body.slug).first():
        raise HTTPException(status_code=409, detail="Service slug already exists.")
    svc = Service(**body.model_dump())
    db.add(svc)
    record_audit_log(
        db,
        actor=current_user,
        action="admin.service_created",
        resource_type="service",
        details={"slug": body.slug},
        request=request,
    )
    db.commit()
    db.refresh(svc)
    return svc


@router.patch("/services/{service_id}")
def admin_patch_service(
    service_id: str,
    body: ServicePatchIn,
    current_user: User = Depends(require_admin_permission("catalog:manage")),
    db: Session = Depends(get_db),
):
    svc = db.query(Service).filter(Service.id == service_id).first()
    if not svc:
        raise HTTPException(status_code=404, detail="Service not found.")
    for k, v in body.model_dump(exclude_unset=True).items():
        setattr(svc, k, v)
    db.commit()
    db.refresh(svc)
    return svc


@router.get("/hardware/products")
def admin_list_hardware_products(
    current_user: User = Depends(require_admin_permission("hardware:manage")),
    db: Session = Depends(get_db),
):
    rows = db.query(Product, Inventory).outerjoin(Inventory, Inventory.product_id == Product.id).all()
    return [
        {
            "id": p.id,
            "shop_id": p.shop_id,
            "sku": p.sku,
            "name": p.name,
            "category": p.category,
            "description": p.description,
            "unit": p.unit,
            "selling_price": float(p.selling_price),
            "is_active": p.is_active,
            "available_stock": inv.available_stock if inv else 0,
            "reserved_stock": inv.reserved_stock if inv else 0,
            "low_stock_threshold": inv.low_stock_threshold if inv else 0,
        }
        for p, inv in rows
    ]


@router.post("/hardware/products", status_code=status.HTTP_201_CREATED)
def admin_create_hardware_product(
    body: ProductCreateIn,
    request: Request,
    current_user: User = Depends(require_admin_permission("hardware:manage")),
    db: Session = Depends(get_db),
):
    shop = (
        db.query(HardwareShop).filter(HardwareShop.id == body.shop_id).first()
        if body.shop_id
        else db.query(HardwareShop).filter(HardwareShop.is_active.is_(True)).first()
    )
    if not shop:
        raise HTTPException(status_code=404, detail="Hardware shop not found.")
    if db.query(Product).filter(Product.sku == body.sku).first():
        raise HTTPException(status_code=409, detail="SKU already exists.")

    prod = Product(
        shop_id=shop.id,
        sku=body.sku,
        name=body.name,
        category=body.category,
        description=body.description,
        image_url=body.image_url,
        unit=body.unit,
        selling_price=body.selling_price,
        is_active=True,
    )
    db.add(prod)
    db.flush()
    db.add(
        Inventory(
            shop_id=shop.id,
            product_id=prod.id,
            available_stock=body.initial_stock,
            reserved_stock=0,
            low_stock_threshold=body.low_stock_threshold,
        )
    )
    record_audit_log(
        db,
        actor=current_user,
        action="admin.product_created",
        resource_type="product",
        resource_id=prod.id,
        details={"sku": body.sku, "stock": body.initial_stock},
        request=request,
    )
    db.commit()
    return {"id": prod.id, "sku": prod.sku, "name": prod.name}


@router.patch("/hardware/products/{product_id}/stock")
def admin_update_stock(
    product_id: str,
    body: StockUpdateIn,
    request: Request,
    current_user: User = Depends(require_admin_permission("hardware:manage")),
    db: Session = Depends(get_db),
):
    prod = db.query(Product).filter(Product.id == product_id).first()
    if not prod:
        raise HTTPException(status_code=404, detail="Product not found.")
    inv = db.query(Inventory).filter(Inventory.product_id == prod.id).first()
    if not inv:
        inv = Inventory(shop_id=prod.shop_id, product_id=prod.id)
        db.add(inv)
    inv.available_stock = body.available_stock
    if body.low_stock_threshold is not None:
        inv.low_stock_threshold = body.low_stock_threshold
    if body.is_active is not None:
        prod.is_active = body.is_active

    record_audit_log(
        db,
        actor=current_user,
        action="admin.stock_updated",
        resource_type="inventory",
        resource_id=prod.id,
        details={"available_stock": body.available_stock},
        request=request,
    )
    db.commit()
    return {"product_id": prod.id, "available_stock": inv.available_stock, "is_active": prod.is_active}


@router.get("/hardware/orders")
def admin_list_material_orders(
    current_user: User = Depends(require_admin_permission("hardware:manage")),
    db: Session = Depends(get_db),
):
    orders = db.query(MaterialOrder).order_by(MaterialOrder.created_at.desc()).all()
    return [
        {
            "id": o.id,
            "order_code": o.order_code,
            "booking_id": o.booking_id,
            "order_type": o.order_type,
            "total_amount": float(o.total_amount),
            "status": o.status,
            "created_at": o.created_at,
            "token_code": o.pickup_token.token_code if o.pickup_token else None,
            "pickup_status": o.pickup_token.status if o.pickup_token else None,
            "items_count": len(o.items),
        }
        for o in orders
    ]


@router.get("/hardware/pickups")
def admin_list_pickups(
    current_user: User = Depends(require_admin_permission("pickups:verify")),
    db: Session = Depends(get_db),
):
    tokens = db.query(PickupToken).order_by(PickupToken.created_at.desc()).all()
    return [
        {
            "id": pt.id,
            "token_code": pt.token_code,
            "booking_id": pt.booking_id,
            "worker_id": pt.worker_id,
            "status": pt.status,
            "order_code": pt.material_order.order_code if pt.material_order else None,
            "total_amount": float(pt.material_order.total_amount) if pt.material_order else 0.0,
            "worker_confirmed_at": pt.worker_confirmed_at,
            "verified_at": pt.verified_at,
            "created_at": pt.created_at,
        }
        for pt in tokens
    ]


@router.get("/bookings")
def admin_list_bookings(
    status_filter: Optional[str] = None,
    current_user: User = Depends(require_admin_permission("bookings:manage")),
    db: Session = Depends(get_db),
):
    q = db.query(Booking)
    if status_filter:
        q = q.filter(Booking.status == status_filter)
    rows = q.order_by(Booking.created_at.desc()).all()
    return [serialize_booking_detail(db, b, current_user) for b in rows]


@router.post("/bookings/{booking_id}/assign")
def admin_assign_worker(
    booking_id: str,
    body: AdminAssignWorkerIn,
    request: Request,
    current_user: User = Depends(require_admin_permission("bookings:manage")),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found.")
    wp = db.query(WorkerProfile).filter(WorkerProfile.user_id == body.worker_user_id).first()
    if not wp or wp.verification_status != "verified":
        raise HTTPException(status_code=400, detail="Selected worker must be verified.")

    prev = booking.status
    booking.worker_id = body.worker_user_id
    booking.agreed_labour_price = body.agreed_labour_price or booking.customer_proposed_labour_price
    booking.status = "material_pickup_pending" if booking.material_total_amount > 0 else "worker_assigned"
    assign_job_pin(db, booking)
    db.add(
        BookingStatusHistory(
            booking_id=booking.id,
            from_status=prev,
            to_status=booking.status,
            changed_by_user_id=current_user.id,
            reason="Assigned manually by admin.",
        )
    )
    record_audit_log(
        db,
        actor=current_user,
        action="admin.booking_assigned",
        resource_type="booking",
        resource_id=booking.id,
        details={"worker_id": body.worker_user_id},
        request=request,
    )
    db.commit()
    return serialize_booking_detail(db, booking, current_user)


@router.post("/bookings/retry-matching")
async def admin_trigger_matching_retry(
    current_user: User = Depends(require_admin_permission("bookings:manage")),
    db: Session = Depends(get_db),
):
    return await run_matching_retries_and_expirations(db)


@router.get("/payments")
def admin_list_payments(
    current_user: User = Depends(require_admin_permission("payments:read")),
    db: Session = Depends(get_db),
):
    rows = db.query(Payment).order_by(Payment.created_at.desc()).limit(200).all()
    return [
        {
            "id": p.id,
            "booking_id": p.booking_id,
            "component": p.component,
            "amount": float(p.amount),
            "currency": p.currency,
            "payment_method": p.payment_method,
            "status": p.status,
            "idempotency_key": p.idempotency_key,
            "paid_at": p.paid_at,
            "created_at": p.created_at,
        }
        for p in rows
    ]


@router.get("/settings")
def admin_list_settings(
    current_user: User = Depends(require_admin_permission("settings:manage")),
    db: Session = Depends(get_db),
):
    rows = db.query(PlatformSetting).order_by(PlatformSetting.key.asc()).all()
    return [
        {
            "key": r.key,
            "value": r.value_json.get("value", r.value_json),
            "description": r.description,
            "updated_at": r.updated_at,
        }
        for r in rows
    ]


@router.patch("/settings")
def admin_update_settings(
    body: PlatformSettingsPatchIn,
    request: Request,
    current_user: User = Depends(require_admin_permission("settings:manage")),
    db: Session = Depends(get_db),
):
    for key, val in body.updates.items():
        row = db.query(PlatformSetting).filter(PlatformSetting.key == key).first()
        wrapped = val if isinstance(val, dict) else {"value": val}
        if not row:
            db.add(
                PlatformSetting(
                    key=key,
                    value_json=wrapped,
                    description="Updated via Admin Dashboard",
                    updated_by_admin_id=current_user.id,
                )
            )
        else:
            row.value_json = wrapped
            row.updated_by_admin_id = current_user.id

    record_audit_log(
        db,
        actor=current_user,
        action="admin.settings_updated",
        resource_type="platform_setting",
        details=body.updates,
        request=request,
    )
    db.commit()
    return {"message": "Platform settings updated.", "updates": body.updates}


@router.get("/complaints")
def admin_list_complaints(
    status_filter: Optional[str] = None,
    current_user: User = Depends(require_admin_permission("complaints:manage")),
    db: Session = Depends(get_db),
):
    q = db.query(Complaint)
    if status_filter:
        q = q.filter(Complaint.status == status_filter)
    return q.order_by(Complaint.created_at.desc()).all()


@router.patch("/complaints/{complaint_id}")
def admin_patch_complaint(
    complaint_id: str,
    body: ComplaintPatchIn,
    request: Request,
    current_user: User = Depends(require_admin_permission("complaints:manage")),
    db: Session = Depends(get_db),
):
    comp = db.query(Complaint).filter(Complaint.id == complaint_id).first()
    if not comp:
        raise HTTPException(status_code=404, detail="Complaint not found.")
    comp.status = body.status
    comp.resolution_notes = body.resolution_notes
    if body.status in ("resolved", "closed"):
        comp.resolved_by_admin_id = current_user.id
        comp.resolved_at = datetime.now(timezone.utc)
    record_audit_log(
        db,
        actor=current_user,
        action="admin.complaint_updated",
        resource_type="complaint",
        resource_id=comp.id,
        details={"status": body.status},
        request=request,
    )
    db.commit()
    db.refresh(comp)
    return comp


@router.get("/audit-logs")
def admin_list_audit_logs(
    limit: int = 100,
    current_user: User = Depends(require_admin_permission("audit:read")),
    db: Session = Depends(get_db),
):
    return db.query(AuditLog).order_by(AuditLog.created_at.desc()).limit(min(limit, 500)).all()
