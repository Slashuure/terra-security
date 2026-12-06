import 'i18n.dart';

/// ---------------------------------------------------------------------------
/// DATA MODELS
/// ---------------------------------------------------------------------------
/// This file is pure Dart: no Flutter, no packages. It only describes the
/// shapes of the data the app works with, plus a few small helpers.
/// Everything is immutable (`final` fields) which makes the demo state easy
/// to reason about: to change something you create a copy with `copyWith`.
/// ---------------------------------------------------------------------------

/// How a camera is doing right now.
enum CameraStatus { online, offline, maintenance }

/// What the camera is pointed at. Also decides which procedural "still" is
/// drawn for its thumbnail (see widgets/painters.dart).
enum CameraKind {
  lobby,
  entrance,
  corridor,
  elevator,
  parking,
  service,
  leisure,
  restaurant,
  meeting,
  suite,
  rooftop,
  plant,
}

/// Connection filters on the Camera management screen.
enum CameraStatusFilter { all, online, offline, stale, flagged }

/// Building filters on the Camera management screen. These match the four
/// floors that exist on the site map, so a camera is never "missing" from
/// the map because of a different floor code.
enum CameraFloorFilter { all, ground, upper, parking, rooftop }

/// Sort order for the camera list.
enum CameraSort { status, name }

/// What was detected. Drives the colour, the icon and the emergency service.
enum AlertKind { motion, tamper, fire, medical, intrusion }

/// How serious an incident is. Critical incidents also carry an emergency
/// service mapping in [AlertEvent.emergency].
enum AlertSeverity { critical, high, medium, low }

/// Where an incident is in the operator's workflow.
enum IncidentStatus { open, acknowledged, inProgress, resolved }

/// How an emergency is classified for the operator workflow.
///
/// This is deliberately separate from [AlertKind]: the detector reports what
/// it saw (motion, tamper, fire...), while the Emergency Center records how a
/// person classified the emergency (Fire, Accident, Intrusion, Violence,
/// Suspicious activity, Other). An operator can override the default mapping.
enum IncidentCategory { fire, accident, intrusion, violence, suspicious, other }

/// The kind of thing that shows up in the activity feed.
enum ActivityKind { inspection, motion, tamper, update, emergency, system, issue }

/// Who you would call for a given situation.
enum EmergencyType { ambulance, fire, police, gas, civilProtection, security }

/// The six options from the dashboard quick-action grid.
enum QuickAction {
  emergencyIncident,
  contactSecurity,
  sendUpdate,
  inspectCameras,
  siteMap,
  maintenanceReport,
}

/// Who is using the app. Drives every permission check in the UI.
enum UserRole { admin, operator, viewer }

/// One capability. A role is just a set of these (see [rolePermissions]).
enum Permission {
  viewDashboard,
  viewCameras,
  viewReports,
  monitorCameras,
  handleAlerts,
  createIncidents,
  submitMaintenance,
  manageCameras,
  manageUsers,
  manageSettings,
}

/// What a notification is about. Only affects the icon and the label.
enum NotificationKind { incident, maintenance, system, access }

/// Where a maintenance request is in the technician workflow.
enum MaintenanceStatus { pending, inProgress, completed }

/// What the reporter says is wrong with the camera.
enum MaintenanceType {
  cameraProblem,
  connectionFailure,
  frozenFrame,
  damagedCamera,
}

/// Date window on the analytics screen.
enum AnalyticsRange { today, week, month, quarter }

/// State of the optional Server-Sent Events connection. Nothing is connected
/// unless an operator configures an endpoint and taps connect.
enum RealtimeState { notConfigured, disconnected, connecting, connected, error }

/// How the site is currently armed. These are the same three states every
/// alarm panel uses: everything watched, perimeter only, or stood down.
enum SecurityMode { armed, home, disarmed }

/// How old the newest frame is. A frame older than roughly two minutes is
/// shown as stale instead of pretending it is live.
enum CameraFreshness { fresh, stale, lost }

/// ---------------------------------------------------------------------------
/// SITE FLOORS
/// ---------------------------------------------------------------------------
/// One canonical list of floor codes. The camera data and the map tabs both
/// read from here, which is what fixes the old mismatch where cameras said
/// "2" or "B1" but the map only had Ground / Level 1 / Rooftop.
/// ---------------------------------------------------------------------------
class SiteFloor {
  const SiteFloor._();

  static const String ground = 'G';
  static const String level1 = 'L1';
  static const String parking = 'P1';
  static const String rooftop = 'R';

  /// Display order, used by the map tabs and the dashboard floor chart.
  static const List<String> codes = <String>[ground, level1, parking, rooftop];

  static String label(String code) {
    switch (code) {
      case ground:
        return tr('Ground Floor');
      case level1:
        return tr('Level 1');
      case parking:
        return tr('Parking');
      case rooftop:
        return tr('Rooftop');
      default:
        return code;
    }
  }

  static String shortLabel(String code) {
    switch (code) {
      case ground:
        return tr('G');
      case level1:
        return tr('L1');
      case parking:
        return tr('P1');
      case rooftop:
        return tr('R');
      default:
        return code;
    }
  }

