from __future__ import annotations

import jwt
from fastapi import APIRouter, Query, WebSocket, WebSocketDisconnect

from app.core.security import decode_access_token
from app.services.ws_manager import ws_manager

router = APIRouter(tags=["WebSocket Real-Time"])


@router.websocket("/ws")
async def websocket_endpoint(websocket: WebSocket, token: str = Query(...)):
    try:
        payload = decode_access_token(token)
        user_id = payload["sub"]
    except (jwt.InvalidTokenError, KeyError):
        await websocket.close(code=4401)
        return

    await ws_manager.connect(user_id, websocket)
    await ws_manager.send_to_user(user_id, "ws.connected", {"user_id": user_id})

    try:
        while True:
            msg = await websocket.receive_json()
            msg_type = msg.get("type")
            if msg_type == "ping":
                await websocket.send_json({"event": "pong", "data": {}})
            elif msg_type == "subscribe_booking" and msg.get("booking_id"):
                ws_manager.subscribe_booking(user_id, str(msg["booking_id"]))
                await websocket.send_json(
                    {"event": "ws.subscribed", "data": {"booking_id": str(msg["booking_id"])}}
                )
    except WebSocketDisconnect:
        ws_manager.disconnect(user_id, websocket)
    except Exception:
        ws_manager.disconnect(user_id, websocket)
