import 'package:flutter/material.dart';

import 'models.dart';

import 'i18n.dart';
/// ---------------------------------------------------------------------------
/// DESIGN TOKENS  ("Terra" design system)
/// ---------------------------------------------------------------------------
/// Everything visual lives in this one file. If you want to re-skin the app,
/// you only change the constants below - no widget needs to be touched.
///
/// Palette summary (taken from the three mock screens):
///   * near-black background with a green tint
///   * slightly lighter green "cards" with a 1px hairline border
///   * ONE accent colour: bright lime
///   * small uppercase monospace labels in a muted grey-green
/// ---------------------------------------------------------------------------
class AppColors {
  const AppColors._(); // private constructor: this class is never instantiated

  /// The app has one palette with two modes. Widgets read these getters at
  /// build time, so switching the mode only needs a rebuild - no package and
  /// no duplicated colour constants in any screen.
  static bool _light = false;

  static bool get isLight => _light;

  static void useLight(bool value) {
    _light = value;
  }

  static Color get bg =>
      _light ? const Color(0xFFF5F8F1) : const Color(0xFF050D08);
  static Color get surface =>
      _light ? const Color(0xFFFFFFFF) : const Color(0xFF0D1A12);
  static Color get surfaceStrong =>
      _light ? const Color(0xFFE8EEE2) : const Color(0xFF122318);
  static Color get surfaceHigh =>
      _light ? const Color(0xFFDDE6D6) : const Color(0xFF17271B);

  static Color get border =>
      _light ? const Color(0xFFD5E0CA) : const Color(0x21C8F55A);
  static Color get borderStrong =>
      _light ? const Color(0xFFBCCDAC) : const Color(0x38C8F55A);

  /// The single accent colour, plus its "ink" (text placed on top of it).
  /// The light variant is darker so small accent text keeps its contrast on
  /// white surfaces; the hue stays lime-green.
  static Color get lime =>
      _light ? const Color(0xFF3D6A0D) : const Color(0xFFC8F55A);
  static Color get limeInk =>
      _light ? const Color(0xFFFFFFFF) : const Color(0xFF0B1608);

  static Color get limeFaint =>
      _light ? const Color(0x1F3D6A0D) : const Color(0x1AC8F55A);
  static Color get limeSoft =>
      _light ? const Color(0x333D6A0D) : const Color(0x24C8F55A);
  static Color get limeEdge =>
      _light ? const Color(0x993D6A0D) : const Color(0x73C8F55A);

  /// Scrims sit over camera stills and the site-plan illustration. They stay
  /// dark in both modes because they are part of the imagery, not the chrome.
  static Color get darkScrim => const Color(0xCC060A07);
  static Color get softScrim => const Color(0x66060A07);
  static Color get whiteFaint =>
      _light ? const Color(0x0F000000) : const Color(0x14FFFFFF);
  static Color get whiteSoft =>
      _light ? const Color(0x1A000000) : const Color(0x24FFFFFF);

  static Color get textPrimary =>
      _light ? const Color(0xFF13210F) : const Color(0xFFEEF3EC);
  static Color get textSecondary =>
      _light ? const Color(0xFF58685A) : const Color(0xFF8A9B8F);
  static Color get textMuted =>
      _light ? const Color(0xFF6A7A6C) : const Color(0xFF77877C);

  static Color get online =>
      _light ? const Color(0xFF2D8A1E) : const Color(0xFF7BDC6B);
  static Color get offline =>
      _light ? const Color(0xFF58685A) : const Color(0xFF6B7A6F);
  static Color get warning =>
      _light ? const Color(0xFFB26D08) : const Color(0xFFE9A23B);
  static Color get attention =>
      _light ? const Color(0xFFB26D08) : const Color(0xFFE9A23B);
  static Color get danger =>
      _light ? const Color(0xFFD23A30) : const Color(0xFFF2675D);
  static Color get info =>
      _light ? const Color(0xFF2F6FB5) : const Color(0xFF6AA8FF);