  /// The floor filter that a camera floor belongs to.
  static bool matchesFilter(String floor, CameraFloorFilter filter) {
    switch (filter) {
      case CameraFloorFilter.all:
        return true;
      case CameraFloorFilter.ground:
        return floor == ground;
      case CameraFloorFilter.upper:
        return floor == level1;
      case CameraFloorFilter.parking:
        return floor == parking;
      case CameraFloorFilter.rooftop:
        return floor == rooftop;
    }
  }
}

/// ---------------------------------------------------------------------------
/// SMALL VALUE TYPES
/// ---------------------------------------------------------------------------

/// One point on a dashboard chart. `value` is a double so the same type works
/// for counts and percentages.
class ChartPoint {
  const ChartPoint(this.label, this.value);

  final String label;
  final double value;
}

/// Someone who can be assigned to an incident.
///
/// The web console keeps a roster with contact details, a notification
/// preference and an active flag; the app now carries the same fields so the
/// Team page can manage exactly the same options. Only [initials] is immutable:
/// incidents store the initials of the member they were assigned to.
class Operator {
  const Operator({
    required this.initials,
    required this.name,
    required this.role,
    this.phone = '',
    this.email = '',
    this.title = '',
    this.notifications = true,
    this.active = true,
  });

  final String initials;
  final String name;
  final String role;
  final String phone;
  final String email;
  final String title;

  /// True when this member receives emergency notifications.
  final bool notifications;

  /// Disabled members stay in the history but are not offered for assignment.
  final bool active;

  /// "Security Member · Patrol" - the line under the name on the roster.
  String get displayRole => title.isEmpty ? role : tr('$role · $title');

  Operator copyWith({
    String? name,
    String? role,
    String? phone,
    String? email,
    String? title,
    bool? notifications,
    bool? active,
  }) {
    return Operator(
      initials: initials,
      name: name ?? this.name,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      title: title ?? this.title,
      notifications: notifications ?? this.notifications,
      active: active ?? this.active,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'initials': initials,
      'name': name,
      'role': role,
      'phone': phone,
      'email': email,
      'title': title,
      'notifications': notifications,
      'active': active,
    };
  }

  static Operator? fromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final Object? initials = raw['initials'];
    final Object? name = raw['name'];
    if (initials is! String ||
        initials.trim().isEmpty ||
        name is! String ||
        name.trim().isEmpty) {
      return null;
    }
    return Operator(
      initials: initials.trim().toUpperCase(),
      name: name.trim(),
      role: raw['role'] is String && (raw['role'] as String).trim().isNotEmpty
          ? (raw['role'] as String).trim()
          : tr('Security member'),
      phone: raw['phone'] is String ? raw['phone'] as String : '',
      email: raw['email'] is String ? raw['email'] as String : '',
      title: raw['title'] is String ? raw['title'] as String : '',
      notifications: raw['notifications'] is bool
          ? raw['notifications'] as bool
          : true,
      active: raw['active'] is bool ? raw['active'] as bool : true,
    );
  }
}

/// State of an access request in the gate workflow.
enum AccessStatus { pending, approved, declined }

/// A security member's access pass.
///
/// The web build shows a QR code and waits for the control room to scan it.
/// A phone cannot show a QR to the same screen it is waiting on, so the app
/// keeps the same workflow with the pass code the gate types in: the member
/// signs in, a pending pass appears in Access for an administrator to confirm
/// or decline, and the portal shows the confirmed code.
class AccessPass {
  const AccessPass({
    required this.id,
    required this.code,
    required this.name,
    required this.email,
    required this.role,
    required this.requestedAt,
    this.status = AccessStatus.pending,
    this.decidedAt,
    this.decidedBy = '',
  });

  final String id;
  final String code;
  final String name;
  final String email;
  final String role;
  final DateTime requestedAt;
  final AccessStatus status;
  final DateTime? decidedAt;
  final String decidedBy;

  bool get isPending => status == AccessStatus.pending;
  bool get isApproved => status == AccessStatus.approved;
  bool get isDeclined => status == AccessStatus.declined;

  String get statusLabel {
    switch (status) {
      case AccessStatus.pending:
        return tr('Waiting');
      case AccessStatus.approved:
        return tr('Confirmed');
      case AccessStatus.declined:
        return tr('Declined');
    }
  }

  String get requestedLabel => dateTimeLabel(requestedAt);

  AccessPass copyWith({
    String? code,
    AccessStatus? status,
    DateTime? decidedAt,
    String? decidedBy,
    bool clearDecision = false,
  }) {
    return AccessPass(
      id: id,
      code: code ?? this.code,
      name: name,
      email: email,
      role: role,
      requestedAt: requestedAt,
      status: status ?? this.status,
      decidedAt: clearDecision ? null : (decidedAt ?? this.decidedAt),
      decidedBy: clearDecision ? '' : (decidedBy ?? this.decidedBy),
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'id': id,
      'code': code,
      'name': name,
      'email': email,
      'role': role,
      'requestedAt': requestedAt.toIso8601String(),
      'status': status.name,
      'decidedAt': decidedAt?.toIso8601String(),
      'decidedBy': decidedBy,
    };
  }

