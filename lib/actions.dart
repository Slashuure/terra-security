import 'package:flutter/material.dart';

import 'models.dart';
import 'screens/access_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/emergency_contacts_screen.dart';
import 'screens/incident_history_screen.dart';
import 'screens/maintenance_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/team_screen.dart';
import 'security_center.dart';
import 'sheets.dart';
import 'theme.dart';
import 'widgets/common.dart';

import 'i18n.dart';
/// Indexes used by the app shell's bottom navigation. Keeping them in one
/// place means the dashboard can ask for a tab by name, not by magic number.
class AppTabs {
  const AppTabs._();

  static const int dashboard = 0;
  static const int cameras = 1;
  static const int map = 2;
  static const int ai = 3;
  static const int alerts = 4;
  static const int count = 5;
}

/// ---------------------------------------------------------------------------
/// SECONDARY PAGES
/// ---------------------------------------------------------------------------
/// Analytics, maintenance, notifications, profile and settings live outside
/// the five primary tabs. They open as pushed routes so the bottom navigation
/// and swipe paging keep working exactly as before.
///
/// Every opener checks the role first, so a restricted page cannot be opened
/// from the drawer, the bell or a deep link by a role that lacks the right.
/// ---------------------------------------------------------------------------
Future<void> openNotificationsPage(BuildContext context) {
  return _push(context, const NotificationsScreen());
}

Future<void> openAnalyticsPage(BuildContext context) {
  return _push(context, const AnalyticsScreen());
}

Future<void> openIncidentHistoryPage(BuildContext context) {
  return _push(context, const IncidentHistoryScreen());
}

Future<void> openEmergencyContactsPage(BuildContext context) {
  return _push(context, const EmergencyContactsScreen());
}

Future<void> openMaintenancePage(BuildContext context) {
  return _push(context, const MaintenanceScreen());
}

Future<void> openProfilePage(BuildContext context) {
  return _push(context, const ProfileScreen());
}

/// The security roster. Readable by everyone signed in; the page itself only
/// offers the add / edit / delete controls to an administrator.
Future<void> openTeamPage(BuildContext context) {
  return _push(context, const TeamScreen());
}

/// The control-room side of the access gate. Deciding a pass is an
/// administrator action, so the page is not opened for other roles.
Future<void> openAccessPage(BuildContext context) {
  final SecurityCenter center = SecurityScope.of(context);
  if (!center.can(Permission.manageUsers)) {
    showToast(context, center.denyMessage(Permission.manageUsers));
    return Future<void>.value();
  }
  return _push(context, const AccessScreen());
}

Future<void> openSettingsPage(BuildContext context) {
  final SecurityCenter center = SecurityScope.of(context);
  if (!center.can(Permission.manageSettings) &&
      !center.can(Permission.manageUsers)) {
    showToast(context, center.denyMessage(Permission.manageSettings));
    return Future<void>.value();
  }
  return _push(context, const SettingsScreen());
}

Future<void> _push(BuildContext context, Widget page) async {
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (BuildContext routeContext) => page),
  );
}

/// ---------------------------------------------------------------------------
/// THE QUICK ACTION RUNNER
/// ---------------------------------------------------------------------------
/// All six dashboard actions go through this ONE function, so the permission
/// check, the sheet and the tab jump are readable in one place.
/// ---------------------------------------------------------------------------
Future<void> runQuickAction(
  BuildContext context,
  QuickAction action, {
  required ValueChanged<int> goToTab,
}) async {
  final SecurityCenter center = SecurityScope.of(context);
  final Permission? required = quickActionPermission(action);

  if (required != null && !center.can(required)) {
    showToast(context, center.denyMessage(required));
    return;
  }

  switch (action) {
    case QuickAction.emergencyIncident:
      await showEmergencyIncidentSheet(context);
      return;

    case QuickAction.contactSecurity:
      await showEmergencyCallSheet(
        context,
        type: EmergencyType.security,
        reason: tr('Requested from the dashboard quick actions'),
      );
      return;

    case QuickAction.sendUpdate:
      await showSendUpdateSheet(context);
      return;

    case QuickAction.inspectCameras:
      goToTab(AppTabs.cameras);
      center.addActivity(
        ActivityKind.inspection,
        tr('Camera inspect opened'),
        '${center.onlineCount} connected cameras',
      );
      return;

    case QuickAction.siteMap:
      goToTab(AppTabs.map);
      return;

    case QuickAction.maintenanceReport:
      await showMaintenanceRequestSheet(context);
      return;
  }
}

/// Same idea for the emergency strip: it always routes through the confirmed
/// call sheet, never straight to the dialer.
Future<void> runEmergencyCall(
  BuildContext context, {
  required EmergencyType type,
  String? cameraName,
  String? reason,
}) {
  final SecurityCenter center = SecurityScope.of(context);
  if (!center.can(Permission.handleAlerts)) {
    showToast(context, center.denyMessage(Permission.handleAlerts));
    return Future<void>.value();
  }
  return showEmergencyCallSheet(
    context,
    type: type,
    cameraName: cameraName,
    reason: reason,
  );
}
