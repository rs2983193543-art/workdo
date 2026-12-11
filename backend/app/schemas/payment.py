from __future__ import annotations

from datetime import datetime
from decimal import Decimal
from typing import Optional

from pydantic import BaseModel, Field


class CreateRazorpayOrderIn(BaseModel):
    booking_id: str
    components: list[str] = Field(
        default_factory=lambda: ["material", "platform_fee"],
        min_length=1,
    )
    idempotency_key: str = Field(..., min_length=6, max_length=128)


class VerifyRazorpayPaymentIn(BaseModel):
    booking_id: str
    razorpay_order_id: str = Field(..., min_length=4, max_length=120)
    razorpay_payment_id: str = Field(..., min_length=4, max_length=120)
    razorpay_signature: str = Field(..., min_length=10, max_length=255)


class RecordLabourPaymentIn(BaseModel):
    payment_method: str = Field(..., pattern="^(cash|upi_direct)$")
    idempotency_key: str = Field(..., min_length=6, max_length=128)
    confirm_received: bool = False
    reference_note: Optional[str] = Field(default=None, max_length=200)


class PaymentOut(BaseModel):
    id: str
    booking_id: str
    component: str
    amount: Decimal
    currency: str
    payment_method: str
    status: str
    idempotency_key: str
    notes: Optional[str] = None
    paid_at: Optional[datetime] = None
    created_at: datetime

    model_config = {"from_attributes": True}
