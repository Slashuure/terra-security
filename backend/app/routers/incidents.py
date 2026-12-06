import asyncio
import csv
import io
from datetime import datetime

from fastapi import (
    APIRouter,
    Depends,
    File,
    HTTPException,
    Query,
    Response,
    UploadFile,
    status,
)
from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from .. import firestore_store, storage
from ..database import get_db
from ..models import Camera, Incident, IncidentEvent, User, utcnow
from ..schemas import (
    IncidentAssign,
    IncidentCreate,
    IncidentEventOut,
    IncidentHistoryOut,
    IncidentImageOut,
    IncidentOut,
    IncidentStatusUpdate,
    IncidentSyncRequest,
)
from ..security import get_current_user, require_admin, require_roles
from ..ws import manager
from .notifications import notify_and_push

router = APIRouter(prefix="/incidents", tags=["incidents"])
operators = require_roles("admin", "operator")


def _get_incident(db: Session, incident_id: str) -> Incident:
    incident = db.get(Incident, incident_id)
    if incident is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Incident not found."
        )
    return incident


def _add_event(
    db: Session,
    incident: Incident,
    action: str,
    actor: str,
    detail: str = "",
) -> None:
    db.add(
        IncidentEvent(
            incident_id=incident.id,
            at=utcnow(),
            action=action,
            detail=detail,
            actor=actor,
            status=incident.status,
        )
    )


def _history_rows(
    db: Session, incidents: list[Incident]
) -> dict[str, list[IncidentEvent]]:
    if not incidents:
        return {}
    ids = [incident.id for incident in incidents]
    events = db.scalars(
        select(IncidentEvent)
        .where(IncidentEvent.incident_id.in_(ids))
        .order_by(IncidentEvent.at)
    ).all()
    grouped: dict[str, list[IncidentEvent]] = {}
    for event in events:
        grouped.setdefault(event.incident_id, []).append(event)
    return grouped


def _history_out(db: Session, incidents: list[Incident]) -> list[IncidentHistoryOut]:
    grouped = _history_rows(db, incidents)
    result: list[IncidentHistoryOut] = []
    for incident in incidents:
        data = IncidentOut.model_validate(incident).model_dump()
        data["events"] = [
            IncidentEventOut.model_validate(event)
            for event in grouped.get(incident.id, [])
        ]
        result.append(IncidentHistoryOut(**data))
    return result


def _mirror(db: Session, incident: Incident) -> None:
    """Queue a Firestore mirror write with the incident's whole timeline."""
    events = db.scalars(
        select(IncidentEvent).where(IncidentEvent.incident_id == incident.id)
    ).all()
    firestore_store.mirror_incident(incident, events)


def _filtered_query(
    search: str | None,
    category: str | None,
    severity: str | None,
    status_filter: str | None,
    date_from: datetime | None,
    date_to: datetime | None,
    client_only: bool,
):
    query = select(Incident)
    if client_only:
        query = query.where(Incident.client_id.is_not(None))
    if status_filter:
        query = query.where(Incident.status == status_filter)
    if severity:
        query = query.where(Incident.severity == severity)
    if category:
        query = query.where(Incident.category == category)
    if date_from is not None:
        query = query.where(Incident.created_at >= date_from)
    if date_to is not None:
        query = query.where(Incident.created_at <= date_to)
    needle = (search or "").strip().lower()
    if needle:
        like = f"%{needle}%"
        query = query.where(
            or_(
                func.lower(Incident.title).like(like),
                func.lower(Incident.description).like(like),
                func.lower(Incident.camera_name).like(like),
                func.lower(Incident.zone).like(like),
                func.lower(Incident.assigned_to).like(like),
                func.lower(func.coalesce(Incident.client_id, "")).like(like),
            )
        )
    return query


