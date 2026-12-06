# Terra Security

A Flutter security-operations app for a monitored site: a control-room console for administrators,
a responder portal for security members, a camera/site monitor, an AI-detection screen, and a real
native Android **siren + vibration** alarm that rings when a critical incident is open.

Built with **zero third-party packages** so it compiles on FlutLab and anywhere else without a
single dependency download. The optional backend (`backend/`) is FastAPI + PostgreSQL + Firebase.

---

## Highlights

- **Two experiences, one codebase** — administrator console (dashboard, cameras, site map, AI
detection, emergency centre, history, analytics, maintenance, team, access passes, settings) and a
responder portal for security members (My shift, Alerts, Assigned, Contacts, Notifications).
- **Real phone alarm** — a native Kotlin `ToneGenerator` two-tone siren over a `terra/alarm` method
channel, with a light 400 ms buzz / 500 ms pause vibration. It rings only for an armed,
open critical/high alert and stops on acknowledge, status change, resolve, silence or sign-out.
- **Runtime language switching** — English ⇄ Arabic across every screen (including sentences built
around live values), with RTL layout, while the product name, numbers, codes and emails stay as-is.
- **Responsive shell** — bottom navigation + drawer on phones, permanent sidebar at 1120 px and up,
dark/light themes, and swipe navigation between the five primary tabs.
- **Honest states** — anything not wired to a real service says so ("Demo data", "Not connected",
"Not configured") instead of simulating success.
- **Zero packages** — `pub get` downloads nothing, so no analyzer cascade can break the build.

## Tech stack

| Layer | Technology |
| --- | --- |
| App | Flutter / Dart (SDK `>=2.17.0 <4.0.0`), no third-party packages |
| Charts, snapshots, blueprints | `CustomPainter` (no chart library) |
| Android siren | Kotlin `ToneGenerator` + `Vibrator`/`VibrationEffect` via `MethodChannel` |
| Backend (optional) | Python, FastAPI, SQLAlchemy, PostgreSQL, JWT/bcrypt, HttpOnly cookie sessions |
| Cloud (optional) | Firebase Auth token verification, Firestore, Storage, Cloud Messaging |
| AI detection (optional) | Python, OpenCV, YOLO (`/api/v1/ai/*` and the legacy `/detect` contract) |
| Realtime (prepared) | WebSocket `/api/v1/ws/events`, plus an opt-in SSE transport on web |

## Repository layout

```
lib/                 Flutter app (screens, widgets, services, API client, i18n)
lib/screens/         15 screens: login, dashboard, cameras, map, AI, incidents, history,
                     portal, team, access, contacts, analytics, maintenance,
                     notifications, profile, settings
lib/services/        alarm (native/web/stub), auth, backend sync, storage, CSV, SSE, AI client
lib/api/             JSON client, DTOs, per-domain services, WebSocket transports
lib/i18n*.dart       tr() lookup, console/portal/UI phrase maps, runtime sentence fragments
android_native/      Kotlin siren files to paste into FlutLab's generated android/ folder
backend/             FastAPI + PostgreSQL + Firebase scaffold, seed script, endpoint docs
docs/                (not present) see README sections for the API and data contracts
```

## Quick start

### On FlutLab (no local SDK needed)

1. Create/open a Flutter project in FlutLab.
2. Replace its `lib/`, `pubspec.yaml`, `analysis_options.yaml` with this repository's copies.
3. Run **Pub Get** — nothing is downloaded.
4. For the Android siren, paste the three files from `android_native/` into the generated
   `android/` folder (steps below) and add `VIBRATE` + `android:label="Terra Security"` to the
   manifest.
5. Build the APK, uninstall any older copy of the app, install, sign in, arm the alarm and tap
   **Test siren**.

### Locally

```bash
flutter pub get
flutter run                       # Android device/emulator for the real siren
flutter run -d chrome             # web build (WAV siren, CSV downloads, desktop alerts)
```

Point the app at a backend when it is not on `127.0.0.1:8000`:

```bash
flutter run --dart-define=TERRA_API_BASE_URL=https://api.example.com
```

### Backend (optional)

```bash
cd backend
pip install -r requirements.txt
python -m app.seed --email admin@site.com --name "Site Admin" --demo-data
uvicorn app.main:app --reload --port 8000
```

See [`backend/README.md`](backend/README.md) and [`FIREBASE_SETUP.md`](FIREBASE_SETUP.md).
Never commit `backend/.env`.

## Native Android siren

Flutter core cannot loop an audio file on a phone without a package, so the siren is a platform
channel call into Kotlin.

| Paste this file | Into this path in FlutLab |
| --- | --- |
| `android_native/AlarmSiren.kt` | `android/app/src/main/kotlin/<package>/AlarmSiren.kt` |
| `android_native/MainActivity.kt` | `android/app/src/main/kotlin/<package>/MainActivity.kt` |
| `android_native/AndroidManifest.xml` | apply its two changes to `android/app/src/main/AndroidManifest.xml` |

`<package>` is the folder the stock `MainActivity.kt` already sits in (for the default template,
`com.example.emergency`), and every `.kt` file must start with that same `package` line. The
manifest needs `<uses-permission android:name="android.permission.VIBRATE" />` and
`android:label="Terra Security"`. Troubleshooting lives in [`android_native/README.md`](android_native/README.md).

## Status and roadmap

- Working: UI, navigation, roles/permissions, incident workflow, alarm + siren, Arabic/English,
  CSV export, analytics over demo data.
- Needs a backend to be real: authentication, persistence, camera telemetry, push notifications.
- Next: connect every screen to `/api/v1/*`, add `firebase_messaging` for Android push, then wire
  the AI detector to create alerts that reach both the app and a web dashboard.

## License

No license file yet. Until one is added, all rights are reserved by the author.

