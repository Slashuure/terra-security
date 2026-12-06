import 'dart:convert';

import 'api_exception.dart';
import 'transport.dart';

import '../i18n.dart';
/// Firebase Authentication over the Identity Toolkit REST API.
///
/// The project keeps zero Flutter packages, so this calls the same endpoint the
/// `firebase_auth` SDK uses. The API key identifies the project publicly; it is
/// not a secret. Pass it at build time:
///
///   flutter run --dart-define=TERRA_FIREBASE_API_KEY=...
///
/// Without a key the console keeps its local administrator login, so an
/// existing deployment is not broken by turning Firebase on later.
class FirebaseAuthApi {
  static const String apiKey = String.fromEnvironment('TERRA_FIREBASE_API_KEY');

  static bool get configured => apiKey.trim().isNotEmpty;

  Future<String> idToken({
    required String email,
    required String password,
  }) async {
    final Uri uri = Uri.parse(
      'https://identitytoolkit.googleapis.com/v1/accounts:'
      'signInWithPassword?key=${apiKey.trim()}',
    );
    final ApiHttpResponse response = await apiRequest(
      'POST',
      uri,
      jsonBody: <String, Object>{
        'email': email.trim(),
        'password': password,
        'returnSecureToken': true,
      },
      withCredentials: false,
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final Object? decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['idToken'] is String) {
        return decoded['idToken'] as String;
      }
      throw const ApiException('Firebase returned no identity token.');
    }
    throw ApiException(
      _message(response.body),
      statusCode: response.statusCode,
    );
  }

  String _message(String body) {
    String code = '';
    try {
      final Object? decoded = jsonDecode(body);
      if (decoded is Map && decoded['error'] is Map) {
        code = ((decoded['error'] as Map)['message'] ?? '').toString();
      }
    } catch (_) {
      // Non-JSON error body: fall through to the generic sentence.
    }
    if (code.contains('EMAIL_NOT_FOUND') ||
        code.contains('INVALID_PASSWORD') ||
        code.contains('INVALID_LOGIN_CREDENTIALS') ||
        code.contains('INVALID_EMAIL')) {
      return tr('Email or password is incorrect.');
    }
    if (code.contains('USER_DISABLED')) {
      return tr('This Firebase account is disabled.');
    }
    if (code.contains('TOO_MANY_ATTEMPTS_TRY_LATER')) {
      return tr('Too many attempts. Wait a minute and try again.');
    }
    if (code.contains('OPERATION_NOT_ALLOWED')) {
      return tr('Email/password sign-in is not enabled in Firebase Authentication.');
    }
    if (code.contains('API_KEY_INVALID')) {
      return tr('TERRA_FIREBASE_API_KEY is not a valid Firebase web API key.');
    }
    return tr('Firebase sign-in failed${code.isEmpty ? '.' : ': $code'}');
  }
}
