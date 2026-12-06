from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Alert, Camera, User, utcnow
from ..schemas import AlertCreate, AlertOut, AlertResolve
from ..security import get_current_user, require_roles
from ..ws import manager


router = APIRouter(prefix="/alerts", tags=["alerts"])
operators = require_roles("admin", "operator")


def _get_alert(db: Session, alert_id: str) -> Alert:
    alert = db.get(Alert, alert_id)
    if alert is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Alert not found."
        )
    return alert


@router.get("", response_model=list[AlertOut])
def list_alerts(
    status_filter: str | None = Query(default=None, alias="status"),
    severity: str | None = None,
    camera_id: str | None = None,
    limit: int = Query(default=100, ge=1, le=500),
    _: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[AlertOut]:
    query = select(Alert)
    if status_filter:
        query = query.where(Alert.status == status_filter)
    if severity:
        query = query.where(Alert.severity == severity)
    if camera_id:
        query = query.where(Alert.camera_id == camera_id)
    alerts = db.scalars(query.order_by(Alert.created_at.desc()).limit(limit)).all()
    return [AlertOut.model_validate(alert) for alert in alerts]


@router.post("", response_model=AlertOut, status_code=status.HTTP_201_CREATED)
async def create_alert(
    payload: AlertCreate,
    current: User = Depends(operators),
    db: Session = Depends(get_db),
) -> AlertOut:
    if db.get(Camera, payload.camera_id) is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Camera not found."
        )
    alert = Alert(
        camera_id=payload.camera_id,
        kind=payload.kind.strip(),
        severity=payload.severity.strip(),
        message=payload.message.strip(),
        status="open",
    )
    db.add(alert)
    db.commit()
    db.refresh(alert)
    await manager.broadcast(
        {
            "type": "alert.created",
            "alert_id": alert.id,
            "camera_id": alert.camera_id,
            "severity": alert.severity,
            "by": current.id,
        }
    )
    return AlertOut.model_validate(alert)


@router.post("/{alert_id}/acknowledge", response_model=AlertOut)
async def acknowledge_alert(
    alert_id: str,
    current: User = Depends(operators),
    db: Session = Depends(get_db),
) -> AlertOut:
    alert = _get_alert(db, alert_id)
    if alert.status == "resolved":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="A resolved alert cannot be acknowledged.",
        )
    alert.status = "acknowledged"
    alert.acknowledged_by = current.id
    alert.acknowledged_at = utcnow()
    db.commit()
    db.refresh(alert)
    await manager.broadcast(
        {
            "type": "alert.acknowledged",
            "alert_id": alert.id,
            "camera_id": alert.camera_id,
            "by": current.id,
        }
    )
    return AlertOut.model_validate(alert)


@router.post("/{alert_id}/resolve", response_model=AlertOut)
async def resolve_alert(
    alert_id: str,
    payload: AlertResolve,
    current: User = Depends(operators),
    db: Session = Depends(get_db),
) -> AlertOut:
    alert = _get_alert(db, alert_id)
    alert.status = "resolved"
    alert.resolution_notes = payload.resolution_notes.strip()
    alert.acknowledged_by = alert.acknowledged_by or current.id
    alert.acknowledged_at = alert.acknowledged_at or utcnow()
    db.commit()
    db.refresh(alert)
    await manager.broadcast(
        {
            "type": "alert.resolved",
            "alert_id": alert.id,
            "camera_id": alert.camera_id,
            "by": current.id,
        }
    )
    return AlertOut.model_validate(alert)