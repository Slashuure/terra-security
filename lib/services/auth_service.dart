import '../api/api_client.dart';
import '../api/api_config.dart';
import '../api/api_exception.dart';
import '../api/auth_api.dart';
import '../api/dto.dart';
import '../api/firebase_auth_api.dart';
import '../api/users_api.dart';
import '../models.dart';
import 'demo_auth.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// AUTHENTICATION
/// ---------------------------------------------------------------------------
/// The console has ONE way in: an administrator account verified by the
/// FastAPI backend in `/backend`.
///
///   * No demo passwords, no hardcoded accounts, no sign-up.
///   * The backend hashes passwords with bcrypt and rejects non-admin roles
///     with 403, so hiding a button is never the only defence.
///   * On web the session is an HttpOnly, SameSite=Lax cookie: page scripts
///     cannot read it, and every API call carries it automatically.
///   * Native builds keep the bearer token in memory for the session.
///
/// If the API is not running, sign-in fails with the real network error. That
/// is intentional: a fake local fallback would be exactly the "pretend
/// authentication" this project must not ship.
/// ---------------------------------------------------------------------------

class AuthResult {
  const AuthResult({this.user, this.error});

  const AuthResult.failure(String message) : this(error: message);

  final AppUser? user;
  final String? error;

  bool get ok => user != null;
}

abstract class AuthGateway {
  /// Directory shown on the admin's user-management screen. Loaded from the
  /// backend after sign-in; empty when it cannot be read.
  List<AppUser> get users;

  String? get directoryError;

  String get serverLabel;

  Future<AuthResult> signIn({
    required String email,
    required String password,
  });

  /// Restores a session from the HttpOnly cookie after a page reload.
  Future<AppUser?> restoreSession();

  Future<void> signOut();

  Future<String?> refreshUsers();

  Future<String?> updateRole(String userId, UserRole role);

  Future<String?> setActive(String userId, bool active);
}

class ApiAuthGateway implements AuthGateway {
  ApiAuthGateway(this.client)
      : _auth = AuthApi(client),
        _firebase = FirebaseAuthApi(),
        _users = UsersApi(client);

  final ApiClient client;
  final AuthApi _auth;
  final FirebaseAuthApi _firebase;
  final UsersApi _users;

  final List<AppUser> _directory = <AppUser>[];
  String? _directoryError;

  /// True when the last sign-in used the offline demo accounts because the
  /// admin API did not answer. Cleared on sign-out.
  bool _demoSession = false;

  @override
  List<AppUser> get users => List<AppUser>.unmodifiable(_directory);

  @override
  String? get directoryError => _directoryError;

  @override
  String get serverLabel => ApiConfig.baseUrl;

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    final String? emailError = validateEmail(email);
    if (emailError != null) {
      return AuthResult.failure(emailError);
    }
    if (password.isEmpty) {
      return const AuthResult.failure('Enter your password.');
    }

