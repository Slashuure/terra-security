/// Browser notifications for new emergencies, without a package.
///
/// Web: the standard Notification API, including the permission prompt and a
/// denied state that the UI reports instead of hiding.
/// Other platforms: unsupported, because native push needs a messaging plugin.
export 'browser_notifications_stub.dart'
    if (dart.library.html) 'browser_notifications_web.dart';
