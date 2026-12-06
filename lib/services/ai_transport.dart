/// Platform transport for the AI detection backend.
///
/// The app ships with zero packages, so HTTP is implemented twice with the
/// SDK only:
///   * `dart:io` for Android / iOS / desktop
///   * `dart:html` for the web build
///
/// Both files expose the same two functions, so the rest of the app never
/// knows which platform it is running on.
export 'ai_transport_stub.dart'
    if (dart.library.html) 'ai_transport_web.dart';
