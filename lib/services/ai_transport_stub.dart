import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Minimal HTTP response used by [AiDetectionApi].
class HttpJsonResponse {
  const HttpJsonResponse(this.statusCode, this.body);

  final int statusCode;
  final String body;
}

/// GET a JSON document. Throws on network failure - the caller turns that into
/// a readable message.
Future<HttpJsonResponse> httpGetJson(
  String url, {
  Map<String, String> headers = const <String, String>{},
}) async {
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 8);
  try {
    final HttpClientRequest request = await client.getUrl(Uri.parse(url));
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    headers.forEach((String key, String value) {
      request.headers.set(key, value);
    });
    final HttpClientResponse response = await request.close();
    final String body = await response.transform(utf8.decoder).join();
    return HttpJsonResponse(response.statusCode, body);
  } finally {
    client.close(force: true);
  }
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
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 8);
  final String boundary = '----terra-${DateTime.now().microsecondsSinceEpoch}';

  try {
    final List<int> body = <int>[];

    fields.forEach((String key, String value) {
      body.addAll(utf8.encode('--$boundary\r\n'));
      body.addAll(
        utf8.encode('Content-Disposition: form-data; name="$key"\r\n\r\n'),
      );
      body.addAll(utf8.encode('$value\r\n'));
    });

    body.addAll(utf8.encode('--$boundary\r\n'));
    body.addAll(
      utf8.encode(
        'Content-Disposition: form-data; name="$fileField"; '
        'filename="$filename"\r\n',
      ),
    );
    body.addAll(utf8.encode('Content-Type: application/octet-stream\r\n\r\n'));
    body.addAll(bytes);
    body.addAll(utf8.encode('\r\n--$boundary--\r\n'));

    final HttpClientRequest request = await client.postUrl(Uri.parse(url));
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    request.headers.set(
      HttpHeaders.contentTypeHeader,
      'multipart/form-data; boundary=$boundary',
    );
    headers.forEach((String key, String value) {
      request.headers.set(key, value);
    });
    request.headers.contentLength = body.length;
    request.add(body);

    final HttpClientResponse response = await request.close();
    final String text = await response.transform(utf8.decoder).join();
    return HttpJsonResponse(response.statusCode, text);
  } finally {
    client.close(force: true);
  }
}
