"""Firebase Cloud Messaging delivery, server-side only.

The Flutter client never sees the service account. When no service account is
configured, `push_status()` says so and `send_push()` reports zero sent instead
of pretending a notification was delivered.

Configuration (server environment / backend/.env):

    FCM_PROJECT_ID=my-terra-project
    FCM_SERVICE_ACCOUNT_FILE=/run/secrets/firebase-service-account.json

The JSON file is the Firebase console service account key. Keep it outside the
repository and readable only by the API process.
"""

from __future__ import annotations

import asyncio
import json
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

from jose import jwt as jose_jwt

from .config import settings

FCM_SCOPE = "https://www.googleapis.com/auth/firebase.messaging"
TOKEN_URL = "https://oauth2.googleapis.com/token"
_SEND_URL = "https://fcm.googleapis.com/v1/projects/{project}/messages:send"


class PushNotConfigured(RuntimeError):
    pass


def _service_account() -> dict | None:
    raw_json = settings.firebase_credentials_json.strip()
    if raw_json:
        try:
            data = json.loads(raw_json)
        except ValueError:
            return None
        if not isinstance(data, dict):
            return None
        if not data.get("client_email") or not data.get("private_key"):
            return None
        return data

    path = (
        settings.fcm_service_account_file.strip()
        or settings.firebase_credentials_file.strip()
    )
    if not path:
        return None
    file = Path(path)
    if not file.is_file():
        return None
    try:
        data = json.loads(file.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    if not isinstance(data, dict):
        return None
    if not data.get("client_email") or not data.get("private_key"):
        return None
    return data


def push_status() -> dict:
    account = _service_account()
    project = settings.fcm_project_id.strip() or (
        str(account.get("project_id", "")) if account else ""
    )
    if (
        not settings.fcm_service_account_file.strip()
        and not settings.firebase_credentials_file.strip()
        and not settings.firebase_credentials_json.strip()
    ):
        return {
            "provider": "fcm",
            "configured": False,
            "reason": (
                "No Firebase service account is set on the server "
                "(FIREBASE_CREDENTIALS_FILE). In-app and browser "
                "notifications still work; device push does not."
            ),
        }
    if account is None:
        return {
            "provider": "fcm",
            "configured": False,
            "reason": (
                "The service account file is missing or unreadable. Check "
                "FIREBASE_CREDENTIALS_FILE on the server."
            ),
        }
    if not project:
        return {
            "provider": "fcm",
            "configured": False,
            "reason": "FCM_PROJECT_ID is not set and the key has no project_id.",
        }
    return {
        "provider": "fcm",
        "configured": True,
        "reason": f"Firebase Cloud Messaging project {project} is configured.",
    }


def _access_token(account: dict) -> str:
    now = int(time.time())
    assertion = jose_jwt.encode(
        {
            "iss": account["client_email"],
            "scope": FCM_SCOPE,
            "aud": TOKEN_URL,
            "iat": now,
            "exp": now + 3600,
        },
        account["private_key"],
        algorithm="RS256",
    )
    body = urllib.parse.urlencode(
        {
            "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
            "assertion": assertion,
        }
    ).encode("utf-8")
    request = urllib.request.Request(
        TOKEN_URL,
        data=body,
        headers={"Content-Type": "application/x-www-form-urlencoded"},
        method="POST",
    )
    with urllib.request.urlopen(request, timeout=15) as response:
        payload = json.loads(response.read().decode("utf-8"))
    token = payload.get("access_token")
    if not token:
        raise PushNotConfigured("Google did not return an access token.")
    return str(token)


def _send_sync(
    tokens: list[str],
    title: str,
    body: str,
    data: dict[str, str],
) -> dict:
    account = _service_account()
    if account is None:
        raise PushNotConfigured(push_status()["reason"])
    project = settings.fcm_project_id.strip() or str(account.get("project_id", ""))
    if not project:
        raise PushNotConfigured("No Firebase project id is configured.")

    access = _access_token(account)
    url = _SEND_URL.format(project=project)
    sent = 0
    failed = 0
    reasons: list[str] = []

    for token in tokens:
        message = {
            "message": {
                "token": token,
                "notification": {"title": title, "body": body},
                "data": {key: str(value) for key, value in data.items()},
                "android": {"priority": "high"},
            }
        }
        request = urllib.request.Request(
            url,
            data=json.dumps(message).encode("utf-8"),
            headers={
                "Authorization": f"Bearer {access}",
                "Content-Type": "application/json; charset=utf-8",
            },
            method="POST",
        )
        try:
            with urllib.request.urlopen(request, timeout=15) as response:
                response.read()
            sent += 1
        except urllib.error.HTTPError as exc:
            failed += 1
            reasons.append(f"{exc.code}: {exc.reason}")
        except (urllib.error.URLError, TimeoutError, OSError) as exc:
            failed += 1
            reasons.append(str(exc))

    return {
        "sent": sent,
        "failed": failed,
        "configured": True,
        "detail": (
            f"FCM accepted {sent} of {sent + failed} messages."
            if sent + failed
            else "No device tokens are registered."
        )
        + (f" First failure: {reasons[0]}" if reasons else ""),
    }


async def send_push(
    tokens: list[str],
    title: str,
    body: str,
    data: dict[str, str] | None = None,
) -> dict:
    """Send one notification to each token. Never raises for delivery errors."""
    if not tokens:
        return {
            "sent": 0,
            "failed": 0,
            "configured": push_status()["configured"],
            "detail": "No device tokens are registered.",
        }
    try:
        return await asyncio.to_thread(
            _send_sync, tokens, title, body, data or {}
        )
    except PushNotConfigured as exc:
        return {
            "sent": 0,
            "failed": 0,
            "configured": False,
            "detail": str(exc),
        }
    except Exception as exc:  # network / auth failures must not break the API
        return {
            "sent": 0,
            "failed": len(tokens),
            "configured": True,
            "detail": f"Push delivery failed: {exc}",
        }
