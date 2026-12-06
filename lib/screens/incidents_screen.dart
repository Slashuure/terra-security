import 'package:flutter/material.dart';

import '../emergency.dart';
import '../i18n.dart';
import '../models.dart';
import '../security_center.dart';
import '../services/csv_export.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/incident_widgets.dart';
import 'incident_detail_screen.dart';

/// ---------------------------------------------------------------------------
/// ALERTS + INCIDENT HISTORY
/// ---------------------------------------------------------------------------
/// Two views of the same records:
///   * Active alerts - everything that is not resolved yet, with the
///     acknowledge / resolve / reopen workflow.
///   * Incident history - every incident ever logged, with the full detail
///     modal and a CSV export.
///
/// An alert and an incident share one id and one status history, so the two
/// tabs can never disagree about what happened.
/// ---------------------------------------------------------------------------
class IncidentsScreen extends StatefulWidget {
  const IncidentsScreen({super.key});

  @override
  State<IncidentsScreen> createState() => _IncidentsScreenState();
}

class _IncidentsScreenState extends State<IncidentsScreen> {
  final TextEditingController _searchController = TextEditingController();

  int _tab = 0; // 0 = active alerts, 1 = incident history
  String _query = '';
  AlertSeverity? _severity;
  IncidentStatus? _status;
  IncidentCategory? _category;
  bool _exporting = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// True when any chip or the search box is narrowing the list. Drives the
  /// "Clear filters" shortcut, which is the only clear control that works on
  /// both tabs.
  bool get _hasFilters =>
      _query.trim().isNotEmpty ||
      _category != null ||
      _severity != null ||
      _status != null;

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _category = null;
      _severity = null;
      _status = null;
    });
  }

  List<AlertEvent> _filter(List<AlertEvent> source) {
    final String query = _query.trim().toLowerCase();
    final List<AlertEvent> result = <AlertEvent>[];

    for (final AlertEvent incident in source) {
      if (_severity != null && incident.severity != _severity) {
        continue;
      }
      if (_status != null && incident.status != _status) {
        continue;
      }
      if (_category != null && incident.emergencyCategory != _category) {
        continue;
      }
      if (query.isNotEmpty) {
        final String haystack = '${incident.id} ${incident.cameraId} '
                '${tr(incident.cameraName)} ${tr(incident.zone)} '
                '${tr(incident.message)} '
                '${incident.assignedTo} ${incident.categoryLabel}'
            .toLowerCase();
        if (!haystack.contains(query)) {
          continue;
        }
      }
      result.add(incident);
    }
    return result;
  }

  int _countSeverity(List<AlertEvent> source, AlertSeverity severity) {
    int count = 0;
    for (final AlertEvent incident in source) {
      if (incident.severity == severity) {
        count++;
      }
    }
    return count;
  }

  int _countStatus(List<AlertEvent> source, IncidentStatus status) {
    int count = 0;
    for (final AlertEvent incident in source) {
      if (incident.status == status) {
        count++;
      }
    }
    return count;
  }

  int _countCategory(List<AlertEvent> source, IncidentCategory category) {
    int count = 0;
    for (final AlertEvent incident in source) {
      if (incident.emergencyCategory == category) {
        count++;
      }
    }
    return count;
  }

  Future<void> _exportCsv(SecurityCenter center) async {
    if (_exporting) {
      return;
    }
    setState(() {
      _exporting = true;
    });

    final String message = await exportCsvFile(
      filename: 'terra-incidents.csv',
      csv: center.buildIncidentCsv(),
    );

    if (!mounted) {
      return;
    }
    setState(() {
      _exporting = false;
    });
    showToast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final bool canHandle = center.can(Permission.handleAlerts);
    final List<AlertEvent> source =
        _tab == 0 ? center.activeIncidents : center.incidents;
    final List<AlertEvent> visible = _filter(source);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // ---------------------------------------------------------------
          // Header
          // ---------------------------------------------------------------
          MonoText(
            'INCIDENT RESPONSE',
            size: 8.5,
            color: AppColors.lime,
            letterSpacing: 1.1,
          ),
          const SizedBox(height: 7),
          Text(tr('Emergency center'), style: AppText.h1),
          const SizedBox(height: 5),
          Text(
            tr('Triage, assign and resolve incidents detected by the cameras.'),
            style: AppText.small.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.end,
            children: <Widget>[
              if (center.can(Permission.createIncidents))
                GhostButton(
                  label: tr('New'),
                  icon: Icons.add_alert_outlined,
                  expanded: false,
                  height: 34,
                  fontSize: 11,
                  onTap: () => showEmergencyIncidentSheet(context),
                ),
              GhostButton(
                label: _exporting ? tr('Exporting...') : tr('Export CSV'),
                icon: Icons.download_outlined,
                expanded: false,
                height: 34,
                fontSize: 11,
                onTap: _exporting ? null : () => _exportCsv(center),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (!canHandle) ...<Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.visibility_outlined,
                    size: 13,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      tr('Viewer role: read-only. Acknowledge, resolve and call ''actions are disabled.'),
                      style: AppText.micro.copyWith(
                        fontSize: 9.5,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          // ---------------------------------------------------------------
          // Counters
          // ---------------------------------------------------------------
          _StatTabs(
            center: center,
            tab: _tab,
            severity: _severity,
            status: _status,
            onPick: (
              int nextTab,
              AlertSeverity? nextSeverity,
              IncidentStatus? nextStatus,
            ) {
              setState(() {
                _tab = nextTab;
                _severity = nextSeverity;
                _status = nextStatus;
              });
            },
          ),
          const SizedBox(height: 10),

          // ---------------------------------------------------------------
          // Tabs
          // ---------------------------------------------------------------
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _TabButton(
                    label: tr('Active'),
                    count: center.activeAlertCount,
                    selected: _tab == 0,
                    onTap: () => setState(() {
                      _tab = 0;
                      _status = null;
                    }),
                  ),
                ),
                Expanded(
                  child: _TabButton(
                    label: tr('All incidents'),
                    count: center.totalIncidents,
                    selected: _tab == 1,
                    onTap: () => setState(() {
                      _tab = 1;
                      _status = null;
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // ---------------------------------------------------------------
          // Search
          // ---------------------------------------------------------------
          TextField(
            controller: _searchController,
            cursorColor: AppColors.lime,
            style: AppText.bodyBright,
            onChanged: (String value) {
              setState(() {
                _query = value;
              });
            },
            decoration: terraInputDecoration(
              hint: tr('Search id, camera, location or text'),
              icon: Icons.search,
            ).copyWith(
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _query = '';
                        });
                      },
                      icon: Icon(
                        Icons.close,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                      tooltip: tr('Clear search'),
                    ),
            ),
          ),
          const SizedBox(height: 10),

          // ---------------------------------------------------------------
          // Emergency type filters
          // ---------------------------------------------------------------
          MonoText(
            'Emergency type',
            size: 8,
            color: AppColors.textMuted,
            letterSpacing: 0.8,
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: TerraChip(
                    label: tr('All types'),
                    selected: _category == null,
                    count: source.length,
                    onTap: () => setState(() {
                      _category = null;
                    }),
                  ),
                ),
                for (final IncidentCategory category in IncidentCategory.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: TerraChip(
                      label: incidentCategoryLabel(category),
                      selected: _category == category,
                      count: _countCategory(source, category),
                      onTap: () => setState(() {
                        _category = category;
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // ---------------------------------------------------------------
          // Severity filters
          // ---------------------------------------------------------------
          MonoText(
            'Severity',
            size: 8,
            color: AppColors.textMuted,
            letterSpacing: 0.8,
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: TerraChip(
                    label: tr('All severities'),
                    selected: _severity == null,
                    count: source.length,
                    onTap: () => setState(() {
                      _severity = null;
                    }),
                  ),
                ),
                for (final AlertSeverity severity in AlertSeverity.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: TerraChip(
                      label: severityLabel(severity),
                      selected: _severity == severity,
                      count: _countSeverity(source, severity),
                      onTap: () => setState(() {
                        _severity = severity;
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // ---------------------------------------------------------------
          // Status filters
          // ---------------------------------------------------------------
          // Shown on both tabs: the "Resolved incidents" tile switches to the
          // full log with a status filter applied, so that filter has to stay
          // visible (and clearable) once the tab changes.
          MonoText(
            'Status',
            size: 8,
            color: AppColors.textMuted,
            letterSpacing: 0.8,
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: TerraChip(
                    label: tr('Any status'),
                    selected: _status == null,
                    onTap: () => setState(() {
                      _status = null;
                    }),
                  ),
                ),
                for (final IncidentStatus status in IncidentStatus.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: TerraChip(
                      label: incidentStatusLabel(status),
                      selected: _status == status,
                      count: _countStatus(source, status),
                      onTap: () => setState(() {
                        _status = status;
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  tr('${visible.length} ${_tab == 0 ? 'active' : 'logged'} '
                  'incident${visible.length == 1 ? '' : 's'}'),
                  style: AppText.micro.copyWith(
                    fontSize: 9.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              if (_hasFilters) ...<Widget>[
                InkWell(
                  onTap: _clearFilters,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: MonoText(
                      'Clear filters',
                      size: 8,
                      color: AppColors.lime,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (_tab == 0 && center.openAlertCount > 0 && canHandle)
                InkWell(
                  onTap: () {
                    center.acknowledgeAll();
                    showToast(
                      context,
                      tr('All open alerts acknowledged.'),
                      tone: ToastTone.success,
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: MonoText(
                      'Acknowledge all',
                      size: 8,
                      color: AppColors.lime,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // ---------------------------------------------------------------
          // List
          // ---------------------------------------------------------------
          if (visible.isEmpty)
             Padding(
              padding: EdgeInsets.symmetric(vertical: 26),
              child: EmptyState(
                icon: Icons.check_circle_outline,
                title: tr('Nothing to show'),
                message: tr('No incident matches this filter.'),
              ),
            )
          else
            for (final AlertEvent incident in visible)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _IncidentCard(
                  incident: incident,
                  onChanged: () => setState(() {}),
                ),
              ),
          const SizedBox(height: 8),
          if (center.can(Permission.manageSettings))
            Align(
              alignment: Alignment.center,
              child: InkWell(
                onTap: () {
                  final bool ok = center.resetIncidentLog();
                  showToast(
                    context,
                    ok
                        ? tr('Incident log reset to the demo set.')
                        : center.denyMessage(Permission.manageSettings),
                    tone: ok ? ToastTone.success : ToastTone.info,
                  );
                },
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: MonoText(
                    'Reset demo incident log',
                    size: 8,
                    color: AppColors.textMuted,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
           DemoFooter(
            text: tr('Workflow changes are saved on this device. Export is real CSV.'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// PIECES
// ---------------------------------------------------------------------------

/// The four incident groups, drawn as the browser's tappable stat cards:
/// Active emergencies, Critical, High priority and Resolved.
class _StatTabs extends StatelessWidget {
  const _StatTabs({
    required this.center,
    required this.tab,
    required this.severity,
    required this.status,
    required this.onPick,
  });

  final SecurityCenter center;
  final int tab;
  final AlertSeverity? severity;
  final IncidentStatus? status;
  final void Function(int tab, AlertSeverity? severity, IncidentStatus? status)
      onPick;

  int _countActiveWith(AlertSeverity wanted) {
    int count = 0;
    for (final AlertEvent incident in center.activeIncidents) {
      if (incident.severity == wanted) {
        count++;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final List<_StatTab> tabs = <_StatTab>[
      _StatTab(
        label: tr('Active emergencies'),
        value: '${center.activeAlertCount}',
        caption: tr('Need attention'),
        tone: AppColors.warning,
        selected: tab == 0 && severity == null && status == null,
        onTap: () => onPick(0, null, null),
      ),
      _StatTab(
        label: tr('Critical incidents'),
        value: '${center.criticalActiveCount}',
        caption: tr('Need attention'),
        tone: AppColors.danger,
        selected: tab == 0 && severity == AlertSeverity.critical,
        onTap: () => onPick(0, AlertSeverity.critical, null),
      ),
      _StatTab(
        label: tr('High priority'),
        value: '${_countActiveWith(AlertSeverity.high)}',
        caption: tr('Need attention'),
        tone: AppColors.warning,
        selected: tab == 0 && severity == AlertSeverity.high,
        onTap: () => onPick(0, AlertSeverity.high, null),
      ),
      _StatTab(
        label: tr('Resolved incidents'),
        value: '${center.resolvedIncidentCount}',
        caption: tr('Closed'),
        tone: AppColors.online,
        selected: tab == 1 && status == IncidentStatus.resolved,
        onTap: () => onPick(1, null, IncidentStatus.resolved),
      ),
    ];

    return Column(
      children: <Widget>[
        for (int row = 0; row < 2; row++) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(child: _StatTile(item: tabs[row * 2])),
              const SizedBox(width: 10),
              Expanded(child: _StatTile(item: tabs[row * 2 + 1])),
            ],
          ),
          if (row == 0) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _StatTab {
  const _StatTab({
    required this.label,
    required this.value,
    required this.caption,
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String value;
  final String caption;
  final Color tone;
  final bool selected;
  final VoidCallback onTap;
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.item});

  final _StatTab item;

  @override
  Widget build(BuildContext context) {
    final bool hasValue = item.value != '0';

    return TerraCard(
      padding: const EdgeInsets.all(14),
      onTap: item.onTap,
      borderColor:
          item.selected ? AppColors.lime.withAlpha(110) : AppColors.border,
      gradient: item.selected
          ? LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[AppColors.limeFaint, AppColors.surface],
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          MonoText(
            item.label,
            size: 8,
            color: item.selected
                ? AppColors.textPrimary
                : AppColors.textSecondary,
            letterSpacing: 0.6,
            maxLines: 2,
          ),
          const SizedBox(height: 10),
          Text(
            tr(item.value),
            maxLines: 1,
            style: AppText.metric.copyWith(
              fontSize: 28,
              color: hasValue ? item.tone : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tr(item.caption),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.small.copyWith(
              fontSize: 10,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius shape = BorderRadius.circular(9);

    return Material(
      color: Colors.transparent,
      borderRadius: shape,
      child: InkWell(
        borderRadius: shape,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? AppColors.lime : Colors.transparent,
            borderRadius: shape,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Flexible(
                child: Text(
                  tr(label),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.button.copyWith(
                    fontSize: 11,
                    color: selected ? AppColors.limeInk : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: selected ? AppColors.limeInk : AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  tr('$count'),
                  style: AppText.mono(
                    size: 8,
                    color: selected ? AppColors.lime : AppColors.textSecondary,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IncidentCard extends StatelessWidget {
  const _IncidentCard({required this.incident, required this.onChanged});

  final AlertEvent incident;

  /// Called after a workflow action so the list re-filters immediately.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final bool canHandle = center.can(Permission.handleAlerts);

    return TerraCard(
      padding: const EdgeInsets.fromLTRB(10, 2, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          IncidentRow(
            incident: incident,
            onTap: () => IncidentDetailScreen.open(context, incident.id),
          ),
          if (incident.assignedTo.isNotEmpty ||
              incident.resolutionNotes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 8),
              child: Text(
                tr('${incident.assignedTo.isEmpty ? 'Unassigned' : 'Assigned to ${incident.assignedTo}'}'
                '${incident.resolutionNotes.isEmpty ? '' : ' - ${tr(incident.resolutionNotes)}'}'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.micro.copyWith(
                  fontSize: 9.5,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          if (canHandle)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                if (incident.isNew)
                  IncidentAction(
                    label: tr('Acknowledge'),
                  icon: Icons.visibility_outlined,
                  onTap: () {
                    final bool ok = center.acknowledgeIncident(incident.id);
                    onChanged();
                    showToast(
                      context,
                      ok
                          ? tr('${incident.id} acknowledged.')
                          : tr('That incident already moved on.'),
                      tone: ok ? ToastTone.success : ToastTone.info,
                    );
                  },
                ),
              if (!incident.isResolved && !incident.isInProgress)
                IncidentAction(
                  label: tr('In progress'),
                  icon: Icons.local_fire_department_outlined,
                  color: AppColors.attention,
                  onTap: () {
                    final bool ok = center.updateIncidentStatus(
                      incident.id,
                      IncidentStatus.inProgress,
                    );
                    onChanged();
                    showToast(
                      context,
                      ok
                          ? tr('${incident.id} moved to in progress.')
                          : tr('That incident already moved on.'),
                      tone: ok ? ToastTone.success : ToastTone.info,
                    );
                  },
                ),
              if (!incident.isResolved)
                IncidentAction(
                  label: tr('Assign'),
                  icon: Icons.person_add_alt_1_outlined,
                  onTap: () => showAssignIncidentSheet(context, incident.id),
                ),
              if (!incident.isResolved)
                IncidentAction(
                  label: tr('Resolve'),
                  icon: Icons.task_alt,
                  color: AppColors.online,
                  onTap: () => showResolveIncidentSheet(context, incident.id),
                ),
              if (incident.isResolved)
                IncidentAction(
                  label: tr('Reopen'),
                  icon: Icons.refresh,
                  color: AppColors.warning,
                  onTap: () {
                    final bool ok = center.reopenIncident(incident.id);
                    onChanged();
                    showToast(
                      context,
                      ok
                          ? tr('${incident.id} reopened.')
                          : tr('That incident is still open.'),
                      tone: ok ? ToastTone.success : ToastTone.info,
                    );
                  },
                ),
              IncidentAction(
                label: tr('Open record'),
                icon: Icons.open_in_new,
                onTap: () => IncidentDetailScreen.open(context, incident.id),
              ),
              if (incident.needsEmergencyCall && !incident.isResolved)
                IncidentAction(
                  label: tr('Call'),
                  icon: Icons.phone_in_talk_outlined,
                  color: AppColors.danger,
                  onTap: () => showEmergencyCallSheet(
                    context,
                    type: incident.emergency ?? EmergencyType.police,
                    cameraName: incident.cameraName,
                    reason: EmergencyService.reasonFor(incident),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
