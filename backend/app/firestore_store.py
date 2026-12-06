"""Cloud Firestore mirror of the operational Postgres records.

The API remains the only writer: clients never write Firestore directly, so
the security rules can deny all client writes. Every document is keyed by the
same id the API uses, which lets the Android app read the shared cloud copy
while the web console keeps using the API.

Writes are best effort. A Firestore outage is logged and reported through the
Firebase status endpoint; it never fails the API request that triggered it.
"""

from __future__ import annotations

import logging
import threading
from datetime import datetime, timezone
from typing import Any, Iterable

from . import firebase

log = logging.getLogger("terra.firestore")

INCIDENTS = "incidents"
CAMERAS = "cameras"
CONTACTS = "emergency_contacts"
TEAM = "security_team"
NOTIFICATIONS = "notifications"
ADMINS = "admins"
AI_EVENTS = "ai_events"


def _iso(value: datetime | None) -> str | None:
    if value is None:
        return None
    if value.tzinfo is None:
        value = value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc).isoformat()


def _write(collection: str, document_id: str, data: dict[str, Any]) -> bool:
    client = firebase.firestore_client()
    if client is None:
        return False
    try:
        client.collection(collection).document(document_id).set(data, merge=True)
        return True
    except Exception as exc:
        log.warning("Firestore write failed for %s/%s: %s", collection, document_id, exc)
        return False


def _background(function: Any, *args: Any) -> None:
    thread = threading.Thread(target=function, args=args, daemon=True)
    thread.start()


def incident_data(incident: Any, events: Iterable[Any] = ()) -> dict[str, Any]:
    timeline = sorted(events, key=lambda event: event.at)
    return {
        "incident_id": incident.client_id or incident.id,
        "record_id": incident.id,
        "type": incident.category,
        "title": incident.title,
        "severity": incident.severity,
        "status": incident.status,
        "camera_id": incident.camera_id,
        "camera_name": incident.camera_name,
        "location": incident.zone,
        "floor": incident.floor,
        "description": incident.description,
        "image_url": incident.image_url,
        "image_path": incident.image_path,
        "date_time": _iso(incident.created_at),
        "detected_at": _iso(incident.detected_at),
        "acknowledged_at": _iso(incident.acknowledged_at),
        "updated_at": _iso(incident.updated_at),
        "resolved_at": _iso(incident.resolved_at),
        "assigned_to": incident.assigned_to,
        "resolution_notes": incident.resolution_notes,
        "source": incident.source,
        "detection_source": incident.detection_source,
        "response_timeline": [
            {
                "at": _iso(event.at),
                "action": event.action,
                "detail": event.detail,
                "actor": event.actor,
                "status": event.status,
            }
            for event in timeline
        ],
    }


def camera_data(camera: Any) -> dict[str, Any]:
    return {
        "camera_id": camera.id,
        "name": camera.name,
        "location": camera.zone,
        "floor": camera.floor,
        "status": camera.status,
        "resolution": camera.resolution,
        "last_update": _iso(camera.last_frame_at),
    }


def contact_data(record: Any) -> dict[str, Any]:
    return {
        "contact_id": record.id,
        "service_name": record.name,
        "phone_number": record.number,
        "service": record.service,
        "note": record.note,
        "sort_order": record.sort_order,
        "updated_at": _iso(record.updated_at),
    }


def member_data(user: Any, tokens: Iterable[str] = ()) -> dict[str, Any]:
    return {
        "member_id": user.id,
        "name": user.name,
        "initials": user.initials,
        "phone": user.phone,
        "role": user.role,
        "availability": user.availability,
        "active": user.active,
        "email": user.email,
        "notification_tokens": [token for token in tokens if token],
        "updated_at": _iso(datetime.now(timezone.utc)),
    }


def notification_data(record: Any) -> dict[str, Any]:
    return {
        "notification_id": record.id,
        "recipient": record.recipient,
        "message": record.body,
        "title": record.title,
        "incident_id": record.incident_id,
        "severity": record.severity,
        "kind": record.kind,
        "created_at": _iso(record.created_at),
        "read": record.read,
    }


def mirror_incident(incident: Any, events: Iterable[Any] = ()) -> None:
    data = incident_data(incident, events)
    _background(_write, INCIDENTS, str(data["incident_id"]), data)


def mirror_camera(camera: Any) -> None:
    data = camera_data(camera)
    _background(_write, CAMERAS, str(camera.id), data)


