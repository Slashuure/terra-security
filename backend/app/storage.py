"""Firebase Storage for incident evidence.

Only the API uploads objects; buckets never need public write access. Images
stay private and the API hands out a short-lived signed URL that the console
or the Android app can display. If the credential cannot sign URLs (for
example pure application-default credentials without a private key), the
object is still stored and the API reports an empty URL rather than a broken
one.
"""

from __future__ import annotations

from datetime import timedelta
from typing import Any
from uuid import uuid4

from . import firebase

ALLOWED_TYPES = {
    "image/jpeg": ".jpg",
    "image/jpg": ".jpg",
    "image/png": ".png",
    "image/webp": ".webp",
}
MAX_IMAGE_BYTES = 8 * 1024 * 1024
SIGNED_URL_SECONDS = 7 * 24 * 60 * 60


class StorageNotConfigured(RuntimeError):
    pass


def _signed_url(blob: Any) -> str:
    try:
        return str(
            blob.generate_signed_url(
                expiration=timedelta(seconds=SIGNED_URL_SECONDS),
                method="GET",
            )
        )
    except Exception:
        return ""


def signed_url_for_path(path: str) -> str:
    if not path:
        return ""
    bucket = firebase.storage_bucket()
    if bucket is None:
        return ""
    return _signed_url(bucket.blob(path))


def upload_incident_image(
    incident_id: str, content: bytes, content_type: str
) -> dict[str, Any]:
    if not firebase.configured():
        raise StorageNotConfigured(firebase.reason())
    suffix = ALLOWED_TYPES.get(content_type.lower())
    if suffix is None:
        raise ValueError("Upload a JPEG, PNG or WebP image.")
    if not content:
        raise ValueError("The uploaded image is empty.")
    if len(content) > MAX_IMAGE_BYTES:
        raise ValueError("Images must be 8 MB or smaller.")

    bucket = firebase.storage_bucket()
    if bucket is None:
        raise StorageNotConfigured(
            "Firebase Storage is not reachable. Check "
            "FIREBASE_STORAGE_BUCKET and that the bucket exists in the project."
        )

    path = f"incidents/{incident_id}/{uuid4().hex}{suffix}"
    blob = bucket.blob(path)
    blob.upload_from_string(content, content_type=content_type)
    url = _signed_url(blob)
    return {
        "image_path": path,
        "image_url": url,
        "expires_in_seconds": SIGNED_URL_SECONDS if url else 0,
    }