  static AccessPass? fromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final Object? id = raw['id'];
    final Object? code = raw['code'];
    final Object? name = raw['name'];
    final Object? email = raw['email'];
    if (id is! String || code is! String || name is! String || email is! String) {
      return null;
    }
    final DateTime? requestedAt = DateTime.tryParse(
      raw['requestedAt'] is String ? raw['requestedAt'] as String : '',
    );
    if (requestedAt == null) {
      return null;
    }
    AccessStatus status = AccessStatus.pending;
    for (final AccessStatus value in AccessStatus.values) {
      if (value.name == raw['status']) {
        status = value;
      }
    }
    return AccessPass(
      id: id,
      code: code,
      name: name,
      email: email,
      role: raw['role'] is String ? raw['role'] as String : tr('Security member'),
      requestedAt: requestedAt,
      status: status,
      decidedAt: raw['decidedAt'] is String
          ? DateTime.tryParse(raw['decidedAt'] as String)
          : null,
      decidedBy: raw['decidedBy'] is String ? raw['decidedBy'] as String : '',
    );
  }
}

/// ---------------------------------------------------------------------------
/// TEXT HELPERS
/// ---------------------------------------------------------------------------

/// Turns a duration into a short human label: "just now", "42s ago", "3m ago".
String relativeAge(Duration age) {
  final bool arabic = TerraI18n.isArabic;
  final int seconds = age.inSeconds < 0 ? 0 : age.inSeconds;
  if (seconds < 5) {
    return arabic ? 'الآن' : 'just now';
  }
  if (seconds < 60) {
    return arabic ? 'منذ ${seconds}ث' : '${seconds}s ago';
  }
  final int minutes = age.inMinutes;
  if (minutes < 60) {
    return arabic ? 'منذ ${minutes}د' : '${minutes}m ago';
  }
  final int hours = age.inHours;
  if (hours < 24) {
    return arabic ? 'منذ ${hours}س' : '${hours}h ago';
  }
  return arabic ? 'منذ ${age.inDays}ي' : '${age.inDays}d ago';
}

/// 24h clock with seconds, e.g. "14:07:09". Used on the frame stamps.
String clockLabel(DateTime time) {
  final String h = time.hour.toString().padLeft(2, '0');
  final String m = time.minute.toString().padLeft(2, '0');
  final String s = time.second.toString().padLeft(2, '0');
  return tr('$h:$m:$s');
}

/// "14:07" without seconds, for lists.
String shortClockLabel(DateTime time) {
  final String h = time.hour.toString().padLeft(2, '0');
  final String m = time.minute.toString().padLeft(2, '0');
  return tr('$h:$m');
}

const List<String> _monthNames = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _monthNamesArabic = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// "25 Nov 2026 - 14:07" in English, "25 نوفمبر 2026 - 14:07" in Arabic.
/// The CSV export keeps the English form because spreadsheets expect it.
String dateTimeLabel(DateTime time, {bool localized = true}) {
  final String day = time.day.toString().padLeft(2, '0');
  final bool arabic = localized && TerraI18n.isArabic;
  final String month = arabic
      ? _monthNamesArabic[time.month - 1]
      : tr(_monthNames[time.month - 1]);
  return tr('$day $month ${time.year} - ${shortClockLabel(time)}');
}

/// "1m 24s", "42s", "2h 06m" - the average frame age.
String durationLabel(Duration duration, {bool localized = true}) {
  final bool arabic = localized && TerraI18n.isArabic;
  final int total = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  if (total < 60) {
    return arabic ? tr('${total}ث') : tr('${total}s');
  }
  if (total < 3600) {
    final int minutes = total ~/ 60;
    final int seconds = total % 60;
    final String secs = seconds.toString().padLeft(2, '0');
    return arabic ? tr('${minutes}د $secsث') : tr('${minutes}m ${secs}s');
  }
  final int hours = total ~/ 3600;
  final int minutes = (total % 3600) ~/ 60;
  final String mins = minutes.toString().padLeft(2, '0');
  return arabic ? tr('${hours}س ${mins}د') : tr('${hours}h ${mins}m');
}

/// Plain-text names live here (not in theme.dart) because the state layer and
/// the CSV export need them without importing anything visual.
String alertKindName(AlertKind kind) {
  switch (kind) {
    case AlertKind.motion:
      return tr('Motion');
    case AlertKind.tamper:
      return tr('Tamper');
    case AlertKind.fire:
      return tr('Fire');
    case AlertKind.medical:
      return tr('Medical');
    case AlertKind.intrusion:
      return tr('Intrusion');
  }
}

String severityName(AlertSeverity severity) {
  switch (severity) {
    case AlertSeverity.critical:
      return tr('Critical');
    case AlertSeverity.high:
      return tr('High');
    case AlertSeverity.medium:
      return tr('Medium');
    case AlertSeverity.low:
      return tr('Low');
  }
}

/// 0 = most severe. Used to sort the incident queue and pick the top alert.
int severityRank(AlertSeverity severity) {
  switch (severity) {
    case AlertSeverity.critical:
      return 0;
    case AlertSeverity.high:
      return 1;
    case AlertSeverity.medium:
      return 2;
    case AlertSeverity.low:
      return 3;
  }
}

