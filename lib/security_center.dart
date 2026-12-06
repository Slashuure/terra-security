import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'api/api_client.dart';
import 'api/api_exception.dart';
import 'demo_data.dart';
import 'models.dart';
import 'services/alarm.dart';
import 'services/auth_service.dart';
import 'services/backend_sync.dart';
import 'services/browser_notifications.dart';
import 'services/local_store.dart';
import 'services/realtime_notifications.dart';
import 'theme.dart';

import 'i18n.dart';
/// ---------------------------------------------------------------------------
/// SECURITY CENTER - the single source of truth for the whole app.
/// ---------------------------------------------------------------------------
/// A `ChangeNotifier` (Flutter's built-in observable). Every screen reads its
/// data from here, and whenever something changes we call `notifyListeners()`.
/// That is what keeps the dashboard counters, the camera list, the site map and
/// the incident queue in sync without any extra state-management package.
///
/// Every statistic on the dashboard is a getter over the camera and incident
/// lists below - there are no hardcoded numbers in the UI.
///
/// It also owns one timer that "arrives" new still frames, so the thumbnails
/// behave like a snapshot feed instead of frozen mock data. The data itself is
/// the local demo dataset from demo_data.dart; no camera server is connected.
/// ---------------------------------------------------------------------------
class SecurityCenter extends ChangeNotifier {
  SecurityCenter()
      : _cameras = DemoData.cameras(),
        _alerts = DemoData.alertsWithResolutionTimes(),
        _activity = DemoData.activity(),
        _sections = DemoData.sections(),
        _plans = DemoData.floorPlans(),
        // A mutable copy: the Team page adds, edits and removes members, and
        // DemoData.operators() is a const (fixed) list.
        _operators = List<Operator>.from(DemoData.operators()),
        _notifications = DemoData.notifications(),
        _maintenance = DemoData.maintenance(),
        _settings = DemoData.settings(),
        // Mutable for the same reason as the roster: contacts are edited and
        // added in-app, and the demo seed is a const list.
        _contacts = List<EmergencyContact>.from(DemoData.contacts()) {
    // The admin API owns accounts. There are no demo credentials and no
    // local fallback: without the backend, sign-in fails with a real error.
    _auth = ApiAuthGateway(_client);
    _sync = BackendSync(_client);
    // Restore the workflow saved on this device (statuses, assignments, notes)
    // before any screen reads the incident list.
    _restoreIncidentState();
    _restoreContactState();
    _restoreTeamState();
    _restoreAccessState();
    // Tick every 8 seconds to keep the "12s ago" labels honest.
    _ticker = Timer.periodic(const Duration(seconds: 8), _onTick);
  }

  final List<Camera> _cameras;
  final List<AlertEvent> _alerts;
  final List<ActivityEntry> _activity;
  final List<SiteSection> _sections;
  final List<FloorPlan> _plans;
  final List<Operator> _operators;

  // Notifications, maintenance and settings are local demo state too. The
  // realtime transport is prepared but never connects on its own.
  final List<AppNotification> _notifications;
  final List<AccessPass> _accessPasses = <AccessPass>[];
  final List<MaintenanceRequest> _maintenance;
  final List<EmergencyContact> _contacts;
  SystemSettings _settings;
  final ApiClient _client = ApiClient();
  late final AuthGateway _auth;
  late final BackendSync _sync;
  final AlarmPlayer _alarm = createAlarmPlayer();
  final BrowserNotifications _browserNotifications = createBrowserNotifications();
  final RealtimeConnection _realtime = RealtimeConnection();

  AppUser? _currentUser;
  bool _booting = true;
  bool _alarmEnabled = false;
  String? _alarmIncidentId;
  String? _alarmMessage;
  String _syncState = 'idle';
  String _syncDetail = 'Not saved to the server yet.';
  bool _syncInFlight = false;
  String _pushState = 'not_checked';
  String _pushDetail = 'Server push status has not been checked.';
  int _pushDeviceCount = 0;
  bool _lightTheme = false;
  bool _arabic = false;
  RealtimeState _realtimeState = RealtimeState.notConfigured;
  String _realtimeDetail =
      'No endpoint configured. Notifications are in-app only.';

  int _nextMaintenanceNumber = 2012;
  int _nextNotificationNumber = 2082;

  /// Ticker handle. Cancelled in dispose() so we never notify a dead notifier.
  Timer? _ticker;

  /// Guards `notifyListeners()` after the widget tree is gone.
  bool _disposed = false;

  /// Deterministic pseudo-random source, so the demo looks the same each run.
  final math.Random _random = math.Random(7);

  DateTime _lastSync = DateTime.now();

  SecurityMode _mode = SecurityMode.armed;
  DateTime _modeChangedAt = DateTime.now();

  // Camera list controls (search / filters / sort).
  String _searchQuery = '';
  CameraStatusFilter _statusFilter = CameraStatusFilter.all;
  CameraFloorFilter _floorFilter = CameraFloorFilter.all;
  CameraSort _sort = CameraSort.status;
  bool _sortAscending = true;

  /// Next id handed out when an operator raises an incident from a detection.
  int _nextIncidentNumber = 1053;

  // -------------------------------------------------------------------------
  // READ-ONLY ACCESS
  // -------------------------------------------------------------------------

  List<Camera> get cameras => List<Camera>.unmodifiable(_cameras);

  /// All incidents, newest first. An "alert" is an incident that is not
  /// resolved yet, so the same list feeds both screens.
  List<AlertEvent> get incidents {
    final List<AlertEvent> copy = List<AlertEvent>.from(_alerts);
    copy.sort((AlertEvent a, AlertEvent b) => b.time.compareTo(a.time));
    return List<AlertEvent>.unmodifiable(copy);
  }

  /// Kept for the existing alert sheet and the command palette.
  List<AlertEvent> get alerts => incidents;

  List<AlertEvent> get activeIncidents {
    final List<AlertEvent> result = <AlertEvent>[];
    for (final AlertEvent incident in incidents) {
      if (incident.isActive) {
        result.add(incident);
      }
    }
    return result;
  }

  List<AlertEvent> get resolvedIncidents {
    final List<AlertEvent> result = <AlertEvent>[];
    for (final AlertEvent incident in incidents) {
      if (incident.isResolved) {
        result.add(incident);
      }
    }
    return result;
  }

  List<ActivityEntry> get activity => List<ActivityEntry>.unmodifiable(_activity);

  List<SiteSection> get sections => List<SiteSection>.unmodifiable(_sections);

  List<FloorPlan> get floorPlans => List<FloorPlan>.unmodifiable(_plans);

  /// Every emergency line the site has saved. The four national numbers are
  /// seeded once; an admin can edit or add contacts, and the list survives a
  /// reload (device storage) or a server round-trip in a real deployment.
  List<EmergencyContact> get contacts =>
      List<EmergencyContact>.unmodifiable(_contacts);

  List<Operator> get operators => List<Operator>.unmodifiable(_operators);

  // -------------------------------------------------------------------------
  // SECURITY TEAM ROSTER
  // -------------------------------------------------------------------------
  // The web console's Team page manages members, roles and who receives
  // emergency notifications. The same roster feeds incident assignment here.
  // -------------------------------------------------------------------------

  List<Operator> get teamRoster => List<Operator>.unmodifiable(_operators);

  List<Operator> get activeTeamMembers {
    final List<Operator> result = <Operator>[];
    for (final Operator member in _operators) {
      if (member.active) {
        result.add(member);
      }
    }
    return List<Operator>.unmodifiable(result);
  }

  int get onDutyCount => activeTeamMembers.length;

  int get notifiedTeamCount {
    int count = 0;
    for (final Operator member in _operators) {
      if (member.active && member.notifications) {
        count++;
      }
    }
    return count;
  }

  Operator? operatorByInitials(String initials) {
    for (final Operator member in _operators) {
      if (member.initials == initials) {
        return member;
      }
    }
    return null;
  }

  /// Who is signed in. A security member gets the responder portal instead of
  /// the administrator tabs.
  bool get isAdministrator => _currentUser?.role == UserRole.admin;

  bool get isSecurityMember => _currentUser?.role == UserRole.operator;

  /// Open incidents assigned to the signed-in member. Matching is by initials
  /// because that is what an assignment stores.
  List<AlertEvent> get assignedIncidents {
    final AppUser? user = _currentUser;
    if (user == null) {
      return const <AlertEvent>[];
    }
    final List<AlertEvent> result = <AlertEvent>[];
    for (final AlertEvent incident in incidents) {
      if (incident.isActive && incident.assignedTo == user.initials) {
        result.add(incident);
      }
    }
    return List<AlertEvent>.unmodifiable(result);
  }

  int _operatorIndex(String initials) {
    for (int i = 0; i < _operators.length; i++) {
      if (_operators[i].initials == initials) {
        return i;
      }
    }
    return -1;
  }

  /// Two letters from the name, made unique in the roster. Initials are the
  /// identity an assignment stores, so they are never changed afterwards.
  String _uniqueInitials(String name) {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList();
    String base;
    if (parts.isEmpty) {
      base = 'OP';
    } else if (parts.length == 1) {
      final String single = parts.first;
      base = single.length >= 2
          ? single.substring(0, 2).toUpperCase()
          : '${single.toUpperCase()}X';
    } else {
      base =
          '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
              .toUpperCase();
    }
    String candidate = base;
    int suffix = 2;
    while (_operators.any((Operator m) => m.initials == candidate)) {
      candidate = '$base$suffix';
      suffix++;
    }
    return candidate;
  }

  bool addTeamMember({
    required String name,
    required String role,
    String phone = '',
    String email = '',
    String title = '',
    bool notifications = true,
    bool active = true,
  }) {
    if (!can(Permission.manageUsers)) {
      return false;
    }
    final String cleanName = name.trim();
    if (cleanName.isEmpty) {
      return false;
    }
    final String initials = _uniqueInitials(cleanName);
    _operators.add(
      Operator(
        initials: initials,
        name: cleanName,
        role: role.trim().isEmpty ? 'Security member' : role.trim(),
        phone: phone.trim(),
        email: email.trim(),
        title: title.trim(),
        notifications: notifications,
        active: active,
      ),
    );
    _persistTeam();
    addActivity(
      ActivityKind.system,
      'Team member added',
      '$cleanName ($initials)',
    );
    pushNotification(
      title: 'Team member added',
      body: '$cleanName joined the security roster as $role.',
      severity: AlertSeverity.low,
      kind: NotificationKind.access,
    );
    _safeNotify();
    return true;
  }

  bool updateTeamMember(
    String initials, {
    String? name,
    String? role,
    String? phone,
    String? email,
    String? title,
    bool? notifications,
    bool? active,
  }) {
    if (!can(Permission.manageUsers)) {
      return false;
    }
    final int index = _operatorIndex(initials);
    if (index < 0) {
      return false;
    }
    _operators[index] = _operators[index].copyWith(
      name: name == null ? null : name.trim(),
      role: role == null ? null : role.trim(),
      phone: phone == null ? null : phone.trim(),
      email: email == null ? null : email.trim(),
      title: title == null ? null : title.trim(),
      notifications: notifications,
      active: active,
    );
    _persistTeam();
    addActivity(
      ActivityKind.system,
      'Team member updated',
      '${_operators[index].name} ($initials)',
    );
    _safeNotify();
    return true;
  }

  bool removeTeamMember(String initials) {
    if (!can(Permission.manageUsers)) {
      return false;
    }
    final int index = _operatorIndex(initials);
    if (index < 0) {
      return false;
    }
    final Operator gone = _operators.removeAt(index);
    _persistTeam();
    addActivity(
      ActivityKind.system,
      'Team member removed',
      '${gone.name} ($initials)',
    );
    _safeNotify();
    return true;
  }

  // -------------------------------------------------------------------------
  // ACCESS PASSES
  // -------------------------------------------------------------------------
  // A security member signs in, a pending pass appears for the administrator,
  // and approving it confirms the code the member carries. Everything is kept
  // on this device; the gate itself is a prototype, like the web build.
  // -------------------------------------------------------------------------

  List<AccessPass> get accessPasses {
    final List<AccessPass> copy = List<AccessPass>.from(_accessPasses);
    copy.sort((AccessPass a, AccessPass b) =>
        b.requestedAt.compareTo(a.requestedAt));
    return List<AccessPass>.unmodifiable(copy);
  }

  int get pendingAccessCount {
    int count = 0;
    for (final AccessPass pass in _accessPasses) {
      if (pass.isPending) {
        count++;
      }
    }
    return count;
  }

  /// The newest pass belonging to the signed-in member.
  AccessPass? get myAccessPass {
    final AppUser? user = _currentUser;
    if (user == null) {
      return null;
    }
    AccessPass? latest;
    for (final AccessPass pass in _accessPasses) {
      if (pass.email.toLowerCase() == user.email.toLowerCase()) {
        if (latest == null || pass.requestedAt.isAfter(latest.requestedAt)) {
          latest = pass;
        }
      }
    }
    return latest;
  }

