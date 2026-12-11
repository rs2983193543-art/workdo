from __future__ import annotations

import os
import tempfile
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

# Configure isolated test environment before importing app modules
_TEST_DIR = Path(tempfile.mkdtemp(prefix="workdo_test_"))
os.environ["APP_ENV"] = "development"
os.environ["DEBUG"] = "true"
os.environ["DATABASE_URL"] = f"sqlite:///{(_TEST_DIR / 'test_workdo.db').as_posix()}"
os.environ["LOCAL_UPLOAD_DIR"] = str(_TEST_DIR / "uploads")
os.environ["PAYMENT_SANDBOX_MODE"] = "true"
os.environ["OTP_DEV_BYPASS_CODE"] = "123456"

from app.core.database import Base, SessionLocal, engine
from app.core.rate_limiter import rate_limiter
from app.db.seed import seed_database
from app.main import app


@pytest.fixture(scope="session", autouse=True)
def setup_test_db():
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        seed_database(db)
    yield
    Base.metadata.drop_all(bind=engine)


@pytest.fixture(autouse=True)
def clear_rate_limits():
    rate_limiter.reset()
    yield


@pytest.fixture
def client():
    with TestClient(app) as tc:
        yield tc
