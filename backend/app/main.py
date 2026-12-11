from __future__ import annotations

import asyncio
import contextlib
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from app.api.v1 import admin, auth, bookings, hardware, notifications, payments, services, worker
from app.api.ws import router as ws_router
from app.core.config import get_settings
from app.core.database import Base, SessionLocal, engine
from app.db.seed import seed_database
from app.services.matching import run_matching_retries_and_expirations


async def _matching_background_loop(stop_event: asyncio.Event) -> None:
    while not stop_event.is_set():
        try:
            with SessionLocal() as db:
                await run_matching_retries_and_expirations(db)
        except Exception:
            pass
        try:
            await asyncio.wait_for(stop_event.wait(), timeout=30.0)
        except asyncio.TimeoutError:
            continue


@asynccontextmanager
async def lifespan(_app: FastAPI):
    settings = get_settings()
    if settings.is_sqlite or settings.APP_ENV == "development":
        Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        seed_database(db)

    stop_event = asyncio.Event()
    task = asyncio.create_task(_matching_background_loop(stop_event))
    try:
        yield
    finally:
        stop_event.set()
        task.cancel()
        with contextlib.suppress(asyncio.CancelledError):
            await task


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(
        title="WORKDO Marketplace API",
        version="1.0.0",
        description="Production API for WORKDO local home-service marketplace, Hardware Hub, matching, and split payments.",
        lifespan=lifespan,
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origin_list,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    prefix = settings.API_V1_PREFIX
    app.include_router(auth.router, prefix=prefix)
    app.include_router(services.router, prefix=prefix)
    app.include_router(bookings.router, prefix=prefix)
    app.include_router(worker.router, prefix=prefix)
    app.include_router(hardware.router, prefix=prefix)
    app.include_router(payments.router, prefix=prefix)
    app.include_router(notifications.router, prefix=prefix)
    app.include_router(admin.router, prefix=prefix)
    app.include_router(ws_router)

    app.mount("/uploads", StaticFiles(directory=settings.LOCAL_UPLOAD_DIR), name="uploads")

    @app.get("/health", tags=["Health"])
    def health_check():
        return {
            "status": "ok",
            "app": settings.APP_NAME,
            "environment": settings.APP_ENV,
            "payment_sandbox_mode": settings.PAYMENT_SANDBOX_MODE,
        }

    return app


app = create_app()
