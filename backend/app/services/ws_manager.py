from __future__ import annotations

import asyncio
from collections import defaultdict
from typing import Any

from fastapi import WebSocket


class ConnectionManager:
    """Manages active WebSocket sessions keyed by user_id and booking room."""

    def __init__(self) -> None:
        self._user_sockets: dict[str, set[WebSocket]] = defaultdict(set)
        self._booking_watchers: dict[str, set[str]] = defaultdict(set)

    async def connect(self, user_id: str, websocket: WebSocket) -> None:
        await websocket.accept()
        self._user_sockets[user_id].add(websocket)

    def disconnect(self, user_id: str, websocket: WebSocket) -> None:
        sockets = self._user_sockets.get(user_id)
        if sockets and websocket in sockets:
            sockets.remove(websocket)
        if sockets is not None and len(sockets) == 0:
            self._user_sockets.pop(user_id, None)

    def subscribe_booking(self, user_id: str, booking_id: str) -> None:
        self._booking_watchers[booking_id].add(user_id)

    async def send_to_user(self, user_id: str, event: str, payload: dict[str, Any]) -> None:
        sockets = list(self._user_sockets.get(user_id, ()))
        if not sockets:
            return
        message = {"event": event, "data": payload}
        stale: list[WebSocket] = []
        for ws in sockets:
            try:
                await ws.send_json(message)
            except Exception:
                stale.append(ws)
        for ws in stale:
            self.disconnect(user_id, ws)

    async def send_to_users(self, user_ids: list[str], event: str, payload: dict[str, Any]) -> None:
        if not user_ids:
            return
        await asyncio.gather(
            *(self.send_to_user(uid, event, payload) for uid in set(user_ids)),
            return_exceptions=True,
        )

    async def broadcast_booking_event(self, booking_id: str, user_ids: list[str], event: str, payload: dict[str, Any]) -> None:
        targets = set(user_ids) | self._booking_watchers.get(booking_id, set())
        await self.send_to_users(list(targets), event, payload)


ws_manager = ConnectionManager()