---

## Detailed documentation

### Terra Security — Flutter console (FlutLab ready)

A dark or light, lime-accented security app with two experiences: the administrator console
(dashboard, camera management, four-floor site map, AI detection, alarm / incident workflow,
incident history with CSV export, editable emergency contacts, maintenance, notifications and
analytics) and a responder portal for security members (My shift, Alerts, Assigned, Contacts,
Notifications). It also has a security-team roster and the control-room side of an access gate.
Five primary tabs, a persistent desktop sidebar at 1120 px and wider, and a drawer plus bottom
navigation on phones and tablets.

**Access is verified by the backend.** There is no sign-up and no visitor account. The FastAPI
backend accepts an active administrator or security member (bcrypt + JWT), the session is an
HttpOnly cookie on web, and the role decides whether the console or the responder portal opens.
A security member's sign-in also opens a pending access pass that an administrator confirms or
declines on the Access page; the pass is a device-local prototype, like the web build.

**Zero third-party packages.** `pub get` downloads nothing, so it finishes instantly on
FlutLab and cannot fail with the `Target of URI doesn't exist: package:...` cascade that
broke the earlier upload.

---

## Screens

### Primary tabs (bottom bar + swipe)

| # | Screen | What it does |
| --- | --- | --- |
| 0 | **Dashboard** | Real-time status strip, 12 computed stat cards (cameras, emergencies, critical, resolved, security team, average response), 6 charts including emergency statistics, recent incidents, 6 quick actions, emergency card, activity feed, arm/home/disarm |
| 1 | **Cameras** | All cameras, search, status + floor filters with counts, sort, refresh that really reloads data, inspector with health, maintenance, report flow and admin edit |
| 2 | **Site map** | Ground Floor, Level 1, Parking, Rooftop. Markers coloured by status, tappable, per-floor counts and legend |
| 3 | **AI detection** | Person / motion / intrusion / restricted-area / suspicious cards, upload, bounding boxes, history, raise incident. Stays **Not connected** until a backend answers `/health` |
| 4 | **Emergency center** | Every emergency: six types, four severities, search, type / severity / status filters, acknowledge, assign a team member, move to in progress, resolve, reopen and open the full record. Read-only for non-handling roles |

### Security-member portal (operator role)

A security member signs in to the responder portal instead of the console. It has its own
five-tab bottom bar and drawer, and reads the same incident queue, roster, contacts and
notifications the control room uses:

| Tab | What it does |
| --- | --- |
| **My shift** | Greeting, role and on-duty count, the member's access pass and its status, a critical-alert strip, assigned / open / unread / on-duty counters, the queued assignments and the emergency lines |
| **Alerts** | Every incident still open on site, highest severity first, with Acknowledge / Start response / Resolve and a confirmed call to the right emergency line |
| **Assigned** | The incidents the control room assigned to this member, with the same workflow buttons |
| **Contacts** | Official emergency numbers with a confirmed call action, plus the team on duty |
| **Notifications** | The alerts and assignments addressed to this member, with mark read, open the record and clear |

**Mobile adaptations of the gate:** the pass is shown as the code the gate types (a phone cannot
scan a QR displayed on its own screen); the app records and shows the pending / confirmed /
declined state but does not lock the portal while a pass is waiting, because both sides of the
gate would otherwise need two signed-in devices. A security member's pass is created on sign-in
and confirmed from **Access requests** in the administrator drawer.

### Secondary pages (menu button, top-left)

| Page | What it does |
| --- | --- |
| **Security team** | The roster: search and filter by role, add a member, edit their role / title / phone / email, switch emergency notifications per member, disable a member (they stop being offered for assignment) or remove them. Administrators manage; the portal lists who is on duty |
| **Access requests** | The control room's side of the gate: type or scan a pass code, review every waiting request, confirm or decline it, reissue an expired pass, or issue a pass for an active member. Administrator only |
| **Incident history** | Every incident ever recorded: free-text search, date range (today / 7 / 30 days / all / custom picker), type, severity and status filters, full-record view, CSV export of exactly the filtered rows, and an update log with every acknowledgement, assignment and status change |
| **Emergency contacts** | Police 122, Ambulance 123, Civil Protection / Fire 180, Gas 129 and the site team. Call Now opens a real `tel:` link after the operator taps it. An admin can edit a contact or add one; the list is saved on the device |
| **Incident detail** | Full record for one emergency: id, type, severity, camera, location, timestamps, description, evidence state, assigned member, status, complete response timeline (every update with actor and time) and the workflow actions |
| **Analytics** | Daily / weekly / monthly incidents, most active and most problematic cameras, categories, estimated uptime, performance overview, range filters, two CSV exports |
| **Maintenance** | New request (problem, connection failure, frozen frame, damaged camera), pending / in-progress / completed, technician notes, report timestamp, search + filters, detail workflow |
| **Notifications** | In-app notification centre with unread count, mark one / mark all read, severity styling, history, realtime status |
| **Profile and roles** | Signed-in user, full permission matrix, session and security notes, sign out |
| **System settings** | Admin only: site name, emergency + security-team numbers, SSE endpoint, in-app notification toggle, user roles and account access |

**Swipe navigation** still works between the five primary tabs (60 px or a 180 px/s flick).
Tab taps and swipes animate a direction-aware fade + slide; `IndexedStack` keeps every tab
alive, so scroll position, map selection and search text survive a switch. The drawer pages
open as pushed routes so the tab state is untouched.

### Desktop, themes and feedback

- At **1120 px and wider** the drawer becomes a permanent 276 px sidebar, the bottom bar is
  hidden and the header shows the current page name instead of a second logo. The content
  column is capped at 1560 px so wide monitors do not stretch cards into unreadable lines.
