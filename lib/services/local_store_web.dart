import 'dart:html' as html;

/// Reads one JSON string from `window.localStorage`.
/// Returns null when the key is missing or storage is blocked (private mode,
/// disabled cookies, quota errors).
String? readLocalJson(String key) {
  try {
    return html.window.localStorage[key];
  } catch (_) {
    return null;
  }
}

/// Writes one JSON string. Returns false when the browser refused the write so
/// the caller can degrade to in-memory state instead of crashing.
bool writeLocalJson(String key, String value) {
  try {
    html.window.localStorage[key] = value;
    return true;
  } catch (_) {
    return false;
  }
}

bool removeLocalJson(String key) {
  try {
    html.window.localStorage.remove(key);
    return true;
  } catch (_) {
    return false;
  }
}