  /// Tinted danger surfaces used by the emergency card and error banners.
  static Color get dangerSurface =>
      _light ? const Color(0xFFFDECEA) : const Color(0xFF2A1512);
  static Color get dangerFaint =>
      _light ? const Color(0x1FD23A30) : const Color(0x33F2675D);

  /// Text and hairlines drawn over camera stills and the floor-plan canvas.
  /// These surfaces stay dark in both modes, so the foreground stays light.
  static Color get onImage => const Color(0xFFF0F5EB);
  static Color get onImageMuted => const Color(0xFFB9C6BC);
  static Color get onImageFaint => const Color(0x24FFFFFF);
}

/// ---------------------------------------------------------------------------
/// TYPOGRAPHY
/// ---------------------------------------------------------------------------
/// The mockups use a geometric sans for headings and a monospace for labels.
/// We cannot ship custom font files (and google_fonts is a package dependency
/// that breaks FlutLab), so we use the platform's own fonts and ask for a
/// monospace family by name - every OS and browser has one.
/// ---------------------------------------------------------------------------
class AppText {
  const AppText._();

  /// Families tried in order for every text style.
  ///
  /// This is how the app gets a modern geometric sans WITHOUT shipping font
  /// files or adding `google_fonts` (the package that broke `pub get` on
  /// FlutLab). They are all fonts an operating system or browser already
  /// knows: the first one that exists is used, and if none do, the platform
  /// default takes over. Nothing is ever downloaded.
  static const List<String> sansFallback = <String>[
    'Roboto',
    'Inter',
    'SF Pro Display',
    'Segoe UI Variable Display',
    'Segoe UI',
    'Helvetica Neue',
    'Arial',
    'sans-serif',
  ];

  /// Families tried in order for every monospace label.
  static const List<String> monoFallback = <String>[
    'JetBrains Mono',
    'SFMono-Regular',
    'Consolas',
    'Menlo',
    'Courier New',
    'monospace',
  ];

  static TextStyle get h1 => TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: sansFallback,
    fontSize: 32,
    height: 1.1,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    color: AppColors.textPrimary,
  );

  static TextStyle get h2 => TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: sansFallback,
    fontSize: 22,
    height: 1.15,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );

  static TextStyle get h3 => TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: sansFallback,
    fontSize: 17,
    height: 1.25,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );

  static TextStyle get cardTitle => TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: sansFallback,
    fontSize: 13.5,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.25,
    color: AppColors.textPrimary,
  );

  static TextStyle get body => TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: sansFallback,
    fontSize: 13,
    height: 1.5,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  static TextStyle get bodyBright => TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: sansFallback,
    fontSize: 13,
    height: 1.5,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  static TextStyle get small => TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: sansFallback,
    fontSize: 12,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  static TextStyle get micro => TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: sansFallback,
    fontSize: 10,
    height: 1.35,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  static TextStyle get button => TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: sansFallback,
    fontSize: 12.5,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );

  /// Big numbers ("24", "3") on the dashboard stat cards.
  static TextStyle get metric => TextStyle(
    fontFamily: 'Inter',
    fontFamilyFallback: sansFallback,
    fontSize: 30,
    height: 1.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.0,
    color: AppColors.textPrimary,
  );

  /// Monospace style used for every uppercase label.
  /// Built by a function (not a const) so size/colour can vary per call.
  static TextStyle mono({
    double size = 9.5,
    Color? color,
    FontWeight weight = FontWeight.w600,
    double letterSpacing = 0.8,
  }) {
    return TextStyle(
      fontFamily: 'monospace',
      fontFamilyFallback: monoFallback,
      fontSize: size,
      height: 1.3,
      color: color ?? AppColors.textMuted,
      fontWeight: weight,
      letterSpacing: letterSpacing,
    );
  }
}

