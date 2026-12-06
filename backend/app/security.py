from collections.abc import Callable
from datetime import datetime, timedelta, timezone

from fastapi import Cookie, Depends, HTTPException, Response, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from jose import JWTError, jwt
from passlib.context import CryptContext
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from . import firebase
from .config import settings
from .database import get_db
from .models import User


pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")
bearer = HTTPBearer(auto_error=False)


def hash_password(password: str) -> str:
    # bcrypt only reads the first 72 bytes; truncate explicitly instead of
    # letting the library raise for long passphrases.
    return pwd_context.hash(password[:72])


def verify_password(password: str, password_hash: str) -> bool:
    try:
        return pwd_context.verify(password[:72], password_hash)
    except ValueError:
        return False


def create_access_token(user: User) -> tuple[str, int]:
    expires = timedelta(minutes=settings.access_token_minutes)
    now = datetime.now(timezone.utc)
    payload = {
        "sub": user.id,
        "role": user.role,
        "email": user.email,
        "iat": now,
        "exp": now + expires,
    }
    token = jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)
    return token, int(expires.total_seconds())


def _unauthorized(detail: str = "Authentication required.") -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail=detail,
        headers={"WWW-Authenticate": "Bearer"},
    )


def _decode_token(token: str) -> str:
    try:
        payload = jwt.decode(
            token,
            settings.jwt_secret,
            algorithms=[settings.jwt_algorithm],
        )
    except JWTError as exc:
        raise _unauthorized("The session is invalid or expired.") from exc

    user_id = payload.get("sub")
    if not user_id:
        raise _unauthorized("The session token has no subject.")
    return str(user_id)


def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer),
    session_cookie: str | None = Cookie(
        default=None, alias=settings.session_cookie_name
    ),
    db: Session = Depends(get_db),
) -> User:
    """Resolve the signed-in user from the HttpOnly cookie or a bearer token.

    The web build relies on the cookie (JavaScript cannot read it). Native
    builds keep the bearer token in memory for the session.
    """
    token: str | None = None
    from_header = False
    if credentials is not None and credentials.scheme.lower() == "bearer":
        token = credentials.credentials
        from_header = True
    elif session_cookie:
        token = session_cookie

    if not token:
        raise _unauthorized()

    user: User | None = None
    if from_header:
        # A bearer token is either this API's JWT (web/native after the local
        # login) or a Firebase Authentication ID token (Android app). The
        # cookie is always this API's JWT.
        try:
            user = db.get(User, _decode_token(token))
        except HTTPException:
            user = _firebase_user(token, db)
            if user is None:
                raise _unauthorized("The bearer token is not valid.")
    else:
        user = db.get(User, _decode_token(token))
    if user is None:
        raise _unauthorized("The account no longer exists.")
    if not user.active:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This account is disabled.",
        )
    return user


def _firebase_user(token: str, db: Session) -> User | None:
    """Map a verified Firebase ID token to a local account by email/uid."""
    try:
        claims = firebase.verify_id_token(token)
    except Exception:
        return None

    email = str(claims.get("email") or "").lower().strip()
    uid = str(claims.get("uid") or claims.get("sub") or "")
    user: User | None = None
    if email:
        user = db.scalar(select(User).where(func.lower(User.email) == email))
    if user is None and uid:
        user = db.scalar(select(User).where(User.firebase_uid == uid))
    if user is None:
        return None
    if uid and not user.firebase_uid:
        user.firebase_uid = uid
        db.commit()
        db.refresh(user)
    return user


def require_roles(*roles: str) -> Callable[..., User]:
    def dependency(user: User = Depends(get_current_user)) -> User:
        if user.role not in roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Your role does not allow this action.",
            )
        return user

    return dependency


# Administrators reach the console; operators (security members) sign in to the
# responder portal and may handle alerts. Viewer accounts cannot sign in.
require_admin = require_roles("admin")


def attach_session_cookie(response: Response, token: str) -> None:
    response.set_cookie(
        key=settings.session_cookie_name,
        value=token,
        max_age=settings.access_token_minutes * 60,
        httponly=True,
        secure=settings.cookie_secure,
        samesite=settings.session_cookie_samesite,
        path="/api",
    )


def clear_session_cookie(response: Response) -> None:
    response.delete_cookie(
        key=settings.session_cookie_name,
        path="/api",
        httponly=True,
        secure=settings.cookie_secure,
        samesite=settings.session_cookie_samesite,
    )