String incidentStatusName(IncidentStatus status) {
  switch (status) {
    case IncidentStatus.open:
      return tr('New');
    case IncidentStatus.acknowledged:
      return tr('Acknowledged');
    case IncidentStatus.inProgress:
      return tr('In progress');
    case IncidentStatus.resolved:
      return tr('Resolved');
  }
}

String incidentCategoryName(IncidentCategory category) {
  switch (category) {
    case IncidentCategory.fire:
      return tr('Fire');
    case IncidentCategory.accident:
      return tr('Accident');
    case IncidentCategory.intrusion:
      return tr('Intrusion');
    case IncidentCategory.violence:
      return tr('Violence');
    case IncidentCategory.suspicious:
      return tr('Suspicious activity');
    case IncidentCategory.other:
      return tr('Other');
  }
}

/// The classification an incident gets when an operator has not overridden it.
IncidentCategory incidentCategoryForKind(AlertKind kind) {
  switch (kind) {
    case AlertKind.fire:
      return IncidentCategory.fire;
    case AlertKind.medical:
      return IncidentCategory.accident;
    case AlertKind.intrusion:
      return IncidentCategory.intrusion;
    case AlertKind.tamper:
      return IncidentCategory.suspicious;
    case AlertKind.motion:
      return IncidentCategory.suspicious;
  }
}

/// ---------------------------------------------------------------------------
/// CAMERA
/// ---------------------------------------------------------------------------

/// A single camera on the site.
class Camera {
  const Camera({
    required this.id,
    required this.name,
    required this.zone,
    required this.floor,
    required this.kind,
    required this.status,
    required this.lastCapture,
    this.resolution = '1080p',
    this.signal = 4,
    this.flagged = false,
    this.flagReason = '',
    this.maintenanceNote = '',
  });

  /// Short id such as "CAM-04". Shown in monospace on the thumbnails.
  final String id;

  /// Human name: "Lobby north".
  final String name;

  /// Zone / section of the site this camera belongs to.
  final String zone;

  /// Floor code: see [SiteFloor]. Always one of G, L1, P1, R.
  final String floor;

  final CameraKind kind;
  final CameraStatus status;

  /// When the most recent still frame arrived. This is the whole point of the
  /// "last image captured" feature: we never claim it is a live stream.
  final DateTime lastCapture;

  final String resolution;

  /// 1..4 bars, purely cosmetic in the demo.
  final int signal;

  /// True once an operator has flagged this camera for review.
  final bool flagged;
  final String flagReason;

  /// Free-text maintenance note (empty when nothing is open).
  final String maintenanceNote;

  /// How long ago the newest frame was captured.
  Duration get captureAge {
    final Duration age = DateTime.now().difference(lastCapture);
    return age.isNegative ? Duration.zero : age;
  }

  /// The freshness rule: about two minutes.
  CameraFreshness get freshness {
    if (status != CameraStatus.online) {
      return CameraFreshness.lost;
    }
    final int seconds = captureAge.inSeconds;
    if (seconds <= 120) {
      return CameraFreshness.fresh;
    }
    if (seconds <= 480) {
      return CameraFreshness.stale;
    }
    return CameraFreshness.lost;
  }

  /// "42s ago" - printed under every thumbnail.
  String get ageLabel => relativeAge(captureAge);

  /// True when we should stop showing the frame as current.
  bool get isStale => freshness != CameraFreshness.fresh;

  /// True when the frame is old but the camera is still connected.
  bool get isStaleButOnline =>
      status == CameraStatus.online && freshness != CameraFreshness.fresh;

  /// Readable floor name, e.g. "Ground Floor".
  String get floorName => SiteFloor.label(floor);

  /// 0..100 health score used by the inspector and the dashboard.
  ///
  /// It combines the connection state, how old the newest frame is, the link
  /// quality and whether an operator has flagged the unit. It is a heuristic
  /// on top of the demo data, not a vendor metric.
  int get health {
    int score = 100;
    if (status == CameraStatus.offline) {
      score -= 55;
    } else if (status == CameraStatus.maintenance) {
      score -= 20;
    }
    switch (freshness) {
      case CameraFreshness.fresh:
        break;
      case CameraFreshness.stale:
        score -= 18;
        break;
      case CameraFreshness.lost:
        score -= 35;
        break;
    }
    final int signalPenalty = (4 - signal) * 4;
    if (signalPenalty > 0) {
      score -= signalPenalty;
    }
    if (flagged) {
      score -= 8;
    }
    if (score < 0) {
      return 0;
    }
    if (score > 100) {
      return 100;
    }
    return score;
  }

  /// One honest line for the inspector's "maintenance" row.
  String get maintenanceLabel {
    if (status == CameraStatus.maintenance) {
      return maintenanceNote.isEmpty ? tr('Under maintenance') : maintenanceNote;
    }
    if (flagged) {
      return flagReason.isEmpty ? tr('Flagged for review') : flagReason;
    }
    if (status == CameraStatus.offline) {
      return tr('No connection - check power and network');
    }
    return tr('No open maintenance');
  }

