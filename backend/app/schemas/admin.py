from __future__ import annotations

from decimal import Decimal
from typing import Any, Optional

from pydantic import BaseModel, Field


class UserStatusPatchIn(BaseModel):
    is_active: bool


class WorkerVerifyDecisionIn(BaseModel):
    decision: str = Field(..., pattern="^(verified|rejected|suspended|under_review)$")
    rejection_reason: Optional[str] = Field(default=None, max_length=300)
    document_decisions: dict[str, str] = Field(default_factory=dict)


class ServiceCategoryCreateIn(BaseModel):
    slug: str = Field(..., min_length=2, max_length=40)
    name: str = Field(..., min_length=2, max_length=80)
    mode_type: str = Field(..., pattern="^(INSTANT|DAILY|PRO)$")
    description: str = Field(..., min_length=3, max_length=300)
    icon_name: str = Field(default="wrench", max_length=60)
    base_platform_fee: Decimal = Field(..., ge=0, max_digits=10, decimal_places=2)
    sort_order: int = 0


class ServiceCreateIn(BaseModel):
    category_id: str
    name: str = Field(..., min_length=2, max_length=120)
    slug: str = Field(..., min_length=2, max_length=120)
    description: str = Field(..., min_length=5, max_length=2000)
    icon_name: str = Field(default="tool", max_length=60)
    base_price_min: Decimal = Field(..., gt=0, max_digits=10, decimal_places=2)
    base_price_max: Decimal = Field(..., gt=0, max_digits=10, decimal_places=2)
    estimated_duration_mins: int = Field(default=60, ge=10, le=1440)
    requires_materials: bool = False
    is_popular: bool = False


class ServicePatchIn(BaseModel):
    name: Optional[str] = Field(default=None, min_length=2, max_length=120)
    description: Optional[str] = None
    base_price_min: Optional[Decimal] = Field(default=None, gt=0)
    base_price_max: Optional[Decimal] = Field(default=None, gt=0)
    estimated_duration_mins: Optional[int] = Field(default=None, ge=10, le=1440)
    requires_materials: Optional[bool] = None
    is_popular: Optional[bool] = None
    is_active: Optional[bool] = None


class PlatformSettingsPatchIn(BaseModel):
    updates: dict[str, Any]


class ComplaintPatchIn(BaseModel):
    status: str = Field(..., pattern="^(open|investigating|resolved|closed)$")
    resolution_notes: Optional[str] = Field(default=None, max_length=1500)


class AdminAssignWorkerIn(BaseModel):
    worker_user_id: str
    agreed_labour_price: Optional[Decimal] = Field(default=None, gt=0)