- **Dark and light modes** share one palette. Light mode keeps the lime identity with a
  darker `#456B00` accent for contrast on white; dark mode is the original control-room
  palette. Switch it in **Profile -> Appearance** or from the navigation panel. The choice
  lasts for the session only (no browser storage).
- **English / Arabic:** the header button ("ع" while English, "EN" while Arabic) and
  the drawer's language entry switch the whole interface to Arabic and flip the app to
  right-to-left through `Directionality`. Every label, card, chip, filter, tab, tooltip,
  form hint, validation message, toast, empty state, bottom sheet and dialog passes through
  `tr()` (`i18n.dart`), which looks the phrase up in four plain-Dart maps: the web build's
  519 phrases, the portal/Team/Access vocabulary, the console/shared labels and
  `i18n_ui.dart` (screens, sheets, widgets, demo site vocabulary and messages). Sentences
  built at runtime around a value are translated by `phraseParts`, so
  `19 of 24 cameras reporting` becomes `19 من 24 كاميرا` with the number untouched. That
  table holds only fragments that occur in a sentence the app actually builds or renders.
  Demo data, incidents, notifications, activity, the roster, passes and maintenance
  requests are stored in plain English and translated where they are drawn, so switching
  to Arabic and back updates every row, not just the labels.
  Two things deliberately stay as they are: the product name (Terra / Terra Security) and
  numbers, codes, camera ids and emails. Relative times ("3m ago"), month names, dates and
  durations are localized inside `relativeAge`, `dateTimeLabel` and `durationLabel`; CSV
  exports deliberately stay English. The choice lasts for the session only, like the web
  build (which always opens in English).
- **Consistent feedback:** success toasts carry a check icon, form failures use
  `TerraErrorBanner`, buttons expose a spinner while busy, `EmptyState` can offer a clear
  filter action, and `TerraLoading` is the shared loading block for the API migration.
- Status indicators are text + colour, never colour alone; controls use 34-48 px tap targets
  and the theme sets a visible focus colour for keyboard navigation.

---

## Uploading to FlutLab

1. Create (or open) a Flutter project in FlutLab.
2. Replace its `lib/` with this one and overwrite `pubspec.yaml`, `analysis_options.yaml`
   and `README.md`. Keep the folder structure exactly:

```
pubspec.yaml
analysis_options.yaml
README.md
lib/
  main.dart
  actions.dart
  models.dart
  theme.dart
  demo_data.dart
  security_center.dart
  i18n.dart
  i18n_strings.dart
  i18n_console.dart
  i18n_ui.dart
  emergency.dart
  dialer.dart
  dialer_stub.dart
  dialer_web.dart
  sheets.dart
  screens/
    login_screen.dart
    dashboard_screen.dart
    cameras_screen.dart
    site_map_screen.dart
    ai_monitoring_screen.dart
    incidents_screen.dart
    incident_history_screen.dart
    security_portal_screen.dart
    team_screen.dart
    access_screen.dart
    emergency_contacts_screen.dart
    analytics_screen.dart
    maintenance_screen.dart
    notifications_screen.dart
    profile_screen.dart
    settings_screen.dart
  api/
    api_client.dart
    api_config.dart
    api_exception.dart
    auth_api.dart
    users_api.dart
    cameras_api.dart
    alerts_api.dart
    incidents_api.dart
    maintenance_api.dart
    analytics_api.dart
    ai_api.dart
    dto.dart
    realtime_client.dart
    realtime_socket.dart
    realtime_socket_stub.dart
    realtime_socket_web.dart
    transport.dart
    transport_stub.dart
    transport_web.dart
  widgets/
    backend_status_card.dart
    charts.dart
    common.dart
    command_palette.dart
    incident_widgets.dart
    intro.dart
    painters.dart
    security_mode_card.dart
    snapshot.dart
  services/
    alarm.dart
    alarm_stub.dart
    alarm_web.dart
    auth_service.dart
    backend_sync.dart
    browser_notifications.dart
    browser_notifications_stub.dart
    browser_notifications_web.dart
    ai_detection_api.dart
    ai_transport.dart
    ai_transport_stub.dart
    ai_transport_web.dart
    auth_service.dart
    demo_auth.dart
    csv_export.dart
    csv_export_stub.dart
    csv_export_web.dart
    image_source.dart
    image_source_stub.dart
    image_source_web.dart
    picked_image.dart
    realtime_notifications.dart
    realtime_notifications_stub.dart
    realtime_notifications_web.dart
```

3. Run **Pub Get** (FlutLab: `Pub Commands` -> `pub get`). Nothing to download.
4. Start the backend (see below) and create the administrator.
5. Press **Run**. The intro plays once, then the admin sign-in screen.

### First administrator

The app no longer ships demo accounts. Create the admin on the server; the password is
hashed with bcrypt and never appears in source control or in the app:

```bash
cd backend
python -m app.seed --email admin@site.com --name "Site Admin" --demo-data
```

The command prompts for the password. Alternatively, set `SETUP_TOKEN` on the server and
call `POST /api/v1/auth/setup` once (it refuses as soon as an admin exists).

Point the app at the API when it is not on `127.0.0.1:8000`:

```bash
flutter run --dart-define=TERRA_API_BASE_URL=https://api.example.com
```

The sign-in screen shows the admin API URL it is using and reports the server's own error
(wrong password, disabled account, non-admin role, or an unreachable API).

### Demo accounts (offline only)

So the two experiences can be checked without starting the backend, the login form lists
three demo accounts. Every one uses the password **`terra123`**:

| Email | Door | What it opens |
| --- | --- | --- |
| `admin@terra.security` | Administrator | The whole console: dashboard, cameras, analytics, team, access passes, settings |
| `zara@terra.security` | Security member | Responder portal for `ZK` (Zara Khan): assigned incidents, pass, contacts |
| `alex@terra.security` | Security member | Responder portal for `AM` (Alex Mensah), a different assignment list |

