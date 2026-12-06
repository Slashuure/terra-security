// ---------------------------------------------------------------------------
// PLATFORM DIALER (no packages)
// ---------------------------------------------------------------------------
// Calling a phone number needs platform code. Normally you would add the
// `url_launcher` package - but that package is exactly what made FlutLab fail
// ("Target of URI doesn't exist: package:url_launcher/url_launcher.dart"),
// because pub get could not resolve it.
//
// Dart's conditional import solves this with zero dependencies:
//   * when the app is compiled for the WEB  -> dialer_web.dart is used
//     (it opens a `tel:` link, which the phone's browser handles)
//   * on every other platform (Android/iOS/desktop) -> dialer_stub.dart is used
//     (it returns false; the UI then copies the number so nothing is lost)
//
// If you later add url_launcher properly in pubspec.yaml, only dialer_stub.dart
// needs to change - the rest of the app calls openTelUri() and knows nothing else.
export 'dialer_stub.dart' if (dart.library.html) 'dialer_web.dart';
