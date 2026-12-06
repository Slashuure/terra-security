// Web-only implementation of the dialer, used automatically because of the
// conditional import in lib/dialer.dart.
//
// `dart:html` only exists when compiling for the browser. FlutLab runs your
// preview in a browser, so this is the version that is actually active there:
// "Call" really does open the phone dialer (on a phone) or the OS handler
// (on a desktop).
import 'dart:html' as html;

/// Opens a `tel:` URI. Returns true when the browser accepted it.
bool openTelUri(String uri) {
  try {
    // "_self" keeps it in the current tab instead of opening a popup, which
    // browsers tend to block when it is not a direct user gesture.
    html.window.open(uri, '_self');
    return true;
  } catch (_) {
    // Some embedded browsers refuse unknown schemes; the caller falls back to
    // copying the number so the operator can still dial manually.
    return false;
  }
}