@router.get("", response_model=list[IncidentOut])
def list_incidents(
    status_filter: str | None = Query(default=None, alias="status"),
    severity: str | None = None,
    category: str | None = None,
    search: str | None = None,
    date_from: datetime | None = None,
    date_to: datetime | None = None,
    limit: int = Query(default=100, ge=1, le=500),
    _: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[IncidentOut]:
    query = _filtered_query(
        search, category, severity, status_filter, date_from, date_to, False
    )
    incidents = db.scalars(
        query.order_by(Incident.created_at.desc()).limit(limit)
    ).all()
    return [IncidentOut.model_validate(incident) for incident in incidents]


@router.get("/history", response_model=list[IncidentHistoryOut])
def incident_history(
    search: str | None = None,
    category: str | None = None,
    severity: str | None = None,
    status_filter: str | None = Query(default=None, alias="status"),
    date_from: datetime | None = None,
    date_to: datetime | None = None,
    limit: int = Query(default=200, ge=1, le=500),
    _: User = Depends(require_roles("admin", "operator", "viewer")),
    db: Session = Depends(get_db),
) -> list[IncidentHistoryOut]:
    """Searchable incident history with the complete update timeline."""
    query = _filtered_query(
        search, category, severity, status_filter, date_from, date_to, False
    )
    incidents = db.scalars(
        query.order_by(Incident.created_at.desc()).limit(limit)
    ).all()
    return _history_out(db, incidents)


@router.get("/export.csv")
def export_incidents_csv(
    search: str | None = None,
    category: str | None = None,
    severity: str | None = None,
    status_filter: str | None = Query(default=None, alias="status"),
    date_from: datetime | None = None,
    date_to: datetime | None = None,
    _: User = Depends(require_admin),
    db: Session = Depends(get_db),
) -> Response:
    query = _filtered_query(
        search, category, severity, status_filter, date_from, date_to, False
    )
    incidents = db.scalars(query.order_by(Incident.created_at.desc())).all()
    buffer = io.StringIO()
    writer = csv.writer(buffer)
    writer.writerow(
        [
            "Incident ID",
            "Category",
            "Description",
            "Camera ID",
            "Camera",
            "Location",
            "Floor",
            "Timestamp",
            "Severity",
            "Status",
            "Assigned operator",
            "Resolution notes",
            "Acknowledged at",
            "Resolved at",
            "Source",
            "Detection source",
            "Detected at",
            "Image URL",
        ]
    )
    for incident in incidents:
        writer.writerow(
            [
                incident.client_id or incident.id,
                incident.category,
                incident.title,
                incident.camera_id,
                incident.camera_name,
                incident.zone,
                incident.floor,
                incident.created_at.isoformat(),
                incident.severity,
                incident.status,
                incident.assigned_to,
                incident.resolution_notes,
                incident.acknowledged_at.isoformat()
                if incident.acknowledged_at
                else "",
                incident.resolved_at.isoformat() if incident.resolved_at else "",
                incident.source,
                incident.detection_source,
                incident.detected_at.isoformat() if incident.detected_at else "",
                incident.image_url,
            ]
        )
    return Response(
        content=buffer.getvalue(),
        media_type="text/csv",
        headers={
            "Content-Disposition": 'attachment; filename="terra-incidents.csv"'
        },
    )


@router.post("", response_model=IncidentOut, status_code=status.HTTP_201_CREATED)
async def create_incident(
    payload: IncidentCreate,
    current: User = Depends(operators),
    db: Session = Depends(get_db),
) -> IncidentOut:
    camera = db.get(Camera, payload.camera_id)
    if camera is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Camera not found."
        )
    incident = Incident(
        camera_id=camera.id,
        camera_name=camera.name,
        zone=camera.zone,
        floor=camera.floor,
        title=payload.title.strip(),
        category=payload.category.strip(),
        severity=payload.severity.strip(),
        description=payload.description.strip(),
        status="open",
        created_by=current.id,
        updated_at=utcnow(),
    )
    db.add(incident)
    db.flush()
    _add_event(db, incident, "Incident created", current.name, incident.title)
    db.commit()
    db.refresh(incident)

    await notify_and_push(
        db,
        title=f"{incident.severity.title()}: {incident.category}",
        body=(
            f"{incident.camera_name or incident.camera_id} - "
            f"{incident.zone or 'Unknown location'} - "
            f"{incident.created_at.isoformat(timespec='minutes')}"
        ),
        severity=incident.severity,
        incident_id=incident.client_id or incident.id,
        data={
            "category": incident.category,
            "location": incident.zone,
            "assigned_to": incident.assigned_to,
            "created_at": incident.created_at.isoformat(),
        },
    )
    await manager.broadcast(
        {
            "type": "incident.created",
            "incident_id": incident.id,
            "camera_id": incident.camera_id,
            "severity": incident.severity,
        }
    )
    _mirror(db, incident)
    return IncidentOut.model_validate(incident)


