/// Central API configuration for the prepared FastAPI backend.
///
/// Nothing here is a secret. The Flutter client only knows a public base URL;
/// database passwords, JWT signing keys and model weights live on the server.
///
/// Override the URL at build time, never in source control:
///   flutter run --dart-define=TERRA_API_BASE_URL=http://localhost:8000
class ApiConfig {
  const ApiConfig._();

  static const String baseUrl = String.fromEnvironment(
    'TERRA_API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  static const String apiPrefix = '/api/v1';

  static Uri uri(String path, {Map<String, String>? query}) {
    final String clean = path.startsWith('/') ? path : '/$path';
    final Uri base = Uri.parse('$baseUrl$apiPrefix$clean');
    if (query == null || query.isEmpty) {
      return base;
    }
    return base.replace(queryParameters: <String, String>{
      ...base.queryParameters,
      ...query,
    });
  }

  static Uri health() => Uri.parse('$baseUrl/health');

  static Uri realtime() {
    final String ws = baseUrl
        .replaceFirst('https://', 'wss://')
        .replaceFirst('http://', 'ws://');
    return Uri.parse('$ws$apiPrefix/ws/events');
  }
}