/// Global theme. Kept intentionally small: the palette handles most of it.
ThemeData buildTerraTheme() {
  final bool light = AppColors.isLight;
  final ColorScheme base = light
      ? const ColorScheme.light()
      : const ColorScheme.dark();
  final ColorScheme scheme = base.copyWith(
    primary: AppColors.lime,
    onPrimary: AppColors.limeInk,
    secondary: AppColors.lime,
    onSecondary: AppColors.limeInk,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    error: AppColors.danger,
    onError: light ? Colors.white : AppColors.textPrimary,
  );

  return ThemeData(
    brightness: light ? Brightness.light : Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    canvasColor: AppColors.bg,
    dividerColor: AppColors.border,
    splashColor: AppColors.whiteFaint,
    highlightColor: AppColors.whiteFaint,
    focusColor: AppColors.limeSoft,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    iconTheme: IconThemeData(color: AppColors.textPrimary, size: 20),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surfaceHigh,
      contentTextStyle: AppText.bodyBright,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.borderStrong),
      ),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.lime,
      selectionColor: AppColors.limeSoft,
      selectionHandleColor: AppColors.lime,
    ),
  );
}

/// ---------------------------------------------------------------------------
/// ENUM -> PRESENTATION HELPERS
/// ---------------------------------------------------------------------------
/// Dart switch statements on enums are exhaustive, so adding a new enum value
/// produces a compile error here instead of a silent visual bug. These are
/// plain functions (not extensions) so they are easy to read while studying.
/// ---------------------------------------------------------------------------

String cameraStatusLabel(CameraStatus status) {
  switch (status) {
    case CameraStatus.online:
      return tr('Online');
    case CameraStatus.offline:
      return tr('Offline');
    case CameraStatus.maintenance:
      return tr('Maintenance');
  }
}

Color cameraStatusColor(CameraStatus status) {
  switch (status) {
    case CameraStatus.online:
      return AppColors.online;
    case CameraStatus.offline:
      return AppColors.offline;
    case CameraStatus.maintenance:
      return AppColors.attention;
  }
}

String cameraKindLabel(CameraKind kind) {
  switch (kind) {
    case CameraKind.lobby:
      return tr('Lobby');
    case CameraKind.entrance:
      return tr('Main entrance');
    case CameraKind.corridor:
      return tr('Corridor');
    case CameraKind.elevator:
      return tr('Elevator bank');
    case CameraKind.parking:
      return tr('Parking');
    case CameraKind.service:
      return tr('Service yard');
    case CameraKind.leisure:
      return tr('Leisure area');
    case CameraKind.restaurant:
      return tr('Restaurant');
    case CameraKind.meeting:
      return tr('Meeting room');
    case CameraKind.suite:
      return tr('Suite floor');
    case CameraKind.rooftop:
      return tr('Rooftop');
    case CameraKind.plant:
      return tr('Plant room');
  }
}

IconData cameraKindIcon(CameraKind kind) {
  switch (kind) {
    case CameraKind.lobby:
      return Icons.chair_outlined;
    case CameraKind.entrance:
      return Icons.door_front_door_outlined;
    case CameraKind.corridor:
      return Icons.stairs_outlined;
    case CameraKind.elevator:
      return Icons.elevator_outlined;
    case CameraKind.parking:
      return Icons.local_parking_outlined;
    case CameraKind.service:
      return Icons.inventory_2_outlined;
    case CameraKind.leisure:
      return Icons.pool_outlined;
    case CameraKind.restaurant:
      return Icons.restaurant_outlined;
    case CameraKind.meeting:
      return Icons.groups_outlined;
    case CameraKind.suite:
      return Icons.king_bed_outlined;
    case CameraKind.rooftop:
      return Icons.roofing_outlined;
    case CameraKind.plant:
      return Icons.settings_input_component_outlined;
  }
}

String alertKindLabel(AlertKind kind) => alertKindName(kind);

IconData alertKindIcon(AlertKind kind) {
  switch (kind) {
    case AlertKind.motion:
      return Icons.directions_walk_outlined;
    case AlertKind.tamper:
      return Icons.report_gmailerrorred_outlined;
    case AlertKind.fire:
      return Icons.local_fire_department_outlined;
    case AlertKind.medical:
      return Icons.medical_services_outlined;
    case AlertKind.intrusion:
      return Icons.person_search_outlined;
  }
}

