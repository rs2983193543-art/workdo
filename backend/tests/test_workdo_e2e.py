from __future__ import annotations

import hashlib
import hmac
import json

from app.core.config import get_settings


def _otp_login(client, phone: str, role: str = "customer", full_name: str | None = None) -> dict:
    req = client.post(
        "/api/v1/auth/request-otp",
        json={"phone": phone, "purpose": "login", "role": role},
    )
    assert req.status_code == 200, req.text
    otp = req.json()["dev_otp_hint"] or "123456"

    ver = client.post(
        "/api/v1/auth/verify-otp",
        json={"phone": phone, "otp": otp, "role": role, "full_name": full_name},
    )
    assert ver.status_code == 200, ver.text
    return ver.json()


def _admin_login(client, email: str = "admin@workdo.in", password: str = "Admin@Workdo2026") -> dict:
    resp = client.post("/api/v1/auth/admin/login", json={"email": email, "password": password})
    assert resp.status_code == 200, resp.text
    return resp.json()


def _auth_header(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def test_health_and_catalog_seed(client):
    health = client.get("/health")
    assert health.status_code == 200
    assert health.json()["status"] == "ok"

    cats = client.get("/api/v1/services/categories")
    assert cats.status_code == 200
    slugs = {c["slug"] for c in cats.json()}
    assert slugs == {"instant", "daily", "pro"}

    products = client.get("/api/v1/hardware/products")
    assert products.status_code == 200
    assert len(products.json()) >= 8


def test_rbac_enforcement_and_auth_failures(client):
    cust = _otp_login(client, "+919111111111", role="customer", full_name="RBAC Tester")
    cust_headers = _auth_header(cust["access_token"])

    # Customer cannot access admin analytics or verify pickup
    assert client.get("/api/v1/admin/analytics", headers=cust_headers).status_code == 403
    assert client.post("/api/v1/hardware/pickups/PKP-000000/verify", headers=cust_headers).status_code == 403

    # Wrong OTP fails
    client.post("/api/v1/auth/request-otp", json={"phone": "+919111111112", "purpose": "login", "role": "customer"})
    bad = client.post("/api/v1/auth/verify-otp", json={"phone": "+919111111112", "otp": "999999"})
    assert bad.status_code == 400

    # Refresh token rotation works and old refresh token is revoked
    ref = client.post("/api/v1/auth/refresh", json={"refresh_token": cust["refresh_token"]})
    assert ref.status_code == 200
    reuse_old = client.post("/api/v1/auth/refresh", json={"refresh_token": cust["refresh_token"]})
    assert reuse_old.status_code == 401


def test_full_marketplace_lifecycle_negotiation_pickup_pin_payment_admin(client):
    # 1. Customer registers, adds address
    cust_auth = _otp_login(client, "+919222222221", role="customer", full_name="Priya Sharma")
    cust_headers = _auth_header(cust_auth["access_token"])

    addr_resp = client.post(
        "/api/v1/auth/addresses",
        headers=cust_headers,
        json={
            "label": "Home",
            "address_line1": "24 Patel Nagar, City Center",
            "city": "Gwalior",
            "state": "Madhya Pradesh",
            "postal_code": "474002",
            "latitude": 26.2130,
            "longitude": 78.1890,
            "is_default": True,
        },
    )
    assert addr_resp.status_code == 201
    addr_id = addr_resp.json()["id"]

    # 2. Fetch plumber service & hardware product
    services = client.get("/api/v1/services", params={"category_slug": "instant"}).json()
    plumber_svc = next(s for s in services if "Plumber" in s["name"])
    products = client.get("/api/v1/hardware/products", params={"category": "taps"}).json()
    tap_prod = products[0]
    initial_stock = tap_prod["available_stock"]

    # 3. Worker registers & uploads KYC, verify unverified worker cannot go online
    w1_auth = _otp_login(client, "+919222222222", role="worker", full_name="Karan Plumber")
    w1_headers = _auth_header(w1_auth["access_token"])

    reg = client.post(
        "/api/v1/worker/register",
        headers=w1_headers,
        json={
            "full_name": "Karan Plumber",
            "experience_years": 5,
            "service_area": "City Center, Gwalior",
            "service_radius_km": 5.0,
            "service_ids": [plumber_svc["id"]],
            "upi_id": "karan@oksbi",
            "latitude": 26.2140,
            "longitude": 78.1900,
        },
    )
    assert reg.status_code == 200
    worker_profile_id = reg.json()["worker_profile_id"]

    # Upload KYC doc
    kyc_resp = client.post(
        "/api/v1/worker/documents",
        headers=w1_headers,
        data={"doc_type": "aadhaar", "document_number_masked": "XXXX-XXXX-1234"},
        files={"file": ("aadhaar.png", b"\x89PNG\r\n\x1a\nfakeimg", "image/png")},
    )
    assert kyc_resp.status_code == 201

    # Unverified worker cannot go online
    online_fail = client.post("/api/v1/worker/availability", headers=w1_headers, json={"is_online": True})
    assert online_fail.status_code == 403

    # 4. Admin verifies worker
    admin_auth = _admin_login(client)
    admin_headers = _auth_header(admin_auth["access_token"])
    verify_w = client.post(
        f"/api/v1/admin/workers/{worker_profile_id}/verify",
        headers=admin_headers,
        json={"decision": "verified"},
    )
    assert verify_w.status_code == 200

    # Now worker goes online & updates location
    assert client.post("/api/v1/worker/availability", headers=w1_headers, json={"is_online": True}).status_code == 200
    assert (
        client.post(
            "/api/v1/worker/location",
            headers=w1_headers,
            json={"latitude": 26.2142, "longitude": 78.1905, "area_name": "City Center"},
        ).status_code
        == 200
    )

    # 5. Customer tests over-stock hardware validation failure
    over_stock_booking = client.post(
        "/api/v1/bookings",
        headers=cust_headers,
        json={
            "service_id": plumber_svc["id"],
            "address_id": addr_id,
            "service_lat": 26.2130,
            "service_lng": 78.1890,
            "problem_description": "Bathroom tap leaking continuously.",
            "customer_proposed_labour_price": 300,
            "materials": [{"product_id": tap_prod["id"], "quantity": initial_stock + 5}],
        },
    )
    assert over_stock_booking.status_code == 409

    # 6. Customer creates real booking with 1 tap material
    booking_resp = client.post(
        "/api/v1/bookings",
        headers=cust_headers,
        json={
            "service_id": plumber_svc["id"],
            "address_id": addr_id,
            "service_lat": 26.2130,
            "service_lng": 78.1890,
            "problem_description": "Need brass bib cock tap replacement in kitchen sink.",
            "written_instructions": "Ring doorbell twice.",
            "customer_proposed_labour_price": 300,
            "materials": [{"product_id": tap_prod["id"], "quantity": 1}],
        },
    )
    assert booking_resp.status_code == 201, booking_resp.text
    booking = booking_resp.json()
    booking_id = booking["id"]
    assert float(booking["material_total_amount"]) == float(tap_prod["selling_price"])

    # Stock decreased atomically by 1
    updated_prod = client.get(f"/api/v1/hardware/products/{tap_prod['id']}").json()
    assert updated_prod["available_stock"] == initial_stock - 1

    # 7. Upload photo and voice note; verify >15s voice note is rejected
    bad_voice = client.post(
        f"/api/v1/bookings/{booking_id}/voice-notes",
        headers=cust_headers,
        data={"duration_seconds": 18},
        files={"file": ("note.m4a", b"fakeaudio", "audio/m4a")},
    )
    assert bad_voice.status_code == 400

    good_voice = client.post(
        f"/api/v1/bookings/{booking_id}/voice-notes",
        headers=cust_headers,
        data={"duration_seconds": 12},
        files={"file": ("note.m4a", b"fakeaudio12s", "audio/m4a")},
    )
    assert good_voice.status_code == 201

    good_photo = client.post(
        f"/api/v1/bookings/{booking_id}/attachments",
        headers=cust_headers,
        data={"attachment_type": "problem_photo"},
        files={"file": ("tap.jpg", b"\xff\xd8\xff\xe0fakejpg", "image/jpeg")},
    )
    assert good_photo.status_code == 201

    # 8. Worker sees booking in radar & submits counter-offer
    radar = client.get("/api/v1/worker/radar", headers=w1_headers)
    assert radar.status_code == 200
    assert any(r["id"] == booking_id for r in radar.json())

    counter = client.post(
        f"/api/v1/worker/bookings/{booking_id}/counter-offer",
        headers=w1_headers,
        json={"offered_labour_price": 380, "message": "Includes sealing & pressure check"},
    )
    assert counter.status_code == 201
    offer_id = counter.json()["id"]

    # Customer accepts counter-offer -> status becomes material_pickup_pending
    accepted = client.post(f"/api/v1/bookings/{booking_id}/offers/{offer_id}/accept", headers=cust_headers)
    assert accepted.status_code == 200
    accepted_data = accepted.json()
    assert accepted_data["status"] == "material_pickup_pending"
    assert float(accepted_data["agreed_labour_price"]) == 380.0
    job_pin = accepted_data["job_pin"]
    assert job_pin and len(job_pin) == 4
    pickup_token_code = accepted_data["pickup_token"]["token_code"]

    # Second verified worker trying to accept the same booking is rejected (409)
    seed_w2 = _otp_login(client, "+919826299887", role="worker")
    w2_headers = _auth_header(seed_w2["access_token"])
    race_accept = client.post(f"/api/v1/worker/bookings/{booking_id}/accept", headers=w2_headers)
    assert race_accept.status_code == 409

    # Worker booking view MUST NOT expose job_pin
    worker_view = client.get(f"/api/v1/bookings/{booking_id}", headers=w1_headers).json()
    assert worker_view["job_pin"] is None

    # 9. Customer pays material + platform fee online via Razorpay with signature check
    rzp_order = client.post(
        "/api/v1/payments/razorpay/order",
        headers=cust_headers,
        json={
            "booking_id": booking_id,
            "components": ["material", "platform_fee"],
            "idempotency_key": f"idem-{booking_id}-online",
        },
    )
    assert rzp_order.status_code == 200
    order_id = rzp_order.json()["gateway_order_id"]

    # Idempotency replay returns same order
    rzp_replay = client.post(
        "/api/v1/payments/razorpay/order",
        headers=cust_headers,
        json={
            "booking_id": booking_id,
            "components": ["material", "platform_fee"],
            "idempotency_key": f"idem-{booking_id}-online",
        },
    )
    assert rzp_replay.json()["gateway_order_id"] == order_id

    # Tampered signature rejected
    bad_sig = client.post(
        "/api/v1/payments/razorpay/verify",
        headers=cust_headers,
        json={
            "booking_id": booking_id,
            "razorpay_order_id": order_id,
            "razorpay_payment_id": "pay_test_12345",
            "razorpay_signature": "tampered_bad_signature_value",
        },
    )
    assert bad_sig.status_code == 400

    # Compute genuine HMAC signature using server secret
    settings = get_settings()
    rzp_payment_id = "pay_test_998877"
    sig = hmac.new(
        settings.effective_razorpay_secret.encode("utf-8"),
        f"{order_id}|{rzp_payment_id}".encode("utf-8"),
        hashlib.sha256,
    ).hexdigest()

    good_sig = client.post(
        "/api/v1/payments/razorpay/verify",
        headers=cust_headers,
        json={
            "booking_id": booking_id,
            "razorpay_order_id": order_id,
            "razorpay_payment_id": rzp_payment_id,
            "razorpay_signature": sig,
        },
    )
    assert good_sig.status_code == 200
    assert good_sig.json()["summary"]["online_due_amount"] == 0.0

    # Webhook signature verification & duplicate event idempotency
    wh_payload = json.dumps(
        {
            "event_id": f"evt_{booking_id}",
            "event": "payment.captured",
            "payload": {"payment": {"entity": {"order_id": order_id, "id": rzp_payment_id}}},
        }
    ).encode("utf-8")
    wh_sig = hmac.new(
        settings.effective_razorpay_webhook_secret.encode("utf-8"),
        wh_payload,
        hashlib.sha256,
    ).hexdigest()
    wh1 = client.post(
        "/api/v1/payments/razorpay/webhook",
        content=wh_payload,
        headers={"X-Razorpay-Signature": wh_sig, "X-Razorpay-Event-Id": f"evt_{booking_id}"},
    )
    assert wh1.status_code == 200
    wh2 = client.post(
        "/api/v1/payments/razorpay/webhook",
        content=wh_payload,
        headers={"X-Razorpay-Signature": wh_sig, "X-Razorpay-Event-Id": f"evt_{booking_id}"},
    )
    assert wh2.json()["status"] == "duplicate_ignored"

    # 10. Worker pickup confirmation & Shop Staff verification
    assert (
        client.post(f"/api/v1/hardware/pickups/{pickup_token_code}/worker-confirm", headers=w1_headers).status_code
        == 200
    )
    # Worker cannot self-verify pickup
    assert (
        client.post(f"/api/v1/hardware/pickups/{pickup_token_code}/verify", headers=w1_headers).status_code == 403
    )

    staff_auth = _admin_login(client, email="hubstaff@workdo.in", password="Staff@Workdo2026")
    staff_headers = _auth_header(staff_auth["access_token"])
    pickup_verify = client.post(
        f"/api/v1/hardware/pickups/{pickup_token_code}/verify",
        headers=staff_headers,
    )
    assert pickup_verify.status_code == 200
    assert pickup_verify.json()["booking_status"] == "worker_on_the_way"

    # 11. Worker updates live location & arrives
    client.post(
        "/api/v1/worker/location",
        headers=w1_headers,
        json={"latitude": 26.2131, "longitude": 78.1891, "speed_kmh": 18.0},
    )
    assert client.post(f"/api/v1/worker/bookings/{booking_id}/arrive", headers=w1_headers).status_code == 200

    # 12. Wrong PIN fails, then correct PIN starts job
    wrong_pin = "0000" if job_pin != "0000" else "9999"
    assert (
        client.post(
            f"/api/v1/worker/bookings/{booking_id}/verify-pin",
            headers=w1_headers,
            json={"pin": wrong_pin},
        ).status_code
        == 400
    )
    ok_pin = client.post(
        f"/api/v1/worker/bookings/{booking_id}/verify-pin",
        headers=w1_headers,
        json={"pin": job_pin},
    )
    assert ok_pin.status_code == 200
    assert ok_pin.json()["status"] == "job_started"

    # 13. Worker requests additional material, customer approves
    pipe_prod = client.get("/api/v1/hardware/products", params={"category": "plumbing_accessories"}).json()[0]
    add_req = client.post(
        f"/api/v1/hardware/bookings/{booking_id}/additional-materials",
        headers=w1_headers,
        json={"items": [{"product_id": pipe_prod["id"], "quantity": 1}], "reason": "Need PTFE tape & solvent"},
    )
    assert add_req.status_code == 201
    req_id = add_req.json()["id"]

    approve_add = client.post(f"/api/v1/hardware/additional-materials/{req_id}/approve", headers=cust_headers)
    assert approve_add.status_code == 200

    # 14. Worker completes job with Direct UPI payment & customer leaves review
    comp = client.post(
        f"/api/v1/worker/bookings/{booking_id}/complete",
        headers=w1_headers,
        json={
            "completion_notes": "Tap installed, zero leak tested.",
            "labour_payment_method": "upi_direct",
            "labour_paid": True,
        },
    )
    assert comp.status_code == 200
    assert comp.json()["status"] == "job_completed"
    assert comp.json()["upi_link"].startswith("upi://pay?")

    rev = client.post(
        f"/api/v1/bookings/{booking_id}/reviews",
        headers=cust_headers,
        json={"rating": 5, "comment": "Prompt and clean plumbing work!"},
    )
    assert rev.status_code == 201

    # 15. Worker earnings & Admin analytics reflect completed flow
    earnings = client.get("/api/v1/worker/earnings", headers=w1_headers).json()
    assert earnings["total_completed_jobs"] >= 1
    assert earnings["upi_payments_total"] >= 380.0

    analytics = client.get("/api/v1/admin/analytics", headers=admin_headers).json()
    assert analytics["kpis"]["completed_bookings"] >= 1
    assert analytics["kpis"]["platform_revenue"] > 0


def test_websocket_realtime_connection(client):
    cust = _otp_login(client, "+919333333333", role="customer", full_name="WS Customer")
    with client.websocket_connect(f"/ws?token={cust['access_token']}") as ws:
        connected = ws.receive_json()
        assert connected["event"] == "ws.connected"
        ws.send_json({"type": "ping"})
        pong = ws.receive_json()
        assert pong["event"] == "pong"
