from __future__ import annotations

from datetime import datetime
from decimal import Decimal
from typing import Optional

from sqlalchemy import (
    Boolean,
    CheckConstraint,
    DateTime,
    Float,
    ForeignKey,
    Integer,
    JSON,
    Numeric,
    String,
    Text,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.base import MySQLTableMixin, TimestampMixin, generate_uuid, utc_now


class HardwareShop(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "hardware_shops"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    name: Mapped[str] = mapped_column(String(140), nullable=False)
    code: Mapped[str] = mapped_column(String(32), unique=True, index=True, nullable=False)
    phone: Mapped[str] = mapped_column(String(20), nullable=False)
    email: Mapped[Optional[str]] = mapped_column(String(160), nullable=True)
    address: Mapped[str] = mapped_column(String(300), nullable=False)
    city: Mapped[str] = mapped_column(String(80), default="Gwalior", nullable=False)
    latitude: Mapped[float] = mapped_column(Float, nullable=False)
    longitude: Mapped[float] = mapped_column(Float, nullable=False)
    opening_hours: Mapped[str] = mapped_column(String(120), default="08:00 AM - 09:30 PM", nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    manager_user_id: Mapped[Optional[str]] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )

    products: Mapped[list["Product"]] = relationship(back_populates="shop", cascade="all, delete-orphan")


class Product(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "products"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    shop_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("hardware_shops.id", ondelete="CASCADE"), index=True, nullable=False
    )
    sku: Mapped[str] = mapped_column(String(48), unique=True, index=True, nullable=False)
    name: Mapped[str] = mapped_column(String(160), index=True, nullable=False)
    category: Mapped[str] = mapped_column(String(48), index=True, nullable=False)
    # taps | pipes | electrical_wires | switches | sockets | connectors | plumbing_accessories | other_repair_materials
    description: Mapped[str] = mapped_column(Text, nullable=False)
    image_url: Mapped[Optional[str]] = mapped_column(String(512), nullable=True)
    unit: Mapped[str] = mapped_column(String(32), default="piece", nullable=False)
    selling_price: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, index=True, nullable=False)

    shop: Mapped["HardwareShop"] = relationship(back_populates="products")
    inventory: Mapped[Optional["Inventory"]] = relationship(
        back_populates="product", uselist=False, cascade="all, delete-orphan"
    )


class Inventory(Base, MySQLTableMixin):
    __tablename__ = "inventory"
    __table_args__ = (
        CheckConstraint("available_stock >= 0", name="ck_inventory_available_non_negative"),
        CheckConstraint("reserved_stock >= 0", name="ck_inventory_reserved_non_negative"),
        MySQLTableMixin.__table_args__,
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    shop_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("hardware_shops.id", ondelete="CASCADE"), index=True, nullable=False
    )
    product_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("products.id", ondelete="CASCADE"), unique=True, nullable=False
    )
    available_stock: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    reserved_stock: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    low_stock_threshold: Mapped[int] = mapped_column(Integer, default=10, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now, nullable=False
    )

    product: Mapped["Product"] = relationship(back_populates="inventory")


class MaterialOrder(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "material_orders"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    order_code: Mapped[str] = mapped_column(String(32), unique=True, index=True, nullable=False)
    booking_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("bookings.id", ondelete="CASCADE"), index=True, nullable=False
    )
    shop_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("hardware_shops.id", ondelete="RESTRICT"), index=True, nullable=False
    )
    customer_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="RESTRICT"), index=True, nullable=False
    )
    order_type: Mapped[str] = mapped_column(String(24), default="initial", nullable=False)
    # initial | additional
    total_amount: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    status: Mapped[str] = mapped_column(String(32), default="ready_for_pickup", index=True, nullable=False)
    # pending_payment | paid | ready_for_pickup | picked_up | cancelled | refunded

    items: Mapped[list["MaterialOrderItem"]] = relationship(
        back_populates="material_order", cascade="all, delete-orphan"
    )
    pickup_token: Mapped[Optional["PickupToken"]] = relationship(
        back_populates="material_order", uselist=False, cascade="all, delete-orphan"
    )


class MaterialOrderItem(Base, MySQLTableMixin):
    __tablename__ = "material_order_items"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    material_order_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("material_orders.id", ondelete="CASCADE"), index=True, nullable=False
    )
    product_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("products.id", ondelete="RESTRICT"), nullable=False
    )
    product_name_snapshot: Mapped[str] = mapped_column(String(160), nullable=False)
    unit_snapshot: Mapped[str] = mapped_column(String(32), nullable=False)
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)
    unit_price: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    line_total: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)

    material_order: Mapped["MaterialOrder"] = relationship(back_populates="items")


class PickupToken(Base, MySQLTableMixin):
    __tablename__ = "pickup_tokens"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    material_order_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("material_orders.id", ondelete="CASCADE"), unique=True, nullable=False
    )
    booking_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("bookings.id", ondelete="CASCADE"), index=True, nullable=False
    )
    worker_id: Mapped[Optional[str]] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="SET NULL"), index=True, nullable=True
    )
    shop_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("hardware_shops.id", ondelete="RESTRICT"), nullable=False
    )
    token_code: Mapped[str] = mapped_column(String(24), unique=True, index=True, nullable=False)
    qr_payload: Mapped[str] = mapped_column(String(512), nullable=False)
    status: Mapped[str] = mapped_column(String(24), default="generated", index=True, nullable=False)
    # generated | worker_confirmed | verified | cancelled | expired
    verified_by_user_id: Mapped[Optional[str]] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    worker_confirmed_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    verified_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    expires_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)

    material_order: Mapped["MaterialOrder"] = relationship(back_populates="pickup_token")


class AdditionalMaterialRequest(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "additional_material_requests"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    booking_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("bookings.id", ondelete="CASCADE"), index=True, nullable=False
    )
    worker_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    customer_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    shop_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("hardware_shops.id", ondelete="RESTRICT"), nullable=False
    )
    items_json: Mapped[list] = mapped_column(JSON, default=list, nullable=False)
    total_amount: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    reason: Mapped[Optional[str]] = mapped_column(String(300), nullable=True)
    status: Mapped[str] = mapped_column(
        String(36), default="pending_customer_approval", index=True, nullable=False
    )
    # pending_customer_approval | approved | rejected | paid | fulfilled
    material_order_id: Mapped[Optional[str]] = mapped_column(
        String(36), ForeignKey("material_orders.id", ondelete="SET NULL"), nullable=True
    )
    approved_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    rejected_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