Tap a row on the sign-in form to fill the email and password. These accounts are checked
**only after** the admin API has failed to answer, so a running backend still decides who
gets in; the member door still requires an ID card photo. The list lives in
`lib/services/demo_auth.dart`.

### FlutLab / web notes

- FlutLab builds for **web (JavaScript)**. `dart:html` is used only in `dialer_web.dart`,
  `services/*_web.dart` and `services/realtime_notifications_web.dart`, reached through
  conditional imports. Do **not** switch the project to a WASM-only build: `dart:html` is
  unavailable there.
- `analysis_options.yaml` ignores `deprecated_member_use` and
  `avoid_web_libraries_in_flutter`, and deliberately does **not** include
  `package:flutter_lints` (not a dependency).
- The AI page talks to `http://127.0.0.1:8000` by default. The FlutLab preview runs in
  your browser, so "localhost" means the computer running the browser. The Python backend
  must send CORS headers or the browser blocks the request.
- CSV export downloads a `.csv` file in the browser. On Android/iOS/desktop it copies the
  CSV to the clipboard and writes it to the system temp folder instead, and says so.
- A reload keeps the session when the browser accepted the HttpOnly cookie (same-site
  API). If the API is on another site and the cookie is blocked, sign-in still succeeds for
  the tab through the in-memory bearer token, and a reload asks for the password again.

### Native Android siren

Flutter core cannot loop an audio file on Android without a package, so the siren is a
platform-channel call into Kotlin. The files live in `android_native/` in this project and are
pasted into FlutLab's generated `android/` folder:

| Paste this file | Into this path in FlutLab |
| --- | --- |
| `android_native/AlarmSiren.kt` | `android/app/src/main/kotlin/<package>/AlarmSiren.kt` |
| `android_native/MainActivity.kt` | `android/app/src/main/kotlin/<package>/MainActivity.kt` (replaces the stock one) |
| `android_native/AndroidManifest.xml` | apply its two changes to `android/app/src/main/AndroidManifest.xml` |

`<package>` is the folder the stock `MainActivity.kt` already sits in, and every `.kt` file must
start with that same `package ...` line (for the default template, `com.example.emergency`). The
manifest needs `<uses-permission android:name="android.permission.VIBRATE" />` and
`android:label="Terra Security"`. Full steps and a troubleshooting table are in
`android_native/README.md`.

The channel is `terra/alarm` with three methods - `isAvailable`, `start`, `stop` - and it is
implemented in `lib/services/alarm_native.dart`. The siren alternates two
`ToneGenerator` emergency tones on `STREAM_ALARM` (550 ms each), and the vibration is a
400 ms light buzz with a 500 ms pause, repeated.

When the siren stops: the triggering alert is acknowledged, moved to in progress or resolved, the
alarm is silenced from the panel, the user signs out, or the activity is destroyed. An open
critical/high alert is the only thing that can start it, and a second siren never stacks on top
of one that is already ringing.

### Android launcher name

The name under the icon on the phone does **not** come from Dart code. Android reads
`android:label` from `android/app/src/main/AndroidManifest.xml`, a folder FlutLab generates
when it builds the APK, and FlutLab fills that label from the **project name**. A FlutLab
project called `emergency` therefore installs as "emergency" even though
`MaterialApp(title: 'Terra Security')` in `lib/main.dart` is correct (that title only labels
the app internally, and the browser tab on web).

To install it as **Terra Security**:

1. Rename the FlutLab project to `Terra Security` in the project settings, or, if FlutLab
   shows the generated `android/` folder, set `android:label="Terra Security"` in
   `android/app/src/main/AndroidManifest.xml`.
2. Rebuild the APK - the label is baked into the package.
3. Uninstall the old app on the phone before installing the new APK. Android caches the
   launcher label per package id, so installing straight over the old copy can keep showing
   the previous name.

On Google Play the listing title is set separately in the Play Console; the manifest label is
the name shown on the device.

---

## Authentication and roles

**Administrator-only, verified by the backend.** `lib/services/auth_service.dart`
(`ApiAuthGateway`) talks to the FastAPI service in `backend/`; there is no local account
list, no hardcoded password and no fallback that pretends to sign you in.

- `POST /api/v1/auth/login` verifies the bcrypt hash and then **rejects any role other than
  `admin`** with 403. Operator and viewer accounts may exist for notification delivery, but
  they cannot enter this console.
- On web   the server sets an **HttpOnly, SameSite=Lax session cookie** (`terra_session`
  by default, see `backend/.env.example`). Page scripts cannot read it; API calls send it with
  `withCredentials`. Native builds keep the bearer token in memory for the session.
- `GET /api/v1/auth/me` restores the session after a reload. Until it answers, the app shows
  a boot screen; with no valid session every internal route is replaced by the login page.
- `POST /api/v1/auth/logout` clears the cookie, and the app drops all local session state.
- The sign-in form shows the server's real error sentence: wrong password, disabled account,
  a viewer role with no experience to enter, or an unreachable API.
- **No public registration.** The `/signup` route was removed from the API, and the app has
  no sign-up screen. The first admin is created with `python -m app.seed` or the one-time
  `/auth/setup` route that requires `SETUP_TOKEN` and an empty admin table.
- Role and active changes go through `PATCH /api/v1/users/{id}/…`, admin-only and re-checked
  server-side. Hiding a control is never the only defence.

```
POST /api/v1/auth/login    { email, password }
  200 { access_token, token_type, expires_in, user } + Set-Cookie: HttpOnly session
  401 { detail: "Email or password is incorrect." }
  403 { detail: "This app is for administrators and security members." }

POST /api/v1/auth/setup    { name, email, password, setup_token }  (only with no admin yet)
POST /api/v1/auth/logout   -> { detail: "Signed out." } + cleared cookie
GET  /api/v1/auth/me       -> 200 { user } | 401
PATCH /api/v1/users/:id/role | /active   (admin only)
```

