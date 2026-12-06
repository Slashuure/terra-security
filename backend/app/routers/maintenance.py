from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Camera, MaintenanceRequest, User, utcnow
from ..schemas import (
    MaintenanceCreate,
    MaintenanceNotesUpdate,
    MaintenanceOut,
    MaintenanceStatusUpdate,
)
from ..security import get_current_user, require_roles
from ..ws import manager


router = APIRouter(prefix="/maintenance", tags=["maintenance"])
operators = require_roles("admin", "operator")


def _get_request(db: Session, request_id: str) -> MaintenanceRequest:
    request = db.get(MaintenanceRequest, request_id)
    if request is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Maintenance request not found.",
        )
    return request


@router.get("", response_model=list[MaintenanceOut])
def list_maintenance(
    status_filter: str | None = Query(default=None, alias="status"),
    type_filter: str | None = Query(default=None, alias="type"),
    limit: int = Query(default=100, ge=1, le=500),
    _: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[MaintenanceOut]:
    query = select(MaintenanceRequest)
    if status_filter:
        query = query.where(MaintenanceRequest.status == status_filter)
    if type_filter:
        query = query.where(MaintenanceRequest.type == type_filter)
    requests = db.scalars(
        query.order_by(MaintenanceRequest.created_at.desc()).limit(limit)
    ).all()
    return [MaintenanceOut.model_validate(request) for request in requests]


@router.post("", response_model=MaintenanceOut, status_code=status.HTTP_201_CREATED)
async def create_maintenance(
    payload: MaintenanceCreate,
    current: User = Depends(operators),
    db: Session = Depends(get_db),
) -> MaintenanceOut:
    if db.get(Camera, payload.camera_id) is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Camera not found."
        )
    request = MaintenanceRequest(
        camera_id=payload.camera_id,
        type=payload.type.strip(),
        description=payload.description.strip(),
        technician=payload.technician.strip(),
        created_by=current.id,
    )
    db.add(request)
    db.commit()
    db.refresh(request)
    await manager.broadcast(
        {
            "type": "maintenance.created",
            "request_id": request.id,
            "camera_id": request.camera_id,
        }
    )
    return MaintenanceOut.model_validate(request)


@router.patch("/{request_id}/status", response_model=MaintenanceOut)
async def update_maintenance_status(
    request_id: str,
    payload: MaintenanceStatusUpdate,
    current: User = Depends(operators),
    db: Session = Depends(get_db),
) -> MaintenanceOut:
    request = _get_request(db, request_id)
    request.status = payload.status
    if payload.technician.strip():
        request.technician = payload.technician.strip()
    if payload.technician_notes.strip():
        request.technician_notes = payload.technician_notes.strip()
    if payload.status == "completed":
        request.completed_at = request.completed_at or utcnow()
    else:
        request.completed_at = None
    db.commit()
    db.refresh(request)
    await manager.broadcast(
        {
            "type": "maintenance.updated",
            "request_id": request.id,
            "status": request.status,
            "by": current.id,
        }
    )
    return MaintenanceOut.model_validate(request)


@router.post("/{request_id}/notes", response_model=MaintenanceOut)
async def add_maintenance_notes(
    request_id: str,
    payload: MaintenanceNotesUpdate,
    _ : User = Depends(operators),
    db: Session = Depends(get_db),
) -> MaintenanceOut:
    request = _get_request(db, request_id)
    request.technician_notes = payload.technician_notes.strip()
    db.commit()
    db.refresh(request)
    return MaintenanceOut.model_validate(request)