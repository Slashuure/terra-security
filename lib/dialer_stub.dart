// ---------------------------------------------------------------------------
// NON-WEB FALLBACK for lib/dialer.dart
// ---------------------------------------------------------------------------
// Reached on Android, iOS, Windows, macOS and Linux. Plain Dart cannot open
// the system dialer by itself, so we report "not supported" and the UI copies
// the number to the clipboard instead. Everything else in the emergency flow
// still works, and the confirmation sheet says exactly what happened.
bool openTelUri(String uri) {
  return false;
}
