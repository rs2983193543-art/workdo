from __future__ import annotations

from datetime import datetime, timedelta, timezone

import jwt
from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.database import get_db
from app.core.deps import get_current_user, record_audit_log
from app.core.rate_limiter import client_ip, rate_limiter
from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_refresh_token,
    generate_otp_code,
    hash_secret_token,
    verify_password,
    verify_secret_token,
)
from app.models import (
    Address,
    AdminUser,
    CustomerProfile,
    OtpVerification,
    RefreshToken,
    User,
    WorkerProfile,
)
from app.schemas.auth import (
    AddressIn,
    AddressOut,
    AddressUpdateIn,
    AdminLoginIn,
    LogoutIn,
    RefreshTokenIn,
    RequestOtpIn,
    RequestOtpOut,
    TokenPairOut,
    UserMeUpdateIn,
    UserSummaryOut,
    VerifyOtpIn,
)

router = APIRouter(prefix="/auth", tags=["Authentication & Addresses"])


def _normalize_phone(phone: str) -> str:
    cleaned = "".join(ch for ch in phone if ch.isdigit() or ch == "+")
    if len(cleaned) == 10 and cleaned.isdigit():
        return f"+91{cleaned}"
    if not cleaned.startswith("+") and cleaned.isdigit():
        return f"+{cleaned}"
    return cleaned


def _profile_payload(db: Session, user: User) -> dict:
    if user.role == "customer":
        cp = db.query(CustomerProfile).filter(CustomerProfile.user_id == user.id).first()
        return {
            "customer_profile": {
                "id": cp.id,
                "preferred_language": cp.preferred_language,
                "default_address_id": cp.default_address_id,
                "emergency_contact": cp.emergency_contact,
                "total_bookings": cp.total_bookings,
            }
            if cp
            else None
        }
    if user.role == "worker":
        wp = db.query(WorkerProfile).filter(WorkerProfile.user_id == user.id).first()
        return {
            "worker_profile": {
                "id": wp.id,
                "verification_status": wp.verification_status,
                "experience_years": wp.experience_years,
                "service_area": wp.service_area,
                "service_radius_km": wp.service_radius_km,
                "rating_avg": wp.rating_avg,
                "total_completed_jobs": wp.total_completed_jobs,
                "upi_id": wp.upi_id,
            }
            if wp
            else None
        }
    if user.role in ("admin", "shop_staff"):
        ap = db.query(AdminUser).filter(AdminUser.user_id == user.id).first()
        return {
            "admin_profile": {
                "id": ap.id,
                "admin_role": ap.admin_role,
                "permissions": ap.permissions,
                "department": ap.department,
            }
            if ap
            else None
        }
    return {}


def _issue_tokens_response(db: Session, user: User) -> TokenPairOut:
    settings = get_settings()
    access = create_access_token(user.id, user.role)
    refresh, refresh_exp = create_refresh_token(user.id, user.role)
    db.add(
        RefreshToken(
            user_id=user.id,
            token_hash=hash_secret_token(refresh),
            expires_at=refresh_exp,
        )
    )
    db.commit()
    return TokenPairOut(
        access_token=access,
        refresh_token=refresh,
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
        user=UserSummaryOut.model_validate(user),
        profile=_profile_payload(db, user),
    )


@router.post("/request-otp", response_model=RequestOtpOut)
def request_otp(body: RequestOtpIn, request: Request, db: Session = Depends(get_db)):
    settings = get_settings()
    phone = _normalize_phone(body.phone)
    rate_limiter.check(f"otp_req:{client_ip(request)}:{phone}", limit=5, window_seconds=60)

    otp = settings.OTP_DEV_BYPASS_CODE if settings.APP_ENV == "development" and settings.OTP_DEV_BYPASS_CODE else generate_otp_code()
    expires_at = datetime.now(timezone.utc) + timedelta(minutes=settings.OTP_EXPIRE_MINUTES)

    db.add(
        OtpVerification(
            phone=phone,
            otp_hash=hash_secret_token(otp, salt=phone),
            purpose=body.purpose,
            expires_at=expires_at,
        )
    )
    db.commit()

    return RequestOtpOut(
        message="OTP dispatched to registered mobile number.",
        expires_in_seconds=settings.OTP_EXPIRE_MINUTES * 60,
        dev_otp_hint=otp if settings.DEBUG else None,
    )


