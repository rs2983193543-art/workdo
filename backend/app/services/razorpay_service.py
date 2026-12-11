from __future__ import annotations

import secrets
from decimal import Decimal
from typing import Any

import httpx
from fastapi import HTTPException, status

from app.core.config import get_settings


async def create_razorpay_order(
    *,
    amount_inr: Decimal,
    receipt: str,
    notes: dict[str, Any],
) -> dict[str, Any]:
    """Create a Razorpay order via live API when credentials are present, or test/sandbox order otherwise."""
    settings = get_settings()
    amount_paise = int((amount_inr * 100).quantize(Decimal("1")))
    if amount_paise <= 0:
        raise HTTPException(status_code=400, detail="Order amount must be greater than zero.")

    if settings.RAZORPAY_KEY_ID and settings.RAZORPAY_KEY_SECRET:
        async with httpx.AsyncClient(timeout=20.0) as client:
            resp = await client.post(
                "https://api.razorpay.com/v1/orders",
                auth=(settings.RAZORPAY_KEY_ID, settings.RAZORPAY_KEY_SECRET),
                json={
                    "amount": amount_paise,
                    "currency": "INR",
                    "receipt": receipt[:40],
                    "notes": notes,
                },
            )
            if resp.status_code >= 400:
                raise HTTPException(
                    status_code=status.HTTP_502_BAD_GATEWAY,
                    detail=f"Razorpay order creation failed: {resp.text}",
                )
            data = resp.json()
            data["sandbox_mode"] = False
            data["key_id"] = settings.RAZORPAY_KEY_ID
            return data

    if not settings.PAYMENT_SANDBOX_MODE:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Razorpay credentials are not configured and sandbox mode is disabled.",
        )

    order_id = f"order_sandbox_{secrets.token_hex(8)}"
    return {
        "id": order_id,
        "entity": "order",
        "amount": amount_paise,
        "currency": "INR",
        "receipt": receipt[:40],
        "status": "created",
        "sandbox_mode": True,
        "key_id": settings.effective_razorpay_key_id,
    }


def build_upi_deep_link(
    *,
    payee_vpa: str,
    payee_name: str,
    amount_inr: Decimal,
    transaction_ref: str,
    note: str,
) -> str:
    from urllib.parse import quote

    return (
        f"upi://pay?pa={quote(payee_vpa)}&pn={quote(payee_name)}"
        f"&am={amount_inr:.2f}&cu=INR&tn={quote(note)}&tr={quote(transaction_ref)}"
    )
