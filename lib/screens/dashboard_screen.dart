import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../actions.dart';
import '../demo_data.dart';
import '../emergency.dart';
import '../i18n.dart';
import '../models.dart';
import '../security_center.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/alarm_panel.dart';
import '../widgets/command_palette.dart';
import '../widgets/common.dart';
import '../widgets/incident_widgets.dart';
import '../widgets/security_mode_card.dart';

/// ---------------------------------------------------------------------------
/// DASHBOARD
/// ---------------------------------------------------------------------------
/// Everything on this screen is calculated from the camera and incident lists
/// in [SecurityCenter]. There is not a single hardcoded count here:
///
///   * total / online / offline / stale cameras
///   * active alerts and resolved incidents
///   * site health % and average frame age
///   * the four charts (trend, categories, status split, incidents per floor)
///   * the recent incident list
///
/// The data is the local demo dataset, which the status strip says plainly.
/// ---------------------------------------------------------------------------
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.goToTab});

  /// Provided by the app shell so the quick actions can switch tabs.
  final ValueChanged<int> goToTab;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final AlertEvent? priority = center.priorityAlert;
    final List<AlertEvent> recentIncidents = center.incidents.take(5).toList();
    final List<ActivityEntry> recentActivity = center.activity.take(4).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // ---------------------------------------------------------------
          // Greeting
          // ---------------------------------------------------------------
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    MonoText(
                      'SITE OVERVIEW - ${DemoData.siteCode}',
                      size: 8.5,
                      color: AppColors.lime,
                      letterSpacing: 1.1,
                    ),
                    const SizedBox(height: 7),
                    Text(_greeting(), style: AppText.h1),
                    const SizedBox(height: 5),
                    Text(
                      tr('Every camera on site, and what it last saw.'),
                      style: AppText.small.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GhostButton(
                label: tr('Refresh'),
                icon: Icons.refresh,
                expanded: false,
                height: 34,
                fontSize: 11,
                onTap: () {
                  center.reloadCameraData();
                  showToast(context, tr('Camera data reloaded.'), tone: ToastTone.success);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Siren controls: arm once (browser autoplay rule), then it rings for
          // new critical emergencies and can be silenced after acknowledgement.
          const EmergencyAlarmPanel(),
          const SizedBox(height: 10),

          SiteSelectorCard(
            title: DemoData.siteName,
            subtitle: DemoData.siteAddress,
            footnote:
                '${center.onlineCount} of ${center.totalCount} cameras reporting',
            onTap: () => showSiteSwitchSheet(context),
          ),
          const SizedBox(height: 10),

          TerraSearchBar(
            onTap: () => showCommandPalette(context, goToTab: goToTab),
          ),
          const SizedBox(height: 10),

          SecurityModeCard(
            mode: center.mode,
            sinceLabel: center.modeSinceLabel,
            openAlerts: center.activeAlertCount,
            onChanged: (SecurityMode next) {
              if (!center.can(Permission.handleAlerts)) {
                showToast(
                  context,
                  center.denyMessage(Permission.handleAlerts),
                );
                return;
              }
              center.setMode(next);
              showToast(context, tr('System ${securityModeLabel(next).toLowerCase()}.'));
            },
          ),
          const SizedBox(height: 18),

          // ---------------------------------------------------------------
          // Statistics
          // ---------------------------------------------------------------
           SectionHeader(title: tr('Site statistics')),
          const SizedBox(height: 10),
          _WebStatGrid(center: center, goToTab: goToTab),
          const SizedBox(height: 14),
          _SiteHealthRow(center: center),
          const SizedBox(height: 18),
          SectionHeader(
            title: tr('Camera status overview'),
            actionLabel: tr('View all'),
            onAction: () => goToTab(AppTabs.cameras),
          ),
          const SizedBox(height: 10),
          _CameraStatusOverview(center: center, goToTab: goToTab),
          const SizedBox(height: 18),

          // ---------------------------------------------------------------
          // Charts
          // ---------------------------------------------------------------
           SectionHeader(title: tr('Incidents by type')),
          const SizedBox(height: 10),
          _TypeChart(center: center),
          const SizedBox(height: 18),
          SectionHeader(
            title: tr('Incidents over time'),
            actionLabel: tr('Analytics'),
            onAction: () => openAnalyticsPage(context),
          ),
          const SizedBox(height: 10),
          _TimeChart(center: center),
          const SizedBox(height: 18),

          // ---------------------------------------------------------------
          // Recent incidents
          // ---------------------------------------------------------------
          SectionHeader(
            title: tr('Recent incidents'),
            actionLabel: tr('View all'),
            onAction: () => goToTab(AppTabs.alerts),
          ),
          const SizedBox(height: 10),
          TerraCard(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: recentIncidents.isEmpty
                ?  Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: EmptyState(
                      icon: Icons.check_circle_outline,
                      title: tr('No incidents'),
                      message: tr('The site is quiet. Incidents appear here the '
                          'moment a camera picks something up.'),
                    ),
                  )
                : Column(
                    children: <Widget>[
                      for (int i = 0; i < recentIncidents.length; i++)
                        IncidentRow(
                          incident: recentIncidents[i],
                          dense: true,
                          showDivider: i != recentIncidents.length - 1,
                          onTap: () => showIncidentDetailSheet(
                            context,
                            recentIncidents[i].id,
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 18),

          // ---------------------------------------------------------------
          // Quick actions
          // ---------------------------------------------------------------
          SectionHeader(
            title: tr('Quick actions'),
            actionLabel: tr('Refresh'),
            onAction: () {
              center.reloadCameraData();
              showToast(context, tr('Camera data reloaded.'), tone: ToastTone.success);
            },
          ),
          const SizedBox(height: 10),
          _QuickActionGrid(goToTab: goToTab),
          const SizedBox(height: 18),

          // ---------------------------------------------------------------
          // Emergency strip
          // ---------------------------------------------------------------
          MonoText('Emergency', size: 8.5, color: AppColors.textMuted, letterSpacing: 1),
          const SizedBox(height: 8),
          if (priority == null)
            _EmergencyReadyCard(
              center: center,
              onTap: () => runQuickAction(
                context,
                QuickAction.contactSecurity,
                goToTab: goToTab,
              ),
            )
          else
            _EmergencyStrip(
              center: center,
              alert: priority,
              goToTab: goToTab,
            ),
          const SizedBox(height: 18),

          // ---------------------------------------------------------------
          // Activity feed
          // ---------------------------------------------------------------
          SectionHeader(
            title: tr('Recent activity'),
            actionLabel: tr('View all'),
            onAction: () => showActivitySheet(context),
          ),
          const SizedBox(height: 10),
          TerraCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: <Widget>[
                for (int i = 0; i < recentActivity.length; i++)
                  ActivityRow(
                    entry: recentActivity[i],
                    showDivider: i != recentActivity.length - 1,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
           DemoFooter(
            text: tr('Demo dataset. Swipe left or right to change page.'),
          ),
        ],
      ),
    );
  }
}

/// Time-aware greeting: the shift-aware touch from the mockup.
String _greeting() {
  final int hour = DateTime.now().hour;
  if (hour < 12) {
    return tr('Good morning');
  }
  if (hour < 18) {
    return tr('Good afternoon');
  }
  return tr('Good evening');
}

// ---------------------------------------------------------------------------
// WEB-STYLE STAT GRID
// ---------------------------------------------------------------------------
// The browser dashboard uses eight plain number cards: a mono label, the
// number, and one caption. No icons, no progress bars - this mirrors that.
// ---------------------------------------------------------------------------

class _WebStat {
  const _WebStat(this.label, this.value, this.caption, this.color, this.onTap);

  final String label;
  final String value;
  final String caption;
  final Color? color;
  final VoidCallback? onTap;
}

class _WebStatGrid extends StatelessWidget {
  const _WebStatGrid({required this.center, required this.goToTab});

  final SecurityCenter center;
  final ValueChanged<int> goToTab;

  @override
  Widget build(BuildContext context) {
    final List<_WebStat> stats = <_WebStat>[
      _WebStat(
        tr('Total cameras'),
        tr('${center.totalCount}'),
        'On this site',
        null,
        () => goToTab(AppTabs.cameras),
      ),
      _WebStat(
        tr('Connected'),
        tr('${center.onlineCount}'),
        '${center.healthPercent}% of cameras',
        AppColors.online,
        () {
          center.setStatusFilter(CameraStatusFilter.online);
          goToTab(AppTabs.cameras);
        },
      ),
      _WebStat(
        tr('Offline'),
        tr('${center.offlineCount}'),
        center.offlineCount == 0 ? tr('All reporting') : tr('Not reporting'),
        center.offlineCount == 0 ? null : AppColors.warning,
        () {
          center.setStatusFilter(CameraStatusFilter.offline);
          goToTab(AppTabs.cameras);
        },
      ),
      _WebStat(
        tr('Active emergencies'),
        tr('${center.activeEmergencyCount}'),
        'Not yet resolved',
        center.activeEmergencyCount == 0 ? null : AppColors.warning,
        () => goToTab(AppTabs.alerts),
      ),
      _WebStat(
        tr('Critical alerts'),
        tr('${center.criticalActiveCount}'),
        'Active and critical',
        center.criticalActiveCount == 0 ? null : AppColors.danger,
        () => goToTab(AppTabs.alerts),
      ),
      _WebStat(
        tr('Resolved incidents'),
        tr('${center.resolvedIncidentCount}'),
        'Closed',
        AppColors.online,
        () => goToTab(AppTabs.alerts),
      ),
      _WebStat(
        tr('Security team'),
        tr('${center.securityTeamCount}'),
        'Members who can be assigned',
        null,
        null,
      ),
      _WebStat(
        tr('Avg response time'),
        center.averageResponseLabel,
        'To first action',
        null,
        () => goToTab(AppTabs.alerts),
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        const double gap = 10;
        final double width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            for (final _WebStat stat in stats)
              SizedBox(width: width, child: _WebStatCard(stat: stat)),
          ],
        );
      },
    );
  }
}

class _WebStatCard extends StatelessWidget {
  const _WebStatCard({required this.stat});

  final _WebStat stat;

  @override
  Widget build(BuildContext context) {
    return TerraCard(
      padding: const EdgeInsets.all(14),
      onTap: stat.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          MonoText(
            stat.label,
            size: 8.5,
            color: AppColors.textMuted,
            letterSpacing: 0.7,
            maxLines: 2,
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              tr(stat.value),
              maxLines: 1,
              style: AppText.metric.copyWith(
                fontSize: 28,
                color: stat.color ?? AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr(stat.caption),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.small.copyWith(
              fontSize: 10,
              height: 1.3,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// The three-column "site health" strip under the stat grid.
class _SiteHealthRow extends StatelessWidget {
  const _SiteHealthRow({required this.center});

  final SecurityCenter center;

  @override
  Widget build(BuildContext context) {
    return TerraCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: _HealthCell(
              label: tr('Site health'),
              value: '${center.healthPercent}%',
              color: healthColor(center.healthPercent),
            ),
          ),
          Expanded(
            child: _HealthCell(
              label: tr('Avg frame age'),
              value: center.averageAgeLabel,
            ),
          ),
          Expanded(
            child: _HealthCell(
              label: tr('Stale frames'),
              value: '${center.staleCount}',
              color: AppColors.warning,
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthCell extends StatelessWidget {
  const _HealthCell({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        MonoText(
          label,
          size: 7.5,
          color: AppColors.textMuted,
          letterSpacing: 0.4,
          maxLines: 2,
        ),
        const SizedBox(height: 8),
        Text(
          tr(value),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.h3.copyWith(
            fontSize: 19,
            fontWeight: FontWeight.w500,
            color: color ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// Camera status split: one stacked bar and four tappable counts.
class _CameraStatusOverview extends StatelessWidget {
  const _CameraStatusOverview({required this.center, required this.goToTab});

  final SecurityCenter center;
  final ValueChanged<int> goToTab;

  void _open(CameraStatusFilter filter) {
    center.setStatusFilter(filter);
    goToTab(AppTabs.cameras);
  }

  @override
  Widget build(BuildContext context) {
    final List<_StatusCount> counts = <_StatusCount>[
      _StatusCount('Fresh', center.onlineCount, AppColors.online, CameraStatusFilter.online),
      _StatusCount('Stale', center.staleCount, AppColors.warning, CameraStatusFilter.stale),
      _StatusCount('Offline', center.offlineCount, AppColors.offline, CameraStatusFilter.offline),
      _StatusCount('Flagged', center.flaggedCount, AppColors.info, CameraStatusFilter.flagged),
    ];
    final List<_StatusCount> visible = counts
        .where((_StatusCount item) => item.count > 0)
        .toList();

    return TerraCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 10,
              child: visible.isEmpty
                  ? Container(color: AppColors.surfaceHigh)
                  : Row(
                      children: <Widget>[
                        for (final _StatusCount item in visible)
                          Expanded(
                            flex: item.count,
                            child: Container(color: item.color),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              for (final _StatusCount item in counts)
                Expanded(
                  child: _StatusCell(
                    item: item,
                    onTap: () => _open(item.filter),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusCount {
  const _StatusCount(this.label, this.count, this.color, this.filter);

  final String label;
  final int count;
  final Color color;
  final CameraStatusFilter filter;
}

class _StatusCell extends StatelessWidget {
  const _StatusCell({required this.item, required this.onTap});

  final _StatusCount item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Column(
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: item.color, shape: BoxShape.circle),
            ),
            const SizedBox(height: 6),
            Text(
              tr('${item.count}'),
              style: AppText.h3.copyWith(fontSize: 19, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 2),
            Text(
              tr(item.label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.small.copyWith(
                fontSize: 10,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact "incidents by type" card, matching the browser bar list.
class _TypeChart extends StatelessWidget {
  const _TypeChart({required this.center});

  final SecurityCenter center;

  @override
  Widget build(BuildContext context) {
    final Map<IncidentCategory, int> counts = center.incidentCategoryCounts;
    final List<ChartSegment> segments = <ChartSegment>[
      for (final IncidentCategory category in IncidentCategory.values)
        if ((counts[category] ?? 0) > 0)
          ChartSegment(
            label: incidentCategoryLabel(category),
            value: (counts[category] ?? 0).toDouble(),
            color: incidentCategoryColor(category),
          ),
    ];

    return TerraCard(
      padding: const EdgeInsets.all(14),
      child: segments.isEmpty
          ? Text(
              tr('No incidents logged yet.'),
              style: AppText.small.copyWith(color: AppColors.textMuted),
            )
          : HBarChart(segments: segments),
    );
  }
}

/// Incidents over the last hours, drawn from the same log as every other card.
class _TimeChart extends StatelessWidget {
  const _TimeChart({required this.center});

  final SecurityCenter center;

  @override
  Widget build(BuildContext context) {
    final List<ChartPoint> points = center.incidentsPerHour;
    double peak = 0;
    for (final ChartPoint point in points) {
      peak = math.max(peak, point.value);
    }

    return TerraCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (int i = 0; i < points.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: <Widget>[
                          Container(
                            height: peak == 0
                                ? 4
                                : 8 + 112 * (points[i].value / peak),
                            decoration: BoxDecoration(
                              color: points[i].value == 0
                                  ? AppColors.surfaceHigh
                                  : AppColors.lime,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            i % 3 == 0 ? points[i].label : '',
                            maxLines: 1,
                            style: AppText.mono(
                              size: 6.5,
                              color: AppColors.textMuted,
                              letterSpacing: 0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            tr('Last 12 hours, by hour.'),
            style: AppText.small.copyWith(fontSize: 10, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Quick actions
// ---------------------------------------------------------------------------

class _QuickActionGrid extends StatelessWidget {
  const _QuickActionGrid({required this.goToTab});

  final ValueChanged<int> goToTab;

  @override
  Widget build(BuildContext context) {
    const List<QuickAction> actions = QuickAction.values;

    return Column(
      children: <Widget>[
        for (int i = 0; i < actions.length; i += 2) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _QuickActionCard(action: actions[i], goToTab: goToTab),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: i + 1 < actions.length
                    ? _QuickActionCard(
                        action: actions[i + 1],
                        goToTab: goToTab,
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          if (i + 2 < actions.length) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({required this.action, required this.goToTab});

  final QuickAction action;
  final ValueChanged<int> goToTab;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final Permission? needed = quickActionPermission(action);
    final bool allowed = needed == null || center.can(needed);
    // Resolved up front (no `!`, no nullable narrowing in the tap handler) so
    // the analyzer has nothing to flag and the message is always accurate.
    final String? denied = needed != null && !center.can(needed)
        ? center.denyMessage(needed)
        : null;

    return TerraCard(
      padding: const EdgeInsets.all(12),
      onTap: () {
        if (denied != null) {
          showToast(context, denied);
          return;
        }
        runQuickAction(context, action, goToTab: goToTab);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconTile(
                quickActionIcon(action),
                size: 30,
                iconSize: 15,
                background: AppColors.limeFaint,
                color: AppColors.lime,
              ),
              const Spacer(),
              Icon(
                allowed ? Icons.north_east : Icons.lock_outline,
                size: 12,
                color: AppColors.textMuted,
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            quickActionLabel(action),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.cardTitle.copyWith(fontSize: 12.5),
          ),
          const SizedBox(height: 3),
          Text(
            allowed ? quickActionHint(action) : tr('Requires a higher role'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.micro.copyWith(fontSize: 9.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Emergency strip
// ---------------------------------------------------------------------------

/// Shown when a camera has detected something that needs a phone call.
class _EmergencyStrip extends StatelessWidget {
  const _EmergencyStrip({
    required this.center,
    required this.alert,
    required this.goToTab,
  });

  final SecurityCenter center;
  final AlertEvent alert;
  final ValueChanged<int> goToTab;

  @override
  Widget build(BuildContext context) {
    final EmergencyType type = alert.emergency ?? EmergencyType.police;
    final EmergencyContact contact =
        EmergencyService.contactFor(center.contacts, type);

    return TerraCard(
      padding: const EdgeInsets.all(13),
      borderColor: AppColors.danger.withAlpha(80),
      gradient: LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[AppColors.dangerSurface, AppColors.surface],
      ),
      onTap: () => runEmergencyCall(
        context,
        type: type,
        cameraName: alert.cameraName,
        reason: EmergencyService.reasonFor(alert),
      ),
      child: Row(
        children: <Widget>[
          IconTile(
            alertKindIcon(alert.kind),
            size: 38,
            iconSize: 18,
            color: AppColors.danger,
            background: AppColors.dangerFaint,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                MonoText(
                  '${severityLabel(alert.severity).toUpperCase()} - ${alert.cameraId}',
                  size: 8,
                  color: AppColors.danger,
                  letterSpacing: 0.8,
                ),
                const SizedBox(height: 5),
                Text(
                  tr('${alertKindLabel(alert.kind)} detected in ${tr(alert.zone)}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.cardTitle.copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: 4),
                Text(
                  tr('${alert.ageLabel} - ${emergencyServiceName(type)} ${contact.number}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.micro.copyWith(
                    fontSize: 9.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          LimeButton(
            label: tr('Call'),
            icon: Icons.phone_in_talk_outlined,
            height: 36,
            fontSize: 11.5,
            expanded: false,
            color: AppColors.danger,
            inkColor: Colors.white,
            onTap: () => runEmergencyCall(
              context,
              type: type,
              cameraName: alert.cameraName,
              reason: EmergencyService.reasonFor(alert),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when nothing needs a call: the line is still one tap away.
class _EmergencyReadyCard extends StatelessWidget {
  const _EmergencyReadyCard({required this.center, required this.onTap});

  final SecurityCenter center;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TerraCard(
      padding: const EdgeInsets.all(13),
      onTap: onTap,
      child: Row(
        children: <Widget>[
          IconTile(
            Icons.verified_user_outlined,
            size: 34,
            iconSize: 16,
            color: AppColors.online,
            background: AppColors.surfaceHigh,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  tr('Emergency lines ready'),
                  style: AppText.cardTitle.copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: 3),
                Text(
                  tr('No detection currently needs a call.'),
                  style: AppText.micro.copyWith(
                    fontSize: 9.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          for (final EmergencyContact contact in center.contacts.take(2))
            Padding(
              padding: const EdgeInsets.only(left: 5),
              child: TerraPill(
                label: contact.number,
                color: AppColors.textSecondary,
                background: AppColors.surfaceHigh,
                size: 8,
              ),
            ),
        ],
      ),
    );
  }
}