@router.post("/sync", response_model=list[IncidentOut])
async def sync_incidents(
    payload: IncidentSyncRequest,
    current: User = Depends(operators),
    db: Session = Depends(get_db),
) -> list[IncidentOut]:
    """Upsert the app's incident log (keyed by client_id) with its timeline.

    Idempotent: sending the same batch twice updates the same rows and
    replaces each incident's events instead of duplicating them.
    """
    saved: list[Incident] = []
    created_new: list[Incident] = []

    for item in payload.incidents:
        incident = db.scalar(
            select(Incident).where(Incident.client_id == item.client_id)
        )
        is_new = incident is None
        if incident is None:
            incident = Incident(
                client_id=item.client_id,
                created_by=current.id,
                created_at=item.created_at,
            )
            db.add(incident)

        incident.camera_id = item.camera_id
        incident.camera_name = item.camera_name
        incident.zone = item.zone
        incident.floor = item.floor
        incident.title = item.title
        incident.category = item.category
        incident.severity = item.severity
        incident.status = item.status
        incident.description = item.description
        incident.assigned_to = item.assigned_to
        incident.resolution_notes = item.resolution_notes
        incident.acknowledged_at = item.acknowledged_at
        incident.updated_at = item.updated_at or utcnow()
        incident.resolved_at = item.resolved_at
        db.flush()

        db.query(IncidentEvent).filter(
            IncidentEvent.incident_id == incident.id
        ).delete(synchronize_session=False)
        for event in item.events:
            db.add(
                IncidentEvent(
                    incident_id=incident.id,
                    at=event.at,
                    action=event.action,
                    detail=event.detail,
                    actor=event.actor,
                    status=event.status,
                )
            )
        saved.append(incident)
        if is_new and item.status == "open":
            created_new.append(incident)

    db.commit()
    for incident in saved:
        db.refresh(incident)
        _mirror(db, incident)

    for incident in created_new:
        await notify_and_push(
            db,
            title=f"{incident.severity.title()}: {incident.category}",
            body=(
                f"{incident.camera_name or incident.camera_id} - "
                f"{incident.zone or 'Unknown location'} - "
                f"{incident.created_at.isoformat(timespec='minutes')}"
            ),
            severity=incident.severity,
            incident_id=incident.client_id or incident.id,
        )
        await manager.broadcast(
            {
                "type": "incident.created",
                "incident_id": incident.id,
                "client_id": incident.client_id,
                "severity": incident.severity,
            }
        )

    return [IncidentOut.model_validate(incident) for incident in saved]


@router.patch("/{incident_id}/status", response_model=IncidentOut)
async def update_incident_status(
    incident_id: str,
    payload: IncidentStatusUpdate,
    current: User = Depends(operators),
    db: Session = Depends(get_db),
) -> IncidentOut:
    incident = _get_incident(db, incident_id)
    previous = incident.status
    incident.status = payload.status
    incident.updated_at = utcnow()
    if payload.status == "acknowledged" and incident.acknowledged_at is None:
        incident.acknowledged_at = utcnow()
    if payload.status == "resolved":
        incident.resolved_at = incident.resolved_at or utcnow()
        if payload.notes.strip():
            incident.resolution_notes = payload.notes.strip()
    else:
        incident.resolved_at = None
    if payload.notes.strip():
        suffix = f"\n\n[{current.name}] {payload.notes.strip()}"
        incident.description = f"{incident.description}{suffix}"
    _add_event(
        db,
        incident,
        f"Status: {previous} -> {payload.status}",
        current.name,
        payload.notes.strip(),
    )
    if payload.status == "resolved":
        incident.resolved_at = incident.resolved_at or utcnow()
    db.commit()
    db.refresh(incident)

    await notify_and_push(
        db,
        title=f"Incident {payload.status.replace('_', ' ')}",
        body=f"{incident.client_id or incident.id} {incident.camera_name}",
        severity="low" if payload.status == "resolved" else incident.severity,
        incident_id=incident.client_id or incident.id,
        data={
            "category": incident.category,
            "location": incident.zone,
            "assigned_to": incident.assigned_to,
            "status": incident.status,
        },
    )
    await manager.broadcast(
        {
            "type": "incident.updated",
            "incident_id": incident.id,
            "status": incident.status,
            "by": current.id,
        }
    )
    _mirror(db, incident)
    return IncidentOut.model_validate(incident)


