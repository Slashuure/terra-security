from contextlib import asynccontextmanager

from fastapi import APIRouter, Depends, FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text
from sqlalchemy.orm import Session

from . import models  # noqa: F401 - registers tables on Base.metadata
from .config import settings
from .database import Base, engine, get_db
from .detection import model_available, weights_available
from .routers import (
    ai,
    alerts,
    analytics,
    auth,
    cameras,
    contacts,
    firebase as firebase_router,
    incidents,
    maintenance,
    notifications,
    team,
    users,
)
from .ws import router as ws_router


@asynccontextmanager
async def lifespan(_: FastAPI):
    if settings.is_production and settings.jwt_secret.startswith("dev-only"):
        raise RuntimeError("Set a real JWT_SECRET before running in production.")
    if settings.auto_create_tables:
        # Convenience for the graduation-project demo. Use Alembic migrations
        # for real deployments instead of create_all.
        Base.metadata.create_all(bind=engine)
        # The four national emergency lines are inserted once, when the table
        # is empty. An admin can edit them afterwards from the app.
        from .database import SessionLocal
        from .routers.contacts import ensure_default_contacts

        with SessionLocal() as db:
            ensure_default_contacts(db)
    yield


app = FastAPI(
    title=settings.app_name,
    version=settings.version,
    description=(
        "Terra Security monitoring API: authentication, cameras, alerts, "
        "incidents, maintenance, analytics and YOLO detection."
    ),
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_list,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PATCH", "DELETE", "OPTIONS"],
    allow_headers=["Authorization", "Content-Type", "Accept"],
)


@app.get("/", tags=["system"])
def root() -> dict:
    return {
        "service": settings.app_name,
        "version": settings.version,
        "docs": "/docs",
        "health": "/health",
    }


@app.get("/health", tags=["system"])
def health(db: Session = Depends(get_db)) -> dict:
    database = "connected"
    try:
        db.execute(text("SELECT 1"))
    except Exception:
        database = "unavailable"
    return {
        "status": "ok" if database == "connected" else "degraded",
        "service": settings.app_name,
        "version": settings.version,
        "environment": settings.environment,
        "database": database,
        "ai": (
            "ready"
            if model_available() and weights_available()
            else ("dependencies-only" if model_available() else "unavailable")
        ),
    }


api = APIRouter(prefix="/api/v1")
api.include_router(auth.router)
api.include_router(users.router)
api.include_router(cameras.router)
api.include_router(alerts.router)
api.include_router(incidents.router)
api.include_router(maintenance.router)
api.include_router(analytics.router)
api.include_router(ai.router)
api.include_router(contacts.router)
api.include_router(notifications.router)
api.include_router(team.router)
api.include_router(firebase_router.router)

app.include_router(api)
app.include_router(ws_router, prefix="/api/v1")