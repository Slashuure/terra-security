"""Firebase Admin SDK bootstrap.

One Firebase project is shared by the web console, the Android app and this
API. The service account is read from the server environment (file or raw
JSON) and is never sent to a client.

Nothing here crashes the API when Firebase is missing: `configured()` explains
what is absent, and the callers report that instead of pretending a write or a
push succeeded.
"""

from __future__ import annotations

import json
import logging
import threading
from pathlib import Path
from typing import Any

from .config import settings

log = logging.getLogger("terra.firebase")

_lock = threading.Lock()
_initialised = False
_app: Any = None
_error: str | None = None


def _service_account() -> dict[str, Any] | None:
    raw = settings.firebase_credentials_json.strip()
    if raw:
        data = json.loads(raw)
        if not isinstance(data, dict):
            raise ValueError("FIREBASE_CREDENTIALS_JSON must be a JSON object.")
        return data

    path = (
        settings.firebase_credentials_file.strip()
        or settings.fcm_service_account_file.strip()
    )
    if not path:
        return None
    file = Path(path)
    if not file.is_file():
        raise FileNotFoundError(f"Firebase credentials file not found: {path}")
    data = json.loads(file.read_text(encoding="utf-8"))
    if not isinstance(data, dict):
        raise ValueError("The Firebase credentials file is not a JSON object.")
    return data


def _initialize() -> None:
    global _initialised, _app, _error
    with _lock:
        if _initialised:
            return
        _initialised = True
        try:
            import firebase_admin
            from firebase_admin import credentials
        except ImportError:
            _error = (
                "firebase-admin is not installed. Run "
                "`pip install -r backend/requirements.txt`."
            )
            return
        try:
            _app = firebase_admin.get_app()
            _error = None
            return
        except ValueError:
            pass
        try:
            account = _service_account()
            credential = (
                credentials.Certificate(account)
                if account is not None
                else credentials.ApplicationDefault()
            )
            options: dict[str, Any] = {}
            project = settings.firebase_project_id.strip()
            if project:
                options["projectId"] = project
            bucket = settings.firebase_storage_bucket.strip()
            if bucket:
                options["storageBucket"] = bucket
            _app = firebase_admin.initialize_app(credential, options or None)
            _error = None
            log.info(
                "Firebase Admin ready for project %s",
                project or "(taken from credentials)",
            )
        except Exception as exc:  # bad credentials must not stop the API
            _app = None
            _error = f"Firebase Admin could not start: {exc}"
            log.warning("%s", _error)


def app() -> Any:
    _initialize()
    return _app


def configured() -> bool:
    return app() is not None


def reason() -> str:
    _initialize()
    if _app is not None:
        return "Firebase Admin is configured."
    return _error or (
        "Firebase is not configured. Set FIREBASE_CREDENTIALS_FILE (the "
        "service-account JSON) and FIREBASE_PROJECT_ID on the server."
    )


def project_id() -> str:
    explicit = settings.firebase_project_id.strip()
    if explicit:
        return explicit
    current = app()
    if current is None:
        return ""
    return str(getattr(current, "project_id", "") or "")


def storage_bucket_name() -> str:
    explicit = settings.firebase_storage_bucket.strip()
    if explicit:
        return explicit
    current = app()
    if current is not None:
        configured_bucket = str(
            getattr(current, "options", {}).get("storageBucket", "") or ""
        )
        if configured_bucket:
            return configured_bucket
    project = project_id()
    # The current Firebase console default; older projects use appspot.com.
    return f"{project}.firebasestorage.app" if project else ""


def firestore_client() -> Any:
    if not configured():
        return None
    from firebase_admin import firestore

    try:
        return firestore.client()
    except Exception as exc:
        log.warning("Firestore client unavailable: %s", exc)
        return None


def storage_bucket() -> Any:
    if not configured():
        return None
    from firebase_admin import storage as fb_storage

    name = settings.firebase_storage_bucket.strip()
    try:
        return fb_storage.bucket(name) if name else fb_storage.bucket()
    except Exception as exc:
        log.warning("Storage bucket unavailable: %s", exc)
        return None


def verify_id_token(token: str) -> dict[str, Any]:
    """Verify a Firebase Authentication ID token. Raises on an invalid token."""
    if not configured():
        raise RuntimeError(reason())
    from firebase_admin import auth as fb_auth

    return fb_auth.verify_id_token(token, check_revoked=False)
