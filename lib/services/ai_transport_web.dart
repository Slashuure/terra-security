import 'dart:html' as html;
import 'dart:typed_data';

/// Minimal HTTP response used by [AiDetectionApi].
class HttpJsonResponse {
  const HttpJsonResponse(this.statusCode, this.body);

  final int statusCode;
  final String body;
}

/// GET a JSON document with the browser's own HTTP stack.
///
/// The Python backend must allow this origin (CORS) or the browser will block
/// the request before the app sees a response.
Future<HttpJsonResponse> httpGetJson(
  String url, {
  Map<String, String> headers = const <String, String>{},
}) async {
  final html.HttpRequest request = await html.HttpRequest.request(
    url,
    method: 'GET',
    requestHeaders: headers,
  );
  return HttpJsonResponse(request.status ?? 0, request.responseText ?? '');
}

/// POST one image as multipart/form-data.
Future<HttpJsonResponse> httpPostMultipart(
  String url, {
  required Map<String, String> fields,
  required String fileField,
  required String filename,
  required Uint8List bytes,
  Map<String, String> headers = const <String, String>{},
}) async {
  final html.FormData data = html.FormData();
  fields.forEach((String key, String value) {
    data.append(key, value);
  });

  final html.Blob blob = html.Blob(<Object>[bytes], 'application/octet-stream');
  data.appendBlob(fileField, blob, filename);

  final html.HttpRequest request = await html.HttpRequest.request(
    url,
    method: 'POST',
    sendData: data,
    requestHeaders: headers,
  );
  return HttpJsonResponse(request.status ?? 0, request.responseText ?? '');
}