  Camera copyWith({
    String? id,
    String? name,
    String? zone,
    String? floor,
    CameraKind? kind,
    CameraStatus? status,
    DateTime? lastCapture,
    String? resolution,
    int? signal,
    bool? flagged,
    String? flagReason,
    String? maintenanceNote,
  }) {
    return Camera(
      id: id ?? this.id,
      name: name ?? this.name,
      zone: zone ?? this.zone,
      floor: floor ?? this.floor,
      kind: kind ?? this.kind,
      status: status ?? this.status,
      lastCapture: lastCapture ?? this.lastCapture,
      resolution: resolution ?? this.resolution,
      signal: signal ?? this.signal,
      flagged: flagged ?? this.flagged,
      flagReason: flagReason ?? this.flagReason,
      maintenanceNote: maintenanceNote ?? this.maintenanceNote,
    );
  }
}

/// ---------------------------------------------------------------------------
/// ALERT / INCIDENT
/// ---------------------------------------------------------------------------
/// An alert and an incident are the same record here: an alert is an incident
/// that has not been resolved yet. That keeps one id, one timestamp and one
/// status history instead of two lists that could disagree.
/// ---------------------------------------------------------------------------
/// One immutable step in an incident's life: detected, acknowledged, assigned,
/// moved to in progress, resolved, reopened. The history page, the detail page
/// and the CSV export all read this list, so the record and its timeline can
/// never disagree.
class IncidentUpdate {
  const IncidentUpdate({
    required this.time,
    required this.action,
    this.detail = '',
    this.actor = 'System',
    this.status,
  });

  final DateTime time;
  final String action;
  final String detail;
  final String actor;
  final IncidentStatus? status;

  String get timeLabel => dateTimeLabel(time);

  String get actorLabel => actor.trim().isEmpty ? tr('System') : actor.trim();

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'time': time.toIso8601String(),
      'action': action,
      'detail': detail,
      'actor': actor,
      'status': status?.name,
    };
  }

  static IncidentUpdate? fromJson(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final DateTime? time = DateTime.tryParse(raw['time']?.toString() ?? '');
    final String action = raw['action']?.toString() ?? '';
    if (time == null || action.trim().isEmpty) {
      return null;
    }
    IncidentStatus? status;
    final String statusName = raw['status']?.toString() ?? '';
    for (final IncidentStatus value in IncidentStatus.values) {
      if (value.name == statusName) {
        status = value;
      }
    }
    return IncidentUpdate(
      time: time,
      action: action,
      detail: raw['detail']?.toString() ?? '',
      actor: raw['actor']?.toString() ?? tr('System'),
      status: status,
    );
  }
}

class AlertEvent {
  const AlertEvent({
    required this.id,
    required this.cameraId,
    required this.cameraName,
    required this.zone,
    required this.kind,
    required this.message,
    required this.time,
    this.floor = '',
    this.severity = AlertSeverity.medium,
    this.status = IncidentStatus.open,
    this.assignedTo = '',
    this.resolutionNotes = '',
    this.resolvedAt,
    this.acknowledgedAt,
    this.category,
    this.updatedAt,
    this.history = const <IncidentUpdate>[],
  });

  /// Unique incident id, e.g. "INC-1052".
  final String id;
  final String cameraId;
  final String cameraName;

  /// Building location (room / zone name).
  final String zone;

  /// Floor code, see [SiteFloor].
  final String floor;

  final AlertKind kind;
  final String message;
  final DateTime time;
  final AlertSeverity severity;
  final IncidentStatus status;

  /// Operator initials, e.g. "ZK". Empty when unassigned.
  final String assignedTo;

  /// What the operator did about it. Empty until resolved.
  final String resolutionNotes;

  /// When the incident was closed. Null while it is still active.
  final DateTime? resolvedAt;

  /// When an operator first acknowledged the incident. Drives the response
  /// timeline and the average response time on the dashboard.
  final DateTime? acknowledgedAt;

  /// How the emergency was classified. Null means "derive it from the
  /// detection kind" - see [emergencyCategory].
  final IncidentCategory? category;

  /// Last workflow change (acknowledged, moved to in progress, reassigned).
  /// The detail page draws its response timeline from these stamps.
  final DateTime? updatedAt;

  /// Complete, append-only update history for this incident.
  final List<IncidentUpdate> history;

  /// True once the incident has been seen by an operator.
  bool get acknowledged => status != IncidentStatus.open;

  bool get isNew => status == IncidentStatus.open;

  bool get isInProgress => status == IncidentStatus.inProgress;

  /// Emergency classification shown on the Emergency Center and its detail
  /// page. Falls back to the detection kind when nobody overrode it.
  IncidentCategory get emergencyCategory =>
      category ?? incidentCategoryForKind(kind);

  String get emergencyCategoryLabel =>
      incidentCategoryName(emergencyCategory);

  /// First time a human responded: the acknowledgement, or the resolution when
  /// the incident was closed without ever being acknowledged.
  DateTime? get firstResponseAt => acknowledgedAt ?? resolvedAt;

