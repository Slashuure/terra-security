"""Firebase configuration status and the one-shot Firestore backfill."""

import asyncio

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from .. import firebase, firestore_store
from ..database import get_db
from ..models import User
from ..push import push_status
from ..security import require_admin

router = APIRouter(prefix="/firebase", tags=["firebase"])


@router.get("/status")
def firebase_status(_: User = Depends(require_admin)) -> dict:
    """What is actually configured on the server. Never invents readiness."""
    configured = firebase.configured()
    return {
        "configured": configured,
        "reason": firebase.reason(),
        "project_id": firebase.project_id(),
        "firestore": firebase.firestore_client() is not None,
        "storage": firebase.storage_bucket() is not None,
        "storage_bucket": firebase.storage_bucket_name(),
        "authentication": "ready" if configured else "unavailable",
        "fcm": push_status(),
    }


@router.post("/sync")
async def sync_firestore(
    _: User = Depends(require_admin), db: Session = Depends(get_db)
) -> dict:
    """Backfill cameras, incidents, contacts, team, admins and notifications.

    Writes go through the Admin SDK, so Firestore rules can stay closed to
    every client. Safe to run repeatedly: documents are merged by id.
    """
    if not firebase.configured():
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=firebase.reason(),
        )
    result = await asyncio.to_thread(firestore_store.sync_all, db)
    if not result.get("configured"):
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=str(result.get("reason") or "Firestore is not available."),
        )
    return result
