import json
import secrets
from datetime import timezone

from fastapi import (
    APIRouter,
    Depends,
    File,
    Form,
    Header,
    HTTPException,
    Query,
    UploadFile,
    status,
)
from sqlalchemy import select
from sqlalchemy.orm import Session

from .. import firestore_store
from ..config import settings
from ..database import get_db
from ..detection import (
    DetectionUnavailable,
    model_available,
    run_detection,
    weights_available,
)
from ..models import AiEvent, Camera, Detection, Incident, IncidentEvent, User, utcnow
from ..schemas import AiDetectionIn, AiDetectionResult, AiEventOut, DetectionOut
from ..security import get_current_user, require_roles
from ..ws import manager
from .notifications import notify_and_push


router = APIRouter(prefix="/ai", tags=["ai"])
operators = require_roles("admin", "operator")
MAX_IMAGE_BYTES = 10 * 1024 * 1024

# Detection category from the external model -> incident category, title and
# severity. This is a mapping only; nothing here produces detections.
AI_CATEGORIES: dict[str, tuple[str, str, str]] = {
    "fire_smoke": ("fire", "Fire or smoke signature", "critical"),
    "intrusion": ("intrusion", "Intrusion detected", "high"),
    "suspicious_activity": ("suspicious", "Suspicious activity", "medium"),
    "violence": ("violence", "Violence detected", "critical"),
    "accident": ("accident", "Accident detected", "high"),
}


def _require_ingest_token(provided: str | None) -> None:
    configured = settings.ai_ingest_token.strip()
    if not configured:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=(
                "AI ingestion is disabled. Set AI_INGEST_TOKEN on the server "
                "before connecting a detection model."
            ),
        )
    if not provided or not secrets.compare_digest(provided, configured):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="The AI ingest token is missing or invalid.",
        )


@router.get("/health")
def ai_health(_: User = Depends(get_current_user)) -> dict:
    dependencies = model_available()
    weights = weights_available()
    available = dependencies and weights
    return {
        "status": "available" if available else "unavailable",
        "model": "yolo",
        "opencv": dependencies,
        "weights": "local" if weights else "download-on-first-use",
        "message": (
            "AI detection is ready."
            if available
            else (
                "Install the AI dependencies to enable detection."
                if not dependencies
                else "The weights will be downloaded on the first detection."
            )
        ),
    }


@router.get("/detections", response_model=list[DetectionOut])
def list_detections(
    limit: int = Query(default=50, ge=1, le=500),
    _: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[DetectionOut]:
    rows = db.scalars(
        select(Detection).order_by(Detection.created_at.desc()).limit(limit)
    ).all()
    return [DetectionOut.model_validate(row) for row in rows]


@router.post("/detect", response_model=list[DetectionOut])
async def detect(
    file: UploadFile = File(...),
    camera_id: str = Form(default=""),
    _: User = Depends(operators),
    db: Session = Depends(get_db),
) -> list[DetectionOut]:
    if file.content_type is not None and not file.content_type.startswith("image/"):
        raise HTTPException(
            status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            detail="Upload a JPEG or PNG image.",
        )
    image = await file.read()
    if len(image) == 0:
        raise HTTPException(status_code=400, detail="The uploaded image is empty.")
    if len(image) > MAX_IMAGE_BYTES:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail="Images must be 10 MB or smaller.",
        )

    try:
        raw = run_detection(image)
    except DetectionUnavailable as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail=str(exc)
        ) from exc

    saved: list[Detection] = []
    for item in raw:
        detection = Detection(
            camera_id=camera_id,
            label=item["label"],
            confidence=item["confidence"],
            bbox=item["bbox"],
        )
        db.add(detection)
        saved.append(detection)
    db.commit()
    for detection in saved:
        db.refresh(detection)
    return [DetectionOut.model_validate(detection) for detection in saved]


@router.get("/ingest/status")
def ingest_status(_: User = Depends(require_roles("admin"))) -> dict:
    """Honest readiness of the external-detection pipeline."""
    configured = bool(settings.ai_ingest_token.strip())
    return {
        "ingest_configured": configured,
        "min_confidence": settings.ai_min_confidence,
        "detection_running": False,
        "categories": list(AI_CATEGORIES.keys()),
        "message": (
            "The ingest API is ready for an external model. No camera stream is "
            "being analysed until that model is connected."
            if configured
            else (
                "AI ingestion is disabled: set AI_INGEST_TOKEN on the server. "
                "No detection is running."
            )
        ),
    }