  /// Detection-to-first-response time. Null until somebody responds.
  Duration? get responseDuration {
    final DateTime? responded = firstResponseAt;
    if (responded == null) {
      return null;
    }
    final Duration span = responded.difference(time);
    return span.isNegative ? Duration.zero : span;
  }

  bool get isResolved => status == IncidentStatus.resolved;

  bool get isActive => status != IncidentStatus.resolved;

  String get severityLabel => severityName(severity);

  String get categoryLabel => alertKindName(kind);

  String get statusLabel => incidentStatusName(status);

  String get floorName => floor.isEmpty ? tr('Unassigned') : SiteFloor.label(floor);

  /// "Plant room, Rooftop" - the location line on incident rows.
  String get locationLabel {
    if (floor.isEmpty) {
      return zone;
    }
    return tr('$zone, $floorName');
  }

  String get timestampLabel => dateTimeLabel(time);

  /// Which emergency service this detection maps to.
  /// Motion on its own is not an emergency, so it returns null.
  EmergencyType? get emergency {
    switch (kind) {
      case AlertKind.fire:
        return EmergencyType.fire;
      case AlertKind.medical:
        return EmergencyType.ambulance;
      case AlertKind.intrusion:
        return EmergencyType.police;
      case AlertKind.tamper:
        return EmergencyType.police;
      case AlertKind.motion:
        return null;
    }
  }

  /// Fire, medical, intrusion and tamper are the ones that need a phone call.
  bool get needsEmergencyCall => emergency != null;

  String get ageLabel => relativeAge(DateTime.now().difference(time));

  /// How long it took to close the incident (null while it is open).
  Duration? get resolutionDuration {
    final DateTime? closed = resolvedAt;
    if (closed == null) {
      return null;
    }
    final Duration span = closed.difference(time);
    return span.isNegative ? Duration.zero : span;
  }

  AlertEvent copyWith({
    String? cameraId,
    String? cameraName,
    String? zone,
    String? floor,
    AlertKind? kind,
    String? message,
    DateTime? time,
    AlertSeverity? severity,
    IncidentStatus? status,
    String? assignedTo,
    String? resolutionNotes,
    DateTime? resolvedAt,
    bool clearResolvedAt = false,
    DateTime? acknowledgedAt,
    bool clearAcknowledgedAt = false,
    IncidentCategory? category,
    DateTime? updatedAt,
    List<IncidentUpdate>? history,
  }) {
    return AlertEvent(
      id: id,
      cameraId: cameraId ?? this.cameraId,
      cameraName: cameraName ?? this.cameraName,
      zone: zone ?? this.zone,
      floor: floor ?? this.floor,
      kind: kind ?? this.kind,
      message: message ?? this.message,
      time: time ?? this.time,
      severity: severity ?? this.severity,
      status: status ?? this.status,
      assignedTo: assignedTo ?? this.assignedTo,
      resolutionNotes: resolutionNotes ?? this.resolutionNotes,
      resolvedAt: clearResolvedAt ? null : (resolvedAt ?? this.resolvedAt),
      acknowledgedAt: clearAcknowledgedAt
          ? null
          : (acknowledgedAt ?? this.acknowledgedAt),
      category: category ?? this.category,
      updatedAt: updatedAt ?? this.updatedAt,
      history: history ?? this.history,
    );
  }
}

/// ---------------------------------------------------------------------------
/// ACTIVITY FEED
/// ---------------------------------------------------------------------------

/// One line in "Recent activity".
class ActivityEntry {
  const ActivityEntry({
    required this.kind,
    required this.title,
    required this.detail,
    required this.time,
  });

  final ActivityKind kind;
  final String title;
  final String detail;
  final DateTime time;

  String get ageLabel => relativeAge(DateTime.now().difference(time));
}

/// ---------------------------------------------------------------------------
/// SITE STRUCTURE (camera filters + site map screen)
/// ---------------------------------------------------------------------------

/// A named part of the building, with the cameras that live in it.
class SiteSection {
  const SiteSection({
    required this.id,
    required this.name,
    required this.floor,
    required this.cameraIds,
    required this.summary,
  });

  final String id;
  final String name;
  final String floor;
  final List<String> cameraIds;
  final String summary;
}

