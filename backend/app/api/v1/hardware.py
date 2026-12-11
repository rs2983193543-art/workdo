from __future__ import annotations

from datetime import datetime, timedelta, timezone
from decimal import Decimal
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy import or_, update
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.deps import get_current_user, record_audit_log, require_roles
from app.models import (
    AdditionalMaterialRequest,
    Booking,
    BookingStatusHistory,
    HardwareShop,
    Inventory,
    MaterialOrder,
    MaterialOrderItem,
    Payment,
    PickupToken,
    Product,
    User,
)
from app.schemas.hardware import AdditionalMaterialRequestIn
from app.services.booking_helpers import generate_order_code, generate_pickup_token_code
from app.services.notifications import create_and_dispatch_notification

router = APIRouter(prefix="/hardware", tags=["Hardware Hub & Pickup"])


def _serialize_product(p: Product, inv: Optional[Inventory]) -> dict:
    return {
        "id": p.id,
        "shop_id": p.shop_id,
        "sku": p.sku,
        "name": p.name,
        "category": p.category,
        "description": p.description,
        "image_url": p.image_url,
        "unit": p.unit,
        "selling_price": float(p.selling_price),
        "is_active": p.is_active,
        "available_stock": inv.available_stock if inv else 0,
        "reserved_stock": inv.reserved_stock if inv else 0,
        "low_stock_threshold": inv.low_stock_threshold if inv else 0,
        "created_at": p.created_at,
    }


@router.get("/shops")
def list_hardware_shops(db: Session = Depends(get_db)):
    return db.query(HardwareShop).filter(HardwareShop.is_active.is_(True)).all()


@router.get("/products")
def list_products(
    category: Optional[str] = None,
    search: Optional[str] = None,
    shop_id: Optional[str] = None,
    in_stock_only: bool = False,
    db: Session = Depends(get_db),
):
    q = (
        db.query(Product, Inventory)
        .outerjoin(Inventory, Inventory.product_id == Product.id)
        .filter(Product.is_active.is_(True))
    )
    if shop_id:
        q = q.filter(Product.shop_id == shop_id)
    if category:
        q = q.filter(Product.category == category)
    if in_stock_only:
        q = q.filter(Inventory.available_stock > 0)
    if search:
        term = f"%{search.strip()}%"
        q = q.filter(or_(Product.name.ilike(term), Product.description.ilike(term), Product.sku.ilike(term)))
    rows = q.order_by(Product.category.asc(), Product.name.asc()).all()
    return [_serialize_product(p, inv) for p, inv in rows]


@router.get("/products/{product_id}")
def get_product_detail(product_id: str, db: Session = Depends(get_db)):
    row = (
        db.query(Product, Inventory)
        .outerjoin(Inventory, Inventory.product_id == Product.id)
        .filter(Product.id == product_id)
        .first()
    )
    if not row:
        raise HTTPException(status_code=404, detail="Product not found.")
    return _serialize_product(row[0], row[1])