### Permission table

| Capability | Admin | Security Operator | Viewer |
| --- | --- | --- | --- |
| View dashboard / camera status / reports | yes | yes | yes |
| Monitor cameras | yes | yes | - |
| Handle alerts (ack, resolve, reopen, assign, call) | yes | yes | - |
| Create incident reports | yes | yes | - |
| Submit maintenance requests | yes | yes | - |
| Manage cameras (edit record) | yes | - | - |
| Manage users / roles | yes | - | - |
| Manage system settings | yes | - | - |

The same table lives in `rolePermissions()` in `models.dart`. It is checked in the UI (hidden
or locked controls), again in `SecurityCenter` write methods, and must also be enforced by
the backend. Restricted pages (`System settings`, user management) refuse to open without
the right. An admin cannot demote or disable their own account.

---

## Notifications

- In-app notification centre with unread badge, per-item **Mark read**, **Mark all read**,
  severity filter and full history.
- Styles differ by severity: stripe colour, icon tint, severity pill, and a tinted card for
  unread critical items.
- Notifications are generated by real app events: new incident, acknowledgement,
  assignment, status change, resolution, maintenance request opened / progressed /
  completed, settings or role changes, sign-in.
- **Desktop alerts (web).** The notification centre asks for the browser's Notification
  permission with an explicit **Enable desktop alerts** button and reports
  `Enabled` / `Blocked` / `Not enabled` / `Unsupported`. A granted permission shows a real
  desktop notification for new critical and high incidents. A denied permission is shown
  as blocked with instructions, never hidden.
- **Device push (FCM) is server-side and opt-in.** The backend registers device tokens
  (`POST /api/v1/notifications/devices`) and sends through Firebase Cloud Messaging with a
  service account that never reaches the app. The notification centre shows
  `Configured` / `Not configured` / `API offline`, the reason from the server and the number
  of registered devices. With no service account, the row says "not configured" instead of
  claiming a delivery.
- **Android push needs a client plugin.** This project deliberately has zero packages, so the
  Flutter build cannot request an FCM token by itself; the server side, the token registry and
  the per-incident payloads are ready, and adding `firebase_messaging` to the Android build is
  the remaining client step. The app says this instead of implying push already works.
- **Realtime is prepared, not active.** `lib/services/realtime_notifications.dart` exposes a
  Server-Sent Events transport (`EventSource` on web, unsupported elsewhere). It connects
  only when an admin saves an endpoint in System settings and taps **Connect**. The status
  card reports `Not configured` / `Connecting` / `Connected` / `Connection failed`, and
  the app never claims delivery until the stream is actually open.

SSE payload the app understands:

```
event: notification
data: {"title":"Intrusion detected","body":"CAM-07 Parking ramp","severity":"high"}
```

Severity accepts `critical`, `high`, `medium`, `low`. Malformed events are ignored.

---

## Maintenance

Each request carries: id (`MNT-...`), camera id + name, floor, fault type, description,
reporter, **creation timestamp**, status, technician and technician notes.

Fault types: **Camera problem**, **Connection failure**, **Frozen frame**,
**Damaged camera**.

Workflow: `Pending` -> `In progress` -> `Completed`. Completing a request requires a
technician note, clears the camera flag and returns a maintenance camera to online. The
request stays in the list as history. The screen has search over every field, status and
type filters, counts, and a detail sheet with the full timeline. Viewers can read requests
but not change them. Records are session-only demo state.

---

## Analytics

All numbers are derived from the same incident, camera and maintenance lists as the rest of
the app:

- **Daily / weekly / monthly incidents** - today, last 7 days, last 30 days.
- **Most active cameras** - incidents per camera in the selected range.
- **Most problematic cameras** - incidents + maintenance requests x2.
- **Incident categories** - all logged incidents.
- **Camera uptime** - estimated heuristic from connection, freshness and maintenance state,
  shown as bands and a site average. It is **not** a vendor SLA and the screen says so.
- **Security performance** - resolution rate, acknowledgement rate, camera availability,
  mean time to resolve (from the stored `resolvedAt` stamps), open criticals and open
  maintenance.
- **Date filters** - Today / Last 7 days / Last 30 days / Last 90 days.
- **Exports** - analytics CSV (summary + per-camera rows + trend) and incident CSV.

---

## Quick actions and emergency calling

The dashboard has six actions:

1. **Emergency incident** - records a real incident (severity, category, camera, text).
   It never dials anybody.
2. **Contact security** - opens the confirmed call sheet for the security team number.
3. **Send update** - posts a shift note to the activity feed.
4. **Inspect cameras** - switches to the Cameras tab.
5. **Open site map** - switches to the Map tab.
6. **Maintenance report** - opens the maintenance request form.

Emergency numbers live on the **Emergency contacts** page: Police **122**, Ambulance
**123**, Civil Protection / Fire **180**, Gas **129**, plus the site security team. An admin
can edit any line or add another. Call Now is a real `tel:` link on web, and every call is
logged in the activity feed; on platforms without a dialer the number is copied and the app
says exactly that. Nothing dials automatically, and there is no fake "call connected" state.

---

## What is real and what is demo

- **Camera data, snapshots, incidents, notifications, maintenance and users are a local
  demo dataset.** Every relevant screen carries a "Demo data" / "SAMPLE" footer.
- **Incident workflow changes are saved immediately on the device.** Acknowledging,
  assigning, moving to in progress, resolving, reopening and every timeline entry are written
  to `window.localStorage` (web build), so the Emergency Center and the history survive a
  reload. Native builds keep them for the session.