/// A rectangular room drawn on the schematic floor plan. Coordinates are 0..1,
/// so the same data works at any screen size.
class BlueprintRoom {
  const BlueprintRoom({
    required this.label,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  final String label;
  final double x;
  final double y;
  final double w;
  final double h;
}

/// A camera marker placed on a floor plan. Coordinates are 0..1 of the
/// drawing area, which keeps taps accurate on every screen size.
class MapMarker {
  const MapMarker({required this.cameraId, required this.x, required this.y});

  final String cameraId;
  final double x;
  final double y;
}

/// One floor's schematic plan.
class FloorPlan {
  const FloorPlan({
    required this.name,
    required this.floor,
    required this.rooms,
    required this.markers,
  });

  final String name;

  /// Floor code, matching [Camera.floor] and [SiteFloor].
  final String floor;

  final List<BlueprintRoom> rooms;
  final List<MapMarker> markers;
}

/// ---------------------------------------------------------------------------
/// EMERGENCY CONTACTS
/// ---------------------------------------------------------------------------

/// A phone number the app can dial, with a note about when to use it.
class EmergencyContact {
  const EmergencyContact({
    this.id = '',
    this.name = '',
    required this.type,
    required this.number,
    required this.note,
  });

  /// Stable id used by the edit form and the saved contact list.
  final String id;

  /// Editable display name. Empty means "use the service name".
  final String name;

  final EmergencyType type;
  final String number;
  final String note;

  String get displayName => name.trim().isEmpty ? typeLabel : name.trim();

  /// Label without importing theme.dart, so the model stays a leaf module.
  String get typeLabel {
    switch (type) {
      case EmergencyType.ambulance:
        return tr('Ambulance');
      case EmergencyType.fire:
        return tr('Civil Protection / Fire');
      case EmergencyType.police:
        return tr('Police');
      case EmergencyType.gas:
        return tr('Gas Emergency');
      case EmergencyType.civilProtection:
        return tr('Civil Protection');
      case EmergencyType.security:
        return tr('Site Security');
    }
  }

  EmergencyContact copyWith({
    String? id,
    String? name,
    EmergencyType? type,
    String? number,
    String? note,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      number: number ?? this.number,
      note: note ?? this.note,
    );
  }
}

/// ---------------------------------------------------------------------------
/// AUTHENTICATION AND ROLES
/// ---------------------------------------------------------------------------

/// A signed-in person. There is no password or token on this object: the
/// session is held in memory by SecurityCenter and is gone on a reload.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.active = true,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final bool active;

  /// "ZK" for "Zara Khan". Used by the header avatar and the operator lists.
  String get initials {
    final List<String> parts = name.trim().split(' ');
    if (parts.isEmpty || parts.first.isEmpty) {
      return email.isEmpty ? '?' : email.substring(0, 1).toUpperCase();
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return tr('${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}')
        .toUpperCase();
  }

  String get roleLabel => roleName(role);

  AppUser copyWith({
    String? name,
    String? email,
    UserRole? role,
    bool? active,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      active: active ?? this.active,
    );
  }
}

String roleName(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return tr('Admin');
    case UserRole.operator:
      return tr('Security Operator');
    case UserRole.viewer:
      return tr('Viewer');
  }
}

String permissionName(Permission permission) {
  switch (permission) {
    case Permission.viewDashboard:
      return tr('View dashboard');
    case Permission.viewCameras:
      return tr('View camera status');
    case Permission.viewReports:
      return tr('View reports');
    case Permission.monitorCameras:
      return tr('Monitor cameras');
    case Permission.handleAlerts:
      return tr('Handle alerts');
    case Permission.createIncidents:
      return tr('Create incident reports');
    case Permission.submitMaintenance:
      return tr('Submit maintenance requests');
    case Permission.manageCameras:
      return tr('Manage cameras');
    case Permission.manageUsers:
      return tr('Manage users');
    case Permission.manageSettings:
      return tr('Manage system settings');
  }
}

/// The complete permission table. This is the ONLY place a role is mapped to
/// capabilities, so the UI, the sheets and the pages all agree.
List<Permission> rolePermissions(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return const <Permission>[
        Permission.viewDashboard,
        Permission.viewCameras,
        Permission.viewReports,
        Permission.monitorCameras,
        Permission.handleAlerts,
        Permission.createIncidents,
        Permission.submitMaintenance,
        Permission.manageCameras,
        Permission.manageUsers,
        Permission.manageSettings,
      ];
    case UserRole.operator:
      return const <Permission>[
        Permission.viewDashboard,
        Permission.viewCameras,
        Permission.viewReports,
        Permission.monitorCameras,
        Permission.handleAlerts,
        Permission.createIncidents,
        Permission.submitMaintenance,
      ];
    case UserRole.viewer:
      return const <Permission>[
        Permission.viewDashboard,
        Permission.viewCameras,
        Permission.viewReports,
      ];
  }
}

bool roleHasPermission(UserRole role, Permission permission) {
  return rolePermissions(role).contains(permission);
}

/// ---------------------------------------------------------------------------
/// NOTIFICATIONS
/// ---------------------------------------------------------------------------
/// In-app only. There is no push service and no realtime socket connected by
/// default; see lib/services/realtime_notifications.dart for the prepared SSE
/// transport. Nothing here claims to have been delivered off-device.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.time,
    required this.severity,
    required this.kind,
    this.read = false,
    this.incidentId = '',
    this.cameraId = '',
  });

  final String id;
  final String title;
  final String body;
  final DateTime time;
  final AlertSeverity severity;
  final NotificationKind kind;
  final bool read;

  /// Set when the notification came from an incident, so tapping it can open
  /// the incident detail sheet.
  final String incidentId;
  final String cameraId;

  String get ageLabel => relativeAge(DateTime.now().difference(time));

  AppNotification copyWith({bool? read}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      time: time,
      severity: severity,
      kind: kind,
      read: read ?? this.read,
      incidentId: incidentId,
      cameraId: cameraId,
    );
  }
}