def mirror_contacts(records: Iterable[Any]) -> None:
    payload = [contact_data(record) for record in records]
    for data in payload:
        _background(_write, CONTACTS, str(data["contact_id"]), data)


def delete_contact(contact_id: str) -> None:
    def _delete() -> None:
        client = firebase.firestore_client()
        if client is None:
            return
        try:
            client.collection(CONTACTS).document(contact_id).delete()
        except Exception as exc:
            log.warning("Firestore delete failed for %s: %s", contact_id, exc)

    _background(_delete)


def mirror_member(user: Any, tokens: Iterable[str] = ()) -> None:
    data = member_data(user, tokens)
    _background(_write, TEAM, str(user.id), data)


def mirror_admin(user: Any) -> None:
    data = {
        "admin_id": user.id,
        "email": user.email,
        "name": user.name,
        "role": user.role,
        "active": user.active,
        "firebase_uid": user.firebase_uid or "",
        "updated_at": _iso(datetime.now(timezone.utc)),
    }
    _background(_write, ADMINS, str(user.id), data)


def mirror_notification(record: Any) -> None:
    data = notification_data(record)
    _background(_write, NOTIFICATIONS, str(record.id), data)


def mirror_ai_event(event: Any) -> None:
    data = {
        "event_id": event.event_id,
        "camera_id": event.camera_id,
        "category": event.category,
        "confidence": event.confidence,
        "occurred_at": _iso(event.occurred_at),
        "accepted": event.accepted,
        "reason": event.reason,
        "incident_id": event.incident_id,
        "source": event.source,
        "image_url": event.image_url,
        "created_at": _iso(event.created_at),
    }
    _background(_write, AI_EVENTS, str(event.event_id), data)


def save_incident_now(incident: Any, events: Iterable[Any] = ()) -> bool:
    data = incident_data(incident, events)
    return _write(INCIDENTS, str(data["incident_id"]), data)


def sync_all(db: Any) -> dict[str, Any]:
    """Backfill every shared collection. Used by POST /firebase/sync."""
    from .models import (
        Camera,
        DeviceToken,
        EmergencyContactRecord,
        Incident,
        IncidentEvent,
        NotificationRecord,
        User,
    )

    if not firebase.configured():
        return {"configured": False, "reason": firebase.reason()}

    counts: dict[str, int] = {
        CAMERAS: 0,
        INCIDENTS: 0,
        CONTACTS: 0,
        TEAM: 0,
        NOTIFICATIONS: 0,
        ADMINS: 0,
    }
    failed = 0

    for camera in db.query(Camera).all():
        if _write(CAMERAS, str(camera.id), camera_data(camera)):
            counts[CAMERAS] += 1
        else:
            failed += 1

    events_by_incident: dict[str, list[IncidentEvent]] = {}
    for event in db.query(IncidentEvent).all():
        events_by_incident.setdefault(event.incident_id, []).append(event)

    for incident in db.query(Incident).all():
        data = incident_data(incident, events_by_incident.get(incident.id, ()))
        if _write(INCIDENTS, str(data["incident_id"]), data):
            counts[INCIDENTS] += 1
        else:
            failed += 1

    for record in db.query(EmergencyContactRecord).all():
        if _write(CONTACTS, str(record.id), contact_data(record)):
            counts[CONTACTS] += 1
        else:
            failed += 1

    tokens_by_user: dict[str, list[str]] = {}
    for device in db.query(DeviceToken).all():
        tokens_by_user.setdefault(device.user_id, []).append(device.token)

    for user in db.query(User).all():
        if user.role == "admin":
            if _write(ADMINS, str(user.id), {
                "admin_id": user.id,
                "email": user.email,
                "name": user.name,
                "role": user.role,
                "active": user.active,
                "firebase_uid": user.firebase_uid or "",
            }):
                counts[ADMINS] += 1
            else:
                failed += 1
        else:
            data = member_data(user, tokens_by_user.get(user.id, ()))
            if _write(TEAM, str(user.id), data):
                counts[TEAM] += 1
            else:
                failed += 1

    for record in db.query(NotificationRecord).all():
        if _write(NOTIFICATIONS, str(record.id), notification_data(record)):
            counts[NOTIFICATIONS] += 1
        else:
            failed += 1

    return {
        "configured": True,
        "project_id": firebase.project_id(),
        "counts": counts,
        "failed": failed,
    }
