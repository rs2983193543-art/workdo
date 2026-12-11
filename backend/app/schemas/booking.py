from __future__ import annotations

from datetime import datetime
from decimal import Decimal
from typing import Any, Optional

from pydantic import BaseModel, Field


class MaterialCartItemIn(BaseModel):
    product_id: str
    quantity: int = Field(..., ge=1, le=100)


class BookingCreateIn(BaseModel):
    service_id: str
    address_id: Optional[str] = None
    service_address_snapshot: Optional[dict[str, Any]] = None
    service_lat: float = Field(..., ge=-90, le=90)
    service_lng: float = Field(..., ge=-180, le=180)
    problem_description: str = Field(..., min_length=5, max_length=2000)
    written_instructions: Optional[str] = Field(default=None, max_length=1000)
    preferred_time: str = Field(default="As soon as possible", max_length=64)
    scheduled_at: Optional[datetime] = None
    customer_proposed_labour_price: Decimal = Field(..., gt=0, max_digits=10, decimal_places=2)
    materials: list[MaterialCartItemIn] = Field(default_factory=list)
    shop_id: Optional[str] = None


class OfferCreateIn(BaseModel):
    offered_labour_price: Decimal = Field(..., gt=0, max_digits=10, decimal_places=2)
    message: Optional[str] = Field(default=None, max_length=300)


class BookingCancelIn(BaseModel):
    reason: str = Field(..., min_length=3, max_length=300)


class ReviewCreateIn(BaseModel):
    rating: int = Field(..., ge=1, le=5)
    comment: Optional[str] = Field(default=None, max_length=1000)
    tags: list[str] = Field(default_factory=list)


class ComplaintCreateIn(BaseModel):
    booking_id: Optional[str] = None
    category: str = Field(default="service_quality", max_length=64)
    subject: str = Field(..., min_length=3, max_length=160)
    description: str = Field(..., min_length=5, max_length=2000)
    priority: str = Field(default="medium", pattern="^(low|medium|high|critical)$")


class AttachmentOut(BaseModel):
    id: str
    attachment_type: str
    file_url: str
    mime_type: str
    file_size_bytes: int
    created_at: datetime

    model_config = {"from_attributes": True}


class VoiceNoteOut(BaseModel):
    id: str
    file_url: str
    mime_type: str
    duration_seconds: int
    file_size_bytes: int
    created_at: datetime

    model_config = {"from_attributes": True}


class OfferOut(BaseModel):
    id: str
    booking_id: str
    offered_by_user_id: str
    offered_by_name: Optional[str] = None
    offered_by_role: str
    round_number: int
    offered_labour_price: Decimal
    message: Optional[str] = None
    status: str
    responded_at: Optional[datetime] = None
    created_at: datetime

    model_config = {"from_attributes": True}


class StatusHistoryOut(BaseModel):
    id: str
    from_status: Optional[str] = None
    to_status: str
    changed_by_user_id: Optional[str] = None
    reason: Optional[str] = None
    created_at: datetime

    model_config = {"from_attributes": True}


class BookingDetailOut(BaseModel):
    id: str
    booking_code: str
    customer_id: str
    customer_name: Optional[str] = None
    customer_phone: Optional[str] = None
    worker_id: Optional[str] = None
    worker_name: Optional[str] = None
    worker_phone: Optional[str] = None
    worker_rating: Optional[float] = None
    service_id: str
    service_name: Optional[str] = None
    category_id: str
    category_mode: Optional[str] = None
    service_address_snapshot: dict[str, Any]
    service_lat: float
    service_lng: float
    status: str
    problem_description: str
    written_instructions: Optional[str] = None
    preferred_time: str
    scheduled_at: Optional[datetime] = None
    customer_proposed_labour_price: Decimal
    agreed_labour_price: Optional[Decimal] = None
    material_total_amount: Decimal
    platform_fee_amount: Decimal
    discount_amount: Decimal
    total_payable_amount: Decimal
    matching_radius_km: float
    matching_attempt_count: int
    expires_at: Optional[datetime] = None
    cancelled_by: Optional[str] = None
    cancellation_reason: Optional[str] = None
    completed_at: Optional[datetime] = None
    completion_notes: Optional[str] = None
    created_at: datetime
    updated_at: datetime
    # IMPORTANT: Only populated for the authenticated booking customer prior to job start
    job_pin: Optional[str] = None
    attachments: list[AttachmentOut] = Field(default_factory=list)
    voice_notes: list[VoiceNoteOut] = Field(default_factory=list)
    offers: list[OfferOut] = Field(default_factory=list)
    status_history: list[StatusHistoryOut] = Field(default_factory=list)
    worker_live_location: Optional[dict[str, Any]] = None
    pickup_token: Optional[dict[str, Any]] = None
    payment_summary: Optional[dict[str, Any]] = None
