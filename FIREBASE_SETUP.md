# Terra Security — Firebase setup

This project's website is the Flutter console in `lib/` (web build). Its secure
backend is FastAPI in `backend/`. Firebase sits behind that backend: the API
uses the Firebase Admin SDK for Firestore, Storage, Authentication token
verification and Cloud Messaging, and it is the only writer. That keeps one
project and one database shared by the website and the Android app.

```
Flutter web (admin)  ─┐
Android app          ─┼─► FastAPI /api/v1 ─► Postgres (operational)
Firebase Auth        ─┘        │              └► Firestore (shared cloud copy)
                               ├► Firebase Storage (evidence)
                               └► FCM (push to registered devices)
```

## 1. Create the project

1. Firebase console → **Add project** (e.g. `terra-security`).
2. **Build → Authentication → Sign-in method → Email/Password → Enable.**
3. **Build → Firestore Database → Create database** (production mode).
4. **Build → Storage → Get started** (production mode).
5. **Project settings → Service accounts → Generate new private key.**
   Save the JSON outside the repository, e.g.
   `C:\secrets\terra-firebase.json`, and never commit it.
6. Copy `backend/.env.example` to `backend/.env` and fill in:

```env
FIREBASE_PROJECT_ID=terra-security
FIREBASE_CREDENTIALS_FILE=C:/secrets/terra-firebase.json
FIREBASE_STORAGE_BUCKET=terra-security.firebasestorage.app
AI_INGEST_TOKEN=<python -c "import secrets; print(secrets.token_urlsafe(32))">
```

`FCM_SERVICE_ACCOUNT_FILE` is still accepted; `FIREBASE_CREDENTIALS_FILE` is
used for push too when it is the only one set. `FIREBASE_CREDENTIALS_JSON`
accepts the same JSON inline for hosts without a filesystem.

## 2. Deploy the rules

From the project root, with the Firebase CLI installed and logged in:

```bash
firebase use terra-security
firebase deploy --only firestore:rules,firestore:indexes,storage:rules
```

`firestore.rules` and `storage.rules` deny every client write. Reads require a
signed-in Firebase user whose custom claim `role` is `admin` or `security`.
The Admin SDK used by FastAPI bypasses the rules, so the API keeps working.

Set the claim for each account (after the user exists in Firebase Auth):

```bash
cd backend
python -m app.firebase_cli --email admin@site.com --role admin
python -m app.firebase_cli --email guard@site.com --role security
python -m app.firebase_cli --status
```

The client must refresh its ID token (sign out/in) after a claim changes.

## 3. First administrator

The console still allows only administrators. There is no sign-up.

```bash
cd backend
python -m app.seed --email admin@site.com --name "Site Admin" --demo-data
```

That creates the Terra admin row (password prompt, bcrypt-hashed). Then either:

* **Local login** (no Firebase key in the client): the email/password above.
* **Firebase login**: create the same email in Firebase Authentication, build
  the console with
  `--dart-define=TERRA_FIREBASE_API_KEY=<Web API key>` (Project settings →
  General → Web API Key), and sign in with the Firebase password. The API
  verifies the ID token, matches the email to the admin row and issues its own
  session. A Firebase account without a matching Terra admin row gets 403.

## 4. Data model (Firestore collections)

| Collection | Key | Main fields |
| --- | --- | --- |
| `admins` | user id | admin_id, email, name, role, active, firebase_uid |
| `security_team` | user id | member_id, name, initials, phone, role, availability, notification_tokens |
| `cameras` | camera id | camera_id, name, location, floor, status, last_update |
| `incidents` | client incident id | incident_id, type, severity, camera_id, location, description, image_url, image_path, date_time, status, assigned_to, response_timeline, source, detection_source, detected_at |
| `notifications` | notification id | notification_id, recipient, message, title, incident_id, created_at, read |
| `emergency_contacts` | contact id | contact_id, service_name, phone_number, note |
| `ai_events` | event id | event_id, camera_id, category, confidence, occurred_at, accepted, reason, incident_id |

The API mirrors these automatically after incident, camera, contact, team,
notification and AI-event changes. `POST /api/v1/firebase/sync` (admin)
backfills everything, and `GET /api/v1/firebase/status` reports exactly what is
configured.

Existing Postgres databases need the new columns. For a fresh demo, drop and
recreate the database (`AUTO_CREATE_TABLES=true` recreates tables on start); in
production add a migration for the new `users` profile columns, the incident
`image_url/image_path/source/detection_source/detected_at` columns, the
notification `recipient` column and the `ai_events` table.

## 5. Android application

Use the same Firebase project and the same API. The Android app must not create
its own database.

1. `flutterfire configure` in the Android project, or add
   `google-services.json` from the same Firebase project.
2. Point the app at the API with
   `--dart-define=TERRA_API_BASE_URL=http://<host>:8000`.
3. Sign in with Firebase Authentication (email/password) and send the ID token
   as `Authorization: Bearer <idToken>`; `/auth/me` accepts it directly. Add
   `firebase_messaging` to the Android build (the web console deliberately
   stays package-free), get the FCM token and register it:

```http
POST /api/v1/notifications/devices
Authorization: Bearer <idToken>
{"platform": "android", "token": "<fcm token>"}
```

Registered admin/operator tokens receive incident, assignment, status and AI
detection pushes. `GET /notifications/push/status` and `POST
/notifications/test` (admin) report real delivery.

## 6. External AI detection

Nothing detects emergencies today. The ingest route is ready for a real model:

```bash
curl -X POST http://127.0.0.1:8000/api/v1/ai/events \
  -H "Content-Type: application/json" \
  -H "X-AI-Token: $AI_INGEST_TOKEN" \
  -d '{
    "event_id": "cam14-2026-11-28T10:15:00Z",
    "camera_id": "CAM-14",
    "category": "fire_smoke",
    "confidence": 0.91,
    "occurred_at": "2026-11-28T10:15:00Z",
    "source": "yolo-fire-v1"
  }'
```

* `event_id` is unique: retries return the original result, never a duplicate.
* `confidence` below `AI_MIN_CONFIDENCE` is stored but rejected with a reason.
* Accepted events create an incident (source `ai`, detection source and
  detection time stored), an incident timeline entry, a notification and an FCM
  push, and are mirrored to Firestore.
* Categories: `fire_smoke`, `intrusion`, `suspicious_activity`, `violence`,
  `accident`. `GET /api/v1/ai/ingest/status` says plainly whether ingestion is
  configured and that no detection is running.

## 7. Reports

`GET /api/v1/analytics/summary?range=week|month|day` accepts `date_from` and
`date_to` (ISO) and returns totals, unresolved, severity and type breakdowns,
average response and resolution time, camera availability and per-member team
performance. `GET /api/v1/analytics/export.csv` returns the same report as CSV
(admin only).

## 8. What still needs your configuration

* A real Firebase project and service account (above).
* A Web API key in the console build for Firebase login.
* `firebase_messaging` + `google-services.json` in the Android app for device
  push; the server, registry and payloads are ready.
* An actual AI model / camera stream calling `/ai/events`. Until then the UI
  and API both say detection is not running.
