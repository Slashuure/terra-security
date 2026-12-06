# Terra Security API

Reference FastAPI + PostgreSQL backend for the Terra Security Flutter app.
It owns accounts, incidents (with their full update timeline), emergency
contacts, notifications and push-device registrations. Camera video and
hardware telemetry are still out of scope.

## Stack

- Python 3.10+
- FastAPI + Pydantic v2
- PostgreSQL + SQLAlchemy 2
- JWT bearer auth (python-jose) **and** HttpOnly session cookies, bcrypt hashing
- Firebase Cloud Messaging HTTP v1 for push (optional, server-side)
- OpenCV + YOLO (Ultralytics) for optional frame detection
- Native WebSockets for camera, alert, incident and maintenance events

## Run locally

```bash
cd backend
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env             # then set DATABASE_URL, JWT_SECRET, CORS_ORIGINS
```

Install the optional vision stack only when you need detection:

```bash
pip install -r requirements-ai.txt
```

Create the database once (PostgreSQL must be running):

```sql
CREATE DATABASE terra_security;
```

Start the API:

```bash
uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

Open `http://127.0.0.1:8000/docs` for the generated OpenAPI explorer.
`GET /health` reports the API, database and AI dependency state.

## First account

There is **no public signup**: the `/auth/signup` route was removed. The console accepts an
active **Admin** only. Create the first one from the CLI:

```bash
python -m app.seed --email admin@site.com --name "Site Admin"
```

The command prompts for a password (minimum 8 characters). Add `--demo-data` to also create
five demo cameras. The same run seeds the four emergency lines (122, 123, 180, 129) when the
contacts table is empty.

Alternative one-time bootstrap: set `SETUP_TOKEN` in `.env` and call
`POST /api/v1/auth/setup` with `{name, email, password, setup_token}`. It refuses once an
admin exists and stays disabled while `SETUP_TOKEN` is empty.

## Endpoints

All routes below are under `/api/v1` and require a session unless marked public.
`POST /auth/login` returns both a bearer token (native clients) and an **HttpOnly,
SameSite=Lax cookie** (web). Send the cookie with credentials; page scripts cannot read it.

| Area | Method and path | Role |
| --- | --- | --- |
| Auth | `POST /auth/login` (public, admin only), `POST /auth/setup` (public, one-time) | - |
| Auth | `GET /auth/me`, `POST /auth/logout` | any signed-in |
| Users | `GET /users` | admin |
| Users | `PATCH /users/{id}/role`, `PATCH /users/{id}/active` | admin |
| Cameras | `GET /cameras?search=&status=&floor=`, `GET /cameras/{id}` | any |
| Cameras | `PATCH /cameras/{id}` | admin/operator |
| Status | `GET /cameras/{id}/status`, `POST /cameras/{id}/status` | any / operator |
| Alerts | `GET /alerts?status=&severity=&camera_id=`, `POST /alerts` | any / operator |
| Alerts | `POST /alerts/{id}/acknowledge`, `POST /alerts/{id}/resolve` | admin/operator |
| Incidents | `GET /incidents`, `POST /incidents`, `PATCH /incidents/{id}/status`, `PATCH /incidents/{id}/assign` | any / operator |
| Incidents | `GET /incidents/history?search=&from=&to=&category=&severity=&status=`, `POST /incidents/sync`, `GET /incidents/export.csv` | operator / admin |
| Contacts | `GET /contacts`, `POST /contacts`, `PATCH /contacts/{id}` | any / admin |
| Notifications | `GET /notifications`, `POST /notifications/{id}/read`, `POST /notifications/read-all` | admin |
| Push | `GET /notifications/push/status`, `POST /notifications/test` | admin |
| Push | `POST /notifications/devices`, `DELETE /notifications/devices/{token}` | any signed-in |
| Maintenance | `GET /maintenance`, `POST /maintenance` | any / operator |
| Maintenance | `PATCH /maintenance/{id}/status`, `POST /maintenance/{id}/notes` | operator |
| Analytics | `GET /analytics/summary?range=day|week|month`, `/analytics/cameras`, `/analytics/categories` | any |
| AI | `GET /ai/health`, `GET /ai/detections`, `POST /ai/detect` | any / operator |
| Realtime | `WS /ws/events` | token in first frame |

`POST /incidents/sync` is idempotent: it upserts by the app's `client_id` and replaces that
incident's events, so the Flutter client can re-send its whole log safely. Each incident
created, reassigned or moved through a status also writes a `notifications` row and pushes to
registered devices.

## Database models

`users`, `cameras`, `camera_status`, `alerts`, `incidents`, `incident_events`,
`emergency_contacts`, `notifications`, `device_tokens`, `maintenance_requests` and
`detections`. Tables are created on startup for the demo (`AUTO_CREATE_TABLES=true`).

For production, disable that setting and use Alembic migrations.

## Push notifications (FCM)

Delivery uses Firebase Cloud Messaging HTTP v1. Configure it in `.env`:

```
FCM_PROJECT_ID=my-terra-project
FCM_SERVICE_ACCOUNT_FILE=/run/secrets/firebase-service-account.json
```

The service-account JSON stays on the server; it is never sent to the app. Without it,
`GET /notifications/push/status` returns `configured: false` with a reason and
`POST /notifications/test` reports zero sent instead of pretending. Push targets the
registered devices of active admins and operators.

## Realtime protocol

1. Connect to `ws://127.0.0.1:8000/api/v1/ws/events`.
2. Read the `hello` frame, then send `{"type":"auth","token":"<JWT>"}`.
3. The server replies `{"type":"ready","user_id":"..."}` or closes with 4401.
4. Server events: `camera.status`, `alert.acknowledged`, `alert.resolved`,
   `incident.created`, `incident.updated`, `incident.assigned`, `maintenance.created`,
   `maintenance.updated`, `presence`.

The token is sent in the first frame rather than the URL, so it does not land in access logs.
`lib/api/realtime_client.dart` implements this handshake.

## AI detection

The AI packages are optional (`requirements-ai.txt`) and the model weights are **not** in
this repo. On the first detection, Ultralytics downloads `YOLO_MODEL_PATH` (default
`yolov8n.pt`) if it is allowed network access. Without the packages or weights,
`GET /ai/health` says `unavailable` and `POST /ai/detect` returns **503** with an explanatory
message; the rest of the API keeps working.

`POST /ai/detect` accepts multipart `file` plus optional `camera_id`, stores each detection
in PostgreSQL and returns label, confidence and bounding box. Production should run
detection in a worker queue with a GPU rather than inside the request cycle.

## Security notes

- Set `JWT_SECRET` to a long random value; the checked-in default is dev-only and the app
  refuses to start with it when `ENVIRONMENT=production`.
- Keep `.env` out of version control. The client only gets a public base URL.
- No public signup. Admin dashboard login only; role and active changes are Admin-only and
  re-checked server-side.
- The session cookie is HttpOnly and Secure in production. Keep `CORS_ORIGINS` explicit when
  `allow_credentials=True`: browsers reject wildcards with credentials.
- Rate-limit login and detection endpoints at the gateway for production.
- Never put the FCM service account, database password or JWT secret in the Flutter client.

## What is still simulated

Camera video, hardware telemetry and YOLO weights are not included. The Flutter screens use
the local camera dataset; accounts, incidents, contacts, notifications and push devices are
stored here.
