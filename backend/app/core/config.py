from __future__ import annotations

import os
from functools import lru_cache
from pathlib import Path
from typing import List

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


ROOT_DIR = Path(__file__).resolve().parents[3]
BACKEND_DIR = Path(__file__).resolve().parents[2]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=(str(ROOT_DIR / ".env"), str(BACKEND_DIR / ".env")),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    APP_NAME: str = "WORKDO"
    APP_ENV: str = "development"
    DEBUG: bool = True
    API_V1_PREFIX: str = "/api/v1"

    DATABASE_URL: str = f"sqlite:///{(BACKEND_DIR / 'workdo_dev.db').as_posix()}"

    JWT_SECRET_KEY: str = "dev-workdo-jwt-secret-change-in-production-32chars"
    JWT_REFRESH_SECRET_KEY: str = "dev-workdo-refresh-secret-change-in-production-32"
    JWT_ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60
    REFRESH_TOKEN_EXPIRE_DAYS: int = 30
    PIN_ENCRYPTION_KEY: str = "dev-workdo-pin-encryption-key-32-chars"

    OTP_DEV_BYPASS_CODE: str = "123456"
    OTP_EXPIRE_MINUTES: int = 5
    OTP_MAX_ATTEMPTS: int = 5

    CORS_ORIGINS: str = (
        "http://localhost:5173,http://127.0.0.1:5173,"
        "http://localhost:8081,http://localhost:19006,http://localhost:3000"
    )

    DEFAULT_MATCHING_RADIUS_KM: float = 5.0
    REQUEST_EXPIRY_SECONDS: int = 300
    MAX_MATCHING_RETRIES: int = 3
    JOB_PIN_TTL_MINUTES: int = 240
    JOB_PIN_MAX_ATTEMPTS: int = 5

    STORAGE_BACKEND: str = "local"  # local | s3 | cloudinary
    LOCAL_UPLOAD_DIR: str = str(BACKEND_DIR / "uploads")
    PUBLIC_BASE_URL: str = "http://localhost:8000"
    MAX_UPLOAD_SIZE_MB: int = 10
    MAX_VOICE_NOTE_SECONDS: int = 15

    S3_ENDPOINT_URL: str = ""
    S3_BUCKET_NAME: str = ""
    S3_ACCESS_KEY_ID: str = ""
    S3_SECRET_ACCESS_KEY: str = ""
    S3_REGION: str = "ap-south-1"

    CLOUDINARY_CLOUD_NAME: str = ""
    CLOUDINARY_API_KEY: str = ""
    CLOUDINARY_API_SECRET: str = ""

    PAYMENT_SANDBOX_MODE: bool = True
    RAZORPAY_KEY_ID: str = ""
    RAZORPAY_KEY_SECRET: str = ""
    RAZORPAY_WEBHOOK_SECRET: str = ""

    FCM_ENABLED: bool = False
    FCM_PROJECT_ID: str = ""
    FCM_CREDENTIALS_PATH: str = ""

    GOOGLE_MAPS_API_KEY: str = ""

    @property
    def cors_origin_list(self) -> List[str]:
        return [o.strip() for o in self.CORS_ORIGINS.split(",") if o.strip()]

    @property
    def is_sqlite(self) -> bool:
        return self.DATABASE_URL.startswith("sqlite")

    @property
    def effective_razorpay_secret(self) -> str:
        if self.RAZORPAY_KEY_SECRET:
            return self.RAZORPAY_KEY_SECRET
        if self.PAYMENT_SANDBOX_MODE:
            return "workdo_sandbox_rzp_secret_key"
        return ""

    @property
    def effective_razorpay_webhook_secret(self) -> str:
        if self.RAZORPAY_WEBHOOK_SECRET:
            return self.RAZORPAY_WEBHOOK_SECRET
        if self.PAYMENT_SANDBOX_MODE:
            return "workdo_sandbox_webhook_secret"
        return ""

    @property
    def effective_razorpay_key_id(self) -> str:
        if self.RAZORPAY_KEY_ID:
            return self.RAZORPAY_KEY_ID
        if self.PAYMENT_SANDBOX_MODE:
            return "rzp_test_workdo_sandbox"
        return ""


@lru_cache
def get_settings() -> Settings:
    settings = Settings()
    os.makedirs(settings.LOCAL_UPLOAD_DIR, exist_ok=True)
    return settings
