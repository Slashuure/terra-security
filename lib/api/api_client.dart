import 'dart:async';
import 'dart:convert';

import 'api_config.dart';
import 'api_exception.dart';
import 'transport.dart';

/// Thin JSON client shared by every API service.
///
/// The access token, when one is used, stays in memory. This client never
/// writes it to localStorage, cookies or disk. Production deployments should
/// prefer the backend's HttpOnly session cookie instead of a JS-readable token.
class ApiClient {
  ApiClient({this.timeout = const Duration(seconds: 15)});

  final Duration timeout;
  String? _accessToken;

  String? get accessToken => _accessToken;

  void setAccessToken(String? token) {
    _accessToken = token;
  }

  Map<String, String> _headers() {
    final Map<String, String> headers = <String, String>{};
    final String? token = _accessToken;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<Object?> get(String path, {Map<String, String>? query}) {
    return _send('GET', path, query: query);
  }

  Future<Object?> post(String path, {Object? body, Map<String, String>? query}) {
    return _send('POST', path, body: body, query: query);
  }

  Future<Object?> patch(String path, {Object? body}) {
    return _send('PATCH', path, body: body);
  }

  Future<Object?> delete(String path) {
    return _send('DELETE', path);
  }

  /// Backend liveness probe. Lives outside `/api/v1` by design.
  Future<Map<String, dynamic>> health() async {
    try {
      final ApiHttpResponse response = await apiRequest(
        'GET',
        ApiConfig.health(),
        headers: _headers(),
        withCredentials: true,
      ).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException.fromBody(response.statusCode, response.body);
      }
      final Object? decoded = _decode(response.body);
      return decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{'status': 'ok'};
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'The backend did not answer. Check that FastAPI is running.',
      );
    } catch (_) {
      throw ApiException(
        'Cannot reach ${ApiConfig.baseUrl}. Start the backend or set '
        'TERRA_API_BASE_URL.',
      );
    }
  }

  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
  }) async {
    try {
      final ApiHttpResponse response = await apiRequest(
        method,
        ApiConfig.uri(path, query: query),
        headers: _headers(),
        jsonBody: body,
        withCredentials: true,
      ).timeout(timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return _decode(response.body);
      }

      throw ApiException.fromBody(response.statusCode, response.body);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'The request timed out. Check the backend and the network.',
      );
    } catch (_) {
      throw ApiException(
        'Cannot reach ${ApiConfig.baseUrl}. Check CORS and that FastAPI is '
        'running.',
      );
    }
  }

  Object? _decode(String body) {
    if (body.trim().isEmpty) {
      return null;
    }
    try {
      return jsonDecode(body);
    } catch (_) {
      throw const ApiException('The server returned an invalid JSON response.');
    }
  }
}