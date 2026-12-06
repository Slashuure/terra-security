import '../models.dart';

/// ---------------------------------------------------------------------------
/// DEMO ACCOUNTS (OFFLINE ONLY)
/// ---------------------------------------------------------------------------
/// The app has one way in: the admin API in `/backend`. That is still true -
/// these accounts are only tried after the API has already failed to answer,
/// so a running backend always decides who gets in.
///
/// They exist so the two experiences can be checked without a server:
///
///   * `admin@terra.security` - Administrator door, the whole console.
///   * `zara@terra.security`  - Security member door, responder portal. The
///     name matches the roster entry `ZK`, so the incidents assigned to Zara
///     Khan in the demo data are the ones the portal shows.
///   * `alex@terra.security`  - second member (`AM`), a different shift, a
///     different set of assigned incidents.
///
/// Every account uses the same demo password so it is easy to type on a phone.
/// Nothing here is a real credential and nothing here is stored.
/// ---------------------------------------------------------------------------

class DemoAccount {
  const DemoAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final String password;
  final UserRole role;

  AppUser get user => AppUser(
        id: id,
        name: name,
        email: email,
        role: role,
      );

  String get roleLabel => roleName(role);
}

class DemoAccounts {
  const DemoAccounts._();

  /// One password for every demo account, shown on the login form.
  static const String password = 'terra123';

  static const List<DemoAccount> all = <DemoAccount>[
    DemoAccount(
      id: 'demo-admin',
      name: 'Terra Admin',
      email: 'admin@terra.security',
      password: password,
      role: UserRole.admin,
    ),
    DemoAccount(
      id: 'demo-zara',
      name: 'Zara Khan',
      email: 'zara@terra.security',
      password: password,
      role: UserRole.operator,
    ),
    DemoAccount(
      id: 'demo-alex',
      name: 'Alex Mensah',
      email: 'alex@terra.security',
      password: password,
      role: UserRole.operator,
    ),
  ];

  /// The account for one door, so the login form can list that door first.
  static List<DemoAccount> forRole(UserRole role) {
    final List<DemoAccount> result = <DemoAccount>[];
    for (final DemoAccount account in all) {
      if (account.role == role) {
        result.add(account);
      }
    }
    return result;
  }

  /// Exact email + password match, or null. Called only when the API is down.
  static DemoAccount? match({
    required String email,
    required String password,
  }) {
    final String key = email.trim().toLowerCase();
    for (final DemoAccount account in all) {
      if (account.email.toLowerCase() == key && account.password == password) {
        return account;
      }
    }
    return null;
  }

  /// The directory the owner screens show during a demo session.
  static List<AppUser> get users {
    final List<AppUser> result = <AppUser>[];
    for (final DemoAccount account in all) {
      result.add(account.user);
    }
    return result;
  }
}
