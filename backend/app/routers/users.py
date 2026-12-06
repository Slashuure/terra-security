from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from .. import firestore_store
from ..database import get_db
from ..models import User
from ..schemas import ActiveUpdate, RoleUpdate, UserOut
from ..security import require_roles


router = APIRouter(prefix="/users", tags=["users"])
admin_only = require_roles("admin")


def _get_user(db: Session, user_id: str) -> User:
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="User not found."
        )
    return user


def _mirror(user: User) -> None:
    if user.role == "admin":
        firestore_store.mirror_admin(user)
    else:
        firestore_store.mirror_member(user)


@router.get("", response_model=list[UserOut])
def list_users(
    _: User = Depends(admin_only), db: Session = Depends(get_db)
) -> list[UserOut]:
    users = db.scalars(select(User).order_by(User.name)).all()
    return [UserOut.model_validate(user) for user in users]


@router.patch("/{user_id}/role", response_model=UserOut)
def update_role(
    user_id: str,
    payload: RoleUpdate,
    current: User = Depends(admin_only),
    db: Session = Depends(get_db),
) -> UserOut:
    target = _get_user(db, user_id)
    if target.id == current.id and payload.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="You cannot remove your own Admin role.",
        )
    target.role = payload.role
    db.commit()
    db.refresh(target)
    _mirror(target)
    return UserOut.model_validate(target)


@router.patch("/{user_id}/active", response_model=UserOut)
def update_active(
    user_id: str,
    payload: ActiveUpdate,
    current: User = Depends(admin_only),
    db: Session = Depends(get_db),
) -> UserOut:
    target = _get_user(db, user_id)
    if target.id == current.id and not payload.active:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="You cannot disable your own account.",
        )
    target.active = payload.active
    db.commit()
    db.refresh(target)
    _mirror(target)
    return UserOut.model_validate(target)