- **The same log is mirrored to the backend database** through
  `POST /api/v1/incidents/sync` (idempotent, keyed by the incident id, with its full event
  timeline). When the API is unreachable the history page says so and keeps the device copy,
  instead of implying a shared database.
- **Snapshot images are drawn placeholders**, not photographs, and are labelled
  "Static snapshot - not live video". The app never calls a still frame a live stream.
- **AI detection is inert until you connect a backend.** No `/health` answer means
  "Not connected", a disabled run button and a SAMPLE history badge.
- **Site health %, camera health, average frame age and camera uptime are heuristics** over
  the demo data, not vendor metrics.
- **Real functionality:** admin sign-in and session restore, search, filters, sorting,
  refresh, floor switching, marker selection, acknowledge/assign/in progress/resolve/reopen,
  incident creation, alarm siren (web) + phone alarm sound and vibration, editable emergency
  contacts, `tel:` dialing, incident
  database sync, timeline history, maintenance workflow, role checks, form validation,
  in-app and desktop notifications, mark-as-read, analytics calculations, CSV export,
  clipboard, swipe navigation, SSE transport (opt-in).
- **Not connected:** camera video and hardware telemetry. The screens still read the local
  camera dataset; the FastAPI/PostgreSQL service stores users, incidents, contacts,
  notifications and device tokens. Android FCM token registration needs a messaging plugin
  at build time (see Notifications).
- **Floor plans are schematic**, illustrative rather than architectural.

---

## Backend preparation

`backend/` is a working FastAPI + PostgreSQL scaffold, not a deployed service. It is kept
out of the Flutter runtime so the demo still builds and runs with zero packages.

- **Auth:** bcrypt password hashes, JWT bearer tokens **and** HttpOnly cookie sessions,
  administrator and security-member sign-in (the role chooses the console or the responder
  portal), no public signup, one-time `SETUP_TOKEN` bootstrap, active account checks and role
  dependencies re-evaluated on every request.
- **Incidents:** `client_id` upsert with a full `incident_events` timeline, filtered history,
  CSV export, assignment and push-on-change.
- **Contacts:** the four national lines are seeded once and editable through admin-only
  routes.
- **Notifications:** an in-app notification log, a device-token registry and FCM HTTP v1
  delivery with a service account kept on the server. Without one, the API reports
  `configured: false` and the reason.
- **Data:** SQLAlchemy models for users, cameras, camera status history, alerts, incidents,
  maintenance requests and detections.
- **Realtime:** authenticated WebSocket at `/api/v1/ws/events`; token arrives in the first
  frame, never the URL. Camera status, alert, incident and maintenance mutations broadcast.
- **Analytics:** server-side aggregates for range summaries, per-camera breakdown and
  categories. No dashboard math is duplicated in SQL by the browser.
- **AI:** optional OpenCV + YOLO detection; `/api/v1/ai/health` reports availability and
  `/api/v1/ai/detect` returns 503 instead of pretending when dependencies/weights are absent.

Flutter API services live in `lib/api/` (`auth`, `users`, `cameras`, `alerts`, `incidents`,
`maintenance`, `analytics`, `ai`) over one JSON `ApiClient`, with conditional `dart:html` /
`dart:io` transports. The client only knows `TERRA_API_BASE_URL`; database passwords, JWT
secrets and model weights stay on the server. Set the base URL at build time:

```bash
flutter run --dart-define=TERRA_API_BASE_URL=http://127.0.0.1:8000
```

System settings now includes an opt-in **Check connection** card that calls `/health` and
reports the API, database and AI state. The demo screens continue to use local state until
they are migrated; this is deliberate and stated in the UI.

Backend setup, environment variables, endpoint table and security notes are in
[`backend/README.md`](backend/README.md). Do not commit `backend/.env`.

---

## AI backend contract

`lib/services/ai_detection_api.dart` is the only place that knows the wire format.
The newer scaffold uses authenticated `/api/v1/ai/*` routes; this section documents the
legacy, standalone AI wire format that the current AI screen speaks, so the two are not
confused.

```
GET  /health
     -> { "status": "ok", "model": "yolov8n", "device": "cpu", "message": "..." }

POST /detect            multipart/form-data
     file      = <image>            (required, field name "file")
     camera_id = <CAM-01>           (optional)
     -> { "detections": [ { "label": "person", "confidence": 0.93,
                            "box": [x, y, w, h] } ],   // normalised 0..1
          "image_width": 1280, "image_height": 720,
          "model": "yolov8n", "inference_ms": 84 }

GET  /detections?limit=50
     -> { "detections": [ { "id": "det-1", "label": "person", "camera_id": "CAM-01",
                            "timestamp": "2026-11-25T10:00:00Z",
                            "confidence": 0.93, "box": [0.1, 0.2, 0.3, 0.4] } ] }
```

Accepted aliases: `score`/`conf` for confidence, `class`/`name` for label, `bbox` for box,
`width`/`height` for the image size. Boxes may be absolute pixels if `image_width` and
`image_height` are sent. An optional API key is sent as `Authorization: Bearer <key>`.

### Legacy minimal Python starting point (OpenCV + YOLO)

Not the scaffold in `backend/`; retained as a minimal reference for the existing AI
screen contract. Not tested here.

