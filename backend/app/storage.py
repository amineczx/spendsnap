"""Receipt images: validation of uploads and files on disk."""

import io
import uuid
import warnings
from pathlib import Path

from fastapi import HTTPException, UploadFile, status
from PIL import Image

from app.config import get_settings

# Pillow format -> file extension. MPO is what some phones send as JPEG.
FORMATS = {"JPEG": "jpg", "MPO": "jpg", "PNG": "png", "WEBP": "webp"}
MAX_PIXELS = 40_000_000


def read_image(upload: UploadFile) -> tuple[bytes, Image.Image, str]:
    """Read an uploaded receipt and check its real content, whatever its name says."""
    limit = get_settings().max_upload_bytes
    data = upload.file.read(limit + 1)
    if len(data) > limit:
        raise HTTPException(status.HTTP_413_CONTENT_TOO_LARGE, "Image trop lourde (5 Mo maximum)")
    unsupported = HTTPException(
        status.HTTP_415_UNSUPPORTED_MEDIA_TYPE, "Formats acceptés : JPG, PNG ou WebP"
    )
    try:
        with warnings.catch_warnings():
            warnings.simplefilter("error", Image.DecompressionBombWarning)
            image = Image.open(io.BytesIO(data))
            if image.format not in FORMATS:
                raise unsupported
            if image.width * image.height > MAX_PIXELS:
                raise HTTPException(status.HTTP_413_CONTENT_TOO_LARGE, "Image trop grande")
            image.load()
    except HTTPException:
        raise
    except Exception:  # truncated, corrupt or not an image at all
        raise unsupported
    return data, image, FORMATS[image.format]


def save_receipt(user_id: int, data: bytes, extension: str) -> str:
    relative = f"{user_id}/{uuid.uuid4().hex}.{extension}"
    path = receipt_path(relative)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    return relative


def receipt_path(relative: str) -> Path:
    return Path(get_settings().upload_dir) / relative


def delete_receipt(relative: str | None) -> None:
    if relative:
        receipt_path(relative).unlink(missing_ok=True)
