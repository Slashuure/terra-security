import 'dart:convert';
import 'dart:html' as html;

class ApiHttpResponse {
  const ApiHttpResponse(this.statusCode, this.body);

  final int statusCode;
  final String body;
}

Future<ApiHttpResponse> apiRequest(
  String method,
  Uri uri, {
  Map<String, String> headers = const <String, String>{},
  Object? jsonBody,
  bool withCredentials = true,
}) async {
  final html.HttpRequest request = await html.HttpRequest.request(
    uri.toString(),
    method: method,
    // Required for the HttpOnly session cookie: the browser sends it even
    // though page scripts (and this Dart code) can never read its value.
    withCredentials: withCredentials,
    requestHeaders: <String, String>{
      'Accept': 'application/json',
      if (jsonBody != null) 'Content-Type': 'application/json',
      ...headers,
    },
    sendData: jsonBody == null ? null : jsonEncode(jsonBody),
  );
  return ApiHttpResponse(request.status ?? 0, request.responseText ?? '');
}
