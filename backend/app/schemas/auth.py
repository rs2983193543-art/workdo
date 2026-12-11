from __future__ import annotations

from datetime import datetime
from typing import Any, Optional

from pydantic import BaseModel, EmailStr, Field


class RequestOtpIn(BaseModel):
    phone: str = Field(..., min_length=8, max_length=20)
    purpose: str = Field(default="login", pattern="^(login|register|worker_register)$")
    role: str = Field(default="customer", pattern="^(customer|worker)$")


class RequestOtpOut(BaseModel):
    message: str
    expires_in_seconds: int
    dev_otp_hint: Optional[str] = None


class VerifyOtpIn(BaseModel):
    phone: str = Field(..., min_length=8, max_length=20)
    otp: str = Field(..., min_length=4, max_length=8)
    full_name: Optional[str] = Field(default=None, min_length=2, max_length=120)
    role: Optional[str] = Field(default=None, pattern="^(customer|worker)$")
    fcm_token: Optional[str] = None


class AdminLoginIn(BaseModel):
    email: EmailStr
    password: str = Field(..., min_length=6, max_length=128)


class RefreshTokenIn(BaseModel):
    refresh_token: str = Field(..., min_length=10)


class LogoutIn(BaseModel):
    refresh_token: Optional[str] = None


class UserMeUpdateIn(BaseModel):
    full_name: Optional[str] = Field(default=None, min_length=2, max_length=120)
    email: Optional[EmailStr] = None
    avatar_url: Optional[str] = Field(default=None, max_length=512)
    fcm_token: Optional[str] = Field(default=None, max_length=512)
    preferred_language: Optional[str] = Field(default=None, pattern="^(en|hi|hinglish)$")
    emergency_contact: Optional[str] = Field(default=None, max_length=20)


class UserSummaryOut(BaseModel):
    id: str
    phone: str
    email: Optional[str] = None
    full_name: str
    role: str
    avatar_url: Optional[str] = None
    is_active: bool
    is_phone_verified: bool
    created_at: datetime

    model_config = {"from_attributes": True}


class TokenPairOut(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int
    user: UserSummaryOut
    profile: Optional[dict[str, Any]] = None


class AddressIn(BaseModel):
    label: str = Field(default="Home", min_length=1, max_length=40)
    address_line1: str = Field(..., min_length=3, max_length=240)
    address_line2: Optional[str] = Field(default=None, max_length=240)
    landmark: Optional[str] = Field(default=None, max_length=160)
    city: str = Field(default="Gwalior", max_length=80)
    state: str = Field(default="Madhya Pradesh", max_length=80)
    postal_code: str = Field(default="474005", max_length=20)
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    is_default: bool = False


class AddressUpdateIn(BaseModel):
    label: Optional[str] = Field(default=None, min_length=1, max_length=40)
    address_line1: Optional[str] = Field(default=None, min_length=3, max_length=240)
    address_line2: Optional[str] = Field(default=None, max_length=240)
    landmark: Optional[str] = Field(default=None, max_length=160)
    city: Optional[str] = Field(default=None, max_length=80)
    state: Optional[str] = Field(default=None, max_length=80)
    postal_code: Optional[str] = Field(default=None, max_length=20)
    latitude: Optional[float] = Field(default=None, ge=-90, le=90)
    longitude: Optional[float] = Field(default=None, ge=-180, le=180)
    is_default: Optional[bool] = None


class AddressOut(BaseModel):
    id: str
    user_id: str
    label: str
    address_line1: str
    address_line2: Optional[str] = None
    landmark: Optional[str] = None
    city: str
    state: str
    postal_code: str
    latitude: float
    longitude: float
    is_default: bool
    created_at: datetime

    model_config = {"from_attributes": True}
