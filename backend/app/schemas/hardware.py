from __future__ import annotations

from datetime import datetime
from decimal import Decimal
from typing import Optional

from pydantic import BaseModel, Field


class ProductCreateIn(BaseModel):
    shop_id: Optional[str] = None
    sku: str = Field(..., min_length=2, max_length=48)
    name: str = Field(..., min_length=2, max_length=160)
    category: str = Field(
        ...,
        pattern="^(taps|pipes|electrical_wires|switches|sockets|connectors|plumbing_accessories|other_repair_materials)$",
    )
    description: str = Field(..., min_length=3, max_length=1500)
    image_url: Optional[str] = Field(default=None, max_length=512)
    unit: str = Field(default="piece", max_length=32)
    selling_price: Decimal = Field(..., gt=0, max_digits=10, decimal_places=2)
    initial_stock: int = Field(default=0, ge=0)
    low_stock_threshold: int = Field(default=10, ge=0)


class StockUpdateIn(BaseModel):
    available_stock: int = Field(..., ge=0)
    low_stock_threshold: Optional[int] = Field(default=None, ge=0)
    is_active: Optional[bool] = None


class AdditionalMaterialItemIn(BaseModel):
    product_id: str
    quantity: int = Field(..., ge=1, le=100)


class AdditionalMaterialRequestIn(BaseModel):
    items: list[AdditionalMaterialItemIn] = Field(..., min_length=1)
    reason: Optional[str] = Field(default=None, max_length=300)
    shop_id: Optional[str] = None


class ProductOut(BaseModel):
    id: str
    shop_id: str
    sku: str
    name: str
    category: str
    description: str
    image_url: Optional[str] = None
    unit: str
    selling_price: Decimal
    is_active: bool
    available_stock: int
    reserved_stock: int
    low_stock_threshold: int
    created_at: datetime