  AccessPass? accessPassById(String id) {
    for (final AccessPass pass in _accessPasses) {
      if (pass.id == id) {
        return pass;
      }
    }
    return null;
  }

  AccessPass? accessPassByCode(String code) {
    final String key = code.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    if (key.isEmpty) {
      return null;
    }
    for (final AccessPass pass in _accessPasses) {
      final String candidate =
          pass.code.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
      if (candidate == key) {
        return pass;
      }
    }
    return null;
  }

  static const String _accessCodeAlphabet = 'ACDEFGHJKLMNPQRTUVWXY34679';

  String _newAccessCode() {
    final math.Random random = math.Random();
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < 8; i++) {
      buffer.write(
        _accessCodeAlphabet[random.nextInt(_accessCodeAlphabet.length)],
      );
    }
    final String raw = buffer.toString();
    return '${raw.substring(0, 4)}-${raw.substring(4)}';
  }

  /// Reuses a still-valid pass, otherwise creates the pending one that the
  /// control room sees. Called on every security member sign-in.
  AccessPass _ensureAccessPassFor(AppUser user) {
    for (final AccessPass pass in _accessPasses) {
      if (pass.email.toLowerCase() == user.email.toLowerCase() &&
          (pass.isPending || pass.isApproved)) {
        return pass;
      }
    }
    final AccessPass created = AccessPass(
      id: 'PASS-${DateTime.now().millisecondsSinceEpoch}',
      code: _newAccessCode(),
      name: user.name,
      email: user.email,
      role: user.roleLabel,
      requestedAt: DateTime.now(),
    );
    _accessPasses.insert(0, created);
    _persistAccess();
    return created;
  }

  /// Administrators can also issue a pass for a member who has not signed in
  /// yet, so the roster is usable before the first shift.
  AccessPass? issueAccessPass(Operator member) {
    if (!can(Permission.manageUsers)) {
      return null;
    }
    for (final AccessPass pass in _accessPasses) {
      if (pass.email.toLowerCase() == member.email.toLowerCase() &&
          pass.email.isNotEmpty &&
          (pass.isPending || pass.isApproved)) {
        return pass;
      }
    }
    final AccessPass created = AccessPass(
      id: 'PASS-${DateTime.now().millisecondsSinceEpoch}',
      code: _newAccessCode(),
      name: member.name,
      email: member.email,
      role: member.displayRole,
      requestedAt: DateTime.now(),
    );
    _accessPasses.insert(0, created);
    _persistAccess();
    addActivity(
      ActivityKind.system,
      'Access pass issued',
      '${member.name} - ${created.code}',
    );
    _safeNotify();
    return created;
  }

  AccessPass? decideAccessPass(String id, bool approve) {
    if (!can(Permission.manageUsers)) {
      return null;
    }
    for (int i = 0; i < _accessPasses.length; i++) {
      if (_accessPasses[i].id != id) {
        continue;
      }
      final AccessPass updated = _accessPasses[i].copyWith(
        status: approve ? AccessStatus.approved : AccessStatus.declined,
        decidedAt: DateTime.now(),
        decidedBy: _currentUser?.name ?? 'Control room',
      );
      _accessPasses[i] = updated;
      _persistAccess();
      addActivity(
        ActivityKind.system,
        approve ? 'Access confirmed' : 'Access declined',
        '${updated.name} - ${updated.code}',
      );
      pushNotification(
        title: approve ? 'Access confirmed' : 'Access declined',
        body: '${updated.name} (${updated.email}) - pass ${updated.code}.',
        severity: approve ? AlertSeverity.low : AlertSeverity.medium,
        kind: NotificationKind.access,
      );
      _safeNotify();
      return updated;
    }
    return null;
  }

  /// A new code for a lost or expired pass. The member receives the same pass
  /// again, pending a fresh confirmation.
  AccessPass? reissueAccessPass(String id) {
    if (!can(Permission.manageUsers)) {
      return null;
    }
    for (int i = 0; i < _accessPasses.length; i++) {
      if (_accessPasses[i].id != id) {
        continue;
      }
      final AccessPass updated = _accessPasses[i].copyWith(
        code: _newAccessCode(),
        status: AccessStatus.pending,
        clearDecision: true,
      );
      _accessPasses[i] = updated;
      _persistAccess();
      addActivity(
        ActivityKind.system,
        'Access pass reissued',
        '${updated.name} - ${updated.code}',
      );
      _safeNotify();
      return updated;
    }
    return null;
  }

  // -------------------------------------------------------------------------
  // NOTIFICATION CLEARING
  // -------------------------------------------------------------------------

  int clearNotifications(Iterable<String> ids) {
    final Set<String> keys = <String>{};
    for (final String id in ids) {
      keys.add(id);
    }
    if (keys.isEmpty) {
      return 0;
    }
    final int before = _notifications.length;
    _notifications.removeWhere((AppNotification n) => keys.contains(n.id));
    final int removed = before - _notifications.length;
    if (removed > 0) {
      _safeNotify();
    }
    return removed;
  }

  void clearAllNotifications() {
    if (_notifications.isEmpty) {
      return;
    }
    _notifications.clear();
    _safeNotify();
  }

  // -------------------------------------------------------------------------
  // AUTH SESSION AND PERMISSIONS
  // -------------------------------------------------------------------------

  AppUser? get currentUser => _currentUser;

  bool get isSignedIn => _currentUser != null;

  /// User appearance preference. It is intentionally memory-only, like the
  /// demo session; there is no browser storage involved.
  bool get lightTheme => _lightTheme;

  void setLightTheme(bool value) {
    if (_lightTheme == value) {
      return;
    }
    _lightTheme = value;
    // Apply immediately so the next paint never uses the previous palette,
    // even if a descendant rebuild is scheduled before the root shell.
    AppColors.useLight(value);
    _safeNotify();
  }

  void toggleTheme() {
    setLightTheme(!_lightTheme);
  }

  /// Interface language. Like the theme it is memory-only: the web build always
  /// opens in English and Arabic is a session choice.
  bool get arabic => _arabic;

  void setLanguage(bool arabic) {
    if (_arabic == arabic) {
      return;
    }
    _arabic = arabic;
    _safeNotify();
  }

  void toggleLanguage() => setLanguage(!_arabic);

  List<AppUser> get users => _auth.users;

  /// Backend URL the console talks to, shown on the login screen.
  String get serverLabel => _auth.serverLabel;

  /// Why the user directory could not be loaded, or null when it was.
  String? get userDirectoryError => _auth.directoryError;

  /// True while a stored session is being checked on startup.
  bool get booting => _booting;

  /// Restores the HttpOnly-cookie session after a page reload. Called once by
  /// the app shell; when there is no valid session the login page stays up.
  Future<void> bootstrap() async {
    try {
      final AppUser? restored = await _auth.restoreSession();
      if (restored != null) {
        _currentUser = restored;
        if (restored.role == UserRole.operator) {
          _ensureAccessPassFor(restored);
        }
        addActivity(
          ActivityKind.system,
          'Session restored',
          '${restored.name} (${restored.roleLabel})',
        );
        _safeNotify();
      }
    } finally {
      _booting = false;
      _safeNotify();
    }
  }

  /// True when the signed-in role holds [permission]. Every restricted page
  /// and every write action asks this one question.
  bool can(Permission permission) {
    final AppUser? user = _currentUser;
    if (user == null) {
      return false;
    }
    return roleHasPermission(user.role, permission);
  }

  /// Clear sentence used by disabled controls.
  String denyMessage(Permission permission) {
    final AppUser? user = _currentUser;
    final String role = user == null ? 'No role' : user.roleLabel;
    return '$role cannot ${permissionName(permission).toLowerCase()}.';
  }

  /// Sign-in through the backend. Returns null on success, or a clear
  /// sentence from the server (wrong password, disabled account, non-admin
  /// role, backend unreachable).
  ///
  /// [asRole] is the door the user picked on the login screen: an account that
  /// belongs to the other door is refused here, before the session is adopted,
  /// so a member never lands in the console (or the reverse).
  Future<String?> signIn({
    required String email,
    required String password,
    UserRole? asRole,
  }) async {
    final AuthResult result = await _auth.signIn(
      email: email,
      password: password,
    );
    if (!result.ok) {
      return result.error ?? 'Sign-in failed.';
    }
    final AppUser user = result.user!;
    if (asRole != null && user.role != asRole) {
      await _auth.signOut();
      return asRole == UserRole.admin
          ? 'This account is a security member. Use the Security member door.'
          : 'This account is an administrator. Use the Administrator door.';
    }
    _currentUser = user;
    if (result.user!.role == UserRole.operator) {
      _ensureAccessPassFor(result.user!);
    }
    addActivity(
      ActivityKind.system,
      'Signed in',
      '${result.user!.name} (${result.user!.roleLabel})',
    );
    pushNotification(
      title: 'Session started',
      body: '${result.user!.name} signed in as ${result.user!.roleLabel}.',
      severity: AlertSeverity.low,
      kind: NotificationKind.access,
    );
    _safeNotify();
    return null;
  }

  /// Secure sign-out: revokes the server session (clears the HttpOnly cookie)
  /// and drops every piece of local session state.
  Future<void> signOut() async {
    if (_currentUser == null) {
      return;
    }
    addActivity(ActivityKind.system, 'Signed out', _currentUser!.email);
    await _auth.signOut();
    _currentUser = null;
    _alarm.stop();
    _alarmEnabled = false;
    _alarmIncidentId = null;
    _alarmMessage = null;
    _realtime.close();
    _realtimeState = RealtimeState.notConfigured;
    _realtimeDetail =
        'No endpoint configured. Notifications are in-app only.';
    _safeNotify();
  }

  /// Admin-only user management. Both methods refuse without the permission,
  /// so hiding a button is never the only defence.
  Future<String?> updateUserRole(String userId, UserRole role) async {
    if (!can(Permission.manageUsers)) {
      return denyMessage(Permission.manageUsers);
    }
    // Never let the signed-in admin lock themselves out of administration.
    if (_currentUser != null &&
        _currentUser!.id == userId &&
        role != UserRole.admin) {
      return 'You cannot remove your own Admin role.';
    }
    final String? error = await _auth.updateRole(userId, role);
    if (error != null) {
      return error;
    }
    final AppUser? changed = _userById(userId);
    if (changed != null && _currentUser != null && _currentUser!.id == userId) {
      _currentUser = changed;
    }
    addActivity(
      ActivityKind.system,
      'Role updated',
      '${changed == null ? userId : changed.email} - ${roleName(role)}',
    );
    pushNotification(
      title: 'Role changed',
      body: '${changed == null ? 'A user' : changed.name} is now ${roleName(role)}.',
      severity: AlertSeverity.low,
      kind: NotificationKind.access,
    );
    _safeNotify();
    return null;
  }

  Future<String?> setUserActive(String userId, bool active) async {
    if (!can(Permission.manageUsers)) {
      return denyMessage(Permission.manageUsers);
    }
    if (_currentUser != null && _currentUser!.id == userId && !active) {
      return 'You cannot disable your own account.';
    }
    final String? error = await _auth.setActive(userId, active);
    if (error != null) {
      return error;
    }
    final AppUser? changed = _userById(userId);
    addActivity(
      ActivityKind.system,
      active ? 'Account enabled' : 'Account disabled',
      changed == null ? userId : changed.email,
    );
    _safeNotify();
    return null;
  }

  AppUser? _userById(String id) {
    for (final AppUser user in _auth.users) {
      if (user.id == id) {
        return user;
      }
    }
    return null;
  }

  // -------------------------------------------------------------------------
  // SYSTEM SETTINGS
  // -------------------------------------------------------------------------

  SystemSettings get settings => _settings;

  RealtimeState get realtimeState => _realtimeState;

  String get realtimeDetail => tr(_realtimeDetail);

  /// Admin-only settings write. The numbers are validated in the settings UI
  /// as well, but the state layer refuses an empty number too.
  bool updateSettings(SystemSettings next) {
    if (!can(Permission.manageSettings)) {
      return false;
    }
    if (next.emergencyNumber.trim().isEmpty ||
        next.securityTeamNumber.trim().isEmpty) {
      return false;
    }
    _settings = next;
    addActivity(
      ActivityKind.system,
      'System settings updated',
      'Emergency ${next.emergencyNumber} - security ${next.securityTeamNumber}',
    );
    pushNotification(
      title: 'Settings updated',
      body: 'Emergency and security contact numbers were changed.',
      severity: AlertSeverity.low,
      kind: NotificationKind.system,
    );
    _safeNotify();
    return true;
  }

  // -------------------------------------------------------------------------
  // REALTIME (PREPARED, OPT-IN)
  // -------------------------------------------------------------------------

  /// Tries to open the configured SSE endpoint. Nothing is claimed until the
  /// browser reports that the stream is open.
  bool connectRealtime() {
    if (!can(Permission.manageSettings)) {
      return false;
    }
    final String endpoint = _settings.realtimeEndpoint.trim();
    if (endpoint.isEmpty) {
      _realtimeState = RealtimeState.notConfigured;
      _realtimeDetail =
          'Add an SSE endpoint in System settings before connecting.';
      _safeNotify();
      return false;
    }

    _realtime.onStatus = _onRealtimeStatus;
    _realtime.onEvent = (RealtimeEvent event) {
      _onRealtimeEvent(event.data);
    };
    _realtime.connect(endpoint);
    return true;
  }

  void disconnectRealtime() {
    _realtime.close();
    _realtimeState = RealtimeState.disconnected;
    _realtimeDetail = 'Disconnected. In-app notifications still work.';
    _safeNotify();
  }

  void _onRealtimeStatus(String status) {
    if (_disposed) {
      return;
    }
    switch (status) {
      case 'connected':
        _realtimeState = RealtimeState.connected;
        _realtimeDetail =
            'Stream open. New server notifications appear in the center.';
        break;
      case 'connecting':
        _realtimeState = RealtimeState.connecting;
        _realtimeDetail = 'Opening the event stream...';
        break;
      case 'error':
        _realtimeState = RealtimeState.error;
        _realtimeDetail =
            'The endpoint did not accept the stream. Check the URL and CORS.';
        break;
      case 'unsupported':
        _realtimeState = RealtimeState.notConfigured;
        _realtimeDetail =
            'Server-Sent Events need the web build. In-app notifications still work.';
        break;
      default:
        _realtimeState = RealtimeState.disconnected;
        _realtimeDetail = 'Disconnected. In-app notifications still work.';
    }
    _safeNotify();
  }

  /// Parses one SSE payload. The expected shape is documented in
  /// services/realtime_notifications.dart. A malformed event is ignored.
  void _onRealtimeEvent(String data) {
    if (data.trim().isEmpty || _disposed) {
      return;
    }
    try {
      final Object? decoded = jsonDecode(data);
      if (decoded is! Map<String, dynamic>) {
        return;
      }
      final String title = (decoded['title'] ?? 'Server notification').toString();
      final String body = (decoded['body'] ?? '').toString();
      final String severityRaw =
          (decoded['severity'] ?? 'medium').toString().toLowerCase();
      AlertSeverity severity = AlertSeverity.medium;
      if (severityRaw == 'critical') {
        severity = AlertSeverity.critical;
      } else if (severityRaw == 'high') {
        severity = AlertSeverity.high;
      } else if (severityRaw == 'low') {
        severity = AlertSeverity.low;
      }
      pushNotification(
        title: title,
        body: body,
        severity: severity,
        kind: NotificationKind.system,
      );
      _safeNotify();
    } catch (_) {
      // Ignore a payload that is not the documented JSON shape.
    }
  }

  // -------------------------------------------------------------------------
  // NOTIFICATIONS
  // -------------------------------------------------------------------------

  List<AppNotification> get notifications {
    final List<AppNotification> copy =
        List<AppNotification>.from(_notifications);
    copy.sort((AppNotification a, AppNotification b) =>
        b.time.compareTo(a.time));
    return List<AppNotification>.unmodifiable(copy);
  }

  int get unreadNotificationCount {
    int count = 0;
    for (final AppNotification notification in _notifications) {
      if (!notification.read) {
        count++;
      }
    }
    return count;
  }

  AppNotification? notificationById(String id) {
    for (final AppNotification notification in _notifications) {
      if (notification.id == id) {
        return notification;
      }
    }
    return null;
  }

  bool markNotificationRead(String id) {
    for (int i = 0; i < _notifications.length; i++) {
      if (_notifications[i].id == id) {
        if (_notifications[i].read) {
          return true;
        }
        _notifications[i] = _notifications[i].copyWith(read: true);
        _safeNotify();
        return true;
      }
    }
    return false;
  }

  void markAllNotificationsRead() {
    bool changed = false;
    for (int i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].read) {
        _notifications[i] = _notifications[i].copyWith(read: true);
        changed = true;
      }
    }
    if (changed) {
      _safeNotify();
    }
  }

  /// Adds a notification. This is in-app only; it is not a push notification
  /// and is not delivered to any other device.
  void pushNotification({
    required String title,
    required String body,
    required AlertSeverity severity,
    required NotificationKind kind,
    String incidentId = '',
    String cameraId = '',
  }) {
    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-${_nextNotificationNumber++}',
        title: title,
        body: body,
        time: DateTime.now(),
        severity: severity,
        kind: kind,
        incidentId: incidentId,
        cameraId: cameraId,
      ),
    );
    while (_notifications.length > 60) {
      _notifications.removeLast();
    }
    // A desktop alert for the events that need eyes now. Only fires when the
    // admin granted the permission; otherwise the in-app record is all there is.
    if (kind == NotificationKind.incident &&
        _browserNotifications.granted &&
        (severity == AlertSeverity.critical ||
            severity == AlertSeverity.high)) {
      _browserNotifications.show(title, body);
    }
  }

  // -------------------------------------------------------------------------
  // MAINTENANCE
  // -------------------------------------------------------------------------

  List<MaintenanceRequest> get maintenanceRequests {
    final List<MaintenanceRequest> copy =
        List<MaintenanceRequest>.from(_maintenance);
    copy.sort((MaintenanceRequest a, MaintenanceRequest b) =>
        b.createdAt.compareTo(a.createdAt));
    return List<MaintenanceRequest>.unmodifiable(copy);
  }

  List<MaintenanceRequest> get pendingMaintenanceRequests =>
      maintenanceRequests
          .where((MaintenanceRequest r) => r.status == MaintenanceStatus.pending)
          .toList();

  List<MaintenanceRequest> get inProgressMaintenanceRequests =>
      maintenanceRequests
          .where(
              (MaintenanceRequest r) => r.status == MaintenanceStatus.inProgress)
          .toList();

  List<MaintenanceRequest> get completedMaintenanceRequests =>
      maintenanceRequests
          .where(
              (MaintenanceRequest r) => r.status == MaintenanceStatus.completed)
          .toList();

  int get openMaintenanceCount {
    int count = 0;
    for (final MaintenanceRequest request in _maintenance) {
      if (request.isOpen) {
        count++;
      }
    }
    return count;
  }

  int countMaintenanceStatus(MaintenanceStatus status) {
    int count = 0;
    for (final MaintenanceRequest request in _maintenance) {
      if (request.status == status) {
        count++;
      }
    }
    return count;
  }

  int countMaintenanceType(MaintenanceType type) {
    int count = 0;
    for (final MaintenanceRequest request in _maintenance) {
      if (request.type == type) {
        count++;
      }
    }
    return count;
  }

  MaintenanceRequest? maintenanceById(String id) {
    for (final MaintenanceRequest request in _maintenance) {
      if (request.id == id) {
        return request;
      }
    }
    return null;
  }

  List<MaintenanceRequest> maintenanceForCamera(String cameraId) {
    final List<MaintenanceRequest> result = <MaintenanceRequest>[];
    for (final MaintenanceRequest request in maintenanceRequests) {
      if (request.cameraId == cameraId) {
        result.add(request);
      }
    }
    return result;
  }

  /// Creates a maintenance request. Also flags the camera so the camera list
  /// and the map agree with the request.
  MaintenanceRequest? createMaintenanceRequest({
    required String cameraId,
    required MaintenanceType type,
    required String description,
    String technician = '',
  }) {
    if (!can(Permission.submitMaintenance)) {
      return null;
    }
    final Camera? camera = cameraById(cameraId);
    if (camera == null) {
      return null;
    }

    final MaintenanceRequest request = MaintenanceRequest(
      id: 'MNT-${_nextMaintenanceNumber++}',
      cameraId: camera.id,
      cameraName: camera.name,
      floor: camera.floor,
      type: type,
      description: description.trim().isEmpty
          ? maintenanceTypeName(type)
          : description.trim(),
      reportedBy: _currentUser == null ? 'OP' : _currentUser!.initials,
      createdAt: DateTime.now(),
      technician: technician.trim(),
    );
    _maintenance.insert(0, request);

    for (int i = 0; i < _cameras.length; i++) {
      if (_cameras[i].id == camera.id) {
        _cameras[i] = camera.copyWith(
          flagged: true,
          flagReason: '${request.id} - ${request.typeLabel}',
          maintenanceNote: request.description,
          status: camera.status == CameraStatus.online
              ? CameraStatus.maintenance
              : camera.status,
        );
        break;
      }
    }

    addActivity(
      ActivityKind.issue,
      '${request.id} opened',
      '${camera.id} - ${request.typeLabel}',
    );
    pushNotification(
      title: 'Maintenance request opened',
      body: '${request.id} for ${camera.id} ${camera.name}: ${request.typeLabel}.',
      severity: AlertSeverity.medium,
      kind: NotificationKind.maintenance,
      cameraId: camera.id,
    );
    _safeNotify();
    return request;
  }

  /// Moves a request through pending -> in progress -> completed and stores
  /// the technician's notes. Completing it releases the camera flag.
  bool updateMaintenanceStatus(
    String requestId,
    MaintenanceStatus status, {
    String? technician,
    String? notes,
  }) {
    if (!can(Permission.handleAlerts)) {
      return false;
    }
    final int index =
        _maintenance.indexWhere((MaintenanceRequest r) => r.id == requestId);
    if (index < 0) {
      return false;
    }
    final MaintenanceRequest request = _maintenance[index];
    final DateTime now = DateTime.now();
    _maintenance[index] = request.copyWith(
      status: status,
      technician: technician ?? request.technician,
      technicianNotes: notes ?? request.technicianNotes,
      updatedAt: now,
      completedAt: status == MaintenanceStatus.completed ? now : null,
      clearCompletedAt: status != MaintenanceStatus.completed,
    );

    if (status == MaintenanceStatus.completed) {
      for (int i = 0; i < _cameras.length; i++) {
        if (_cameras[i].id == request.cameraId) {
          final Camera camera = _cameras[i];
          _cameras[i] = camera.copyWith(
            flagged: false,
            flagReason: '',
            maintenanceNote: '',
            status: camera.status == CameraStatus.maintenance
                ? CameraStatus.online
                : camera.status,
            lastCapture: camera.status == CameraStatus.maintenance ||
                    camera.status == CameraStatus.online
                ? now.subtract(const Duration(seconds: 4))
                : camera.lastCapture,
          );
          break;
        }
      }
    }

    addActivity(
      ActivityKind.issue,
      '${request.id} ${maintenanceStatusName(status).toLowerCase()}',
      '${request.cameraId} - ${request.typeLabel}',
    );
    pushNotification(
      title: 'Maintenance ${maintenanceStatusName(status).toLowerCase()}',
      body: '${request.id} ${request.cameraId}: ${maintenanceStatusName(status)}.',
      severity: status == MaintenanceStatus.completed
          ? AlertSeverity.low
          : AlertSeverity.medium,
      kind: NotificationKind.maintenance,
      cameraId: request.cameraId,
    );
    _safeNotify();
    return true;
  }

  // -------------------------------------------------------------------------
  // ANALYTICS
  // -------------------------------------------------------------------------

  DateTime rangeStart(AnalyticsRange range) {
    if (range == AnalyticsRange.today) {
      final DateTime now = DateTime.now();
      return DateTime(now.year, now.month, now.day);
    }
    return DateTime.now().subtract(Duration(days: analyticsRangeDays(range) - 1));
  }

  List<AlertEvent> incidentsInRange(AnalyticsRange range) {
    final DateTime start = rangeStart(range);
    final List<AlertEvent> result = <AlertEvent>[];
    for (final AlertEvent incident in _alerts) {
      if (!incident.time.isBefore(start)) {
        result.add(incident);
      }
    }
    return result;
  }

  int incidentsTodayCount() {
    return incidentsInRange(AnalyticsRange.today).length;
  }

  int incidentsThisWeekCount() {
    return incidentsInRange(AnalyticsRange.week).length;
  }

  int incidentsThisMonthCount() {
    return incidentsInRange(AnalyticsRange.month).length;
  }

  static const List<String> _weekdayNames = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  /// Buckets used by the analytics trend chart. Today is grouped by 3-hour
  /// block, the week by day, the month by day and the quarter by week.
  List<ChartPoint> incidentTrend(AnalyticsRange range) {
    final List<ChartPoint> points = <ChartPoint>[];
    final DateTime now = DateTime.now();

    if (range == AnalyticsRange.today) {
      final DateTime dayStart = DateTime(now.year, now.month, now.day);
      for (int block = 0; block < 8; block++) {
        final DateTime start = dayStart.add(Duration(hours: block * 3));
        final DateTime end = start.add(const Duration(hours: 3));
        int count = 0;
        for (final AlertEvent incident in _alerts) {
          if (!incident.time.isBefore(start) && incident.time.isBefore(end)) {
            count++;
          }
        }
        final String hour = start.hour.toString().padLeft(2, '0');
        points.add(ChartPoint('$hour:00', count.toDouble()));
      }
      return points;
    }

    if (range == AnalyticsRange.week) {
      for (int i = 6; i >= 0; i--) {
        final DateTime day = now.subtract(Duration(days: i));
        final DateTime start = DateTime(day.year, day.month, day.day);
        final DateTime end = start.add(const Duration(days: 1));
        int count = 0;
        for (final AlertEvent incident in _alerts) {
          if (!incident.time.isBefore(start) && incident.time.isBefore(end)) {
            count++;
          }
        }
        points.add(
          ChartPoint(tr(_weekdayNames[start.weekday - 1]), count.toDouble()),
        );
      }
      return points;
    }

    if (range == AnalyticsRange.month) {
      for (int i = 29; i >= 0; i--) {
        final DateTime day = now.subtract(Duration(days: i));
        final DateTime start = DateTime(day.year, day.month, day.day);
        final DateTime end = start.add(const Duration(days: 1));
        int count = 0;
        for (final AlertEvent incident in _alerts) {
          if (!incident.time.isBefore(start) && incident.time.isBefore(end)) {
            count++;
          }
        }
        points.add(ChartPoint('${start.day}', count.toDouble()));
      }
      return points;
    }

    for (int week = 12; week >= 0; week--) {
      final DateTime end = now.subtract(Duration(days: week * 7));
      final DateTime start = end.subtract(const Duration(days: 7));
      int count = 0;
      for (final AlertEvent incident in _alerts) {
        if (!incident.time.isBefore(start) && incident.time.isBefore(end)) {
          count++;
        }
      }
      points.add(ChartPoint('W${13 - week}', count.toDouble()));
    }
    return points;
  }

  /// 0..100 estimated uptime for one camera, derived from its current
  /// connection, freshness and maintenance state. It is a demo heuristic, not
  /// a vendor SLA and the screen says so.
  int estimatedUptime(Camera camera) {
    int score;
    switch (camera.status) {
      case CameraStatus.online:
        score = 100;
        break;
      case CameraStatus.maintenance:
        score = 74;
        break;
      case CameraStatus.offline:
        score = 42;
        break;
    }
    if (camera.status == CameraStatus.online && camera.isStaleButOnline) {
      score -= 12;
    }
    if (camera.flagged) {
      score -= 4;
    }
    if (score < 0) {
      return 0;
    }
    if (score > 100) {
      return 100;
    }
    return score;
  }

  int get siteUptimePercent {
    if (_cameras.isEmpty) {
      return 0;
    }
    int total = 0;
    for (final Camera camera in _cameras) {
      total += estimatedUptime(camera);
    }
    return (total / _cameras.length).round();
  }

  /// Per-camera incident and maintenance counts for the selected window.
  List<CameraActivity> cameraActivity(AnalyticsRange range) {
    final DateTime start = rangeStart(range);
    final List<CameraActivity> result = <CameraActivity>[];

    for (final Camera camera in _cameras) {
      int incidents = 0;
      for (final AlertEvent incident in _alerts) {
        if (incident.cameraId == camera.id && !incident.time.isBefore(start)) {
          incidents++;
        }
      }
      int requests = 0;
      for (final MaintenanceRequest request in _maintenance) {
        if (request.cameraId == camera.id &&
            !request.createdAt.isBefore(start)) {
          requests++;
        }
      }
      result.add(
        CameraActivity(
          cameraId: camera.id,
          cameraName: camera.name,
          incidents: incidents,
          maintenanceRequests: requests,
          uptimePercent: estimatedUptime(camera),
        ),
      );
    }

    result.sort((CameraActivity a, CameraActivity b) {
      final int byIncidents = b.incidents.compareTo(a.incidents);
      if (byIncidents != 0) {
        return byIncidents;
      }
      return a.cameraId.compareTo(b.cameraId);
    });
    return result;
  }

  List<CameraActivity> mostActiveCameras(AnalyticsRange range) {
    return cameraActivity(range)
        .where((CameraActivity a) => a.incidents > 0)
        .take(5)
        .toList();
  }

  /// "Problematic" weights maintenance requests twice: a camera that keeps
  /// breaking is worse than one that merely triggered a motion alert.
  List<CameraActivity> mostProblematicCameras(AnalyticsRange range) {
    final List<CameraActivity> copy = cameraActivity(range);
    copy.sort((CameraActivity a, CameraActivity b) {
      final int scoreA = a.incidents + a.maintenanceRequests * 2;
      final int scoreB = b.incidents + b.maintenanceRequests * 2;
      return scoreB.compareTo(scoreA);
    });
    return copy
        .where((CameraActivity a) => a.incidents + a.maintenanceRequests > 0)
        .take(5)
        .toList();
  }

  Duration meanTimeToResolve(AnalyticsRange range) {
    int totalSeconds = 0;
    int count = 0;
    for (final AlertEvent incident in incidentsInRange(range)) {
      final Duration? span = incident.resolutionDuration;
      if (span != null) {
        totalSeconds += span.inSeconds;
        count++;
      }
    }
    if (count == 0) {
      return Duration.zero;
    }
    return Duration(seconds: (totalSeconds / count).round());
  }

  double resolutionRate(AnalyticsRange range) {
    final List<AlertEvent> list = incidentsInRange(range);
    if (list.isEmpty) {
      return 0;
    }
    int resolved = 0;
    for (final AlertEvent incident in list) {
      if (incident.isResolved) {
        resolved++;
      }
    }
    return resolved / list.length;
  }

  double acknowledgementRate(AnalyticsRange range) {
    final List<AlertEvent> list = incidentsInRange(range);
    if (list.isEmpty) {
      return 0;
    }
    int seen = 0;
    for (final AlertEvent incident in list) {
      if (incident.acknowledged) {
        seen++;
      }
    }
    return seen / list.length;
  }

  /// Analytics export. One summary block, then one row per camera, then the
  /// incident trend for the selected window.
  String buildAnalyticsCsv(AnalyticsRange range) {
    final StringBuffer buffer = StringBuffer();
    buffer.writeln('Terra Security analytics');
    buffer.writeln('Range,${analyticsRangeName(range)}');
    buffer.writeln(
      'Generated,${dateTimeLabel(DateTime.now(), localized: false)}',
    );
    buffer.writeln(
      'Incidents,${incidentsInRange(range).length},'
      'Resolution rate,${(resolutionRate(range) * 100).round()}%,'
      'Ack rate,${(acknowledgementRate(range) * 100).round()}%,'
      'MTTR,${durationLabel(meanTimeToResolve(range), localized: false)},'
      'Site uptime,${siteUptimePercent}%',
    );
    buffer.writeln('');
    buffer.writeln(
      'Camera ID,Camera,Floor,Incidents,Maintenance requests,Estimated uptime %',
    );
    for (final CameraActivity activity in cameraActivity(range)) {
      final Camera? camera = cameraById(activity.cameraId);
      final List<String> cells = <String>[
        activity.cameraId,
        activity.cameraName,
        camera == null ? '' : camera.floorName,
        '${activity.incidents}',
        '${activity.maintenanceRequests}',
        '${activity.uptimePercent}',
      ];
      buffer.writeln(cells.map(_csvCell).join(','));
    }
    buffer.writeln('');
    buffer.writeln('Bucket,Incidents');
    for (final ChartPoint point in incidentTrend(range)) {
      buffer.writeln('${_csvCell(point.label)},${point.value.round()}');
    }
    return buffer.toString();
  }

  CameraStatusFilter get statusFilter => _statusFilter;

  CameraFloorFilter get floorFilter => _floorFilter;

  CameraSort get sort => _sort;

  bool get sortAscending => _sortAscending;

  String get searchQuery => _searchQuery;

  DateTime get lastSync => _lastSync;

  SecurityMode get mode => _mode;

  /// "21:04" - shown on the mode card as "since".
  String get modeSinceLabel => shortClockLabel(_modeChangedAt);

  /// Full clock time of the last refresh, for the system status strip.
  String get lastSyncLabel => clockLabel(_lastSync);

  // -------------------------------------------------------------------------
  // CAMERA COUNTS
  // -------------------------------------------------------------------------

  int get totalCount => _cameras.length;

  int get onlineCount {
    int count = 0;
    for (final Camera camera in _cameras) {
      if (camera.status == CameraStatus.online) {
        count++;
      }
    }
    return count;
  }

  int get offlineCount {
    int count = 0;
    for (final Camera camera in _cameras) {
      if (camera.status == CameraStatus.offline) {
        count++;
      }
    }
    return count;
  }

  int get maintenanceCount {
    int count = 0;
    for (final Camera camera in _cameras) {
      if (camera.status == CameraStatus.maintenance) {
        count++;
      }
    }
    return count;
  }

  /// Cameras that are still connected but whose newest frame is too old.
  /// Offline cameras are counted separately, so nothing is double counted.
  int get staleCount {
    int count = 0;
    for (final Camera camera in _cameras) {
      if (camera.isStaleButOnline) {
        count++;
      }
    }
    return count;
  }

  int get flaggedCount {
    int count = 0;
    for (final Camera camera in _cameras) {
      if (camera.flagged) {
        count++;
      }
    }
    return count;
  }

  /// Cameras worth a second look: stale frames, offline, or already flagged.
  List<Camera> get attentionCameras {
    final List<Camera> result = <Camera>[];
    for (final Camera camera in _cameras) {
      if (camera.isStale || camera.flagged) {
        result.add(camera);
      }
    }
    return result;
  }

  int get attentionCount {
    int count = 0;
    for (final Camera camera in _cameras) {
      if (camera.isStale || camera.flagged) {
        count++;
      }
    }
    return count;
  }

  /// Average health score across every camera, 0..100.
  int get averageCameraHealth {
    if (_cameras.isEmpty) {
      return 0;
    }
    int total = 0;
    for (final Camera camera in _cameras) {
      total += camera.health;
    }
    return (total / _cameras.length).round();
  }

  // -------------------------------------------------------------------------
  // INCIDENT COUNTS
  // -------------------------------------------------------------------------

  int get totalIncidents => _alerts.length;

  /// Everything that has not been resolved - the dashboard's "active" number.
  int get activeAlertCount {
    int count = 0;
    for (final AlertEvent incident in _alerts) {
      if (incident.isActive) {
        count++;
      }
    }
    return count;
  }

  int get openAlertCount {
    int count = 0;
    for (final AlertEvent incident in _alerts) {
      if (incident.status == IncidentStatus.open) {
        count++;
      }
    }
    return count;
  }

  int get acknowledgedCount {
    int count = 0;
    for (final AlertEvent incident in _alerts) {
      if (incident.status == IncidentStatus.acknowledged) {
        count++;
      }
    }
    return count;
  }

  int get resolvedIncidentCount {
    int count = 0;
    for (final AlertEvent incident in _alerts) {
      if (incident.isResolved) {
        count++;
      }
    }
    return count;
  }

  int get criticalActiveCount {
    int count = 0;
    for (final AlertEvent incident in _alerts) {
      if (incident.isActive && incident.severity == AlertSeverity.critical) {
        count++;
      }
    }
    return count;
  }

  /// Incidents that sit in exactly [status].
  int countIncidentStatus(IncidentStatus status) {
    int count = 0;
    for (final AlertEvent incident in _alerts) {
      if (incident.status == status) {
        count++;
      }
    }
    return count;
  }

  int get inProgressCount => countIncidentStatus(IncidentStatus.inProgress);

  /// Everyone who can be assigned to an incident - the security team roster.
  int get securityTeamCount => _operators.length;

  /// Active incidents that map to an emergency service (fire, medical,
  /// intrusion, tamper). Plain motion alerts are not emergencies.
  int get activeEmergencyCount => urgentAlertCount;

  /// New / Acknowledged / In progress / Resolved, derived from the list.
  Map<IncidentStatus, int> get incidentStatusCounts {
    final Map<IncidentStatus, int> counts = <IncidentStatus, int>{};
    for (final IncidentStatus status in IncidentStatus.values) {
      counts[status] = 0;
    }
    for (final AlertEvent incident in _alerts) {
      counts[incident.status] = (counts[incident.status] ?? 0) + 1;
    }
    return counts;
  }

  int countIncidentCategory(IncidentCategory category) {
    int count = 0;
    for (final AlertEvent incident in _alerts) {
      if (incident.emergencyCategory == category) {
        count++;
      }
    }
    return count;
  }

  Map<IncidentCategory, int> get incidentCategoryCounts {
    final Map<IncidentCategory, int> counts = <IncidentCategory, int>{};
    for (final IncidentCategory category in IncidentCategory.values) {
      counts[category] = countIncidentCategory(category);
    }
    return counts;
  }

  /// Mean time from detection to first response over every incident that was
  /// acknowledged or resolved. Null when nothing has been responded to yet.
  Duration? get averageResponseTime {
    int totalSeconds = 0;
    int samples = 0;
    for (final AlertEvent incident in _alerts) {
      final Duration? span = incident.responseDuration;
      if (span != null) {
        totalSeconds += span.inSeconds;
        samples++;
      }
    }
    if (samples == 0) {
      return null;
    }
    return Duration(seconds: (totalSeconds / samples).round());
  }

  /// How many incidents the average above is based on.
  int get responseSampleCount {
    int samples = 0;
    for (final AlertEvent incident in _alerts) {
      if (incident.responseDuration != null) {
        samples++;
      }
    }
    return samples;
  }

  /// "--" when no incident has a response yet, instead of a fake "0s".
  String get averageResponseLabel {
    final Duration? span = averageResponseTime;
    return span == null ? '--' : durationLabel(span);
  }

  /// Active incidents on one floor. The site map uses this instead of inventing
  /// marker positions: an emergency is shown at the camera that raised it.
  List<AlertEvent> activeIncidentsForFloor(String floorCode) {
    final List<AlertEvent> result = <AlertEvent>[];
    for (final AlertEvent incident in incidents) {
      if (incident.isActive && incident.floor == floorCode) {
        result.add(incident);
      }
    }
    return result;
  }

  /// Active incidents that mean "call somebody".
  int get urgentAlertCount {
    int count = 0;
    for (final AlertEvent incident in _alerts) {
      if (incident.isActive && incident.needsEmergencyCall) {
        count++;
      }
    }
    return count;
  }

  /// The single most urgent open incident: severity first, then recency.
  AlertEvent? get priorityAlert {
    AlertEvent? best;
    for (final AlertEvent incident in _alerts) {
      if (!incident.isActive) {
        continue;
      }
      if (best == null) {
        best = incident;
        continue;
      }
      final int bySeverity =
          severityRank(incident.severity).compareTo(severityRank(best.severity));
      if (bySeverity < 0 ||
          (bySeverity == 0 && incident.time.isAfter(best.time))) {
        best = incident;
      }
    }
    return best;
  }

  // -------------------------------------------------------------------------
  // DERIVED HEALTH / AGE
  // -------------------------------------------------------------------------

  /// Site health, 0..1.
  ///
  /// 60% camera connectivity + 40% frame freshness, reduced for open
  /// incidents (5% per critical, 1% per other active incident). It is a
  /// transparent heuristic over the live lists above, not a vendor metric.
  double get health {
    if (_cameras.isEmpty) {
      return 0;
    }
    final double connectivity = onlineCount / totalCount;
    final double freshness = (totalCount - staleCount) / totalCount;
    double score = connectivity * 0.6 + freshness * 0.4;
    score -= criticalActiveCount * 0.05;
    score -= (activeAlertCount - criticalActiveCount) * 0.01;
    if (score < 0) {
      return 0;
    }
    if (score > 1) {
      return 1;
    }
    return score;
  }

  int get healthPercent => (health * 100).round();

  Duration get averageFrameAge {
    if (_cameras.isEmpty) {
      return Duration.zero;
    }
    int total = 0;
    for (final Camera camera in _cameras) {
      total += camera.captureAge.inSeconds;
    }
    return Duration(seconds: (total / _cameras.length).round());
  }

  String get averageAgeLabel => durationLabel(averageFrameAge);

  /// One honest line for the real-time status strip.
  String get systemStatusLabel {
    if (_cameras.isEmpty) {
      return 'No cameras registered';
    }
    if (criticalActiveCount > 0) {
      return 'Critical incident open';
    }
    if (activeAlertCount > 0) {
      return 'Attention needed';
    }
    if (offlineCount > 0 || staleCount > 0) {
      return 'Degraded - cameras need a look';
    }
    return 'All systems normal';
  }

  // -------------------------------------------------------------------------
  // CHART DATA (all derived, nothing hardcoded)
  // -------------------------------------------------------------------------

  /// Incident counts for each of the last 12 hours.
  List<ChartPoint> get incidentsPerHour {
    final DateTime now = DateTime.now();
    final DateTime currentHour =
        DateTime(now.year, now.month, now.day, now.hour);
    final List<ChartPoint> points = <ChartPoint>[];
    for (int i = 11; i >= 0; i--) {
      final DateTime start = currentHour.subtract(Duration(hours: i));
      final DateTime end = start.add(const Duration(hours: 1));
      int count = 0;
      for (final AlertEvent incident in _alerts) {
        if (!incident.time.isBefore(start) && incident.time.isBefore(end)) {
          count++;
        }
      }
      points.add(ChartPoint(shortClockLabel(start), count.toDouble()));
    }
    return points;
  }

  Map<AlertKind, int> get incidentCountByCategory {
    final Map<AlertKind, int> counts = <AlertKind, int>{};
    for (final AlertKind kind in AlertKind.values) {
      counts[kind] = 0;
    }
    for (final AlertEvent incident in _alerts) {
      counts[incident.kind] = (counts[incident.kind] ?? 0) + 1;
    }
    return counts;
  }

  Map<CameraStatus, int> get cameraStatusCounts {
    final Map<CameraStatus, int> counts = <CameraStatus, int>{};
    for (final CameraStatus status in CameraStatus.values) {
      counts[status] = 0;
    }
    for (final Camera camera in _cameras) {
      counts[camera.status] = (counts[camera.status] ?? 0) + 1;
    }
    return counts;
  }

  Map<String, int> get incidentCountByFloor {
    final Map<String, int> counts = <String, int>{};
    for (final String code in SiteFloor.codes) {
      counts[code] = 0;
    }
    for (final AlertEvent incident in _alerts) {
      if (counts.containsKey(incident.floor)) {
        counts[incident.floor] = (counts[incident.floor] ?? 0) + 1;
      }
    }
    return counts;
  }

  // -------------------------------------------------------------------------
  // CAMERA LIST (search + filters + sort)
  // -------------------------------------------------------------------------

  bool _matchesStatus(Camera camera, CameraStatusFilter filter) {
    switch (filter) {
      case CameraStatusFilter.all:
        return true;
      case CameraStatusFilter.online:
        return camera.status == CameraStatus.online;
      case CameraStatusFilter.offline:
        return camera.status == CameraStatus.offline;
      case CameraStatusFilter.stale:
        return camera.isStaleButOnline;
      case CameraStatusFilter.flagged:
        return camera.flagged;
    }
  }

  bool _matchesSearch(Camera camera) {
    final String query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return true;
    }
    final String haystack = '${camera.id} ${camera.name} ${camera.zone} '
            '${camera.floor} ${camera.floorName}'
        .toLowerCase();
    return haystack.contains(query);
  }

  /// Worst first, so "sort by status" surfaces broken cameras at the top.
  int _statusRank(Camera camera) {
    if (camera.status == CameraStatus.offline) {
      return 0;
    }
    if (camera.status == CameraStatus.maintenance) {
      return 1;
    }
    if (camera.isStaleButOnline) {
      return 2;
    }
    if (camera.flagged) {
      return 3;
    }
    return 4;
  }

  /// The camera list the Camera management screen renders.
  List<Camera> get visibleCameras {
    final List<Camera> result = <Camera>[];
    for (final Camera camera in _cameras) {
      if (!_matchesSearch(camera)) {
        continue;
      }
      if (!_matchesStatus(camera, _statusFilter)) {
        continue;
      }
      if (!SiteFloor.matchesFilter(camera.floor, _floorFilter)) {
        continue;
      }
      result.add(camera);
    }

    result.sort((Camera a, Camera b) {
      int compare;
      if (_sort == CameraSort.name) {
        compare = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      } else {
        compare = _statusRank(a).compareTo(_statusRank(b));
        if (compare == 0) {
          compare = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        }
      }
      return _sortAscending ? compare : -compare;
    });

    return result;
  }

  int countForStatusFilter(CameraStatusFilter filter) {
    int count = 0;
    for (final Camera camera in _cameras) {
      if (_matchesStatus(camera, filter)) {
        count++;
      }
    }
    return count;
  }

  int countForFloorFilter(CameraFloorFilter filter) {
    int count = 0;
    for (final Camera camera in _cameras) {
      if (SiteFloor.matchesFilter(camera.floor, filter)) {
        count++;
      }
    }
    return count;
  }

  Camera? cameraById(String id) {
    for (final Camera camera in _cameras) {
      if (camera.id == id) {
        return camera;
      }
    }
    return null;
  }

  /// The section a camera belongs to (null when the data is inconsistent).
  SiteSection? sectionFor(Camera camera) {
    for (final SiteSection section in _sections) {
      if (section.cameraIds.contains(camera.id)) {
        return section;
      }
    }
    return null;
  }

  /// Cameras that belong to one section, resolved from ids.
  List<Camera> camerasInSection(SiteSection section) {
    final List<Camera> result = <Camera>[];
    for (final String id in section.cameraIds) {
      final Camera? camera = cameraById(id);
      if (camera != null) {
        result.add(camera);
      }
    }
    return result;
  }

  // -------------------------------------------------------------------------
  // FLOOR BREAKDOWNS (site map)
  // -------------------------------------------------------------------------

  FloorPlan? planForFloor(String floorCode) {
    for (final FloorPlan plan in _plans) {
      if (plan.floor == floorCode) {
        return plan;
      }
    }
    return null;
  }

  List<Camera> camerasOnFloor(String floorCode) {
    final List<Camera> result = <Camera>[];
    for (final Camera camera in _cameras) {
      if (camera.floor == floorCode) {
        result.add(camera);
      }
    }
    return result;
  }

  int onlineOnFloor(String floorCode) {
    int count = 0;
    for (final Camera camera in _cameras) {
      if (camera.floor == floorCode && camera.status == CameraStatus.online) {
        count++;
      }
    }
    return count;
  }

  int offlineOnFloor(String floorCode) {
    int count = 0;
    for (final Camera camera in _cameras) {
      if (camera.floor == floorCode && camera.status == CameraStatus.offline) {
        count++;
      }
    }
    return count;
  }

  int staleOnFloor(String floorCode) {
    int count = 0;
    for (final Camera camera in _cameras) {
      if (camera.floor == floorCode && camera.isStaleButOnline) {
        count++;
      }
    }
    return count;
  }

  int activeIncidentsOnFloor(String floorCode) {
    int count = 0;
    for (final AlertEvent incident in _alerts) {
      if (incident.floor == floorCode && incident.isActive) {
        count++;
      }
    }
    return count;
  }

  // -------------------------------------------------------------------------
  // WRITE ACTIONS (each one ends with notifyListeners)
  // -------------------------------------------------------------------------

  void setStatusFilter(CameraStatusFilter next) {
    if (_statusFilter == next) {
      return;
    }
    _statusFilter = next;
    notifyListeners();
  }

  void setFloorFilter(CameraFloorFilter next) {
    if (_floorFilter == next) {
      return;
    }
    _floorFilter = next;
    notifyListeners();
  }

  void setSort(CameraSort next) {
    if (_sort == next) {
      return;
    }
    _sort = next;
    notifyListeners();
  }

  void toggleSortDirection() {
    _sortAscending = !_sortAscending;
    notifyListeners();
  }

  void setSearchQuery(String value) {
    if (_searchQuery == value) {
      return;
    }
    _searchQuery = value;
    notifyListeners();
  }

  void clearCameraFilters() {
    _searchQuery = '';
    _statusFilter = CameraStatusFilter.all;
    _floorFilter = CameraFloorFilter.all;
    notifyListeners();
  }

  /// Arm / home / disarm. Every change is written to the shift log, so the
  /// activity feed always explains why the system state changed.
  void setMode(SecurityMode next) {
    if (!can(Permission.handleAlerts) || _mode == next) {
      return;
    }
    _mode = next;
    _modeChangedAt = DateTime.now();

    final String label;
    switch (next) {
      case SecurityMode.armed:
        label = 'Armed';
        break;
      case SecurityMode.home:
        label = 'Home mode';
        break;
      case SecurityMode.disarmed:
        label = 'Disarmed';
        break;
    }

    addActivity(
      ActivityKind.system,
      'System $label',
      'Operator ZK at ${shortClockLabel(_modeChangedAt)}',
    );
    notifyListeners();
  }

  /// Reloads every still the app has: online cameras get a fresh frame and the
  /// last-sync stamp moves. This is the button on the Camera screen.
  void reloadCameraData() {
    final DateTime now = DateTime.now();
    for (int i = 0; i < _cameras.length; i++) {
      final Camera camera = _cameras[i];
      if (camera.status == CameraStatus.online) {
        _cameras[i] = camera.copyWith(
          lastCapture: now.subtract(Duration(seconds: _random.nextInt(12))),
        );
      }
    }
    _lastSync = now;
    addActivity(
      ActivityKind.system,
      'Camera data reloaded',
      '$onlineCount of $totalCount cameras reporting',
    );
    notifyListeners();
  }

  /// Kept for the existing dashboard/map refresh buttons.
  void refreshAllSnapshots() {
    reloadCameraData();
  }

  /// Pull one fresh frame (used by the camera inspector).
  void refreshSnapshot(String cameraId) {
    final DateTime now = DateTime.now();
    for (int i = 0; i < _cameras.length; i++) {
      final Camera camera = _cameras[i];
      if (camera.id == cameraId && camera.status == CameraStatus.online) {
        _cameras[i] = camera.copyWith(lastCapture: now);
        _lastSync = now;
        addActivity(
          ActivityKind.inspection,
          'Frame requested',
          '${camera.id} ${camera.name}',
        );
        notifyListeners();
        return;
      }
    }
  }

  int _incidentIndex(String id) {
    for (int i = 0; i < _alerts.length; i++) {
      if (_alerts[i].id == id) {
        return i;
      }
    }
    return -1;
  }

  /// Who performs the next workflow change, for the timeline and the audit log.
  String get _actorLabel =>
      _currentUser == null ? 'System' : _currentUser!.name;

  List<IncidentUpdate> _historyWith(
    AlertEvent incident,
    IncidentUpdate update,
  ) {
    return List<IncidentUpdate>.unmodifiable(
      <IncidentUpdate>[...incident.history, update],
    );
  }

  // -------------------------------------------------------------------------
  // LOCAL PERSISTENCE (incident workflow)
  // -------------------------------------------------------------------------
  // Statuses, assignments and resolution notes survive a reload through
  // window.localStorage on the web build. Native builds keep them in memory
  // for the session. There is no server database behind this: the FastAPI
  // backend in /backend is the documented upgrade path.
  // -------------------------------------------------------------------------

  static const String _incidentStoreKey = 'terra.incidents.v1';

  void _restoreIncidentState() {
    final String? raw = readLocalJson(_incidentStoreKey);
    if (raw == null || raw.trim().isEmpty) {
      return;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) {
        return;
      }
      final List<AlertEvent> restored = <AlertEvent>[];
      for (final Object? entry in decoded) {
        final AlertEvent? incident = _incidentFromJson(entry);
        if (incident != null) {
          restored.add(incident);
        }
      }
      if (restored.isEmpty) {
        return;
      }
      _alerts
        ..clear()
        ..addAll(restored);
      // Keep new ids ahead of anything that was restored.
      for (final AlertEvent incident in _alerts) {
        final int? number =
            int.tryParse(incident.id.replaceAll(RegExp('[^0-9]'), ''));
        if (number != null && number >= _nextIncidentNumber) {
          _nextIncidentNumber = number + 1;
        }
      }
    } catch (_) {
      // A corrupt or foreign snapshot must never stop the app from starting.
    }
  }

  void _persistIncidents() {
    try {
      final List<Map<String, Object?>> payload = <Map<String, Object?>>[
        for (final AlertEvent incident in _alerts) _incidentToJson(incident),
      ];
      writeLocalJson(_incidentStoreKey, jsonEncode(payload));
    } catch (_) {
      // Storage can be blocked or full; the in-memory state stays correct.
    }
    // Best-effort mirror into the server database. It reports its own state and
    // never blocks the UI; an offline backend leaves the device copy intact.
    syncIncidentsToBackend();
  }

  /// Clears the saved workflow and puts the demo incident set back. Admin only,
  /// because it discards every acknowledgement, note and assignment stored on
  /// this device.
  bool resetIncidentLog() {
    if (!can(Permission.manageSettings)) {
      return false;
    }
    removeLocalJson(_incidentStoreKey);
    _alerts
      ..clear()
      ..addAll(DemoData.alertsWithResolutionTimes());

    int highest = 1052;
    for (final AlertEvent incident in _alerts) {
      final int? number =
          int.tryParse(incident.id.replaceAll(RegExp('[^0-9]'), ''));
      if (number != null && number > highest) {
        highest = number;
      }
    }
    _nextIncidentNumber = highest + 1;

    addActivity(
      ActivityKind.system,
      'Incident log reset',
      'Demo incident set restored',
    );
    notifyListeners();
    return true;
  }

  static Map<String, Object?> _incidentToJson(AlertEvent incident) {
    return <String, Object?>{
      'id': incident.id,
      'cameraId': incident.cameraId,
      'cameraName': incident.cameraName,
      'zone': incident.zone,
      'floor': incident.floor,
      'kind': incident.kind.name,
      'message': incident.message,
      'time': incident.time.toIso8601String(),
      'severity': incident.severity.name,
      'status': incident.status.name,
      'assignedTo': incident.assignedTo,
      'resolutionNotes': incident.resolutionNotes,
      'resolvedAt': incident.resolvedAt?.toIso8601String(),
      'acknowledgedAt': incident.acknowledgedAt?.toIso8601String(),
      'category': incident.category?.name,
      'updatedAt': incident.updatedAt?.toIso8601String(),
      'history': <Map<String, Object?>>[
        for (final IncidentUpdate update in incident.history) update.toJson(),
      ],
    };
  }

  static AlertEvent? _incidentFromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final Map<String, dynamic> map = <String, dynamic>{};
    raw.forEach((Object? key, Object? value) {
      map[key.toString()] = value;
    });

    final String id = map['id']?.toString() ?? '';
    final DateTime? time = DateTime.tryParse(map['time']?.toString() ?? '');
    if (id.isEmpty || time == null) {
      return null;
    }

    return AlertEvent(
      id: id,
      cameraId: map['cameraId']?.toString() ?? '',
      cameraName: map['cameraName']?.toString() ?? '',
      zone: map['zone']?.toString() ?? '',
      floor: map['floor']?.toString() ?? '',
      kind: _enumByName(AlertKind.values, map['kind']) ?? AlertKind.motion,
      message: map['message']?.toString() ?? '',
      time: time,
      severity: _enumByName(AlertSeverity.values, map['severity']) ??
          AlertSeverity.medium,
      status: _enumByName(IncidentStatus.values, map['status']) ??
          IncidentStatus.open,
      assignedTo: map['assignedTo']?.toString() ?? '',
      resolutionNotes: map['resolutionNotes']?.toString() ?? '',
      resolvedAt: DateTime.tryParse(map['resolvedAt']?.toString() ?? ''),
      acknowledgedAt:
          DateTime.tryParse(map['acknowledgedAt']?.toString() ?? ''),
      category: _enumByName(IncidentCategory.values, map['category']),
      updatedAt: DateTime.tryParse(map['updatedAt']?.toString() ?? ''),
      history: _historyFromJson(map['history']),
    );
  }

  static List<IncidentUpdate> _historyFromJson(Object? raw) {
    if (raw is! List) {
      return const <IncidentUpdate>[];
    }
    final List<IncidentUpdate> result = <IncidentUpdate>[];
    for (final Object? entry in raw) {
      final IncidentUpdate? update = IncidentUpdate.fromJson(entry);
      if (update != null) {
        result.add(update);
      }
    }
    result.sort(
      (IncidentUpdate a, IncidentUpdate b) => a.time.compareTo(b.time),
    );
    return List<IncidentUpdate>.unmodifiable(result);
  }

  static T? _enumByName<T extends Enum>(List<T> values, Object? raw) {
    final String name = raw == null ? '' : raw.toString();
    for (final T value in values) {
      if (value.name == name) {
        return value;
      }
    }
    return null;
  }

  AlertEvent? incidentById(String id) {
    final int index = _incidentIndex(id);
    return index < 0 ? null : _alerts[index];
  }

  /// Move an open incident to "acknowledged". Returns false when it is already
  /// acknowledged, already resolved, or does not exist.
  bool acknowledgeIncident(String incidentId) {
    if (!can(Permission.handleAlerts)) {
      return false;
    }
    final int index = _incidentIndex(incidentId);
    if (index < 0) {
      return false;
    }
    final AlertEvent incident = _alerts[index];
    if (incident.status != IncidentStatus.open) {
      return false;
    }
    final DateTime now = DateTime.now();
    _alerts[index] = incident.copyWith(
      status: IncidentStatus.acknowledged,
      acknowledgedAt: incident.acknowledgedAt ?? now,
      updatedAt: now,
      history: _historyWith(
        incident,
        IncidentUpdate(
          time: now,
          action: 'Acknowledged',
          detail: 'Emergency acknowledged by $_actorLabel.',
          actor: _actorLabel,
          status: IncidentStatus.acknowledged,
        ),
      ),
    );
    addActivity(
      ActivityKind.system,
      'Alert acknowledged',
      '${incident.id} ${incident.cameraName}',
    );
    pushNotification(
      title: 'Incident acknowledged',
      body: '${incident.id} ${incident.emergencyCategoryLabel} at '
          '${incident.locationLabel} was acknowledged by $_actorLabel.',
      severity: incident.severity,
      kind: NotificationKind.incident,
      incidentId: incident.id,
      cameraId: incident.cameraId,
    );
    _persistIncidents();
    _stopAlarmFor(incident.id);
    notifyListeners();
    return true;
  }

  /// Alias kept for the existing alert sheet.
  bool acknowledgeAlert(String alertId) => acknowledgeIncident(alertId);

  /// Moves an incident to any workflow status:
  /// New -> Acknowledged -> In progress -> Resolved, and back again.
  /// Every transition is stamped so the detail page can show a real timeline.
  bool updateIncidentStatus(
    String incidentId,
    IncidentStatus status, {
    String? notes,
  }) {
    if (!can(Permission.handleAlerts)) {
      return false;
    }
    final int index = _incidentIndex(incidentId);
    if (index < 0) {
      return false;
    }
    final AlertEvent incident = _alerts[index];
    if (incident.status == status) {
      return true;
    }

    final DateTime now = DateTime.now();
    final bool resolving = status == IncidentStatus.resolved;
    final String typed = notes == null ? '' : notes.trim();

    _alerts[index] = incident.copyWith(
      status: status,
      acknowledgedAt: incident.acknowledgedAt ?? now,
      updatedAt: now,
      resolutionNotes: resolving
          ? (typed.isEmpty
              ? (incident.resolutionNotes.isEmpty
                  ? 'Resolved by operator'
                  : incident.resolutionNotes)
              : typed)
          : incident.resolutionNotes,
      resolvedAt: resolving ? now : null,
      clearResolvedAt: !resolving,
      history: _historyWith(
        incident,
        IncidentUpdate(
          time: now,
          action: 'Status: ${incident.statusLabel} -> '
              '${incidentStatusName(status)}',
          detail: typed,
          actor: _actorLabel,
          status: status,
        ),
      ),
    );

    addActivity(
      ActivityKind.system,
      'Incident ${incidentStatusName(status).toLowerCase()}',
      '${incident.id} ${incident.cameraId}',
    );
    pushNotification(
      title: 'Incident ${incidentStatusName(status).toLowerCase()}',
      body: '${incident.id} ${incident.emergencyCategoryLabel} at '
          '${incident.locationLabel} - ${incidentStatusName(status)}',
      severity: resolving ? AlertSeverity.low : incident.severity,
      kind: NotificationKind.incident,
      incidentId: incident.id,
      cameraId: incident.cameraId,
    );
    _persistIncidents();
    if (status != IncidentStatus.open) {
      _stopAlarmFor(incident.id);
    }
    notifyListeners();
    return true;
  }

  /// Close an incident with the operator's notes.
  bool resolveIncident(
    String incidentId, {
    String notes = '',
    String? assignedTo,
  }) {
    if (!can(Permission.handleAlerts)) {
      return false;
    }
    final int index = _incidentIndex(incidentId);
    if (index < 0) {
      return false;
    }
    final AlertEvent incident = _alerts[index];
    if (incident.isResolved) {
      return false;
    }
    final DateTime closedAt = DateTime.now();
    _alerts[index] = incident.copyWith(
      status: IncidentStatus.resolved,
      assignedTo: assignedTo ?? incident.assignedTo,
      resolutionNotes:
          notes.trim().isEmpty ? 'Resolved by operator' : notes.trim(),
      resolvedAt: closedAt,
      acknowledgedAt: incident.acknowledgedAt ?? closedAt,
      updatedAt: closedAt,
      history: _historyWith(
        incident,
        IncidentUpdate(
          time: closedAt,
          action: 'Resolved',
          detail: notes.trim().isEmpty
              ? 'Closed by $_actorLabel.'
              : notes.trim(),
          actor: _actorLabel,
          status: IncidentStatus.resolved,
        ),
      ),
    );
    _persistIncidents();
    _stopAlarmFor(incident.id);
    addActivity(
      ActivityKind.system,
      'Incident resolved',
      '${incident.id} ${incident.categoryLabel} - ${incident.cameraId}',
    );
    pushNotification(
      title: 'Incident resolved',
      body: '${incident.id} ${incident.cameraName} was closed.',
      severity: AlertSeverity.low,
      kind: NotificationKind.incident,
      incidentId: incident.id,
      cameraId: incident.cameraId,
    );
    notifyListeners();
    return true;
  }

  /// Put a resolved incident back in the queue.
  bool reopenIncident(String incidentId) {
    if (!can(Permission.handleAlerts)) {
      return false;
    }
    final int index = _incidentIndex(incidentId);
    if (index < 0) {
      return false;
    }
    final AlertEvent incident = _alerts[index];
    if (!incident.isResolved) {
      return false;
    }
    _alerts[index] = incident.copyWith(
      status: IncidentStatus.open,
      resolutionNotes: '',
      clearResolvedAt: true,
      clearAcknowledgedAt: true,
      updatedAt: DateTime.now(),
      history: _historyWith(
        incident,
        IncidentUpdate(
          time: DateTime.now(),
          action: 'Reopened',
          detail: 'Reopened by $_actorLabel.',
          actor: _actorLabel,
          status: IncidentStatus.open,
        ),
      ),
    );
    _persistIncidents();
    addActivity(
      ActivityKind.system,
      'Incident reopened',
      '${incident.id} ${incident.cameraName}',
    );
    notifyListeners();
    return true;
  }

  bool assignIncident(String incidentId, String operatorInitials) {
    if (!can(Permission.handleAlerts)) {
      return false;
    }
    final int index = _incidentIndex(incidentId);
    if (index < 0) {
      return false;
    }
    final AlertEvent incident = _alerts[index];
    if (incident.assignedTo == operatorInitials) {
      return true;
    }
    _alerts[index] = incident.copyWith(
      assignedTo: operatorInitials,
      updatedAt: DateTime.now(),
      history: _historyWith(
        incident,
        IncidentUpdate(
          time: DateTime.now(),
          action: operatorInitials.isEmpty ? 'Unassigned' : 'Assigned',
          detail: operatorInitials.isEmpty
              ? 'Removed the assigned member.'
              : 'Assigned to $operatorInitials by $_actorLabel.',
          actor: _actorLabel,
          status: incident.status,
        ),
      ),
    );
    _persistIncidents();
    addActivity(
      ActivityKind.system,
      'Incident assigned',
      '${incident.id} - ${operatorInitials.isEmpty ? 'Nobody' : operatorInitials}',
    );
    pushNotification(
      title: 'Incident assigned',
      body: '${incident.emergencyCategoryLabel} - ${incident.severityLabel} - '
          '${incident.locationLabel} - ${incident.timestampLabel} - '
          '${operatorInitials.isEmpty ? 'unassigned' : operatorInitials}',
      severity: incident.severity,
      kind: NotificationKind.incident,
      incidentId: incident.id,
      cameraId: incident.cameraId,
    );
    notifyListeners();
    return true;
  }

  /// Acknowledge every open incident. Resolved ones are left alone.
  void acknowledgeAll() {
    if (!can(Permission.handleAlerts) || openAlertCount == 0) {
      return;
    }
    final DateTime now = DateTime.now();
    for (int i = 0; i < _alerts.length; i++) {
      if (_alerts[i].status == IncidentStatus.open) {
        _alerts[i] = _alerts[i].copyWith(
          status: IncidentStatus.acknowledged,
          acknowledgedAt: _alerts[i].acknowledgedAt ?? now,
          updatedAt: now,
        );
      }
    }
    _persistIncidents();
    addActivity(ActivityKind.system, 'All alerts acknowledged', 'Queue cleared');
    notifyListeners();
  }

  /// Raise a new incident from a detection result (used by the AI screen when
  /// a connected backend returns a detection the operator wants to escalate).
  AlertEvent? raiseIncident({
    required String cameraId,
    required AlertKind kind,
    required AlertSeverity severity,
    required String message,
    IncidentCategory? category,
  }) {
    if (!can(Permission.createIncidents)) {
      return null;
    }
    final Camera? camera = cameraById(cameraId);
    final String id = 'INC-${_nextIncidentNumber++}';
    final DateTime detectedAt = DateTime.now();
    final AlertEvent incident = AlertEvent(
      id: id,
      cameraId: cameraId,
      cameraName: camera == null ? 'Unknown camera' : camera.name,
      zone: camera == null ? 'Unassigned' : camera.zone,
      floor: camera == null ? '' : camera.floor,
      kind: kind,
      message: message,
      time: detectedAt,
      severity: severity,
      category: category,
      history: <IncidentUpdate>[
        IncidentUpdate(
          time: detectedAt,
          action: 'Detected',
          detail: message,
          actor: _actorLabel,
          status: IncidentStatus.open,
        ),
      ],
    );
    _alerts.insert(0, incident);
    _persistIncidents();
    addActivity(
      ActivityKind.issue,
      'Incident raised',
      '$id $cameraId - ${alertKindName(kind)}',
    );
    pushNotification(
      title: '${severityName(severity)}: ${incident.emergencyCategoryLabel}',
      body: '${incident.emergencyCategoryLabel} - ${severityName(severity)} - '
          '${incident.locationLabel} - ${incident.timestampLabel}',
      severity: severity,
      kind: NotificationKind.incident,
      incidentId: id,
      cameraId: cameraId,
    );
    _soundAlarmFor(incident);
    notifyListeners();
    return incident;
  }

  /// Record an emergency call in the activity feed.
  void recordEmergencyCall(EmergencyType type, String number, {String? cameraName}) {
    if (!can(Permission.handleAlerts)) {
      return;
    }
    addActivity(
      ActivityKind.emergency,
      'Call placed: $number',
      cameraName == null ? 'Emergency line' : 'Triggered by $cameraName',
    );
    notifyListeners();
  }

  /// Post a shift note to the team.
  void postUpdate(String message) {
    if (!can(Permission.handleAlerts) || message.trim().isEmpty) {
      return;
    }
    addActivity(ActivityKind.update, 'Update posted', message.trim());
    notifyListeners();
  }

  /// Flag a camera for maintenance (the report-problem flow).
  void reportIssue(Camera camera, String reason) {
    if (!can(Permission.submitMaintenance)) {
      return;
    }
    for (int i = 0; i < _cameras.length; i++) {
      if (_cameras[i].id == camera.id) {
        _cameras[i] = camera.copyWith(
          flagged: true,
          flagReason: reason,
          maintenanceNote: reason,
          status: camera.status == CameraStatus.online
              ? CameraStatus.maintenance
              : camera.status,
        );
        break;
      }
    }
    addActivity(
      ActivityKind.issue,
      '${camera.id} flagged',
      reason.isEmpty ? 'Reported by operator' : reason,
    );
    notifyListeners();
  }

  /// Admin-only camera record edit. The demo supports the two fields an
  /// operator can safely change here: the display name and the resolution.
  bool updateCamera(String cameraId, {String? name, String? resolution}) {
    if (!can(Permission.manageCameras)) {
      return false;
    }
    final int index =
        _cameras.indexWhere((Camera camera) => camera.id == cameraId);
    if (index < 0) {
      return false;
    }
    final String trimmedName = name == null ? '' : name.trim();
    if (name != null && trimmedName.isEmpty) {
      return false;
    }
    final Camera camera = _cameras[index];
    _cameras[index] = camera.copyWith(
      name: name == null ? null : trimmedName,
      resolution: resolution,
    );
    addActivity(
      ActivityKind.system,
      'Camera updated',
      '${camera.id} ${trimmedName.isEmpty ? camera.name : trimmedName}',
    );
    pushNotification(
      title: 'Camera record updated',
      body: '${camera.id} was edited by an admin.',
      severity: AlertSeverity.low,
      kind: NotificationKind.system,
      cameraId: camera.id,
    );
    notifyListeners();
    return true;
  }

  /// Add a line to the top of the activity feed.
  void addActivity(ActivityKind kind, String title, String detail) {
    _activity.insert(
      0,
      ActivityEntry(
        kind: kind,
        title: title,
        detail: detail,
        time: DateTime.now(),
      ),
    );
    // The feed never needs to grow forever.
    if (_activity.length > 40) {
      _activity.removeLast();
    }
  }

  // -------------------------------------------------------------------------
  // EMERGENCY CONTACTS
  // -------------------------------------------------------------------------
  // Seeded once with the four national lines. An admin can edit or add; the
  // list is saved on the device (and the backend has matching /contacts routes
  // for a shared deployment).
  // -------------------------------------------------------------------------

  static const String _contactStoreKey = 'terra.contacts.v1';

  void _restoreContactState() {
    final String? raw = readLocalJson(_contactStoreKey);
    if (raw == null || raw.trim().isEmpty) {
      return;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) {
        return;
      }
      final List<EmergencyContact> restored = <EmergencyContact>[];
      for (final Object? entry in decoded) {
        final EmergencyContact? contact = _contactFromJson(entry);
        if (contact != null) {
          restored.add(contact);
        }
      }
      if (restored.isNotEmpty) {
        _contacts
          ..clear()
          ..addAll(restored);
      }
    } catch (_) {
      // A corrupt contact list must not stop the app from starting.
    }
  }

  void _persistContacts() {
    try {
      final List<Map<String, Object?>> payload = <Map<String, Object?>>[
        for (final EmergencyContact contact in _contacts)
          <String, Object?>{
            'id': contact.id,
            'name': contact.name,
            'type': contact.type.name,
            'number': contact.number,
            'note': contact.note,
          },
      ];
      writeLocalJson(_contactStoreKey, jsonEncode(payload));
    } catch (_) {
      // Storage blocked: the in-memory list stays correct.
    }
  }

  // -------------------------------------------------------------------------
  // TEAM AND ACCESS PERSISTENCE
  // -------------------------------------------------------------------------
  // Same rule as incidents and contacts: the web build uses localStorage, the
  // native build keeps the values for the session. A corrupt snapshot is
  // ignored so it can never stop the app from starting.
  // -------------------------------------------------------------------------

  static const String _teamStoreKey = 'terra.team.v1';
  static const String _accessStoreKey = 'terra.access.v1';

  void _restoreTeamState() {
    final String? raw = readLocalJson(_teamStoreKey);
    if (raw == null || raw.trim().isEmpty) {
      return;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) {
        return;
      }
      final List<Operator> restored = <Operator>[];
      for (final Object? entry in decoded) {
        final Operator? member = Operator.fromJson(entry);
        if (member != null) {
          restored.add(member);
        }
      }
      if (restored.isNotEmpty) {
        _operators
          ..clear()
          ..addAll(restored);
      }
    } catch (_) {
      // A corrupt roster must not stop the app from starting.
    }
  }

  void _persistTeam() {
    try {
      final List<Map<String, Object?>> payload = <Map<String, Object?>>[
        for (final Operator member in _operators) member.toJson(),
      ];
      writeLocalJson(_teamStoreKey, jsonEncode(payload));
    } catch (_) {
      // Storage blocked: the in-memory roster stays correct.
    }
  }

  void _restoreAccessState() {
    final String? raw = readLocalJson(_accessStoreKey);
    if (raw == null || raw.trim().isEmpty) {
      return;
    }
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) {
        return;
      }
      final List<AccessPass> restored = <AccessPass>[];
      for (final Object? entry in decoded) {
        final AccessPass? pass = AccessPass.fromJson(entry);
        if (pass != null) {
          restored.add(pass);
        }
      }
      if (restored.isNotEmpty) {
        _accessPasses
          ..clear()
          ..addAll(restored);
      }
    } catch (_) {
      // A corrupt pass list must not stop the app from starting.
    }
  }

  void _persistAccess() {
    try {
      final List<Map<String, Object?>> payload = <Map<String, Object?>>[
        for (final AccessPass pass in _accessPasses) pass.toJson(),
      ];
      writeLocalJson(_accessStoreKey, jsonEncode(payload));
    } catch (_) {
      // Storage blocked: the in-memory pass list stays correct.
    }
  }

  static EmergencyContact? _contactFromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final String number = raw['number']?.toString().trim() ?? '';
    if (number.isEmpty) {
      return null;
    }
    EmergencyType type = EmergencyType.security;
    final String typeName = raw['type']?.toString() ?? '';
    for (final EmergencyType value in EmergencyType.values) {
      if (value.name == typeName) {
        type = value;
      }
    }
    final String id = raw['id']?.toString() ?? '';
    return EmergencyContact(
      id: id.isEmpty ? 'CT-${number.hashCode.abs()}' : id,
      name: raw['name']?.toString() ?? '',
      type: type,
      number: number,
      note: raw['note']?.toString() ?? '',
    );
  }

  String? contactValidationMessage(String name, String number) {
    if (name.trim().length < 2) {
      return 'Enter a contact name with at least 2 characters.';
    }
    int digits = 0;
    for (int i = 0; i < number.length; i++) {
      final int code = number.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        digits++;
      } else if (code != 32 && code != 43 && code != 45 && code != 40 && code != 41) {
        return 'Use digits, spaces, +, - or brackets only.';
      }
    }
    if (digits < 2) {
      return 'That phone number looks too short.';
    }
    return null;
  }

  bool addEmergencyContact({
    required String name,
    required EmergencyType type,
    required String number,
    required String note,
  }) {
    if (!can(Permission.manageSettings)) {
      return false;
    }
    if (contactValidationMessage(name, number) != null) {
      return false;
    }
    final EmergencyContact contact = EmergencyContact(
      id: 'CT-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      type: type,
      number: number.trim(),
      note: note.trim(),
    );
    _contacts.add(contact);
    _persistContacts();
    addActivity(
      ActivityKind.system,
      'Emergency contact added',
      '${contact.displayName} - ${contact.number}',
    );
    _safeNotify();
    return true;
  }

  bool updateEmergencyContact(EmergencyContact updated) {
    if (!can(Permission.manageSettings)) {
      return false;
    }
    if (contactValidationMessage(updated.name, updated.number) != null) {
      return false;
    }
    final int index = _contacts.indexWhere(
      (EmergencyContact contact) => contact.id == updated.id,
    );
    if (index < 0) {
      return false;
    }
    _contacts[index] = updated.copyWith(
      name: updated.name.trim(),
      number: updated.number.trim(),
      note: updated.note.trim(),
    );
    _persistContacts();
    addActivity(
      ActivityKind.system,
      'Emergency contact updated',
      '${updated.displayName} - ${updated.number}',
    );
    _safeNotify();
    return true;
  }

  // -------------------------------------------------------------------------
  // ALARM SOUND
  // -------------------------------------------------------------------------
  // Browsers only allow audio after a user gesture, so enabling is explicit.
  // Once armed, a critical or high emergency starts the siren; it can be
  // silenced after the triggering incident has been acknowledged.
  // -------------------------------------------------------------------------

  bool get alarmSupported => _alarm.supported;

  bool get alarmEnabled => _alarmEnabled;

  bool get alarmRinging => _alarm.playing;

  String? get alarmMessage =>
      _alarmMessage == null ? null : tr(_alarmMessage!);

  String? get alarmIncidentId => _alarmIncidentId;

  /// Must be called from a tap: browsers reject audio started without one.
  Future<String?> enableAlarmSound() async {
    if (!can(Permission.handleAlerts)) {
      return denyMessage(Permission.handleAlerts);
    }
    if (!_alarm.supported) {
      return tr('This build cannot play the alarm. Open the web console to use '
          'the siren.');
    }
    final bool ready = await _alarm.unlock();
    _alarmEnabled = ready;
    _alarmMessage = ready
        ? 'Alarm armed. A critical or high emergency will sound the siren.'
        : (_alarm.lastError ?? 'The browser blocked audio playback.');
    _safeNotify();
    return ready ? null : _alarmMessage;
  }

  void disableAlarmSound() {
    _alarm.stop();
    _alarmEnabled = false;
    _alarmIncidentId = null;
    _alarmMessage = 'Alarm sound is off. Incidents still appear in-app.';
    _safeNotify();
  }

  Future<String?> testAlarm() async {
    if (!can(Permission.handleAlerts)) {
      return denyMessage(Permission.handleAlerts);
    }
    if (!_alarmEnabled) {
      return 'Enable the alarm sound first.';
    }
    final bool started = await _alarm.start();
    _safeNotify();
    return started ? null : (_alarm.lastError ?? 'The alarm did not start.');
  }

  /// Stops the siren once the incident that triggered it has been seen.
  String silenceAlarm() {
    if (!can(Permission.handleAlerts)) {
      return denyMessage(Permission.handleAlerts);
    }
    if (!_alarm.playing) {
      return 'The alarm is not sounding.';
    }
    final String? id = _alarmIncidentId;
    final AlertEvent? trigger = id == null ? null : incidentById(id);
    if (trigger != null && trigger.isNew) {
      return 'Acknowledge ${trigger.id} before silencing the alarm.';
    }
    _alarm.stop();
    _alarmMessage = 'Alarm silenced.';
    _safeNotify();
    return 'Alarm silenced.';
  }

  void _soundAlarmFor(AlertEvent incident) {
    if (!_alarmEnabled || !_alarm.supported) {
      return;
    }
    if (incident.severity != AlertSeverity.critical &&
        incident.severity != AlertSeverity.high) {
      return;
    }
    // Never ring for an alert that is already handled, and never stack a second
    // siren on top of the one that is already sounding.
    if (incident.isResolved || incident.acknowledged || _alarm.playing) {
      return;
    }
    _alarmIncidentId = incident.id;
    _alarm.start();
  }

  /// Stops the siren the moment the incident that triggered it is handled, so
  /// it never keeps ringing after an acknowledgement or a resolve.
  void _stopAlarmFor(String incidentId) {
    if (_alarmIncidentId != incidentId) {
      return;
    }
    _alarm.stop();
    _alarmIncidentId = null;
    _alarmMessage = 'Alarm stopped. The alert is no longer open.';
    _safeNotify();
  }

  // -------------------------------------------------------------------------
  // BROWSER NOTIFICATIONS (ADMIN)
  // -------------------------------------------------------------------------

  bool get browserNotificationsSupported => _browserNotifications.supported;

  String get browserNotificationPermission =>
      _browserNotifications.permission;

  String get browserNotificationDetail => _browserNotifications.detail;

  bool get browserNotificationsGranted => _browserNotifications.granted;

  Future<String> enableBrowserNotifications() async {
    if (!_browserNotifications.supported) {
      return 'Desktop notifications need the web build.';
    }
    final String result = await _browserNotifications.request();
    _safeNotify();
    switch (result) {
      case 'granted':
        return 'Desktop notifications are enabled.';
      case 'denied':
        return tr('The browser blocked notifications. Allow them in site '
            'settings, then reload.');
      default:
        return 'Notification permission was not granted.';
    }
  }

  // -------------------------------------------------------------------------
  // SERVER PUSH STATUS AND INCIDENT SYNC
  // -------------------------------------------------------------------------

  String get pushState => _pushState;

  String get pushDetail => tr(_pushDetail);

  int get pushDeviceCount => _pushDeviceCount;

  String get syncState => _syncState;

  String get syncDetail => tr(_syncDetail);

  Future<void> refreshPushStatus() async {
    if (_currentUser == null || !can(Permission.manageSettings)) {
      return;
    }
    _pushState = 'checking';
    _pushDetail = 'Checking the backend push configuration...';
    _safeNotify();
    try {
      final Map<String, dynamic> data = await _sync.pushStatus();
      _pushState = data['configured'] == true ? 'configured' : 'not_configured';
      _pushDetail = (data['reason'] ?? 'No reason was returned.').toString();
      final Object? devices = data['devices'];
      _pushDeviceCount = devices is num ? devices.toInt() : 0;
    } on ApiException catch (error) {
      _pushState = 'unreachable';
      _pushDetail = error.message;
      _pushDeviceCount = 0;
    } catch (error) {
      _pushState = 'unreachable';
      _pushDetail = 'Could not read the push status: $error';
      _pushDeviceCount = 0;
    }
    _safeNotify();
  }

  Future<String> sendTestPush() async {
    if (!can(Permission.manageSettings)) {
      return denyMessage(Permission.manageSettings);
    }
    try {
      final Map<String, dynamic> result = await _sync.sendTestPush();
      final String detail =
          (result['detail'] ?? 'No delivery detail was returned.').toString();
      await refreshPushStatus();
      return detail;
    } on ApiException catch (error) {
      return error.message;
    } catch (error) {
      return 'The push test failed: $error';
    }
  }

  /// Mirrors the incident log (and its timeline) into the server database.
  /// Silent without a session; failures are surfaced in the UI through
  /// [syncState] so the device copy is never mistaken for a shared one.
  ///
  /// Security members handle alerts in the portal, so their acknowledgements
  /// and resolutions are mirrored too: /incidents/sync accepts admins and
  /// operators, and the role guard on every write still applies server-side.
  Future<void> syncIncidentsToBackend() async {
    final AppUser? user = _currentUser;
    if (user == null) {
      return;
    }
    if (_syncInFlight) {
      return;
    }
    _syncInFlight = true;
    _syncState = 'syncing';
    _syncDetail = 'Saving incidents to the server...';
    _safeNotify();
    try {
      final int count = await _sync.pushIncidents(incidents);
      _syncState = 'saved';
      _syncDetail = '$count incidents and their update history are in the '
          'server database.';
    } on ApiException catch (error) {
      _syncState = 'offline';
      _syncDetail =
          '${error.message} The device copy is still complete and saved.';
    } catch (error) {
      _syncState = 'offline';
      _syncDetail = 'Server sync failed: $error';
    } finally {
      _syncInFlight = false;
      _safeNotify();
    }
  }

  // -------------------------------------------------------------------------
  // INCIDENT HISTORY FILTERS
  // -------------------------------------------------------------------------

  /// Search + date + type + severity + status filter used by the history page.
  /// All dates are inclusive; `to` covers that whole day.
  List<AlertEvent> filterIncidents({
    String query = '',
    IncidentCategory? category,
    AlertSeverity? severity,
    IncidentStatus? status,
    DateTime? from,
    DateTime? to,
  }) {
    final String needle = query.trim().toLowerCase();
    final DateTime? start = from == null
        ? null
        : DateTime(from.year, from.month, from.day);
    final DateTime? end = to == null
        ? null
        : DateTime(to.year, to.month, to.day, 23, 59, 59, 999);

    final List<AlertEvent> result = <AlertEvent>[];
    for (final AlertEvent incident in incidents) {
      if (category != null && incident.emergencyCategory != category) {
        continue;
      }
      if (severity != null && incident.severity != severity) {
        continue;
      }
      if (status != null && incident.status != status) {
        continue;
      }
      if (start != null && incident.time.isBefore(start)) {
        continue;
      }
      if (end != null && incident.time.isAfter(end)) {
        continue;
      }
      if (needle.isNotEmpty) {
        final String haystack = <String>[
          incident.id,
          incident.cameraId,
          incident.cameraName,
          incident.zone,
          incident.message,
          incident.assignedTo,
          incident.emergencyCategoryLabel,
          incident.severityLabel,
          incident.statusLabel,
        ].join(' ').toLowerCase();
        if (!haystack.contains(needle)) {
          continue;
        }
      }
      result.add(incident);
    }
    return result;
  }

  // -------------------------------------------------------------------------
  // CSV EXPORT
  // -------------------------------------------------------------------------

  /// The full incident report as CSV (every incident, newest first).
  String buildIncidentCsv() => buildIncidentCsvFor(incidents);

  /// The same report restricted to the rows the history page shows, so an
  /// export matches the filter on screen instead of exporting everything.
  String buildIncidentCsvFor(List<AlertEvent> rows) {
    final StringBuffer buffer = StringBuffer();
    buffer.writeln(
      'Incident ID,Category,Description,Camera ID,Camera,Location,Floor,'
      'Timestamp,Severity,Status,Assigned operator,Resolution notes,'
      'Acknowledged at,Resolved at,Response seconds,Updates,Last update',
    );
    for (final AlertEvent incident in rows) {
      final IncidentUpdate? last = incident.history.isEmpty
          ? null
          : incident.history[incident.history.length - 1];
      final List<String> cells = <String>[
        incident.id,
        incident.categoryLabel,
        incident.message,
        incident.cameraId,
        incident.cameraName,
        incident.zone,
        incident.floorName,
        dateTimeLabel(incident.time, localized: false),
        incident.severityLabel,
        incident.statusLabel,
        incident.assignedTo,
        incident.resolutionNotes,
        incident.acknowledgedAt == null
            ? ''
            : dateTimeLabel(incident.acknowledgedAt!, localized: false),
        incident.resolvedAt == null
            ? ''
            : dateTimeLabel(incident.resolvedAt!, localized: false),
        incident.responseDuration == null
            ? ''
            : '${incident.responseDuration!.inSeconds}',
        '${incident.history.length}',
        last == null ? '' : last.timeLabel,
      ];
      buffer.writeln(cells.map(_csvCell).join(','));
    }
    return buffer.toString();
  }

  String _csvCell(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  // -------------------------------------------------------------------------
  // TIMER
  // -------------------------------------------------------------------------

  void _onTick(Timer timer) {
    if (_disposed) {
      return;
    }
    final DateTime now = DateTime.now();

    for (int i = 0; i < _cameras.length; i++) {
      final Camera camera = _cameras[i];
      if (camera.status != CameraStatus.online) {
        continue;
      }
      final int age = now.difference(camera.lastCapture).inSeconds;

      // Only refresh frames that are already a little old, and deliberately
      // leave anything past ~3 minutes alone so the "stale" demo stays visible.
      if (age > 50 && age < 170 && _random.nextDouble() > 0.4) {
        _cameras[i] = camera.copyWith(
          lastCapture: now.subtract(Duration(seconds: _random.nextInt(25))),
        );
      }
    }

    _lastSync = now;
    _reconcileAlarm();
    notifyListeners();
  }

  /// Safety net: if the triggering incident was handled somewhere else (another
  /// screen, a backend update), the siren must not outlive it.
  void _reconcileAlarm() {
    final String? id = _alarmIncidentId;
    if (id == null) {
      return;
    }
    final AlertEvent? trigger = incidentById(id);
    if (trigger == null || trigger.acknowledged) {
      _stopAlarmFor(id);
    }
  }

  /// notifyListeners() that is safe to call from a stream callback that may
  /// arrive after the widget tree is gone.
  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _ticker = null;
    _realtime.onEvent = null;
    _realtime.onStatus = null;
    _realtime.close();
    _alarm.dispose();
    super.dispose();
  }
}

/// ---------------------------------------------------------------------------
/// SECURITY SCOPE
/// ---------------------------------------------------------------------------
/// Makes the SecurityCenter available to every widget below it without passing
/// it through constructors: `SecurityScope.of(context)`.
/// An `InheritedNotifier` automatically rebuilds dependants when the notifier
/// calls notifyListeners().
/// ---------------------------------------------------------------------------
class SecurityScope extends InheritedNotifier<SecurityCenter> {
  const SecurityScope({
    Key? key,
    required SecurityCenter notifier,
    required Widget child,
  }) : super(key: key, notifier: notifier, child: child);

  static SecurityCenter of(BuildContext context) {
    final SecurityScope? scope =
        context.dependOnInheritedWidgetOfExactType<SecurityScope>();
    assert(scope != null, 'SecurityScope is missing above this widget.');
    return scope!.notifier!;
  }
}
