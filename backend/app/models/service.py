from __future__ import annotations

from datetime import datetime
from decimal import Decimal
from typing import Optional

from sqlalchemy import (
    Boolean,
    DateTime,
    Float,
    ForeignKey,
    Index,
    Integer,
    Numeric,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.base import MySQLTableMixin, TimestampMixin, generate_uuid, utc_now


class ServiceCategory(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "service_categories"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    slug: Mapped[str] = mapped_column(String(40), unique=True, index=True, nullable=False)
    # instant | daily | pro
    name: Mapped[str] = mapped_column(String(80), nullable=False)
    mode_type: Mapped[str] = mapped_column(String(16), nullable=False)  # INSTANT | DAILY | PRO
    description: Mapped[str] = mapped_column(String(300), nullable=False)
    icon_name: Mapped[str] = mapped_column(String(60), default="wrench", nullable=False)
    base_platform_fee: Mapped[Decimal] = mapped_column(
        Numeric(10, 2), default=Decimal("29.00"), nullable=False
    )
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    sort_order: Mapped[int] = mapped_column(Integer, default=0, nullable=False)

    services: Mapped[list["Service"]] = relationship(
        back_populates="category", cascade="all, delete-orphan"
    )


class Service(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "services"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    category_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("service_categories.id", ondelete="CASCADE"), index=True, nullable=False
    )
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    slug: Mapped[str] = mapped_column(String(120), unique=True, index=True, nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False)
    icon_name: Mapped[str] = mapped_column(String(60), default="tool", nullable=False)
    base_price_min: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    base_price_max: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    estimated_duration_mins: Mapped[int] = mapped_column(Integer, default=60, nullable=False)
    requires_materials: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    is_popular: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)

    category: Mapped["ServiceCategory"] = relationship(back_populates="services")
    worker_services: Mapped[list["WorkerService"]] = relationship(
        back_populates="service", cascade="all, delete-orphan"
    )


class WorkerService(Base, MySQLTableMixin):
    __tablename__ = "worker_services"
    __table_args__ = (
        UniqueConstraint("worker_profile_id", "service_id", name="uq_worker_service"),
        MySQLTableMixin.__table_args__,
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    worker_profile_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("worker_profiles.id", ondelete="CASCADE"), index=True, nullable=False
    )
    service_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("services.id", ondelete="CASCADE"), index=True, nullable=False
    )
    custom_base_rate: Mapped[Optional[Decimal]] = mapped_column(Numeric(10, 2), nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)

    worker_profile: Mapped["WorkerProfile"] = relationship(back_populates="worker_services")
    service: Mapped["Service"] = relationship(back_populates="worker_services")


class WorkerAvailability(Base, MySQLTableMixin):
    __tablename__ = "worker_availability"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    worker_profile_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("worker_profiles.id", ondelete="CASCADE"), unique=True, nullable=False
    )
    is_online: Mapped[bool] = mapped_column(Boolean, default=False, index=True, nullable=False)
    status: Mapped[str] = mapped_column(String(24), default="offline", index=True, nullable=False)
    # offline | available | busy | on_job
    current_booking_id: Mapped[Optional[str]] = mapped_column(String(36), nullable=True)
    last_online_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now, nullable=False
    )

    worker_profile: Mapped["WorkerProfile"] = relationship(back_populates="availability")


class WorkerLocation(Base, MySQLTableMixin):
    __tablename__ = "worker_locations"
    __table_args__ = (
        Index("ix_worker_locations_lat_lng", "latitude", "longitude"),
        MySQLTableMixin.__table_args__,
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    worker_profile_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("worker_profiles.id", ondelete="CASCADE"), unique=True, nullable=False
    )
    latitude: Mapped[float] = mapped_column(Float, nullable=False)
    longitude: Mapped[float] = mapped_column(Float, nullable=False)
    heading: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    speed_kmh: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    accuracy_meters: Mapped[Optional[float]] = mapped_column(Float, nullable=True)
    area_name: Mapped[Optional[str]] = mapped_column(String(160), nullable=True)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now, nullable=False
    )

    worker_profile: Mapped["WorkerProfile"] = relationship(back_populates="location")


class Address(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "addresses"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    label: Mapped[str] = mapped_column(String(40), default="Home", nullable=False)
    address_line1: Mapped[str] = mapped_column(String(240), nullable=False)
    address_line2: Mapped[Optional[str]] = mapped_column(String(240), nullable=True)
    landmark: Mapped[Optional[str]] = mapped_column(String(160), nullable=True)
    city: Mapped[str] = mapped_column(String(80), default="Gwalior", nullable=False)
    state: Mapped[str] = mapped_column(String(80), default="Madhya Pradesh", nullable=False)
    postal_code: Mapped[str] = mapped_column(String(20), default="474005", nullable=False)
    latitude: Mapped[float] = mapped_column(Float, nullable=False)
    longitude: Mapped[float] = mapped_column(Float, nullable=False)
    is_default: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    user: Mapped["User"] = relationship(back_populates="addresses")