Color alertKindColor(AlertKind kind) {
  switch (kind) {
    case AlertKind.motion:
      return AppColors.info;
    case AlertKind.tamper:
      return AppColors.warning;
    case AlertKind.fire:
      return AppColors.danger;
    case AlertKind.medical:
      return AppColors.danger;
    case AlertKind.intrusion:
      return AppColors.warning;
  }
}

String activityKindLabel(ActivityKind kind) {
  switch (kind) {
    case ActivityKind.inspection:
      return tr('Inspection');
    case ActivityKind.motion:
      return tr('Motion');
    case ActivityKind.tamper:
      return tr('Tamper');
    case ActivityKind.update:
      return tr('Update');
    case ActivityKind.emergency:
      return tr('Emergency');
    case ActivityKind.system:
      return tr('System');
    case ActivityKind.issue:
      return tr('Issue');
  }
}

IconData activityKindIcon(ActivityKind kind) {
  switch (kind) {
    case ActivityKind.inspection:
      return Icons.visibility_outlined;
    case ActivityKind.motion:
      return Icons.directions_walk_outlined;
    case ActivityKind.tamper:
      return Icons.warning_amber_outlined;
    case ActivityKind.update:
      return Icons.campaign_outlined;
    case ActivityKind.emergency:
      return Icons.phone_in_talk_outlined;
    case ActivityKind.system:
      return Icons.settings_outlined;
    case ActivityKind.issue:
      return Icons.build_outlined;
  }
}

Color activityKindColor(ActivityKind kind) {
  switch (kind) {
    case ActivityKind.inspection:
      return AppColors.info;
    case ActivityKind.motion:
      return AppColors.info;
    case ActivityKind.tamper:
      return AppColors.warning;
    case ActivityKind.update:
      return AppColors.lime;
    case ActivityKind.emergency:
      return AppColors.danger;
    case ActivityKind.system:
      return AppColors.textSecondary;
    case ActivityKind.issue:
      return AppColors.warning;
  }
}

String emergencyLabel(EmergencyType type) {
  switch (type) {
    case EmergencyType.ambulance:
      return tr('Ambulance');
    case EmergencyType.fire:
      return tr('Fire brigade');
    case EmergencyType.police:
      return tr('Police');
    case EmergencyType.gas:
      return tr('Gas emergency');
    case EmergencyType.civilProtection:
      return tr('Civil protection');
    case EmergencyType.security:
      return tr('Security team');
  }
}

String emergencyServiceName(EmergencyType type) {
  switch (type) {
    case EmergencyType.ambulance:
      return tr('Emergency Medical Service');
    case EmergencyType.fire:
      return tr('Civil Protection / Fire');
    case EmergencyType.police:
      return tr('Police Department');
    case EmergencyType.gas:
      return tr('Gas Emergency Service');
    case EmergencyType.civilProtection:
      return tr('Civil Protection');
    case EmergencyType.security:
      return tr('Site Security Team');
  }
}

IconData emergencyIcon(EmergencyType type) {
  switch (type) {
    case EmergencyType.ambulance:
      return Icons.medical_services_outlined;
    case EmergencyType.fire:
      return Icons.local_fire_department_outlined;
    case EmergencyType.police:
      return Icons.local_police_outlined;
    case EmergencyType.gas:
      return Icons.local_gas_station_outlined;
    case EmergencyType.civilProtection:
      return Icons.health_and_safety_outlined;
    case EmergencyType.security:
      return Icons.shield_outlined;
  }
}

Color emergencyColor(EmergencyType type) {
  switch (type) {
    case EmergencyType.ambulance:
      return AppColors.danger;
    case EmergencyType.fire:
      return AppColors.danger;
    case EmergencyType.police:
      return AppColors.info;
    case EmergencyType.gas:
      return AppColors.warning;
    case EmergencyType.civilProtection:
      return AppColors.attention;
    case EmergencyType.security:
      return AppColors.lime;
  }
}