/// ---------------------------------------------------------------------------
/// MAINTENANCE REQUESTS
/// ---------------------------------------------------------------------------
/// A maintenance request is separate from an incident: it describes a camera
/// fault and the technician workflow around it.
class MaintenanceRequest {
  const MaintenanceRequest({
    required this.id,
    required this.cameraId,
    required this.cameraName,
    required this.floor,
    required this.type,
    required this.description,
    required this.reportedBy,
    required this.createdAt,
    this.status = MaintenanceStatus.pending,
    this.technician = '',
    this.technicianNotes = '',
    this.updatedAt,
    this.completedAt,
  });

  final String id;
  final String cameraId;
  final String cameraName;
  final String floor;
  final MaintenanceType type;
  final String description;
  final String reportedBy;

  /// Report creation timestamp - always shown on the request.
  final DateTime createdAt;

  final MaintenanceStatus status;
  final String technician;
  final String technicianNotes;
  final DateTime? updatedAt;
  final DateTime? completedAt;

  String get typeLabel => maintenanceTypeName(type);

  String get statusLabel => maintenanceStatusName(status);

  String get floorName => floor.isEmpty ? tr('Unassigned') : SiteFloor.label(floor);

  String get createdLabel => dateTimeLabel(createdAt);

  String get ageLabel => relativeAge(DateTime.now().difference(createdAt));

  bool get isOpen => status != MaintenanceStatus.completed;

  MaintenanceRequest copyWith({
    MaintenanceStatus? status,
    String? technician,
    String? technicianNotes,
    DateTime? updatedAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return MaintenanceRequest(
      id: id,
      cameraId: cameraId,
      cameraName: cameraName,
      floor: floor,
      type: type,
      description: description,
      reportedBy: reportedBy,
      createdAt: createdAt,
      status: status ?? this.status,
      technician: technician ?? this.technician,
      technicianNotes: technicianNotes ?? this.technicianNotes,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }
}

String maintenanceTypeName(MaintenanceType type) {
  switch (type) {
    case MaintenanceType.cameraProblem:
      return tr('Camera problem');
    case MaintenanceType.connectionFailure:
      return tr('Connection failure');
    case MaintenanceType.frozenFrame:
      return tr('Frozen frame');
    case MaintenanceType.damagedCamera:
      return tr('Damaged camera');
  }
}

String maintenanceStatusName(MaintenanceStatus status) {
  switch (status) {
    case MaintenanceStatus.pending:
      return tr('Pending');
    case MaintenanceStatus.inProgress:
      return tr('In progress');
    case MaintenanceStatus.completed:
      return tr('Completed');
  }
}

/// ---------------------------------------------------------------------------
/// ANALYTICS
/// ---------------------------------------------------------------------------

/// One camera's numbers on the analytics screen.
class CameraActivity {
  const CameraActivity({
    required this.cameraId,
    required this.cameraName,
    required this.incidents,
    required this.maintenanceRequests,
    required this.uptimePercent,
  });

  final String cameraId;
  final String cameraName;
  final int incidents;
  final int maintenanceRequests;
  final int uptimePercent;
}

String analyticsRangeName(AnalyticsRange range) {
  switch (range) {
    case AnalyticsRange.today:
      return tr('Today');
    case AnalyticsRange.week:
      return tr('Last 7 days');
    case AnalyticsRange.month:
      return tr('Last 30 days');
    case AnalyticsRange.quarter:
      return tr('Last 90 days');
  }
}

int analyticsRangeDays(AnalyticsRange range) {
  switch (range) {
    case AnalyticsRange.today:
      return 1;
    case AnalyticsRange.week:
      return 7;
    case AnalyticsRange.month:
      return 30;
    case AnalyticsRange.quarter:
      return 90;
  }
}

/// ---------------------------------------------------------------------------
/// SYSTEM SETTINGS
/// ---------------------------------------------------------------------------
/// The emergency numbers are configuration, not hardcoded UI. An admin edits
/// them on the settings screen and every call sheet reads the same values.
class SystemSettings {
  const SystemSettings({
    this.siteName = 'Riverside Tower',
    this.emergencyNumber = '911',
    this.securityTeamNumber = '555-0100',
    this.realtimeEndpoint = '',
    this.inAppNotifications = true,
  });

  final String siteName;
  final String emergencyNumber;
  final String securityTeamNumber;

  /// Server-Sent Events endpoint, e.g. https://api.example.com/events.
  /// Empty means "not configured", and the app says so.
  final String realtimeEndpoint;

  final bool inAppNotifications;

  SystemSettings copyWith({
    String? siteName,
    String? emergencyNumber,
    String? securityTeamNumber,
    String? realtimeEndpoint,
    bool? inAppNotifications,
  }) {
    return SystemSettings(
      siteName: siteName ?? this.siteName,
      emergencyNumber: emergencyNumber ?? this.emergencyNumber,
      securityTeamNumber: securityTeamNumber ?? this.securityTeamNumber,
      realtimeEndpoint: realtimeEndpoint ?? this.realtimeEndpoint,
      inAppNotifications: inAppNotifications ?? this.inAppNotifications,
    );
  }
}
