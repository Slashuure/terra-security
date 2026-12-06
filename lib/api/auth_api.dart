import 'api_client.dart';
import 'dto.dart';

/// Authentication endpoints for the admin console.
///
/// There is deliberately no `signup`: accounts are created by an administrator
/// (backend CLI / one-time setup route), never by the public. Passwords travel
/// once over HTTPS. On web the server answers with an HttpOnly session cookie,
/// so nothing readable by page scripts is stored; the bearer token below is for
/// native builds, where it stays in memory only.
class AuthApi {
  AuthApi(this.client);

  final ApiClient client;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final Object? response = await client.post(
      '/auth/login',
      body: <String, String>{'email': email.trim(), 'password': password},
    );
    final AuthSession session = AuthSession.fromJson(asObjectMap(response));
    client.setAccessToken(session.accessToken);
    return session;
  }

  Future<UserDto> me() async {
    return UserDto.fromJson(asObjectMap(await client.get('/auth/me')));
  }

  /// Exchange a verified Firebase ID token for a Terra session.
  ///
  /// The server maps the Firebase email to an administrator row; a Firebase
  /// account alone never grants access.
  Future<AuthSession> loginWithFirebase(String idToken) async {
    final Object? response = await client.post(
      '/auth/firebase',
      body: <String, String>{'id_token': idToken},
    );
    final AuthSession session = AuthSession.fromJson(asObjectMap(response));
    client.setAccessToken(session.accessToken);
    return session;
  }

  Future<void> logout() async {
    try {
      await client.post('/auth/logout');
    } finally {
      client.setAccessToken(null);
    }
  }
}
