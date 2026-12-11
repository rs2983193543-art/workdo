from __future__ import annotations

from datetime import datetime
from decimal import Decimal
from typing import Optional

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    Float,
    ForeignKey,
    Index,
    Integer,
    JSON,
    Numeric,
    String,
    Text,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.base import MySQLTableMixin, TimestampMixin, generate_uuid, utc_now


class Booking(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "bookings"
    __table_args__ = (
        Index("ix_bookings_status_lat_lng", "status", "service_lat", "service_lng"),
        MySQLTableMixin.__table_args__,
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    booking_code: Mapped[str] = mapped_column(String(32), unique=True, index=True, nullable=False)

    customer_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="RESTRICT"), index=True, nullable=False
    )
    worker_id: Mapped[Optional[str]] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="SET NULL"), index=True, nullable=True
    )
    service_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("services.id", ondelete="RESTRICT"), index=True, nullable=False
    )
    category_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("service_categories.id", ondelete="RESTRICT"), index=True, nullable=False
    )
    address_id: Mapped[Optional[str]] = mapped_column(
        String(36), ForeignKey("addresses.id", ondelete="SET NULL"), nullable=True
    )

    service_address_snapshot: Mapped[dict] = mapped_column(JSON, default=dict, nullable=False)
    service_lat: Mapped[float] = mapped_column(Float, nullable=False)
    service_lng: Mapped[float] = mapped_column(Float, nullable=False)

    status: Mapped[str] = mapped_column(String(32), index=True, default="matching", nullable=False)
    # pending | matching | negotiating | worker_assigned | material_pickup_pending
    # | worker_on_the_way | arrived | job_started | job_completed | cancelled | expired

    problem_description: Mapped[str] = mapped_column(Text, nullable=False)
    written_instructions: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    preferred_time: Mapped[str] = mapped_column(String(64), default="As soon as possible", nullable=False)
    scheduled_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)

    customer_proposed_labour_price: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    agreed_labour_price: Mapped[Optional[Decimal]] = mapped_column(Numeric(10, 2), nullable=True)
    material_total_amount: Mapped[Decimal] = mapped_column(
        Numeric(10, 2), default=Decimal("0.00"), nullable=False
    )
    platform_fee_amount: Mapped[Decimal] = mapped_column(
        Numeric(10, 2), default=Decimal("29.00"), nullable=False
    )
    discount_amount: Mapped[Decimal] = mapped_column(
        Numeric(10, 2), default=Decimal("0.00"), nullable=False
    )
    total_payable_amount: Mapped[Decimal] = mapped_column(
        Numeric(10, 2), default=Decimal("0.00"), nullable=False
    )

    job_pin_hash: Mapped[Optional[str]] = mapped_column(String(128), nullable=True)
    job_pin_encrypted: Mapped[Optional[str]] = mapped_column(String(255), nullable=True)
    job_pin_expires_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    job_pin_attempts: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    job_pin_locked_until: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    job_pin_verified_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)

    matching_radius_km: Mapped[float] = mapped_column(Float, default=5.0, nullable=False)
    matching_attempt_count: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    expires_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)

    cancelled_by: Mapped[Optional[str]] = mapped_column(String(24), nullable=True)
    cancellation_reason: Mapped[Optional[str]] = mapped_column(String(300), nullable=True)
    completed_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    completion_notes: Mapped[Optional[str]] = mapped_column(Text, nullable=True)

    attachments: Mapped[list["BookingAttachment"]] = relationship(
        back_populates="booking", cascade="all, delete-orphan"
    )
    voice_notes: Mapped[list["VoiceNote"]] = relationship(
        back_populates="booking", cascade="all, delete-orphan"
    )
    offers: Mapped[list["BookingOffer"]] = relationship(
        back_populates="booking", cascade="all, delete-orphan", order_by="BookingOffer.round_number"
    )
    status_history: Mapped[list["BookingStatusHistory"]] = relationship(
        back_populates="booking", cascade="all, delete-orphan", order_by="BookingStatusHistory.created_at"
    )


class BookingAttachment(Base, MySQLTableMixin):
    __tablename__ = "booking_attachments"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    booking_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("bookings.id", ondelete="CASCADE"), index=True, nullable=False
    )
    uploaded_by_user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    attachment_type: Mapped[str] = mapped_column(String(32), default="problem_photo", nullable=False)
    # problem_photo | completion_photo
    file_url: Mapped[str] = mapped_column(String(512), nullable=False)
    storage_key: Mapped[str] = mapped_column(String(255), nullable=False)
    mime_type: Mapped[str] = mapped_column(String(80), nullable=False)
    file_size_bytes: Mapped[int] = mapped_column(Integer, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)

    booking: Mapped["Booking"] = relationship(back_populates="attachments")


class VoiceNote(Base, MySQLTableMixin):
    __tablename__ = "voice_notes"
    __table_args__ = (
        CheckConstraint("duration_seconds > 0 AND duration_seconds <= 15", name="ck_voice_note_max_15s"),
        MySQLTableMixin.__table_args__,
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    booking_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("bookings.id", ondelete="CASCADE"), index=True, nullable=False
    )
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    file_url: Mapped[str] = mapped_column(String(512), nullable=False)
    storage_key: Mapped[str] = mapped_column(String(255), nullable=False)
    mime_type: Mapped[str] = mapped_column(String(80), nullable=False)
    duration_seconds: Mapped[int] = mapped_column(Integer, nullable=False)
    file_size_bytes: Mapped[int] = mapped_column(Integer, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)

    booking: Mapped["Booking"] = relationship(back_populates="voice_notes")


class BookingOffer(Base, MySQLTableMixin):
    __tablename__ = "booking_offers"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    booking_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("bookings.id", ondelete="CASCADE"), index=True, nullable=False
    )
    offered_by_user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    offered_by_role: Mapped[str] = mapped_column(String(16), nullable=False)  # customer | worker
    round_number: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    offered_labour_price: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    message: Mapped[Optional[str]] = mapped_column(String(300), nullable=True)
    status: Mapped[str] = mapped_column(String(24), default="pending", index=True, nullable=False)
    # pending | accepted | rejected | superseded | expired | withdrawn
    expires_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    responded_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)

    booking: Mapped["Booking"] = relationship(back_populates="offers")


class BookingStatusHistory(Base, MySQLTableMixin):
    __tablename__ = "booking_status_history"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    booking_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("bookings.id", ondelete="CASCADE"), index=True, nullable=False
    )
    from_status: Mapped[Optional[str]] = mapped_column(String(32), nullable=True)
    to_status: Mapped[str] = mapped_column(String(32), nullable=False)
    changed_by_user_id: Mapped[Optional[str]] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    reason: Mapped[Optional[str]] = mapped_column(String(300), nullable=True)
    metadata_json: Mapped[dict] = mapped_column(JSON, default=dict, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)

    booking: Mapped["Booking"] = relationship(back_populates="status_history")