@router.get("/orders")
def list_material_orders(
    booking_id: Optional[str] = None,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    q = db.query(MaterialOrder)
    if current_user.role == "customer":
        q = q.filter(MaterialOrder.customer_id == current_user.id)
    elif current_user.role == "worker":
        worker_booking_ids = [
            b.id for b in db.query(Booking.id).filter(Booking.worker_id == current_user.id).all()
        ]
        if not worker_booking_ids:
            return []
        q = q.filter(MaterialOrder.booking_id.in_(worker_booking_ids))
    if booking_id:
        q = q.filter(MaterialOrder.booking_id == booking_id)

    orders = q.order_by(MaterialOrder.created_at.desc()).all()
    return [
        {
            "id": o.id,
            "order_code": o.order_code,
            "booking_id": o.booking_id,
            "shop_id": o.shop_id,
            "order_type": o.order_type,
            "total_amount": float(o.total_amount),
            "status": o.status,
            "created_at": o.created_at,
            "pickup_token": {
                "token_code": o.pickup_token.token_code,
                "status": o.pickup_token.status,
                "qr_payload": o.pickup_token.qr_payload,
                "verified_at": o.pickup_token.verified_at,
            }
            if o.pickup_token
            else None,
            "items": [
                {
                    "product_id": i.product_id,
                    "product_name": i.product_name_snapshot,
                    "unit": i.unit_snapshot,
                    "quantity": i.quantity,
                    "unit_price": float(i.unit_price),
                    "line_total": float(i.line_total),
                }
                for i in o.items
            ],
        }
        for o in orders
    ]


@router.post("/bookings/{booking_id}/additional-materials", status_code=status.HTTP_201_CREATED)
async def request_additional_materials(
    booking_id: str,
    body: AdditionalMaterialRequestIn,
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id, Booking.worker_id == current_user.id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Assigned booking not found.")
    if booking.status not in ("worker_assigned", "worker_on_the_way", "arrived", "job_started"):
        raise HTTPException(status_code=400, detail="Cannot request additional materials in current booking status.")

    shop = (
        db.query(HardwareShop).filter(HardwareShop.id == body.shop_id, HardwareShop.is_active.is_(True)).first()
        if body.shop_id
        else db.query(HardwareShop).filter(HardwareShop.is_active.is_(True)).first()
    )
    if not shop:
        raise HTTPException(status_code=404, detail="Active Hardware Hub not found.")

    items_snapshot = []
    total_amt = Decimal("0.00")
    for item in body.items:
        row = (
            db.query(Product, Inventory)
            .join(Inventory, Inventory.product_id == Product.id)
            .filter(Product.id == item.product_id, Product.is_active.is_(True))
            .first()
        )
        if not row:
            raise HTTPException(status_code=404, detail=f"Product {item.product_id} not found.")
        prod, inv = row
        if inv.available_stock < item.quantity:
            raise HTTPException(status_code=409, detail=f"Insufficient stock for '{prod.name}'.")
        line_total = Decimal(prod.selling_price) * item.quantity
        total_amt += line_total
        items_snapshot.append(
            {
                "product_id": prod.id,
                "name": prod.name,
                "unit": prod.unit,
                "quantity": item.quantity,
                "unit_price": float(prod.selling_price),
                "line_total": float(line_total),
            }
        )

    req = AdditionalMaterialRequest(
        booking_id=booking.id,
        worker_id=current_user.id,
        customer_id=booking.customer_id,
        shop_id=shop.id,
        items_json=items_snapshot,
        total_amount=total_amt,
        reason=body.reason,
        status="pending_customer_approval",
    )
    db.add(req)
    db.commit()
    db.refresh(req)

    await create_and_dispatch_notification(
        db,
        user_id=booking.customer_id,
        title="Additional Materials Requested",
        body=f"{current_user.full_name} requested extra parts (₹{total_amt}) for {booking.booking_code}.",
        notification_type="additional_material_request",
        reference_type="additional_material_request",
        reference_id=req.id,
        data={"booking_id": booking.id, "request_id": req.id, "total_amount": float(total_amt)},
        ws_event="hardware.additional_requested",
    )
    db.commit()
    return req


@router.get("/bookings/{booking_id}/additional-materials")
def list_additional_material_requests(
    booking_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found.")
    if current_user.role not in ("admin", "shop_staff") and current_user.id not in (booking.customer_id, booking.worker_id):
        raise HTTPException(status_code=403, detail="Forbidden.")
    return (
        db.query(AdditionalMaterialRequest)
        .filter(AdditionalMaterialRequest.booking_id == booking.id)
        .order_by(AdditionalMaterialRequest.created_at.desc())
        .all()
    )


@router.post("/additional-materials/{request_id}/approve")
async def approve_additional_material_request(
    request_id: str,
    current_user: User = Depends(require_roles("customer")),
    db: Session = Depends(get_db),
):
    req = db.query(AdditionalMaterialRequest).filter(AdditionalMaterialRequest.id == request_id).first()
    if not req or req.customer_id != current_user.id:
        raise HTTPException(status_code=404, detail="Material request not found.")
    if req.status != "pending_customer_approval":
        raise HTTPException(status_code=400, detail=f"Request is already '{req.status}'.")

    booking = db.query(Booking).filter(Booking.id == req.booking_id).first()
    now = datetime.now(timezone.utc)

    order = MaterialOrder(
        order_code=generate_order_code(),
        booking_id=req.booking_id,
        shop_id=req.shop_id,
        customer_id=req.customer_id,
        order_type="additional",
        total_amount=Decimal("0.00"),
        status="pending_payment",
    )
    db.add(order)
    db.flush()

    total_amt = Decimal("0.00")
    for item in req.items_json:
        prod = db.query(Product).filter(Product.id == item["product_id"]).first()
        if not prod:
            db.rollback()
            raise HTTPException(status_code=404, detail="Product no longer available.")
        qty = int(item["quantity"])
        res = db.execute(
            update(Inventory)
            .where(Inventory.product_id == prod.id, Inventory.available_stock >= qty)
            .values(
                available_stock=Inventory.available_stock - qty,
                reserved_stock=Inventory.reserved_stock + qty,
            )
        )
        if res.rowcount == 0:
            db.rollback()
            raise HTTPException(status_code=409, detail=f"Insufficient stock for '{prod.name}'.")
        line_total = Decimal(prod.selling_price) * qty
        total_amt += line_total
        db.add(
            MaterialOrderItem(
                material_order_id=order.id,
                product_id=prod.id,
                product_name_snapshot=prod.name,
                unit_snapshot=prod.unit,
                quantity=qty,
                unit_price=prod.selling_price,
                line_total=line_total,
            )
        )

    order.total_amount = total_amt
    token_code = generate_pickup_token_code()
    db.add(
        PickupToken(
            material_order_id=order.id,
            booking_id=req.booking_id,
            worker_id=req.worker_id,
            shop_id=req.shop_id,
            token_code=token_code,
            qr_payload=f"WORKDO:PICKUP:{order.order_code}:{token_code}",
            status="generated",
            expires_at=now + timedelta(hours=24),
        )
    )

    req.status = "approved"
    req.material_order_id = order.id
    req.approved_at = now

    if booking:
        booking.material_total_amount = Decimal(booking.material_total_amount) + total_amt
        booking.total_payable_amount = Decimal(booking.total_payable_amount) + total_amt

    db.add(
        Payment(
            booking_id=req.booking_id,
            payer_user_id=current_user.id,
            component="additional_material",
            amount=total_amt,
            payment_method="razorpay",
            status="pending",
            idempotency_key=f"add-mat-{req.id}",
            notes=f"Additional material order {order.order_code}",
        )
    )
    db.commit()

    await create_and_dispatch_notification(
        db,
        user_id=req.worker_id,
        title="Additional Material Approved",
        body=f"Pickup token {token_code} ready for order {order.order_code}.",
        notification_type="additional_material_approved",
        reference_type="material_order",
        reference_id=order.id,
        data={"booking_id": req.booking_id, "token_code": token_code},
        ws_event="hardware.additional_approved",
    )
    db.commit()
    return {"request_id": req.id, "order_code": order.order_code, "pickup_token": token_code, "total_amount": float(total_amt)}


@router.post("/additional-materials/{request_id}/reject")
def reject_additional_material_request(
    request_id: str,
    current_user: User = Depends(require_roles("customer")),
    db: Session = Depends(get_db),
):
    req = db.query(AdditionalMaterialRequest).filter(AdditionalMaterialRequest.id == request_id).first()
    if not req or req.customer_id != current_user.id:
        raise HTTPException(status_code=404, detail="Material request not found.")
    if req.status != "pending_customer_approval":
        raise HTTPException(status_code=400, detail=f"Request is already '{req.status}'.")
    req.status = "rejected"
    req.rejected_at = datetime.now(timezone.utc)
    db.commit()
    return {"message": "Additional material request rejected."}


@router.get("/pickups/{booking_id}")
def get_booking_pickups(
    booking_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found.")
    if current_user.role not in ("admin", "shop_staff") and current_user.id not in (booking.customer_id, booking.worker_id):
        raise HTTPException(status_code=403, detail="Forbidden.")

    tokens = (
        db.query(PickupToken)
        .filter(PickupToken.booking_id == booking.id)
        .order_by(PickupToken.created_at.desc())
        .all()
    )
    result = []
    for pt in tokens:
        order = pt.material_order
        shop = db.query(HardwareShop).filter(HardwareShop.id == pt.shop_id).first()
        result.append(
            {
                "id": pt.id,
                "token_code": pt.token_code,
                "qr_payload": pt.qr_payload,
                "status": pt.status,
                "order_code": order.order_code if order else None,
                "order_status": order.status if order else None,
                "total_amount": float(order.total_amount) if order else 0.0,
                "shop": {
                    "id": shop.id,
                    "name": shop.name,
                    "address": shop.address,
                    "latitude": shop.latitude,
                    "longitude": shop.longitude,
                }
                if shop
                else None,
                "items": [
                    {
                        "product_name": i.product_name_snapshot,
                        "unit": i.unit_snapshot,
                        "quantity": i.quantity,
                        "line_total": float(i.line_total),
                    }
                    for i in (order.items if order else [])
                ],
                "worker_confirmed_at": pt.worker_confirmed_at,
                "verified_at": pt.verified_at,
            }
        )
    return result


@router.post("/pickups/{token_code}/worker-confirm")
def worker_confirm_pickup_arrival(
    token_code: str,
    current_user: User = Depends(require_roles("worker")),
    db: Session = Depends(get_db),
):
    pt = db.query(PickupToken).filter(PickupToken.token_code == token_code).first()
    if not pt:
        raise HTTPException(status_code=404, detail="Pickup token not found.")
    booking = db.query(Booking).filter(Booking.id == pt.booking_id).first()
    if not booking or booking.worker_id != current_user.id:
        raise HTTPException(status_code=403, detail="Only assigned worker can confirm this pickup token.")
    if pt.status == "verified":
        return {"message": "Pickup already verified by shop staff.", "status": pt.status}
    if pt.status not in ("generated", "worker_confirmed"):
        raise HTTPException(status_code=400, detail=f"Pickup token is '{pt.status}'.")

    pt.status = "worker_confirmed"
    pt.worker_confirmed_at = datetime.now(timezone.utc)
    db.commit()
    return {"message": "Worker pickup arrival confirmed. Awaiting shop staff verification.", "status": pt.status}


@router.post("/pickups/{token_code}/verify")
async def verify_pickup_token(
    token_code: str,
    request: Request,
    current_user: User = Depends(require_roles("admin", "shop_staff")),
    db: Session = Depends(get_db),
):
    """Only authorized shop staff or admin can verify material pickup and release worker en route."""
    pt = db.query(PickupToken).filter(PickupToken.token_code == token_code).first()
    if not pt:
        raise HTTPException(status_code=404, detail="Pickup token not found.")
    if pt.status == "verified":
        return {"message": "Pickup token already verified.", "token_code": pt.token_code, "status": pt.status}
    if pt.status in ("cancelled", "expired"):
        raise HTTPException(status_code=400, detail=f"Pickup token is {pt.status}.")

    now = datetime.now(timezone.utc)
    pt.status = "verified"
    pt.verified_by_user_id = current_user.id
    pt.verified_at = now

    order = pt.material_order
    if order:
        order.status = "picked_up"
        for item in order.items:
            db.execute(
                update(Inventory)
                .where(Inventory.product_id == item.product_id, Inventory.reserved_stock >= item.quantity)
                .values(reserved_stock=Inventory.reserved_stock - item.quantity)
            )

    booking = db.query(Booking).filter(Booking.id == pt.booking_id).first()
    if booking and booking.status == "material_pickup_pending":
        booking.status = "worker_on_the_way"
        db.add(
            BookingStatusHistory(
                booking_id=booking.id,
                from_status="material_pickup_pending",
                to_status="worker_on_the_way",
                changed_by_user_id=current_user.id,
                reason=f"Hardware Hub pickup verified ({pt.token_code}). Worker on the way.",
            )
        )

    record_audit_log(
        db,
        actor=current_user,
        action="hardware.pickup_verified",
        resource_type="pickup_token",
        resource_id=pt.id,
        details={"token_code": pt.token_code, "booking_id": pt.booking_id},
        request=request,
    )
    db.commit()

    if booking:
        for uid in [u for u in [booking.customer_id, booking.worker_id] if u]:
            await create_and_dispatch_notification(
                db,
                user_id=uid,
                title="Materials Picked Up",
                body=f"Hardware order verified ({pt.token_code}). Partner is heading to service address.",
                notification_type="pickup_verified",
                reference_type="booking",
                reference_id=booking.id,
                data={"booking_id": booking.id, "token_code": pt.token_code, "status": booking.status},
                ws_event="hardware.pickup_verified",
            )
        db.commit()

    return {
        "message": "Material pickup verified successfully.",
        "token_code": pt.token_code,
        "status": pt.status,
        "booking_status": booking.status if booking else None,
    }
