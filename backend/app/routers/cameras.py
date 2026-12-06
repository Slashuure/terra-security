from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from .. import firestore_store
from ..database import get_db
from ..models import Camera, CameraStatus, User, utcnow
from ..schemas import CameraOut, CameraStatusCreate, CameraStatusOut, CameraUpdate
from ..security import get_current_user, require_roles
from ..ws import manager


router = APIRouter(prefix="/cameras", tags=["cameras"])
operators = require_roles("admin", "operator")


def _get_camera(db: Session, camera_id: str) -> Camera:
    camera = db.get(Camera, camera_id)
    if camera is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Camera not found."
        )
    return camera


@router.get("", response_model=list[CameraOut])
def list_cameras(
    search: str | None = None,
    status_filter: str | None = Query(default=None, alias="status"),
    floor: str | None = None,
    limit: int = Query(default=100, ge=1, le=500),
    _: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[CameraOut]:
    query = select(Camera)
    if search:
        needle = f"%{search.strip()}%"
        query = query.where(
            or_(Camera.name.ilike(needle), Camera.zone.ilike(needle))
        )
    if status_filter:
        query = query.where(Camera.status == status_filter)
    if floor:
        query = query.where(Camera.floor == floor)
    cameras = db.scalars(query.order_by(Camera.floor, Camera.name).limit(limit)).all()
    return [CameraOut.model_validate(camera) for camera in cameras]


@router.get("/{camera_id}", response_model=CameraOut)
def get_camera(
    camera_id: str,
    _: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> CameraOut:
    return CameraOut.model_validate(_get_camera(db, camera_id))


@router.patch("/{camera_id}", response_model=CameraOut)
def update_camera(
    camera_id: str,
    payload: CameraUpdate,
    _: User = Depends(operators),
    db: Session = Depends(get_db),
) -> CameraOut:
    camera = _get_camera(db, camera_id)
    if payload.name is not None:
        camera.name = payload.name.strip()
    if payload.zone is not None:
        camera.zone = payload.zone.strip()
    if payload.floor is not None:
        camera.floor = payload.floor.strip()
    if payload.resolution is not None:
        camera.resolution = payload.resolution.strip()
    db.commit()
    db.refresh(camera)
    firestore_store.mirror_camera(camera)
    return CameraOut.model_validate(camera)


@router.get("/{camera_id}/status", response_model=CameraStatusOut)
def latest_status(
    camera_id: str,
    _: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> CameraStatusOut:
    _get_camera(db, camera_id)
    row = db.scalar(
        select(CameraStatus)
        .where(CameraStatus.camera_id == camera_id)
        .order_by(CameraStatus.recorded_at.desc())
        .limit(1)
    )
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No status has been recorded for this camera.",
        )
    return CameraStatusOut.model_validate(row)


@router.post(
    "/{camera_id}/status",
    response_model=CameraStatusOut,
    status_code=status.HTTP_201_CREATED,
)
async def record_status(
    camera_id: str,
    payload: CameraStatusCreate,
    _: User = Depends(operators),
    db: Session = Depends(get_db),
) -> CameraStatusOut:
    camera = _get_camera(db, camera_id)
    row = CameraStatus(
        camera_id=camera_id,
        status=payload.status,
        latency_ms=payload.latency_ms,
    )
    camera.status = payload.status
    if payload.status == "online":
        camera.last_frame_at = utcnow()
    db.add(row)
    db.commit()
    db.refresh(row)
    firestore_store.mirror_camera(camera)
    await manager.broadcast(
        {
            "type": "camera.status",
            "camera_id": camera_id,
            "status": payload.status,
            "latency_ms": payload.latency_ms,
        }
    )
    return CameraStatusOut.model_validate(row)