```python
# backend/main.py  ->  uvicorn main:app --reload --port 8000
from fastapi import FastAPI, File, Form, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from ultralytics import YOLO
import cv2, numpy as np, time

app = FastAPI()
app.add_middleware(CORSMiddleware, allow_origins=["*"],
                   allow_methods=["*"], allow_headers=["*"])
model = YOLO("yolov8n.pt")

@app.get("/health")
def health():
    return {"status": "ok", "model": "yolov8n", "device": "cpu",
            "message": "YOLO is loaded and ready."}

@app.post("/detect")
async def detect(file: UploadFile = File(...), camera_id: str = Form(None)):
    frame = cv2.imdecode(np.frombuffer(await file.read(), np.uint8), cv2.IMREAD_COLOR)
    h, w = frame.shape[:2]
    started = time.time()
    boxes = model(frame, verbose=False)[0].boxes
    detections = []
    for box in boxes:
        x1, y1, x2, y2 = (float(v) for v in box.xyxy[0])
        detections.append({
            "label": model.names[int(box.cls[0])],
            "confidence": float(box.conf[0]),
            "box": [x1 / w, y1 / h, (x2 - x1) / w, (y2 - y1) / h],
        })
    return {"detections": detections, "image_width": w, "image_height": h,
            "model": "yolov8n", "inference_ms": int((time.time() - started) * 1000)}
```

For the history endpoint, persist the last N detections (SQLite, a JSON file, anything)
and return them newest first.

---

## CSV exports

`SecurityCenter.buildIncidentCsv()`:

```
Incident ID, Category, Description, Camera ID, Camera, Location, Floor,
Timestamp, Severity, Status, Assigned operator, Resolution notes,
Acknowledged at, Resolved at, Response seconds, Updates, Last update
```

The history page exports only the rows currently filtered.

`SecurityCenter.buildAnalyticsCsv(range)` writes a summary block, one row per camera
(incidents, maintenance requests, estimated uptime) and the trend buckets for the selected
range.

Quotes are escaped, and values containing a comma, quote or newline are wrapped.

---

## How the "last 2 minutes" rule works

`Camera.freshness` is the single source of truth:

- **fresh** - newest frame is 2 minutes old or less
- **stale** - 2 to 8 minutes
- **lost** - offline, maintenance, or nothing for over 8 minutes

`SecurityCenter` ticks every 8 seconds, so relative ages stay accurate and online cameras
"receive" newer frames. A thin bar under each thumbnail shrinks as the frame ages.

Site health = connectivity x 0.6 + freshness x 0.4, minus 5% per active critical incident
and 1% per other active incident, clamped to 0..1.

---

## What each file does

| File | Purpose |
| --- | --- |
| `main.dart` | App shell: intro, sign-in gate, responsive desktop sidebar / mobile drawer, header, 5-tab `IndexedStack`, swipe pager, transitions, bottom nav badges |
| `theme.dart` | Colours, typography, enum -> label / colour / icon mapping (severity, status, floor, role, maintenance, realtime) |
| `models.dart` | `Camera`, `AlertEvent` (with `IncidentStatus` incl. in progress, `IncidentCategory`, response timestamps), `AppUser`, `Permission`, `AppNotification`, `MaintenanceRequest`, `SystemSettings`, `CameraActivity`, floors, maps |
| `demo_data.dart` | 14 cameras, 15 incidents, 8 notifications, 6 maintenance requests, 4 users, floor plans, operators, settings |
| `security_center.dart` | `ChangeNotifier` state, auth session, permissions, emergency workflow + status counts + average response time, localStorage persistence of incidents, notifications, maintenance workflow, analytics, CSV, 8 s ticker |
| `actions.dart` | Tab enum, secondary-page routing, quick-action runner, confirmed emergency call |
| `i18n.dart` / `i18n_strings.dart` / `i18n_console.dart` / `i18n_ui.dart` | Language flag, `tr()` phrase lookup plus runtime sentence composition, the web build's 519 Arabic phrases, the console/portal vocabulary and the per-screen/widget phrases |
| `sheets.dart` | Alerts, camera inspector + edit, incident detail, resolve, maintenance create/detail/complete, emergency incident, call sheets |
| `screens/login_screen.dart` | Administrator sign-in only: validation, server error banner, API address, no sign-up |
| `screens/dashboard_screen.dart` | Dashboard |
| `screens/cameras_screen.dart` | Camera management |
| `screens/site_map_screen.dart` | Four-floor map |
| `screens/ai_monitoring_screen.dart` | AI detection |
| `screens/incidents_screen.dart` | Emergency center: active/all tabs, type + severity + status filters, dispatch actions |
| `screens/incident_history_screen.dart` | Searchable history: date range (incl. custom picker), type/severity/status filters, update log, CSV export of the filtered rows |
| `screens/emergency_contacts_screen.dart` | Police 122 / Ambulance 123 / Fire 180 / Gas 129 / site team, Call Now, admin add + edit |
| `screens/incident_detail_screen.dart` | Full incident record page: facts, description, evidence state, complete response timeline, workflow actions |
| `services/local_store*.dart` | Package-free key/value storage (localStorage on web, memory on native) for the incident workflow |
| `screens/analytics_screen.dart` | Analytics and reports |
| `screens/maintenance_screen.dart` | Maintenance requests |
| `screens/notifications_screen.dart` | Notification centre |
| `screens/profile_screen.dart` | Profile and permission matrix |
| `screens/settings_screen.dart` | System settings + user management |
| `widgets/charts.dart` | `TrendChart`, `BarsChart`, `DonutChart`, `HBarChart`, legend - `CustomPainter`, no packages |
| `widgets/incident_widgets.dart` | Severity / status pills, `IncidentRow`, `IncidentAction` |
| `widgets/common.dart` | Cards, buttons, pills, chips, logo, rows, typed toast, error banner, loading block, empty state |
| `widgets/backend_status_card.dart` | Live `/health` probe and status card for the prepared backend |
| `widgets/painters.dart` | Procedural camera stills, blueprint painter, marker colours |
| `widgets/snapshot.dart` | Thumbnail with FRESH / STALE / MAINTENANCE / NO SIGNAL badges |
| `widgets/command_palette.dart` | Global search over cameras, incidents and zones |
| `widgets/intro.dart` | Animated cold open |
| `widgets/security_mode_card.dart` | Arm / Home / Disarm control |
| `services/ai_detection_api.dart` | Typed AI API client |
| `services/ai_transport*.dart` | HTTP behind a conditional import |
| `services/auth_service.dart` | `AuthGateway`, `ApiAuthGateway` (backend admin login, session restore, logout, user directory), validators |
| `services/alarm*.dart` | Emergency alarm: generated WAV siren on web, Kotlin `ToneGenerator` siren + vibration on Android, system beep elsewhere |
| `android_native/` | The Android side of the siren (`MainActivity.kt`, `AlarmSiren.kt`, `AndroidManifest.xml`) to paste into FlutLab's generated `android/` folder |
| `services/browser_notifications*.dart` | Browser notification permission and display, with a denied state |
| `services/backend_sync.dart` | Pushes the incident log and its timeline to `/incidents/sync`, reads FCM push status |
| `widgets/alarm_panel.dart` | Dashboard arm / test / silence controls for the siren |
| `services/realtime_notifications*.dart` | Prepared SSE transport (EventSource on web, unsupported elsewhere) |
| `services/image_source*.dart` | File picker on web, local path on native |
| `services/csv_export*.dart` | Browser download on web, clipboard + temp file on native |
| `dialer*.dart` | `tel:` on web, clipboard fallback elsewhere |
| `api/*.dart` | JSON client, DTOs, auth/users/cameras/alerts/incidents/maintenance/analytics/AI services, WebSocket client and conditional transports |
| `backend/` | FastAPI + PostgreSQL + OpenCV/YOLO scaffold, seed script and endpoint documentation |

