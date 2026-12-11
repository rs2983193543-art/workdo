from __future__ import annotations

from datetime import datetime
from decimal import Decimal
from typing import Optional

from pydantic import BaseModel, Field


class WorkerRegisterIn(BaseModel):
    full_name: str = Field(..., min_length=2, max_length=120)
    bio: Optional[str] = Field(default=None, max_length=1000)
    experience_years: int = Field(default=1, ge=0, le=60)
    service_area: str = Field(..., min_length=2, max_length=160)
    home_address: Optional[str] = Field(default=None, max_length=300)
    service_radius_km: float = Field(default=5.0, ge=1.0, le=25.0)
    service_ids: list[str] = Field(..., min_length=1)
    bank_account_holder: Optional[str] = Field(default=None, max_length=120)
    bank_account_number: Optional[str] = Field(default=None, max_length=32)
    bank_ifsc: Optional[str] = Field(default=None, max_length=20)
    upi_id: Optional[str] = Field(default=None, max_length=120)
    latitude: Optional[float] = Field(default=None, ge=-90, le=90)
    longitude: Optional[float] = Field(default=None, ge=-180, le=180)


class WorkerAvailabilityIn(BaseModel):
    is_online: bool
    status: Optional[str] = Field(default=None, pattern="^(offline|available|busy|on_job)$")


class WorkerLocationIn(BaseModel):
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    heading: Optional[float] = Field(default=None, ge=0, le=360)
    speed_kmh: Optional[float] = Field(default=None, ge=0, le=200)
    accuracy_meters: Optional[float] = Field(default=None, ge=0)
    area_name: Optional[str] = Field(default=None, max_length=160)


class VerifyPinIn(BaseModel):
    pin: str = Field(..., pattern="^[0-9]{4}$")


class CompleteJobIn(BaseModel):
    completion_notes: Optional[str] = Field(default=None, max_length=1000)
    labour_payment_method: str = Field(..., pattern="^(cash|upi_direct)$")
    labour_paid: bool = True


class WorkerCounterOfferIn(BaseModel):
    offered_labour_price: Decimal = Field(..., gt=0, max_digits=10, decimal_places=2)
    message: Optional[str] = Field(default=None, max_length=300)


class WorkerDocumentOut(BaseModel):
    id: str
    doc_type: str
    document_number_masked: Optional[str] = None
    file_url: str
    mime_type: str
    verification_status: str
    review_notes: Optional[str] = None
    created_at: datetime

    model_config = {"from_attributes": True}
