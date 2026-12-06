from datetime import datetime
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, EmailStr, Field

Role = Literal["admin", "operator", "viewer"]
CameraStatusValue = Literal["online", "offline", "degraded", "maintenance"]
AlertStatus = Literal["open", "acknowledged", "resolved"]
IncidentStatus = Literal["open", "acknowledged", "in_progress", "resolved"]
MaintenanceStatus = Literal[
    "pending", "scheduled", "in_progress", "completed", "cancelled"
]


class ORMModel(BaseModel):
    model_config = ConfigDict(from_attributes=True)


class LoginRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1, max_length=128)


class SetupRequest(BaseModel):
    """One-time first-admin bootstrap, guarded by the server SETUP_TOKEN."""

    name: str = Field(min_length=2, max_length=120)
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    setup_token: str = Field(min_length=1, max_length=200)


class UserOut(ORMModel):
    id: str
    name: str
    email: EmailStr
    role: Role
    active: bool
    initials: str = ""
    phone: str = ""
    availability: str = "available"


class TeamUpdate(BaseModel):
    """Admin-only edit of a security team member's profile."""

    name: str | None = Field(default=None, min_length=2, max_length=120)
    initials: str | None = Field(default=None, max_length=20)
    phone: str | None = Field(default=None, max_length=40)
    availability: Literal["available", "busy", "off_duty"] | None = None


class FirebaseLoginRequest(BaseModel):
    """Exchanged after the client signs in with Firebase Authentication."""

    id_token: str = Field(min_length=20, max_length=8000)


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int
    user: UserOut


class RoleUpdate(BaseModel):
    role: Role


class ActiveUpdate(BaseModel):
    active: bool


class CameraOut(ORMModel):
    id: str
    name: str
    zone: str
    floor: str
    status: CameraStatusValue
    resolution: str
    last_frame_at: datetime | None = None


class CameraUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=160)
    zone: str | None = Field(default=None, max_length=80)
    floor: str | None = Field(default=None, max_length=40)
    resolution: str | None = Field(default=None, min_length=2, max_length=20)


class CameraStatusCreate(BaseModel):
    status: CameraStatusValue
    latency_ms: int | None = Field(default=None, ge=0, le=60000)


class CameraStatusOut(ORMModel):
    camera_id: str
    status: CameraStatusValue
    latency_ms: int | None = None
    recorded_at: datetime


class AlertOut(ORMModel):
    id: str
    camera_id: str
    kind: str
    severity: str
    message: str
    status: AlertStatus
    created_at: datetime


class AlertCreate(BaseModel):
    camera_id: str
    kind: str = Field(min_length=2, max_length=40)
    severity: str = Field(default="medium", min_length=2, max_length=20)
    message: str = Field(min_length=3, max_length=2000)


class AlertResolve(BaseModel):
    resolution_notes: str = Field(default="", max_length=2000)


class IncidentCreate(BaseModel):
    camera_id: str
    title: str = Field(min_length=3, max_length=180)
    category: str = Field(min_length=2, max_length=40)
    severity: str = Field(min_length=2, max_length=20)
    description: str = Field(default="", max_length=4000)


class IncidentStatusUpdate(BaseModel):
    status: IncidentStatus
    notes: str = Field(default="", max_length=2000)


class IncidentAssign(BaseModel):
    assigned_to: str = Field(default="", max_length=120)


class IncidentOut(ORMModel):
    id: str
    camera_id: str
    title: str
    category: str
    severity: str
    status: IncidentStatus
    description: str
    created_at: datetime
    client_id: str | None = None
    camera_name: str = ""
    zone: str = ""
    floor: str = ""
    assigned_to: str = ""
    resolution_notes: str = ""
    acknowledged_at: datetime | None = None
    updated_at: datetime | None = None
    resolved_at: datetime | None = None
    image_url: str = ""
    image_path: str = ""
    source: str = "manual"
    detection_source: str = ""
    detected_at: datetime | None = None


class IncidentImageOut(BaseModel):
    incident_id: str
    image_path: str
    image_url: str
    expires_in_seconds: int


class IncidentEventIn(BaseModel):
    at: datetime
    action: str = Field(min_length=1, max_length=120)
    detail: str = Field(default="", max_length=2000)
    actor: str = Field(default="System", max_length=120)
    status: str = Field(default="open", max_length=20)


class IncidentEventOut(ORMModel):
    """One stored timeline step (read from the incident_events table)."""

    id: str
    at: datetime
    action: str
    detail: str = ""
    actor: str = "System"
    status: str = "open"