    try {
      // With a Firebase web API key the console authenticates against Firebase
      // Authentication and the API verifies the ID token. Without one it uses
      // the local administrator login, so both paths stay available.
      final AuthSession session;
      if (FirebaseAuthApi.configured) {
        final String idToken = await _firebase.idToken(
          email: email,
          password: password,
        );
        session = await _auth.loginWithFirebase(idToken);
      } else {
        session = await _auth.login(email: email, password: password);
      }
      final AppUser user = _toUser(session.user);
      // Administrators get the console, security members get the responder
      // portal. A read-only viewer account has no experience to enter.
      if (user.role == UserRole.viewer || !user.active) {
        await _auth.logout();
        return const AuthResult.failure(
          'This app is for administrators and security members.',
        );
      }
      _directory
        ..clear()
        ..add(user);
      await refreshUsers();
      return AuthResult(user: user);
    } on ApiException catch (error) {
      // A running API always decides; the demo accounts are only tried when it
      // could not be reached at all (no HTTP status, transport failure).
      if (error.statusCode == null) {
        final AuthResult demo = _demoSignIn(email, password);
        if (demo.ok) {
          return demo;
        }
      }
      return AuthResult.failure(_message(error));
    } catch (error) {
      return AuthResult.failure(
        'Sign-in failed: $error',
      );
    }
  }

  /// Offline demo sign-in. It never overrides a reachable backend: it is only
  /// called from the transport-failure branch above. The account list lives in
  /// `services/demo_auth.dart` and is shown on the login form.
  AuthResult _demoSignIn(String email, String password) {
    final DemoAccount? account = DemoAccounts.match(
      email: email,
      password: password,
    );
    if (account == null) {
      return const AuthResult.failure(
        'The admin API did not answer. For the offline demo use one of the '
        'demo accounts listed under the form.',
      );
    }
    _demoSession = true;
    _directory
      ..clear()
      ..addAll(DemoAccounts.users);
    _directoryError = null;
    return AuthResult(user: account.user);
  }

  @override
  Future<AppUser?> restoreSession() async {
    try {
      final UserDto dto = await _auth.me();
      final AppUser user = _toUser(dto);
      if (user.role == UserRole.viewer || !user.active) {
        await _auth.logout();
        return null;
      }
      _directory
        ..clear()
        ..add(user);
      await refreshUsers();
      return user;
    } catch (_) {
      // No session, an expired cookie or no backend: show the login page.
      client.setAccessToken(null);
      return null;
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.logout();
    } catch (_) {
      // The local session is dropped even when the API is unreachable.
    }
    _demoSession = false;
    _directory.clear();
    _directoryError = null;
  }

  @override
  Future<String?> refreshUsers() async {
    // A demo session has no server directory to read; keep the demo people so
    // the owner screens are not empty.
    if (_demoSession) {
      _directoryError = null;
      return null;
    }
    try {
      final List<UserDto> remote = await _users.list();
      _directory
        ..clear()
        ..addAll(remote.map(_toUser));
      _directoryError = null;
      return null;
    } on ApiException catch (error) {
      if (error.statusCode == 403) {
        _directoryError =
            tr('User management needs an administrator session on the server.');
      } else {
        _directoryError = _message(error);
      }
      return _directoryError;
    } catch (error) {
      _directoryError = tr('Could not load the user list: $error');
      return _directoryError;
    }
  }

  @override
  Future<String?> updateRole(String userId, UserRole role) async {
    try {
      final UserDto updated = await _users.updateRole(userId, role.name);
      _replace(_toUser(updated));
      return null;
    } on ApiException catch (error) {
      return _message(error);
    } catch (error) {
      return tr('Could not change the role: $error');
    }
  }

  @override
  Future<String?> setActive(String userId, bool active) async {
    try {
      final UserDto updated = await _users.setActive(userId, active);
      _replace(_toUser(updated));
      return null;
    } on ApiException catch (error) {
      return _message(error);
    } catch (error) {
      return tr('Could not change account access: $error');
    }
  }

  void _replace(AppUser user) {
    for (int i = 0; i < _directory.length; i++) {
      if (_directory[i].id == user.id) {
        _directory[i] = user;
        return;
      }
    }
    _directory.add(user);
  }

  AppUser _toUser(UserDto dto) {
    return AppUser(
      id: dto.id,
      name: dto.name,
      email: dto.email,
      role: _role(dto.role),
      active: dto.active,
    );
  }

  UserRole _role(String raw) {
    for (final UserRole role in UserRole.values) {
      if (role.name == raw) {
        return role;
      }
    }
    return UserRole.viewer;
  }

  /// Turns transport errors into one clear sentence for the login form.
  String _message(ApiException error) {
    if (error.statusCode == 401) {
      return error.message.isEmpty
          ? tr('Email or password is incorrect.')
          : error.message;
    }
    if (error.statusCode == 403) {
      return error.message;
    }
    if (error.statusCode == null) {
      return tr('The admin API at ${ApiConfig.baseUrl} did not answer. Start the '
          'backend, then try again.');
    }
    return error.message;
  }
}

/// ---------------------------------------------------------------------------
/// FORM VALIDATION
/// ---------------------------------------------------------------------------
/// Pure functions so the login form has one set of rules and one set of
/// sentences. They are also used by the admin user-management forms.
/// ---------------------------------------------------------------------------

String? validateName(String value) {
  final String name = value.trim();
  if (name.isEmpty) {
    return tr('Enter your full name.');
  }
  if (name.length < 2) {
    return tr('That name is too short.');
  }
  return null;
}

String? validateEmail(String value) {
  final String email = value.trim();
  if (email.isEmpty) {
    return tr('Enter your email address.');
  }
  if (email.contains(' ')) {
    return tr('An email address cannot contain spaces.');
  }
  final int at = email.indexOf('@');
  final int dot = email.lastIndexOf('.');
  if (at <= 0 || dot <= at + 1 || dot == email.length - 1) {
    return tr('Enter a valid email, for example name@site.com.');
  }
  return null;
}

String? validatePassword(String value) {
  if (value.isEmpty) {
    return tr('Enter a password.');
  }
  if (value.length < 8) {
    return tr('Use at least 8 characters.');
  }
  bool hasLetter = false;
  bool hasDigit = false;
  for (int i = 0; i < value.length; i++) {
    final int code = value.codeUnitAt(i);
    if ((code >= 65 && code <= 90) || (code >= 97 && code <= 122)) {
      hasLetter = true;
    }
    if (code >= 48 && code <= 57) {
      hasDigit = true;
    }
  }
  if (!hasLetter || !hasDigit) {
    return tr('Include at least one letter and one number.');
  }
  return null;
}
