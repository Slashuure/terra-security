"""Security team directory.

Team information is protected: only an administrator can list or edit it. The
Android app reads the same records through this API (or the Firestore mirror)
with a Firebase token; no client reads the team collection without passing
through a verified identity.
"""

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from .. import firestore_store
from ..database import get_db
from ..models import DeviceToken, User
from ..schemas import TeamUpdate, UserOut
from ..security import require_admin

router = APIRouter(prefix="/team", tags=["team"])


def _tokens(db: Session, user_id: str) -> list[str]:
    rows = db.execute(
        select(DeviceToken.token).where(DeviceToken.user_id == user_id)
    ).all()
    return [str(row[0]) for row in rows]


def _member(db: Session, member_id: str) -> User:
    user = db.get(User, member_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Team member not found."
        )
    return user


@router.get("", response_model=list[UserOut])
def list_team(
    _: User = Depends(require_admin), db: Session = Depends(get_db)
) -> list[UserOut]:
    members = db.scalars(
        select(User)
        .where(User.role.in_(["admin", "operator"]))
        .order_by(User.name)
    ).all()
    return [UserOut.model_validate(member) for member in members]


@router.patch("/{member_id}", response_model=UserOut)
def update_member(
    member_id: str,
    payload: TeamUpdate,
    _: User = Depends(require_admin),
    db: Session = Depends(get_db),
) -> UserOut:
    member = _member(db, member_id)
    if payload.name is not None:
        member.name = payload.name.strip()
    if payload.initials is not None:
        member.initials = payload.initials.strip().upper()[:20]
    if payload.phone is not None:
        member.phone = payload.phone.strip()
    if payload.availability is not None:
        member.availability = payload.availability
    db.commit()
    db.refresh(member)
    firestore_store.mirror_member(member, _tokens(db, member.id))
    return UserOut.model_validate(member)