---

## Why there are no packages

The first upload to FlutLab failed because `google_fonts` and `url_launcher` could not be
resolved, which made the analyzer report nonsense about files that were fine. This version
removes the cause: system fonts, conditional imports for dialing / HTTP / files / CSV / SSE,
pre-mixed ARGB colours and `CustomPainter` charts. `pubspec.yaml` depends on `flutter` only,
with a wide SDK constraint (`>=2.17.0 <4.0.0`).

---

## Known limitations

- No real camera or NVR integration. The FastAPI/PostgreSQL scaffold is prepared and can be
  started, but no demo screen is wired to it yet; the UI states that clearly.
- Authentication requires the FastAPI backend; the app has no offline login by design. The
  web session depends on the HttpOnly cookie and the API's CORS origin list.
- Android push needs `firebase_messaging` in that build. The server-side FCM sender, device
  registry and payloads exist, and the UI reports "not configured" until a service account
  and a token are present.
- The siren is a real two-tone WAV on web, and a real two-tone `ToneGenerator` siren on Android
  (`android_native/AlarmSiren.kt`, reached over the `terra/alarm` method channel) with a light
  repeating vibration under it. Those two Kotlin files have to be pasted into the `android/`
  folder FlutLab generates - see **Native Android siren** below. Until they are, Android falls
  back to the repeating system beep and the alarm card says why, instead of going silent.
- The Android siren plays on the alarm audio stream, so it sounds in silent mode; it follows
  the phone's alarm volume. The vibration needs `android.permission.VIBRATE` in the manifest
  and the phone's vibration setting.
- Maintenance requests, notifications, camera edits and analytics are computed from in-app
  demo state and reset on reload. The incident workflow and its full update history are
  persisted locally and mirrored to the server when it is reachable; emergency contacts are
  persisted locally.
- Camera management covers inspection and the admin name/resolution edit, not add/remove.
- AI detection needs the Python backend; nothing is simulated as working. The new backend
  route is authenticated and versioned, while the current AI screen still speaks its older
  `/detect` contract.
- The AI page and CSV export need a browser origin for the web build; the backend needs
  CORS.
- Floor plans are schematic. There is no real building blueprint to import.
- Arabic covers the shell, prompts, shared components, the responder portal, Team, Access,
  the five console tabs, every dialog sheet and every secondary page (analytics,
  maintenance, settings, profile, notifications, history, contacts, site map),
  including relative times, dates and durations. Still English under Arabic by design:
  the product name (Terra / Terra Security), numbers, camera ids, codes and emails, plus
  any free text typed by a user or returned by a backend. Adding a phrase to
  `consoleArabic` (`i18n_console.dart`), `_portalArabic` (`i18n.dart`) or `uiArabic`
  (`i18n_ui.dart`) is all a new translation needs; a sentence assembled around a value
  goes in `phraseParts` in the same file. Model fields stay English on purpose: `tr()` is
  applied by the widget that draws them, which is what keeps a language switch
  reversible.
- This workspace has no Flutter/Dart SDK, so `flutter analyze` and `flutter build` could not
  be executed here. `npm run build` is not applicable: this is a Flutter project, not a
  React/npm one. Run `flutter pub get` and `flutter build web` on a machine with Flutter.

## Firebase integration

Firebase (Authentication token verification, Cloud Firestore, Storage and Cloud
Messaging) is integrated behind the FastAPI backend in `backend/`. One Firebase
project and one database are shared by the web console and the Android app; the
API is the only writer, so Firestore and Storage rules deny every client write.

* Setup, rules deployment, first admin, Android connection and AI ingestion:
  see [FIREBASE_SETUP.md](FIREBASE_SETUP.md).
* Status: `GET /api/v1/firebase/status` · Backfill: `POST /api/v1/firebase/sync`.
* Evidence upload: `POST /api/v1/incidents/{id}/image` (admin) and
  `GET /api/v1/incidents/{id}/image-url` for a fresh signed URL.
* External AI: `POST /api/v1/ai/events` with `X-AI-Token`; nothing detects
  emergencies until a real model is connected.
* Reports: `GET /api/v1/analytics/summary?date_from=…&date_to=…` and
  `GET /api/v1/analytics/export.csv`.
