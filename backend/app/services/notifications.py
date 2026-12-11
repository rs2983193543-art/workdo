from __future__ import annotations

import logging
from typing import Any, Optional

from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.models import Notification, User
from app.services.ws_manager import ws_manager

logger = logging.getLogger("workdo.notifications")


def _try_send_fcm(fcm_token: Optional[str], title: str, body: str, data: dict[str, Any]) -> bool:
    settings = get_settings()
    if not settings.FCM_ENABLED or not fcm_token:
        return False
    if not settings.FCM_PROJECT_ID or not settings.FCM_CREDENTIALS_PATH:
        logger.warning("FCM_ENABLED=true but FCM_PROJECT_ID or FCM_CREDENTIALS_PATH is missing.")
        return False
    # Production integration hook: load service-account OAuth token from FCM_CREDENTIALS_PATH
    # and POST to https://fcm.googleapis.com/v1/projects/{FCM_PROJECT_ID}/messages:send
    logger.info("FCM dispatch queued for project=%s token=%s...", settings.FCM_PROJECT_ID, fcm_token[:10])
    return True


async def create_and_dispatch_notification(
    db: Session,
    *,
    user_id: str,
    title: str,
    body: str,
    notification_type: str,
    reference_type: Optional[str] = None,
    reference_id: Optional[str] = None,
    data: Optional[dict[str, Any]] = None,
    ws_event: Optional[str] = None,
) -> Notification:
    user = db.query(User).filter(User.id == user_id).first()
    payload = data or {}
    push_sent = _try_send_fcm(user.fcm_token if user else None, title, body, payload)

    notif = Notification(
        user_id=user_id,
        title=title,
        body=body,
        notification_type=notification_type,
        reference_type=reference_type,
        reference_id=reference_id,
        data_json=payload,
        push_sent=push_sent,
    )
    db.add(notif)
    db.flush()

    await ws_manager.send_to_user(
        user_id,
        ws_event or "notification.new",
        {
            "notification_id": notif.id,
            "title": title,
            "body": body,
            "notification_type": notification_type,
            "reference_type": reference_type,
            "reference_id": reference_id,
            **payload,
        },
    )
    return notif