String quickActionLabel(QuickAction action) {
  switch (action) {
    case QuickAction.emergencyIncident:
      return tr('Emergency incident');
    case QuickAction.contactSecurity:
      return tr('Contact security');
    case QuickAction.sendUpdate:
      return tr('Send update');
    case QuickAction.inspectCameras:
      return tr('Inspect cameras');
    case QuickAction.siteMap:
      return tr('Open site map');
    case QuickAction.maintenanceReport:
      return tr('Maintenance report');
  }
}

String quickActionHint(QuickAction action) {
  switch (action) {
    case QuickAction.emergencyIncident:
      return tr('Raise a critical incident');
    case QuickAction.contactSecurity:
      return tr('Call the site team');
    case QuickAction.sendUpdate:
      return tr('Post a note to the team');
    case QuickAction.inspectCameras:
      return tr('Last frames, not live');
    case QuickAction.siteMap:
      return tr('Floors and zones');
    case QuickAction.maintenanceReport:
      return tr('Report a camera fault');
  }
}

IconData quickActionIcon(QuickAction action) {
  switch (action) {
    case QuickAction.emergencyIncident:
      return Icons.warning_amber_outlined;
    case QuickAction.contactSecurity:
      return Icons.shield_outlined;
    case QuickAction.sendUpdate:
      return Icons.send_outlined;
    case QuickAction.inspectCameras:
      return Icons.videocam_outlined;
    case QuickAction.siteMap:
      return Icons.layers_outlined;
    case QuickAction.maintenanceReport:
      return Icons.build_outlined;
  }
}

/// The permission a quick action needs. Null means every signed-in role.
Permission? quickActionPermission(QuickAction action) {
  switch (action) {
    case QuickAction.emergencyIncident:
      return Permission.createIncidents;
    case QuickAction.contactSecurity:
      return Permission.handleAlerts;
    case QuickAction.sendUpdate:
      return Permission.handleAlerts;
    case QuickAction.inspectCameras:
      return Permission.viewCameras;
    case QuickAction.siteMap:
      return Permission.viewCameras;
    case QuickAction.maintenanceReport:
      return Permission.submitMaintenance;
  }
}

// ---------------------------------------------------------------------------
// INCIDENT SEVERITY, STATUS, CAMERA FILTERS AND FLOORS
// ---------------------------------------------------------------------------
// Plain names come from models.dart; this section adds the colours and icons
// the widgets need, so the palette stays in one place.
// ---------------------------------------------------------------------------

String severityLabel(AlertSeverity severity) => severityName(severity);

Color severityColor(AlertSeverity severity) {
  switch (severity) {
    case AlertSeverity.critical:
      return AppColors.danger;
    case AlertSeverity.high:
      return AppColors.attention;
    case AlertSeverity.medium:
      return AppColors.warning;
    case AlertSeverity.low:
      return AppColors.info;
  }
}

IconData severityIcon(AlertSeverity severity) {
  switch (severity) {
    case AlertSeverity.critical:
      return Icons.error_outline;
    case AlertSeverity.high:
      return Icons.warning_amber_outlined;
    case AlertSeverity.medium:
      return Icons.info_outline;
    case AlertSeverity.low:
      return Icons.circle_outlined;
  }
}

String incidentStatusLabel(IncidentStatus status) => incidentStatusName(status);

Color incidentStatusColor(IncidentStatus status) {
  switch (status) {
    case IncidentStatus.open:
      return AppColors.danger;
    case IncidentStatus.acknowledged:
      return AppColors.warning;
    case IncidentStatus.inProgress:
      return AppColors.attention;
    case IncidentStatus.resolved:
      return AppColors.online;
  }
}

IconData incidentStatusIcon(IncidentStatus status) {
  switch (status) {
    case IncidentStatus.open:
      return Icons.radio_button_unchecked;
    case IncidentStatus.acknowledged:
      return Icons.visibility_outlined;
    case IncidentStatus.inProgress:
      return Icons.play_circle_outline;
    case IncidentStatus.resolved:
      return Icons.check_circle_outline;
  }
}