@router.post("/verify-otp", response_model=TokenPairOut)
def verify_otp(body: VerifyOtpIn, request: Request, db: Session = Depends(get_db)):
    settings = get_settings()
    phone = _normalize_phone(body.phone)
    rate_limiter.check(f"otp_verify:{client_ip(request)}:{phone}", limit=10, window_seconds=60)

    now = datetime.now(timezone.utc)
    otp_rec = (
        db.query(OtpVerification)
        .filter(
            OtpVerification.phone == phone,
            OtpVerification.verified_at.is_(None),
        )
        .order_by(OtpVerification.created_at.desc())
        .first()
    )
    if not otp_rec:
        raise HTTPException(status_code=400, detail="No active OTP request found. Request a new OTP.")

    exp = otp_rec.expires_at
    if exp.tzinfo is None:
        exp = exp.replace(tzinfo=timezone.utc)
    if exp < now:
        raise HTTPException(status_code=400, detail="OTP has expired. Request a new OTP.")
    if otp_rec.attempts >= settings.OTP_MAX_ATTEMPTS:
        raise HTTPException(status_code=429, detail="Maximum OTP attempts reached. Request a new OTP.")

    otp_rec.attempts += 1
    if not verify_secret_token(body.otp, otp_rec.otp_hash, salt=phone):
        db.commit()
        raise HTTPException(status_code=400, detail="Invalid OTP code.")

    otp_rec.verified_at = now

    user = db.query(User).filter(User.phone == phone).first()
    if not user:
        desired_role = body.role or "customer"
        user = User(
            phone=phone,
            full_name=body.full_name or ("WORKDO Partner" if desired_role == "worker" else "WORKDO Customer"),
            role=desired_role,
            is_active=True,
            is_phone_verified=True,
            fcm_token=body.fcm_token,
        )
        db.add(user)
        db.flush()
        if desired_role == "customer":
            db.add(CustomerProfile(user_id=user.id))
    else:
        if not user.is_active:
            raise HTTPException(status_code=403, detail="Account is deactivated.")
        user.is_phone_verified = True
        if body.full_name and user.full_name.startswith("WORKDO "):
            user.full_name = body.full_name
        if body.fcm_token:
            user.fcm_token = body.fcm_token
        if user.role == "customer" and not db.query(CustomerProfile).filter(CustomerProfile.user_id == user.id).first():
            db.add(CustomerProfile(user_id=user.id))

    record_audit_log(
        db,
        actor=user,
        action="auth.verify_otp",
        resource_type="user",
        resource_id=user.id,
        request=request,
    )
    return _issue_tokens_response(db, user)


@router.post("/admin/login", response_model=TokenPairOut)
def admin_login(body: AdminLoginIn, request: Request, db: Session = Depends(get_db)):
    rate_limiter.check(f"admin_login:{client_ip(request)}", limit=8, window_seconds=60)
    user = db.query(User).filter(User.email == body.email).first()
    if not user or user.role not in ("admin", "shop_staff") or not user.password_hash:
        raise HTTPException(status_code=401, detail="Invalid admin email or password.")
    if not verify_password(body.password, user.password_hash):
        raise HTTPException(status_code=401, detail="Invalid admin email or password.")
    if not user.is_active:
        raise HTTPException(status_code=403, detail="Admin account is deactivated.")

    admin_rec = db.query(AdminUser).filter(AdminUser.user_id == user.id).first()
    if admin_rec:
        admin_rec.last_login_at = datetime.now(timezone.utc)

    record_audit_log(
        db,
        actor=user,
        action="auth.admin_login",
        resource_type="user",
        resource_id=user.id,
        request=request,
    )
    return _issue_tokens_response(db, user)


@router.post("/refresh", response_model=TokenPairOut)
def refresh_token(body: RefreshTokenIn, db: Session = Depends(get_db)):
    try:
        payload = decode_refresh_token(body.refresh_token)
    except jwt.ExpiredSignatureError:
        raise HTTPException(status_code=401, detail="Refresh token expired.")
    except jwt.InvalidTokenError:
        raise HTTPException(status_code=401, detail="Invalid refresh token.")

    token_hash = hash_secret_token(body.refresh_token)
    stored = (
        db.query(RefreshToken)
        .filter(RefreshToken.token_hash == token_hash, RefreshToken.revoked_at.is_(None))
        .first()
    )
    if not stored:
        raise HTTPException(status_code=401, detail="Refresh token is revoked or unrecognized.")

    stored.revoked_at = datetime.now(timezone.utc)
    user = db.query(User).filter(User.id == payload["sub"], User.is_active.is_(True)).first()
    if not user:
        raise HTTPException(status_code=401, detail="User no longer active.")
    return _issue_tokens_response(db, user)


