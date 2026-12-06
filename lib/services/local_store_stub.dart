/// In-memory fallback for native builds (Android / iOS / desktop).
///
/// There is no package-free disk API, so the workflow lives for the session
/// only on those targets. The UI says so; nothing is pretended.
final Map<String, String> _memory = <String, String>{};

String? readLocalJson(String key) => _memory[key];

bool writeLocalJson(String key, String value) {
  _memory[key] = value;
  return true;
}

bool removeLocalJson(String key) {
  _memory.remove(key);
  return true;
}