String incidentCategoryLabel(IncidentCategory category) =>
    incidentCategoryName(category);

/// Colour of an emergency classification chip. Kept next to the severity and
/// status colours so one incident never uses two different reds.
Color incidentCategoryColor(IncidentCategory category) {
  switch (category) {
    case IncidentCategory.fire:
      return AppColors.danger;
    case IncidentCategory.accident:
      return AppColors.attention;
    case IncidentCategory.intrusion:
      return AppColors.warning;
    case IncidentCategory.violence:
      return AppColors.danger;
    case IncidentCategory.suspicious:
      return AppColors.info;
    case IncidentCategory.other:
      return AppColors.textSecondary;
  }
}

IconData incidentCategoryIcon(IncidentCategory category) {
  switch (category) {
    case IncidentCategory.fire:
      return Icons.local_fire_department_outlined;
    case IncidentCategory.accident:
      return Icons.medical_services_outlined;
    case IncidentCategory.intrusion:
      return Icons.meeting_room_outlined;
    case IncidentCategory.violence:
      return Icons.report_gmailerrorred_outlined;
    case IncidentCategory.suspicious:
      return Icons.visibility_outlined;
    case IncidentCategory.other:
      return Icons.help_outline;
  }
}

String cameraStatusFilterLabel(CameraStatusFilter filter) {
  switch (filter) {
    case CameraStatusFilter.all:
      return tr('All');
    case CameraStatusFilter.online:
      return tr('Online');
    case CameraStatusFilter.offline:
      return tr('Offline');
    case CameraStatusFilter.stale:
      return tr('Stale');
    case CameraStatusFilter.flagged:
      return tr('Flagged');
  }
}

String cameraFloorFilterLabel(CameraFloorFilter filter) {
  switch (filter) {
    case CameraFloorFilter.all:
      return tr('All floors');
    case CameraFloorFilter.ground:
      return tr('Ground Floor');
    case CameraFloorFilter.upper:
      return tr('Level 1');
    case CameraFloorFilter.parking:
      return tr('Parking');
    case CameraFloorFilter.rooftop:
      return tr('Rooftop');
  }
}

String cameraSortLabel(CameraSort sort) {
  switch (sort) {
    case CameraSort.status:
      return tr('Status');
    case CameraSort.name:
      return tr('Name');
  }
}

IconData floorIcon(String code) {
  switch (code) {
    case SiteFloor.ground:
      return Icons.apartment_outlined;
    case SiteFloor.level1:
      return Icons.layers_outlined;
    case SiteFloor.parking:
      return Icons.local_parking_outlined;
    case SiteFloor.rooftop:
      return Icons.roofing_outlined;
    default:
      return Icons.domain_outlined;
  }
}

/// Traffic-light colour for a 0..100 health score.
Color healthColor(int percent) {
  if (percent >= 85) {
    return AppColors.online;
  }
  if (percent >= 60) {
    return AppColors.warning;
  }
  return AppColors.danger;
}

String securityModeLabel(SecurityMode mode) {
  switch (mode) {
    case SecurityMode.armed:
      return tr('Armed');
    case SecurityMode.home:
      return tr('Home');
    case SecurityMode.disarmed:
      return tr('Disarmed');
  }
}

/// Headline used on the dashboard's mode card.
String securityModeTitle(SecurityMode mode) {
  switch (mode) {
    case SecurityMode.armed:
      return tr('System armed');
    case SecurityMode.home:
      return tr('Home mode');
    case SecurityMode.disarmed:
      return tr('System disarmed');
  }
}

/// One honest sentence about what the current mode means for the operator.
String securityModeHint(SecurityMode mode) {
  switch (mode) {
    case SecurityMode.armed:
      return tr('Every camera watched. Detections escalate.');
    case SecurityMode.home:
      return tr('Perimeter watched, indoor motion ignored.');
    case SecurityMode.disarmed:
      return tr('Alerts are recorded, never escalated.');
  }
}

