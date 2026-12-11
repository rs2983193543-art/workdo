from __future__ import annotations

import hashlib
import os
import time
import uuid
from pathlib import Path

import httpx
from fastapi import HTTPException, UploadFile, status

from app.core.config import get_settings


ALLOWED_IMAGE_MIME = {"image/jpeg", "image/jpg", "image/png", "image/webp"}
ALLOWED_AUDIO_MIME = {
    "audio/m4a",
    "audio/mp4",
    "audio/aac",
    "audio/mpeg",
    "audio/mp3",
    "audio/wav",
    "audio/ogg",
    "audio/webm",
}
ALLOWED_DOC_MIME = ALLOWED_IMAGE_MIME | {"application/pdf"}


async def save_upload_file(
    upload: UploadFile,
    *,
    folder: str,
    allowed_mime_types: set[str],
) -> dict[str, object]:
    settings = get_settings()
    content_type = (upload.content_type or "").lower().split(";")[0].strip()
    if content_type not in allowed_mime_types:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Unsupported file mime type '{content_type}'. Allowed: {sorted(allowed_mime_types)}",
        )

    data = await upload.read()
    max_bytes = settings.MAX_UPLOAD_SIZE_MB * 1024 * 1024
    if len(data) == 0:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Uploaded file is empty.")
    if len(data) > max_bytes:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail=f"File exceeds {settings.MAX_UPLOAD_SIZE_MB} MB limit.",
        )

    safe_ext = Path(upload.filename or "file").suffix.lower()[:10]
    if not safe_ext or not safe_ext.startswith("."):
        safe_ext = ".bin"
    safe_folder = folder.strip("/\\").replace("..", "")
    storage_key = f"{safe_folder}/{uuid.uuid4().hex}{safe_ext}"

    if settings.STORAGE_BACKEND == "cloudinary":
        if not (settings.CLOUDINARY_CLOUD_NAME and settings.CLOUDINARY_API_KEY and settings.CLOUDINARY_API_SECRET):
            raise HTTPException(
                status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
                detail="Cloudinary storage selected but credentials are not configured.",
            )
        timestamp = str(int(time.time()))
        params_to_sign = f"folder=workdo/{safe_folder}&timestamp={timestamp}{settings.CLOUDINARY_API_SECRET}"
        signature = hashlib.sha1(params_to_sign.encode("utf-8")).hexdigest()
        url = f"https://api.cloudinary.com/v1_1/{settings.CLOUDINARY_CLOUD_NAME}/auto/upload"
        async with httpx.AsyncClient(timeout=30.0) as client:
            resp = await client.post(
                url,
                data={
                    "api_key": settings.CLOUDINARY_API_KEY,
                    "timestamp": timestamp,
                    "folder": f"workdo/{safe_folder}",
                    "signature": signature,
                },
                files={"file": (upload.filename or f"upload{safe_ext}", data, content_type)},
            )
            if resp.status_code >= 400:
                raise HTTPException(status_code=502, detail="Cloudinary upload failed.")
            body = resp.json()
            return {
                "file_url": body["secure_url"],
                "storage_key": body["public_id"],
                "mime_type": content_type,
                "file_size_bytes": len(data),
            }

    # Local disk storage (default safe dev/docker shared volume; never stored in MySQL)
    base_dir = Path(settings.LOCAL_UPLOAD_DIR).resolve()
    target_path = (base_dir / storage_key).resolve()
    if not str(target_path).startswith(str(base_dir)):
        raise HTTPException(status_code=400, detail="Invalid upload path.")
    os.makedirs(target_path.parent, exist_ok=True)
    target_path.write_bytes(data)

    return {
        "file_url": f"/uploads/{storage_key}",
        "storage_key": storage_key,
        "mime_type": content_type,
        "file_size_bytes": len(data),
    }
