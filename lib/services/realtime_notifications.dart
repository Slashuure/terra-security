/// ---------------------------------------------------------------------------
/// REALTIME NOTIFICATIONS (PREPARED, NOT ENABLED)
/// ---------------------------------------------------------------------------
/// This is the transport the app WOULD use to receive notifications from a
/// Server-Sent Events endpoint:
///
///   GET {endpoint}
///   Accept: text/event-stream
///   event: notification
///   data: {"title":"...","body":"...","severity":"high","kind":"incident"}
///
/// Nothing connects automatically. An admin must configure the endpoint in
/// System settings and tap "Connect"; until then the app reports
/// "Not configured" and notifications are in-app only.
///
/// Web uses the browser's EventSource (dart:html). Other platforms return
/// `isSupported == false` and the UI says so instead of pretending.
///
/// No package is required, which keeps `pub get` clean on FlutLab.
export 'realtime_notifications_stub.dart'
    if (dart.library.html) 'realtime_notifications_web.dart';