class IncidentSyncIn(BaseModel):
    """The app's complete record for one incident, including its timeline."""

    client_id: str = Field(min_length=1, max_length=40)
    camera_id: str = Field(default="", max_length=40)
    camera_name: str = Field(default="", max_length=160)
    zone: str = Field(default="", max_length=120)
    floor: str = Field(default="", max_length=60)
    title: str = Field(min_length=1, max_length=180)
    category: str = Field(default="other", max_length=40)
    severity: str = Field(default="medium", max_length=20)
    status: IncidentStatus
    description: str = Field(default="", max_length=4000)
    assigned_to: str = Field(default="", max_length=120)
    resolution_notes: str = Field(default="", max_length=4000)
    created_at: datetime
    acknowledged_at: datetime | None = None
    updated_at: datetime | None = None
    resolved_at: datetime | None = None
    events: list[IncidentEventIn] = Field(default_factory=list)


class IncidentSyncRequest(BaseModel):
    incidents: list[IncidentSyncIn] = Field(min_length=1, max_length=200)


class IncidentHistoryOut(IncidentOut):
    events: list[IncidentEventOut] = Field(default_factory=list)


class ContactOut(ORMModel):
    id: str
    name: str
    service: str
    number: str
    note: str
    sort_order: int


class ContactWrite(BaseModel):
    name: str = Field(min_length=2, max_length=120)
    service: str = Field(default="other", max_length=40)
    number: str = Field(min_length=2, max_length=40)
    note: str = Field(default="", max_length=255)
    sort_order: int = Field(default=0, ge=0, le=999)


class NotificationOut(ORMModel):
    id: str
    recipient: str = "admins"
    title: str
    body: str
    severity: str
    kind: str
    incident_id: str | None = None
    created_at: datetime
    read: bool


class DeviceCreate(BaseModel):
    platform: Literal["android", "ios", "web", "other"] = "android"
    token: str = Field(min_length=8, max_length=512)


class PushStatus(BaseModel):
    provider: str = "fcm"
    configured: bool
    reason: str
    devices: int


class PushResult(BaseModel):
    sent: int
    failed: int
    configured: bool
    detail: str


class MaintenanceCreate(BaseModel):
    camera_id: str
    type: str = Field(min_length=2, max_length=40)
    description: str = Field(min_length=3, max_length=4000)
    technician: str = Field(default="", max_length=120)


class MaintenanceStatusUpdate(BaseModel):
    status: MaintenanceStatus
    technician: str = Field(default="", max_length=120)
    technician_notes: str = Field(default="", max_length=4000)


class MaintenanceNotesUpdate(BaseModel):
    technician_notes: str = Field(min_length=1, max_length=4000)


class MaintenanceOut(ORMModel):
    id: str
    camera_id: str
    type: str
    description: str
    status: MaintenanceStatus
    technician: str
    technician_notes: str
    created_at: datetime
    completed_at: datetime | None = None


class DetectionOut(ORMModel):
    id: str
    camera_id: str
    label: str
    confidence: float
    created_at: datetime


class AnalyticsSummary(BaseModel):
    range: str
    incident_total: int
    resolved_total: int
    mean_resolution_seconds: int
    by_day: list[dict[str, Any]]
    by_category: dict[str, int]
    top_cameras: list[dict[str, Any]]
    uptime_percent: float
    # Added with defaults so older clients keep working.
    unresolved_total: int = 0
    mean_response_seconds: int = 0
    by_severity: dict[str, int] = Field(default_factory=dict)
    camera_availability: dict[str, Any] = Field(default_factory=dict)
    team_performance: list[dict[str, Any]] = Field(default_factory=list)
    date_from: str | None = None
    date_to: str | None = None


AiCategory = Literal[
    "fire_smoke",
    "intrusion",
    "suspicious_activity",
    "violence",
    "accident",
]


class AiDetectionIn(BaseModel):
    """One detection event from a real external model.

    `event_id` is the producer's stable id, so retries never create duplicate
    incidents. `occurred_at` is when the model saw it, not when it arrived.
    """

    event_id: str = Field(min_length=6, max_length=120)
    camera_id: str = Field(min_length=1, max_length=40)
    category: AiCategory
    confidence: float = Field(ge=0.0, le=1.0)
    occurred_at: datetime
    source: str = Field(default="external-ai", min_length=2, max_length=120)
    image_url: str = Field(default="", max_length=1024)
    notes: str = Field(default="", max_length=2000)
    zone: str = Field(default="", max_length=120)


class AiDetectionResult(BaseModel):
    event_id: str
    accepted: bool
    reason: str
    incident_id: str | None = None
    severity: str | None = None


class AiEventOut(ORMModel):
    id: str
    event_id: str
    camera_id: str
    category: str
    confidence: float
    occurred_at: datetime
    accepted: bool
    reason: str
    incident_id: str | None = None
    source: str
    image_url: str = ""
    created_at: datetime


class Message(BaseModel):
    detail: str