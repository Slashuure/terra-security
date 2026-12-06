from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from .. import firestore_store
from ..database import get_db
from ..models import DeviceToken, NotificationRecord, User, utcnow
from ..push import push_status, send_push
from ..schemas import (
    DeviceCreate,
    Message,
    NotificationOut,
    PushResult,
    PushStatus,
)
from ..security import get_current_user, require_admin

router = APIRouter(prefix="/notifications", tags=["notifications"])


def _admin_device_tokens(db: Session) -> list[str]:
    """Tokens belonging to active admins and security team members."""
    rows = db.execute(
        select(DeviceToken.token)
        .join(User, User.id == DeviceToken.user_id)
        .where(User.active.is_(True))
        .where(User.role.in_(["admin", "operator"]))
    ).all()
    return [str(row[0]) for row in rows]


async def notify_and_push(
    db: Session,
    *,
    title: str,
    body: str,
    severity: str,
    kind: str = "incident",
    incident_id: str | None = None,
    recipient: str = "admins",
    data: dict[str, str] | None = None,
) -> dict:
    """Store an in-app notification and push it to registered devices.

    The in-app row is always written. Push is attempted only for configured
    FCM, and the returned dict reports what actually happened so callers never
    claim delivery they did not get.
    """
    record = NotificationRecord(
        recipient=recipient,
        title=title,
        body=body,
        severity=severity,
        kind=kind,
        incident_id=incident_id,
    )
    db.add(record)
    db.commit()
    db.refresh(record)
    firestore_store.mirror_notification(record)

    result = await send_push(
        _admin_device_tokens(db),
        title,
        body,
        {
            "kind": kind,
            "severity": severity,
            "incident_id": incident_id or "",
            **(data or {}),
        },
    )
    return result


@router.get("", response_model=list[NotificationOut])
def list_notifications(
    limit: int = 100,
    _: User = Depends(require_admin),
    db: Session = Depends(get_db),
) -> list[NotificationOut]:
    records = db.scalars(
        select(NotificationRecord)
        .order_by(NotificationRecord.created_at.desc())
        .limit(max(1, min(limit, 300)))
    ).all()
    return [NotificationOut.model_validate(record) for record in records]


@router.post("/read-all", response_model=Message)
def mark_all_read(
    _: User = Depends(require_admin), db: Session = Depends(get_db)
) -> Message:
    records = db.scalars(
        select(NotificationRecord).where(NotificationRecord.read.is_(False))
    ).all()
    for record in records:
        record.read = True
    db.commit()
    return Message(detail=f"Marked {len(records)} notifications as read.")


@router.get("/push/status", response_model=PushStatus)
def get_push_status(
    _: User = Depends(require_admin), db: Session = Depends(get_db)
) -> PushStatus:
    state = push_status()
    devices = db.scalar(select(func.count()).select_from(DeviceToken)) or 0
    return PushStatus(
        provider=state["provider"],
        configured=bool(state["configured"]),
        reason=str(state["reason"]),
        devices=int(devices),
    )


@router.post("/test", response_model=PushResult)
async def send_test_push(
    _: User = Depends(require_admin), db: Session = Depends(get_db)
) -> PushResult:
    result = await send_push(
        _admin_device_tokens(db),
        "Terra Security test",
        "Push delivery is configured and this test reached your device.",
        {"kind": "test"},
    )
    return PushResult(**result)


@router.post("/{notification_id}/read", response_model=NotificationOut)
def mark_read(
    notification_id: str,
    _: User = Depends(require_admin),
    db: Session = Depends(get_db),
) -> NotificationOut:
    record = db.get(NotificationRecord, notification_id)
    if record is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Notification not found."
        )
    record.read = True
    db.commit()
    db.refresh(record)
    return NotificationOut.model_validate(record)


@router.post("/devices", response_model=Message, status_code=status.HTTP_201_CREATED)
def register_device(
    payload: DeviceCreate,
    current: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Message:
    token = payload.token.strip()
    existing = db.scalar(select(DeviceToken).where(DeviceToken.token == token))
    if existing is None:
        db.add(
            DeviceToken(
                user_id=current.id,
                platform=payload.platform,
                token=token,
            )
        )
    else:
        existing.user_id = current.id
        existing.platform = payload.platform
        existing.last_seen_at = utcnow()
    db.commit()
    return Message(detail="Device registered for push notifications.")


@router.delete("/devices/{token}", response_model=Message)
def unregister_device(
    token: str,
    current: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Message:
    record = db.scalar(
        select(DeviceToken).where(
            DeviceToken.token == token, DeviceToken.user_id == current.id
        )
    )
    if record is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Device not found."
        )
    db.delete(record)
    db.commit()
    return Message(detail="Device removed from push notifications.")
