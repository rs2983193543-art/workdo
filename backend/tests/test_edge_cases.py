from __future__ import annotations

from datetime import datetime, timedelta, timezone

from app.core.database import SessionLocal
from app.models import Booking
from tests.test_workdo_e2e import _admin_login, _auth_header, _otp_login


def test_booking_cancellation_releases_reserved_inventory(client):
    cust = _otp_login(client, "+919444444441", role="customer", full_name="Cancel Tester")
    cust_headers = _auth_header(cust["access_token"])

    svc = client.get("/api/v1/services", params={"category_slug": "instant"}).json()[0]
    prod = client.get("/api/v1/hardware/products", params={"category": "switches"}).json()[0]
    stock_before = prod["available_stock"]

    booking = client.post(
        "/api/v1/bookings",
        headers=cust_headers,
        json={
            "service_id": svc["id"],
            "service_lat": 26.2150,
            "service_lng": 78.1950,
            "problem_description": "Need power switch replacement in bedroom.",
            "customer_proposed_labour_price": 300,
            "materials": [{"product_id": prod["id"], "quantity": 3}],
        },
    )
    assert booking.status_code == 201
    booking_id = booking.json()["id"]

    stock_during = client.get(f"/api/v1/hardware/products/{prod['id']}").json()
    assert stock_during["available_stock"] == stock_before - 3
    assert stock_during["reserved_stock"] >= 3

    cancelled = client.post(
        f"/api/v1/bookings/{booking_id}/cancel",
        headers=cust_headers,
        json={"reason": "Plan changed"},
    )
    assert cancelled.status_code == 200
    assert cancelled.json()["status"] == "cancelled"

    stock_after = client.get(f"/api/v1/hardware/products/{prod['id']}").json()
    assert stock_after["available_stock"] == stock_before


def test_pin_attempt_lockout_and_matching_retry_expiry(client):
    cust = _otp_login(client, "+919555555551", role="customer", full_name="Lockout Tester")
    cust_headers = _auth_header(cust["access_token"])

    w_auth = _otp_login(client, "+919826288776", role="worker")
    w_headers = _auth_header(w_auth["access_token"])
    client.post("/api/v1/worker/availability", headers=w_headers, json={"is_online": True})

    svcs = client.get("/api/v1/services", params={"category_slug": "instant"}).json()
    elec_svc = next(s for s in svcs if "Electrician" in s["name"])

    booking = client.post(
        "/api/v1/bookings",
        headers=cust_headers,
        json={
            "service_id": elec_svc["id"],
            "service_lat": 26.2280,
            "service_lng": 78.2190,
            "problem_description": "MCB tripping repeatedly on AC circuit.",
            "customer_proposed_labour_price": 320,
        },
    ).json()
    booking_id = booking["id"]

    accepted = client.post(f"/api/v1/worker/bookings/{booking_id}/accept", headers=w_headers)
    assert accepted.status_code == 200

    cust_detail = client.get(f"/api/v1/bookings/{booking_id}", headers=cust_headers).json()
    real_pin = cust_detail["job_pin"]
    wrong_pin = "1111" if real_pin != "1111" else "2222"

    # Exhaust 5 incorrect PIN attempts -> locks on 6th
    for _ in range(5):
        r = client.post(
            f"/api/v1/worker/bookings/{booking_id}/verify-pin",
            headers=w_headers,
            json={"pin": wrong_pin},
        )
        assert r.status_code == 400

    locked = client.post(
        f"/api/v1/worker/bookings/{booking_id}/verify-pin",
        headers=w_headers,
        json={"pin": real_pin},
    )
    assert locked.status_code == 429

    # Test matching retry expansion and expiration on an open booking
    open_b = client.post(
        "/api/v1/bookings",
        headers=cust_headers,
        json={
            "service_id": elec_svc["id"],
            "service_lat": 26.2280,
            "service_lng": 78.2190,
            "problem_description": "Fan regulator needs replacement.",
            "customer_proposed_labour_price": 250,
        },
    ).json()

    with SessionLocal() as db:
        row = db.query(Booking).filter(Booking.id == open_b["id"]).first()
        row.expires_at = datetime.now(timezone.utc) - timedelta(minutes=1)
        db.commit()

    admin_auth = _admin_login(client)
    admin_headers = _auth_header(admin_auth["access_token"])
    sweep = client.post("/api/v1/admin/bookings/retry-matching", headers=admin_headers)
    assert sweep.status_code == 200
    assert sweep.json()["retried"] >= 1

    retried_detail = client.get(f"/api/v1/bookings/{open_b['id']}", headers=cust_headers).json()
    assert retried_detail["matching_attempt_count"] >= 2
    assert retried_detail["matching_radius_km"] > 5.0


def test_admin_settings_complaints_and_favourites(client):
    cust = _otp_login(client, "+919666666661", role="customer", full_name="Fav Tester")
    cust_headers = _auth_header(cust["access_token"])

    w_auth = _otp_login(client, "+919826277665", role="worker")
    worker_uid = w_auth["user"]["id"]

    # Favourites CRUD
    assert client.post(f"/api/v1/customers/favourites/{worker_uid}", headers=cust_headers).status_code == 201
    favs = client.get("/api/v1/customers/favourites", headers=cust_headers).json()
    assert any(f["worker_user_id"] == worker_uid for f in favs)

    # Complaint submission & Admin resolution
    svcs = client.get("/api/v1/services").json()
    b = client.post(
        "/api/v1/bookings",
        headers=cust_headers,
        json={
            "service_id": svcs[0]["id"],
            "service_lat": 26.2165,
            "service_lng": 78.2040,
            "problem_description": "Test complaint flow booking.",
            "customer_proposed_labour_price": 400,
        },
    ).json()
    comp = client.post(
        f"/api/v1/bookings/{b['id']}/complaints",
        headers=cust_headers,
        json={"subject": "Delayed response", "description": "Need callback support"},
    )
    assert comp.status_code == 201
    comp_id = comp.json()["id"]

    admin_auth = _admin_login(client)
    admin_headers = _auth_header(admin_auth["access_token"])
    resolved = client.patch(
        f"/api/v1/admin/complaints/{comp_id}",
        headers=admin_headers,
        json={"status": "resolved", "resolution_notes": "Customer assisted."},
    )
    assert resolved.status_code == 200
    assert resolved.json()["status"] == "resolved"

    # Platform settings update
    patch_set = client.patch(
        "/api/v1/admin/settings",
        headers=admin_headers,
        json={"updates": {"matching_radius_km": 6.0}},
    )
    assert patch_set.status_code == 200
    logs = client.get("/api/v1/admin/audit-logs", headers=admin_headers)
    assert logs.status_code == 200
    assert len(logs.json()) > 0