@router.post(
    "/events",
    response_model=AiDetectionResult,
    status_code=status.HTTP_201_CREATED,
)
async def ingest_detection(
    payload: AiDetectionIn,
    x_ai_token: str | None = Header(default=None, alias="X-AI-Token"),
    db: Session = Depends(get_db),
) -> AiDetectionResult:
    """Accept one detection from a real external model and turn it into an incident.

    Authentication is a server-side shared secret (`X-AI-Token`), not a user
    session. Retries are safe: `event_id` is unique, so the same detection can
    never create two incidents.
    """
    _require_ingest_token(x_ai_token)

    existing = db.scalar(select(AiEvent).where(AiEvent.event_id == payload.event_id))
    if existing is not None:
        return AiDetectionResult(
            event_id=existing.event_id,
            accepted=existing.accepted,
            reason="duplicate: this event_id was already processed",
            incident_id=existing.incident_id,
        )

    camera = db.get(Camera, payload.camera_id)
    if camera is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=(
                f"Unknown camera '{payload.camera_id}'. Register the camera "
                "before sending detections for it."
            ),
        )

    image_url = payload.image_url.strip()
    if image_url and not image_url.startswith(("https://", "http://")):
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="image_url must be an http(s) URL.",
        )

    occurred = payload.occurred_at
    if occurred.tzinfo is None:
        occurred = occurred.replace(tzinfo=timezone.utc)
    occurred = occurred.astimezone(timezone.utc)

    category, label, severity = AI_CATEGORIES[payload.category]
    event = AiEvent(
        event_id=payload.event_id,
        camera_id=camera.id,
        category=payload.category,
        confidence=payload.confidence,
        occurred_at=occurred,
        source=payload.source.strip(),
        image_url=image_url,
        payload=json.dumps(payload.model_dump(mode="json")),
    )

    if payload.confidence < settings.ai_min_confidence:
        event.accepted = False
        event.reason = (
            f"Below the {settings.ai_min_confidence:.2f} confidence threshold."
        )
        db.add(event)
        db.commit()
        db.refresh(event)
        firestore_store.mirror_ai_event(event)
        return AiDetectionResult(
            event_id=event.event_id, accepted=False, reason=event.reason
        )

    incident = Incident(
        camera_id=camera.id,
        camera_name=camera.name,
        zone=payload.zone.strip() or camera.zone,
        floor=camera.floor,
        title=f"{label} at {camera.name}",
        category=category,
        severity=severity,
        status="open",
        description=(
            payload.notes.strip()
            or (
                f"Detected by {payload.source} with "
                f"{payload.confidence:.0%} confidence."
            )
        ),
        created_at=occurred,
        detected_at=occurred,
        updated_at=utcnow(),
        source="ai",
        detection_source=payload.source.strip(),
        image_url=image_url,
    )
    db.add(incident)
    db.flush()
    db.add(
        IncidentEvent(
            incident_id=incident.id,
            at=occurred,
            action="AI detection accepted",
            detail=(
                f"{payload.category} ({payload.confidence:.0%}) from "
                f"{payload.source}"
            ),
            actor=payload.source.strip(),
            status="open",
        )
    )
    event.accepted = True
    event.reason = "accepted"
    event.incident_id = incident.id
    db.add(event)
    db.commit()
    db.refresh(incident)
    db.refresh(event)

    location = incident.zone or camera.zone
    await notify_and_push(
        db,
        title=f"{severity.title()}: {label}",
        body=(
            f"{camera.name} - {location or 'Unknown location'} - "
            f"{occurred.isoformat(timespec='minutes')}"
        ),
        severity=severity,
        incident_id=incident.client_id or incident.id,
        data={
            "category": category,
            "location": location or "",
            "source": payload.source.strip(),
            "detected_at": occurred.isoformat(),
        },
    )
    events = db.scalars(
        select(IncidentEvent).where(IncidentEvent.incident_id == incident.id)
    ).all()
    firestore_store.mirror_incident(incident, events)
    firestore_store.mirror_ai_event(event)
    await manager.broadcast(
        {
            "type": "incident.created",
            "incident_id": incident.id,
            "camera_id": incident.camera_id,
            "severity": incident.severity,
            "source": "ai",
        }
    )
    return AiDetectionResult(
        event_id=event.event_id,
        accepted=True,
        reason="accepted",
        incident_id=incident.id,
        severity=severity,
    )


@router.get("/events", response_model=list[AiEventOut])
def list_ai_events(
    limit: int = Query(default=100, ge=1, le=500),
    _: User = Depends(require_roles("admin")),
    db: Session = Depends(get_db),
) -> list[AiEventOut]:
    rows = db.scalars(
        select(AiEvent).order_by(AiEvent.created_at.desc()).limit(limit)
    ).all()
    return [AiEventOut.model_validate(row) for row in rows]