@router.post("/logout")
def logout(
    body: LogoutIn,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    now = datetime.now(timezone.utc)
    if body.refresh_token:
        token_hash = hash_secret_token(body.refresh_token)
        stored = (
            db.query(RefreshToken)
            .filter(RefreshToken.token_hash == token_hash, RefreshToken.user_id == current_user.id)
            .first()
        )
        if stored and stored.revoked_at is None:
            stored.revoked_at = now
    else:
        db.query(RefreshToken).filter(
            RefreshToken.user_id == current_user.id, RefreshToken.revoked_at.is_(None)
        ).update({"revoked_at": now})
    db.commit()
    return {"message": "Logged out successfully."}


@router.get("/me")
def get_me(current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return {
        "user": UserSummaryOut.model_validate(current_user),
        "profile": _profile_payload(db, current_user),
    }


@router.patch("/me")
def update_me(
    body: UserMeUpdateIn,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if body.full_name is not None:
        current_user.full_name = body.full_name
    if body.email is not None:
        existing = db.query(User).filter(User.email == body.email, User.id != current_user.id).first()
        if existing:
            raise HTTPException(status_code=409, detail="Email is already registered.")
        current_user.email = body.email
    if body.avatar_url is not None:
        current_user.avatar_url = body.avatar_url
    if body.fcm_token is not None:
        current_user.fcm_token = body.fcm_token

    if current_user.role == "customer":
        cp = db.query(CustomerProfile).filter(CustomerProfile.user_id == current_user.id).first()
        if cp:
            if body.preferred_language is not None:
                cp.preferred_language = body.preferred_language
            if body.emergency_contact is not None:
                cp.emergency_contact = body.emergency_contact

    db.commit()
    db.refresh(current_user)
    return {
        "user": UserSummaryOut.model_validate(current_user),
        "profile": _profile_payload(db, current_user),
    }


@router.get("/addresses", response_model=list[AddressOut])
def list_addresses(current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return (
        db.query(Address)
        .filter(Address.user_id == current_user.id)
        .order_by(Address.is_default.desc(), Address.created_at.desc())
        .all()
    )


@router.post("/addresses", response_model=AddressOut, status_code=status.HTTP_201_CREATED)
def create_address(
    body: AddressIn,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if body.is_default:
        db.query(Address).filter(Address.user_id == current_user.id).update({"is_default": False})
    has_existing = db.query(Address).filter(Address.user_id == current_user.id).count() > 0
    addr = Address(
        user_id=current_user.id,
        label=body.label,
        address_line1=body.address_line1,
        address_line2=body.address_line2,
        landmark=body.landmark,
        city=body.city,
        state=body.state,
        postal_code=body.postal_code,
        latitude=body.latitude,
        longitude=body.longitude,
        is_default=body.is_default or (not has_existing),
    )
    db.add(addr)
    db.flush()
    if addr.is_default and current_user.role == "customer":
        cp = db.query(CustomerProfile).filter(CustomerProfile.user_id == current_user.id).first()
        if cp:
            cp.default_address_id = addr.id
    db.commit()
    db.refresh(addr)
    return addr


@router.patch("/addresses/{address_id}", response_model=AddressOut)
def update_address(
    address_id: str,
    body: AddressUpdateIn,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    addr = db.query(Address).filter(Address.id == address_id, Address.user_id == current_user.id).first()
    if not addr:
        raise HTTPException(status_code=404, detail="Address not found.")
    if body.is_default:
        db.query(Address).filter(Address.user_id == current_user.id).update({"is_default": False})
    for field, val in body.model_dump(exclude_unset=True).items():
        setattr(addr, field, val)
    db.commit()
    db.refresh(addr)
    return addr


@router.delete("/addresses/{address_id}")
def delete_address(
    address_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    addr = db.query(Address).filter(Address.id == address_id, Address.user_id == current_user.id).first()
    if not addr:
        raise HTTPException(status_code=404, detail="Address not found.")
    db.delete(addr)
    db.commit()
    return {"message": "Address deleted."}