@router.patch("/{incident_id}/assign", response_model=IncidentOut)
async def assign_incident(
    incident_id: str,
    payload: IncidentAssign,
    current: User = Depends(operators),
    db: Session = Depends(get_db),
) -> IncidentOut:
    incident = _get_incident(db, incident_id)
    incident.assigned_to = payload.assigned_to.strip()
    incident.updated_at = utcnow()
    _add_event(
        db,
        incident,
        "Assigned" if incident.assigned_to else "Unassigned",
        current.name,
        incident.assigned_to,
    )
    db.commit()
    db.refresh(incident)

    await notify_and_push(
        db,
        title="Incident assigned",
        body=(
            f"{incident.client_id or incident.id} "
            f"{incident.camera_name} assigned to "
            f"{incident.assigned_to or 'nobody'}"
        ),
        severity=incident.severity,
        incident_id=incident.client_id or incident.id,
        data={
            "category": incident.category,
            "location": incident.zone,
            "assigned_to": incident.assigned_to,
            "status": incident.status,
        },
    )
    await manager.broadcast(
        {
            "type": "incident.assigned",
            "incident_id": incident.id,
            "assigned_to": incident.assigned_to,
        }
    )
    _mirror(db, incident)
    return IncidentOut.model_validate(incident)


@router.post("/{incident_id}/image", response_model=IncidentImageOut)
async def upload_evidence(
    incident_id: str,
    file: UploadFile = File(...),
    current: User = Depends(require_admin),
    db: Session = Depends(get_db),
) -> IncidentImageOut:
    """Upload incident evidence to Firebase Storage (admins only)."""
    incident = _get_incident(db, incident_id)
    content_type = (file.content_type or "").lower()
    if content_type not in storage.ALLOWED_TYPES:
        raise HTTPException(
            status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            detail="Upload a JPEG, PNG or WebP image.",
        )
    data = await file.read()
    try:
        result = await asyncio.to_thread(
            storage.upload_incident_image, incident.id, data, content_type
        )
    except storage.StorageNotConfigured as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail=str(exc)
        ) from exc
    except ValueError as exc:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)
        ) from exc

    incident.image_path = str(result["image_path"])
    incident.image_url = str(result["image_url"])
    incident.updated_at = utcnow()
    _add_event(
        db, incident, "Evidence image attached", current.name, incident.image_path
    )
    db.commit()
    db.refresh(incident)
    _mirror(db, incident)
    return IncidentImageOut(incident_id=incident.id, **result)


@router.get("/{incident_id}/image-url", response_model=IncidentImageOut)
def evidence_url(
    incident_id: str,
    _: User = Depends(require_admin),
    db: Session = Depends(get_db),
) -> IncidentImageOut:
    """Refresh the short-lived signed URL for a stored evidence image."""
    incident = _get_incident(db, incident_id)
    if not incident.image_path:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="This incident has no evidence image.",
        )
    url = storage.signed_url_for_path(incident.image_path)
    if not url:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=(
                "Firebase Storage could not sign a URL for this image. Check "
                "the service-account key and bucket name."
            ),
        )
    incident.image_url = url
    db.commit()
    return IncidentImageOut(
        incident_id=incident.id,
        image_path=incident.image_path,
        image_url=url,
        expires_in_seconds=storage.SIGNED_URL_SECONDS,
    )