IconData securityModeIcon(SecurityMode mode) {
  switch (mode) {
    case SecurityMode.armed:
      return Icons.shield_outlined;
    case SecurityMode.home:
      return Icons.home_outlined;
    case SecurityMode.disarmed:
      return Icons.lock_open_outlined;
  }
}

Color securityModeColor(SecurityMode mode) {
  switch (mode) {
    case SecurityMode.armed:
      return AppColors.lime;
    case SecurityMode.home:
      return AppColors.warning;
    case SecurityMode.disarmed:
      return AppColors.textSecondary;
  }
}

// ---------------------------------------------------------------------------
// ROLES, NOTIFICATIONS AND MAINTENANCE
// ---------------------------------------------------------------------------

Color roleColor(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return AppColors.lime;
    case UserRole.operator:
      return AppColors.info;
    case UserRole.viewer:
      return AppColors.textSecondary;
  }
}

IconData roleIcon(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return Icons.admin_panel_settings_outlined;
    case UserRole.operator:
      return Icons.support_agent_outlined;
    case UserRole.viewer:
      return Icons.visibility_outlined;
  }
}

String notificationKindLabel(NotificationKind kind) {
  switch (kind) {
    case NotificationKind.incident:
      return tr('Incident');
    case NotificationKind.maintenance:
      return tr('Maintenance');
    case NotificationKind.system:
      return tr('System');
    case NotificationKind.access:
      return tr('Access');
  }
}

IconData notificationKindIcon(NotificationKind kind) {
  switch (kind) {
    case NotificationKind.incident:
      return Icons.notifications_active_outlined;
    case NotificationKind.maintenance:
      return Icons.build_outlined;
    case NotificationKind.system:
      return Icons.settings_outlined;
    case NotificationKind.access:
      return Icons.lock_outline;
  }
}

Color maintenanceStatusColor(MaintenanceStatus status) {
  switch (status) {
    case MaintenanceStatus.pending:
      return AppColors.warning;
    case MaintenanceStatus.inProgress:
      return AppColors.info;
    case MaintenanceStatus.completed:
      return AppColors.online;
  }
}

IconData maintenanceStatusIcon(MaintenanceStatus status) {
  switch (status) {
    case MaintenanceStatus.pending:
      return Icons.schedule;
    case MaintenanceStatus.inProgress:
      return Icons.build_outlined;
    case MaintenanceStatus.completed:
      return Icons.check_circle_outline;
  }
}

IconData maintenanceTypeIcon(MaintenanceType type) {
  switch (type) {
    case MaintenanceType.cameraProblem:
      return Icons.videocam_off_outlined;
    case MaintenanceType.connectionFailure:
      return Icons.wifi_off_outlined;
    case MaintenanceType.frozenFrame:
      return Icons.pause_circle_outline;
    case MaintenanceType.damagedCamera:
      return Icons.report_gmailerrorred_outlined;
  }
}

String realtimeStateLabel(RealtimeState state) {
  switch (state) {
    case RealtimeState.notConfigured:
      return tr('Not configured');
    case RealtimeState.disconnected:
      return tr('Disconnected');
    case RealtimeState.connecting:
      return tr('Connecting');
    case RealtimeState.connected:
      return tr('Connected');
    case RealtimeState.error:
      return tr('Connection failed');
  }
}

Color realtimeStateColor(RealtimeState state) {
  switch (state) {
    case RealtimeState.notConfigured:
      return AppColors.textMuted;
    case RealtimeState.disconnected:
      return AppColors.textSecondary;
    case RealtimeState.connecting:
      return AppColors.warning;
    case RealtimeState.connected:
      return AppColors.online;
    case RealtimeState.error:
      return AppColors.danger;
  }
}

Color maintenanceTypeColor(MaintenanceType type) {
  switch (type) {
    case MaintenanceType.cameraProblem:
      return AppColors.warning;
    case MaintenanceType.connectionFailure:
      return AppColors.danger;
    case MaintenanceType.frozenFrame:
      return AppColors.info;
    case MaintenanceType.damagedCamera:
      return AppColors.attention;
  }
}
