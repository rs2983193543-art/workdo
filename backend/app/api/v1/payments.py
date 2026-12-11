from __future__ import annotations

import json
import secrets
from datetime import datetime, timezone
from decimal import Decimal

from fastapi import APIRouter, Depends, Header, HTTPException, Request
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.database import get_db
from app.core.deps import get_current_user, record_audit_log
from app.core.security import verify_razorpay_hmac_signature, verify_razorpay_webhook_signature
from app.models import Booking, MaterialOrder, Payment, PaymentTransaction, User, WorkerProfile
from app.schemas.payment import (
    CreateRazorpayOrderIn,
    RecordLabourPaymentIn,
    VerifyRazorpayPaymentIn,
)
from app.services.booking_helpers import build_payment_summary
from app.services.razorpay_service import build_upi_deep_link, create_razorpay_order
from app.services.ws_manager import ws_manager

router = APIRouter(prefix="/payments", tags=["Payments & Razorpay"])


@router.get("/bookings/{booking_id}")
def get_booking_payments(
    booking_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found.")
    if current_user.role not in ("admin", "shop_staff") and current_user.id not in (booking.customer_id, booking.worker_id):
        raise HTTPException(status_code=403, detail="Forbidden.")

    summary = build_payment_summary(db, booking)
    txns = (
        db.query(PaymentTransaction)
        .filter(PaymentTransaction.booking_id == booking.id)
        .order_by(PaymentTransaction.created_at.desc())
        .all()
    )
    summary["transactions"] = [
        {
            "id": t.id,
            "payment_id": t.payment_id,
            "gateway": t.gateway,
            "gateway_order_id": t.gateway_order_id,
            "gateway_payment_id": t.gateway_payment_id,
            "amount": float(t.amount),
            "currency": t.currency,
            "status": t.status,
            "failure_reason": t.failure_reason,
            "created_at": t.created_at,
        }
        for t in txns
    ]
    return summary


@router.post("/razorpay/order")
async def create_online_razorpay_order(
    body: CreateRazorpayOrderIn,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == body.booking_id).first()
    if not booking or booking.customer_id != current_user.id:
        raise HTTPException(status_code=404, detail="Booking not found.")

    allowed_online = {"material", "platform_fee", "additional_material"}
    invalid = [c for c in body.components if c not in allowed_online]
    if invalid:
        raise HTTPException(status_code=400, detail=f"Components {invalid} must be settled via cash or direct UPI, not Razorpay.")

    # Idempotency check
    existing_txn = (
        db.query(PaymentTransaction)
        .join(Payment, Payment.id == PaymentTransaction.payment_id)
        .filter(
            PaymentTransaction.booking_id == booking.id,
            Payment.idempotency_key == body.idempotency_key,
        )
        .first()
    )
    if existing_txn and existing_txn.gateway_order_id:
        settings = get_settings()
        return {
            "gateway_order_id": existing_txn.gateway_order_id,
            "amount": float(existing_txn.amount),
            "currency": existing_txn.currency,
            "key_id": settings.effective_razorpay_key_id,
            "sandbox_mode": settings.PAYMENT_SANDBOX_MODE and not settings.RAZORPAY_KEY_ID,
            "idempotent_replay": True,
        }

    payments = (
        db.query(Payment)
        .filter(
            Payment.booking_id == booking.id,
            Payment.component.in_(body.components),
            Payment.status != "paid",
        )
        .all()
    )
    if not payments:
        raise HTTPException(status_code=400, detail="All selected components are already paid or not applicable.")

    total_amount = sum((Decimal(p.amount) for p in payments), Decimal("0.00"))
    if total_amount <= 0:
        raise HTTPException(status_code=400, detail="Payable amount must be positive.")

    rzp_order = await create_razorpay_order(
        amount_inr=total_amount,
        receipt=f"{booking.booking_code}-{secrets.token_hex(2)}",
        notes={"booking_id": booking.id, "components": ",".join(body.components)},
    )

    for idx, p in enumerate(payments):
        p.status = "initiated"
        p.payment_method = "razorpay"
        if idx == 0:
            p.idempotency_key = body.idempotency_key
        db.add(
            PaymentTransaction(
                payment_id=p.id,
                booking_id=booking.id,
                gateway="razorpay_sandbox" if rzp_order.get("sandbox_mode") else "razorpay",
                gateway_order_id=rzp_order["id"],
                amount=p.amount,
                currency="INR",
                status="created",
                raw_payload=rzp_order,
            )
        )
    db.commit()

    return {
        "gateway_order_id": rzp_order["id"],
        "amount": float(total_amount),
        "amount_paise": rzp_order["amount"],
        "currency": "INR",
        "key_id": rzp_order["key_id"],
        "sandbox_mode": bool(rzp_order.get("sandbox_mode")),
        "components": [p.component for p in payments],
    }


@router.post("/razorpay/verify")
async def verify_razorpay_payment(
    body: VerifyRazorpayPaymentIn,
    request: Request,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    settings = get_settings()
    booking = db.query(Booking).filter(Booking.id == body.booking_id).first()
    if not booking or booking.customer_id != current_user.id:
        raise HTTPException(status_code=404, detail="Booking not found.")

    secret = settings.effective_razorpay_secret
    if not verify_razorpay_hmac_signature(
        body.razorpay_order_id,
        body.razorpay_payment_id,
        body.razorpay_signature,
        secret,
    ):
        txns = (
            db.query(PaymentTransaction)
            .filter(PaymentTransaction.gateway_order_id == body.razorpay_order_id)
            .all()
        )
        for t in txns:
            t.status = "failed"
            t.failure_reason = "Invalid Razorpay HMAC signature."
            p = db.query(Payment).filter(Payment.id == t.payment_id).first()
            if p and p.status != "paid":
                p.status = "failed"
        db.commit()
        raise HTTPException(status_code=400, detail="Payment signature verification failed.")

    txns = (
        db.query(PaymentTransaction)
        .filter(
            PaymentTransaction.booking_id == booking.id,
            PaymentTransaction.gateway_order_id == body.razorpay_order_id,
        )
        .all()
    )
    if not txns:
        raise HTTPException(status_code=404, detail="Matching Razorpay order transaction not found.")

    now = datetime.now(timezone.utc)
    for t in txns:
        t.gateway_payment_id = body.razorpay_payment_id
        t.gateway_signature = body.razorpay_signature
        t.status = "captured"
        p = db.query(Payment).filter(Payment.id == t.payment_id).first()
        if p:
            p.status = "paid"
            p.paid_at = now
            if p.component in ("material", "additional_material"):
                db.query(MaterialOrder).filter(
                    MaterialOrder.booking_id == booking.id,
                    MaterialOrder.status == "pending_payment",
                ).update({"status": "ready_for_pickup"})

    record_audit_log(
        db,
        actor=current_user,
        action="payment.razorpay_verified",
        resource_type="booking",
        resource_id=booking.id,
        details={"order_id": body.razorpay_order_id, "payment_id": body.razorpay_payment_id},
        request=request,
    )
    db.commit()

    await ws_manager.broadcast_booking_event(
        booking.id,
        [booking.customer_id] + ([booking.worker_id] if booking.worker_id else []),
        "payment.updated",
        {"booking_id": booking.id, "status": "paid", "gateway_payment_id": body.razorpay_payment_id},
    )
    return {"message": "Payment verified and captured.", "summary": build_payment_summary(db, booking)}


@router.post("/razorpay/webhook")
async def razorpay_webhook(
    request: Request,
    x_razorpay_signature: str = Header(default="", alias="X-Razorpay-Signature"),
    x_razorpay_event_id: str = Header(default="", alias="X-Razorpay-Event-Id"),
    db: Session = Depends(get_db),
):
    settings = get_settings()
    raw_body = await request.body()
    webhook_secret = settings.effective_razorpay_webhook_secret

    if not verify_razorpay_webhook_signature(raw_body, x_razorpay_signature, webhook_secret):
        raise HTTPException(status_code=400, detail="Invalid Razorpay webhook signature.")

    payload = json.loads(raw_body.decode("utf-8"))
    event_id = x_razorpay_event_id or payload.get("event_id") or ""
    if event_id:
        existing = (
            db.query(PaymentTransaction)
            .filter(PaymentTransaction.webhook_event_id == event_id)
            .first()
        )
        if existing:
            return {"status": "duplicate_ignored"}

    event_type = payload.get("event", "")
    payment_entity = payload.get("payload", {}).get("payment", {}).get("entity", {})
    order_id = payment_entity.get("order_id")
    payment_id = payment_entity.get("id")

    if order_id:
        txns = db.query(PaymentTransaction).filter(PaymentTransaction.gateway_order_id == order_id).all()
        now = datetime.now(timezone.utc)
        for idx, t in enumerate(txns):
            if idx == 0 and event_id:
                t.webhook_event_id = event_id
            t.gateway_payment_id = payment_id or t.gateway_payment_id
            t.raw_payload = payload
            p = db.query(Payment).filter(Payment.id == t.payment_id).first()
            if event_type == "payment.captured":
                t.status = "captured"
                if p:
                    p.status = "paid"
                    p.paid_at = now
            elif event_type == "payment.failed":
                t.status = "failed"
                t.failure_reason = payment_entity.get("error_description", "Payment failed via webhook")
                if p and p.status != "paid":
                    p.status = "failed"
        db.commit()

    return {"status": "ok", "event": event_type}


@router.post("/bookings/{booking_id}/labour")
def record_labour_payment(
    booking_id: str,
    body: RecordLabourPaymentIn,
    request: Request,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    booking = db.query(Booking).filter(Booking.id == booking_id).first()
    if not booking:
        raise HTTPException(status_code=404, detail="Booking not found.")
    if current_user.role not in ("admin",) and current_user.id not in (booking.customer_id, booking.worker_id):
        raise HTTPException(status_code=403, detail="Forbidden.")

    labour_payment = (
        db.query(Payment)
        .filter(Payment.booking_id == booking.id, Payment.component == "labour")
        .first()
    )
    if not labour_payment:
        raise HTTPException(status_code=404, detail="Labour payment record not found.")

    if labour_payment.status == "paid" and labour_payment.idempotency_key == body.idempotency_key:
        return {"message": "Labour payment already recorded.", "status": "paid"}

    labour_payment.payment_method = body.payment_method
    labour_payment.notes = body.reference_note or f"Labour settled via {body.payment_method}"

    can_mark_paid = body.confirm_received and (current_user.id == booking.worker_id or current_user.role == "admin")
    if can_mark_paid:
        labour_payment.status = "paid"
        labour_payment.paid_at = datetime.now(timezone.utc)
        db.add(
            PaymentTransaction(
                payment_id=labour_payment.id,
                booking_id=booking.id,
                gateway=body.payment_method,
                gateway_payment_id=f"{body.payment_method.upper()}-{secrets.token_hex(4)}",
                amount=labour_payment.amount,
                currency="INR",
                status="captured",
                raw_payload={"recorded_by": current_user.id, "note": body.reference_note},
            )
        )
    else:
        labour_payment.status = "initiated"

    upi_link = None
    if body.payment_method == "upi_direct" and booking.worker_id:
        wp = db.query(WorkerProfile).filter(WorkerProfile.user_id == booking.worker_id).first()
        worker_user = db.query(User).filter(User.id == booking.worker_id).first()
        if wp and wp.upi_id:
            upi_link = build_upi_deep_link(
                payee_vpa=wp.upi_id,
                payee_name=worker_user.full_name if worker_user else "WORKDO Partner",
                amount_inr=Decimal(labour_payment.amount),
                transaction_ref=booking.booking_code,
                note=f"WORKDO Labour {booking.booking_code}",
            )

    record_audit_log(
        db,
        actor=current_user,
        action="payment.labour_recorded",
        resource_type="payment",
        resource_id=labour_payment.id,
        details={"method": body.payment_method, "status": labour_payment.status},
        request=request,
    )
    db.commit()
    return {
        "payment_id": labour_payment.id,
        "payment_method": labour_payment.payment_method,
        "status": labour_payment.status,
        "amount": float(labour_payment.amount),
        "upi_link": upi_link,
    }
