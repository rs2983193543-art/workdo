from __future__ import annotations

from datetime import datetime
from typing import Optional

from sqlalchemy import (
    Boolean,
    DateTime,
    Float,
    ForeignKey,
    Index,
    Integer,
    JSON,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base
from app.models.base import MySQLTableMixin, TimestampMixin, generate_uuid, utc_now


class User(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "users"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    phone: Mapped[str] = mapped_column(String(20), unique=True, index=True, nullable=False)
    email: Mapped[Optional[str]] = mapped_column(String(255), unique=True, index=True, nullable=True)
    full_name: Mapped[str] = mapped_column(String(120), nullable=False, default="WORKDO User")
    role: Mapped[str] = mapped_column(String(24), index=True, nullable=False, default="customer")
    # role: customer | worker | admin | shop_staff
    password_hash: Mapped[Optional[str]] = mapped_column(String(255), nullable=True)
    avatar_url: Mapped[Optional[str]] = mapped_column(String(512), nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    is_phone_verified: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    fcm_token: Mapped[Optional[str]] = mapped_column(String(512), nullable=True)

    customer_profile: Mapped[Optional["CustomerProfile"]] = relationship(
        back_populates="user", uselist=False, cascade="all, delete-orphan"
    )
    worker_profile: Mapped[Optional["WorkerProfile"]] = relationship(
        back_populates="user", uselist=False, cascade="all, delete-orphan",
        foreign_keys="WorkerProfile.user_id"
    )
    admin_user: Mapped[Optional["AdminUser"]] = relationship(
        back_populates="user", uselist=False, cascade="all, delete-orphan"
    )
    addresses: Mapped[list["Address"]] = relationship(
        back_populates="user", cascade="all, delete-orphan"
    )


class CustomerProfile(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "customer_profiles"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False
    )
    preferred_language: Mapped[str] = mapped_column(String(16), default="en", nullable=False)
    default_address_id: Mapped[Optional[str]] = mapped_column(String(36), nullable=True)
    emergency_contact: Mapped[Optional[str]] = mapped_column(String(20), nullable=True)
    total_bookings: Mapped[int] = mapped_column(Integer, default=0, nullable=False)

    user: Mapped["User"] = relationship(back_populates="customer_profile")


class WorkerProfile(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "worker_profiles"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False
    )
    bio: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    experience_years: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    service_area: Mapped[str] = mapped_column(String(160), default="Gwalior Central", nullable=False)
    home_address: Mapped[Optional[str]] = mapped_column(String(300), nullable=True)
    service_radius_km: Mapped[float] = mapped_column(Float, default=5.0, nullable=False)
    verification_status: Mapped[str] = mapped_column(
        String(24), index=True, default="pending", nullable=False
    )  # pending | under_review | verified | rejected | suspended
    verified_by_admin_id: Mapped[Optional[str]] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    verified_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    rejection_reason: Mapped[Optional[str]] = mapped_column(String(300), nullable=True)

    bank_account_holder: Mapped[Optional[str]] = mapped_column(String(120), nullable=True)
    bank_account_number_masked: Mapped[Optional[str]] = mapped_column(String(32), nullable=True)
    bank_ifsc: Mapped[Optional[str]] = mapped_column(String(20), nullable=True)
    upi_id: Mapped[Optional[str]] = mapped_column(String(120), nullable=True)

    rating_avg: Mapped[float] = mapped_column(Float, default=5.0, nullable=False)
    rating_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    total_completed_jobs: Mapped[int] = mapped_column(Integer, default=0, nullable=False)

    user: Mapped["User"] = relationship(back_populates="worker_profile", foreign_keys=[user_id])
    documents: Mapped[list["WorkerDocument"]] = relationship(
        back_populates="worker_profile", cascade="all, delete-orphan"
    )
    worker_services: Mapped[list["WorkerService"]] = relationship(
        back_populates="worker_profile", cascade="all, delete-orphan"
    )
    availability: Mapped[Optional["WorkerAvailability"]] = relationship(
        back_populates="worker_profile", uselist=False, cascade="all, delete-orphan"
    )
    location: Mapped[Optional["WorkerLocation"]] = relationship(
        back_populates="worker_profile", uselist=False, cascade="all, delete-orphan"
    )


class WorkerDocument(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "worker_documents"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    worker_profile_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("worker_profiles.id", ondelete="CASCADE"), index=True, nullable=False
    )
    doc_type: Mapped[str] = mapped_column(String(32), nullable=False)
    # aadhaar | pan | police_verification | skill_certificate | selfie
    document_number_masked: Mapped[Optional[str]] = mapped_column(String(48), nullable=True)
    file_url: Mapped[str] = mapped_column(String(512), nullable=False)
    storage_key: Mapped[str] = mapped_column(String(255), nullable=False)
    mime_type: Mapped[str] = mapped_column(String(80), nullable=False)
    verification_status: Mapped[str] = mapped_column(
        String(24), default="pending", index=True, nullable=False
    )  # pending | approved | rejected
    reviewed_by_admin_id: Mapped[Optional[str]] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    review_notes: Mapped[Optional[str]] = mapped_column(String(300), nullable=True)
    reviewed_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)

    worker_profile: Mapped["WorkerProfile"] = relationship(back_populates="documents")


class AdminUser(Base, TimestampMixin, MySQLTableMixin):
    __tablename__ = "admin_users"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False
    )
    admin_role: Mapped[str] = mapped_column(String(32), default="ops_manager", nullable=False)
    # super_admin | ops_manager | verifier | finance_admin | support_agent | shop_staff
    permissions: Mapped[list] = mapped_column(JSON, default=list, nullable=False)
    department: Mapped[str] = mapped_column(String(80), default="Operations", nullable=False)
    last_login_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)

    user: Mapped["User"] = relationship(back_populates="admin_user")


class OtpVerification(Base, MySQLTableMixin):
    __tablename__ = "otp_verifications"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    phone: Mapped[str] = mapped_column(String(20), index=True, nullable=False)
    otp_hash: Mapped[str] = mapped_column(String(128), nullable=False)
    purpose: Mapped[str] = mapped_column(String(24), default="login", nullable=False)
    attempts: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    verified_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)


class RefreshToken(Base, MySQLTableMixin):
    __tablename__ = "refresh_tokens"

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    user_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    token_hash: Mapped[str] = mapped_column(String(128), unique=True, nullable=False)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    revoked_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)


class FavouriteWorker(Base, MySQLTableMixin):
    __tablename__ = "favourite_workers"
    __table_args__ = (
        UniqueConstraint("customer_id", "worker_id", name="uq_customer_fav_worker"),
        MySQLTableMixin.__table_args__,
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=generate_uuid)
    customer_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    worker_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("users.id", ondelete="CASCADE"), index=True, nullable=False
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=utc_now, nullable=False)
