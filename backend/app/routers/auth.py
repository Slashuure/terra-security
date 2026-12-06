import secrets

from fastapi import APIRouter, Depends, HTTPException, Response, status
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from .. import firebase, firestore_store
from ..config import settings
from ..database import get_db
from ..models import User
from ..schemas import (
    FirebaseLoginRequest,
    LoginRequest,
    Message,
    SetupRequest,
    TokenResponse,
    UserOut,
)
from ..security import (
    attach_session_cookie,
    clear_session_cookie,
    create_access_token,
    get_current_user,
    hash_password,
    verify_password,
)


router = APIRouter(prefix="/auth", tags=["auth"])


def _session_response(user: User, response: Response) -> TokenResponse:
    token, expires_in = create_access_token(user)
    attach_session_cookie(response, token)
    return TokenResponse(
        access_token=token,
        expires_in=expires_in,
        user=UserOut.model_validate(user),
    )


@router.post("/login", response_model=TokenResponse)
def login(
    payload: LoginRequest,
    response: Response,
    db: Session = Depends(get_db),
) -> TokenResponse:
    """Sign in. An active Admin or Security Operator (security member).

    The role decides the experience in the app: administrators get the console,
    security members get the responder portal. There is no public registration:
    the single `/signup` route was removed. The first account is created with
    `python -m app.seed` or the one-time `/auth/setup` route below, which needs
    the server-side SETUP_TOKEN.
    """
    email = payload.email.lower().strip()
    user = db.scalar(select(User).where(func.lower(User.email) == email))
    if user is None or not verify_password(payload.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Email or password is incorrect.",
            headers={"WWW-Authenticate": "Bearer"},
        )
    if not user.active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This account is disabled.",
        )
    if user.role not in ("admin", "operator"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=(
                "This app is for administrators and security members. "
                "Viewer accounts cannot sign in."
            ),
        )
    return _session_response(user, response)


@router.post("/setup", response_model=TokenResponse, status_code=status.HTTP_201_CREATED)
def setup_first_admin(
    payload: SetupRequest,
    response: Response,
    db: Session = Depends(get_db),
) -> TokenResponse:
    """Create the first Admin. Requires SETUP_TOKEN and an empty admin table."""
    configured = settings.setup_token.strip()
    if not configured:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=(
                "Administrator setup is disabled. Set SETUP_TOKEN on the server "
                "or create the account with `python -m app.seed`."
            ),
        )
    if not secrets.compare_digest(payload.setup_token.strip(), configured):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="The setup token is not valid.",
        )

    admin_exists = db.scalar(select(func.count()).select_from(User).where(User.role == "admin"))
    if admin_exists:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An administrator already exists. Setup is closed.",
        )

    email = payload.email.lower().strip()
    if db.scalar(select(User).where(func.lower(User.email) == email)) is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email already exists.",
        )

    user = User(
        name=payload.name.strip(),
        email=email,
        password_hash=hash_password(payload.password),
        role="admin",
        active=True,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return _session_response(user, response)


@router.get("/me", response_model=UserOut)
def me(user: User = Depends(get_current_user)) -> UserOut:
    return UserOut.model_validate(user)


@router.post("/logout", response_model=Message)
def logout(response: Response) -> Message:
    """Clear the session cookie.

    Deliberately unauthenticated: a stale or already-expired session must still
    be able to log out. The client also drops its in-memory bearer token.
    """
    clear_session_cookie(response)
    return Message(detail="Signed out.")


@router.post("/firebase", response_model=TokenResponse)
def login_with_firebase(
    payload: FirebaseLoginRequest,
    response: Response,
    db: Session = Depends(get_db),
) -> TokenResponse:
    """Exchange a verified Firebase Authentication ID token for a session.

    The Firebase account is only an identity: the Terra account row with the
    same email supplies the role (administrator or security member). No row
    means no access, so creating a Firebase user never creates an account.
    """
    if not firebase.configured():
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail=firebase.reason(),
        )
    try:
        claims = firebase.verify_id_token(payload.id_token)
    except Exception:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Firebase rejected this sign-in token. Sign in again.",
        )

    email = str(claims.get("email") or "").lower().strip()
    if not email:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="The Firebase account has no email address.",
        )

    user = db.scalar(select(User).where(func.lower(User.email) == email))
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=(
                "No Terra administrator is linked to this email. Create the "
                "account on the server first."
            ),
        )
    if not user.active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This account is disabled.",
        )
    if user.role not in ("admin", "operator"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This app is for administrators and security members.",
        )

    uid = str(claims.get("uid") or "")
    if uid and user.firebase_uid != uid:
        user.firebase_uid = uid
        db.commit()
        db.refresh(user)
        firestore_store.mirror_admin(user)
    return _session_response(user, response)
