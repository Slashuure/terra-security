import 'dart:convert';
import 'dart:io';

class ApiHttpResponse {
  const ApiHttpResponse(this.statusCode, this.body);

  final int statusCode;
  final String body;
}

/// Native transport. There is no browser cookie jar here; the API client sends
/// the bearer token it received at sign-in instead. `withCredentials` exists so
/// the shared ApiClient compiles on every target.
Future<ApiHttpResponse> apiRequest(
  String method,
  Uri uri, {
  Map<String, String> headers = const <String, String>{},
  Object? jsonBody,
  bool withCredentials = true,
}) async {
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 10);
  try {
    final HttpClientRequest request = await client.openUrl(method, uri);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    headers.forEach((String key, String value) {
      request.headers.set(key, value);
    });

    if (jsonBody != null) {
      final List<int> bytes = utf8.encode(jsonEncode(jsonBody));
      request.headers.contentType = ContentType.json;
      request.headers.contentLength = bytes.length;
      request.add(bytes);
    }

    final HttpClientResponse response = await request.close();
    final String body = await response.transform(utf8.decoder).join();
    return ApiHttpResponse(response.statusCode, body);
  } finally {
    client.close(force: true);
  }
}
