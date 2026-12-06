import 'package:flutter/material.dart';

import '../models.dart';
import '../security_center.dart';
import '../services/csv_export.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/incident_widgets.dart';
import 'incident_detail_screen.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// INCIDENT HISTORY
/// ---------------------------------------------------------------------------
/// Every incident ever recorded on this site, including the resolved ones:
///
///   * free-text search over id, camera, location, description and assignee
///   * date range (today / 7 / 30 days / all / custom picker)
///   * type, severity and status filters
///   * full record on tap
///   * CSV export of exactly the rows on screen
///   * an update log: every acknowledgement, assignment, status change and
///     resolution, newest first
///
/// All of it is computed from the same incident list the Emergency Center uses,
/// so the history cannot disagree with the queue.
/// ---------------------------------------------------------------------------
class IncidentHistoryScreen extends StatefulWidget {
  const IncidentHistoryScreen({super.key});

  @override
  State<IncidentHistoryScreen> createState() => _IncidentHistoryScreenState();
}

class _IncidentHistoryScreenState extends State<IncidentHistoryScreen> {
  final TextEditingController _search = TextEditingController();

  String _query = '';
  IncidentCategory? _category;
  AlertSeverity? _severity;
  IncidentStatus? _status;
  int _range = 2; // 0 today, 1 7 days, 2 30 days, 3 all, 4 custom
  DateTime? _from;
  DateTime? _to;
  int _tab = 0;
  bool _exporting = false;

  static  List<String> _rangeLabels = <String>[
    tr('Today'),
    tr('7 days'),
    tr('30 days'),
    tr('All time'),
    tr('Custom'),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  DateTime? _rangeStart() {
    final DateTime now = DateTime.now();
    switch (_range) {
      case 0:
        return DateTime(now.year, now.month, now.day);
      case 1:
        return now.subtract(const Duration(days: 7));
      case 2:
        return now.subtract(const Duration(days: 30));
      case 3:
        return null;
      default:
        return _from;
    }
  }

  DateTime? _rangeEnd() {
    if (_range == 4) {
      return _to;
    }
    return null;
  }

  bool get _hasFilters =>
      _query.trim().isNotEmpty ||
      _category != null ||
      _severity != null ||
      _status != null ||
      _range != 3;

  void _clearFilters() {
    setState(() {
      _query = '';
      _search.clear();
      _category = null;
      _severity = null;
      _status = null;
      _range = 3;
      _from = null;
      _to = null;
    });
  }

  Future<void> _pickCustomRange() async {
    final DateTime now = DateTime.now();
    final DateTimeRange? range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: _from != null && _to != null
          ? DateTimeRange(start: _from!, end: _to!)
          : null,
      helpText: tr('Filter incidents by date'),
      saveText: 'Apply',
    );
    if (!mounted) {
      return;
    }
    if (range == null) {
      setState(() {
        _range = _from == null ? 2 : 4;
      });
      return;
    }
    setState(() {
      _range = 4;
      _from = range.start;
      _to = range.end;
    });
  }

  Future<void> _export(List<AlertEvent> rows) async {
    if (_exporting) {
      return;
    }
    if (rows.isEmpty) {
      showToast(
        context,
        tr('There is nothing to export with these filters.'),
        tone: ToastTone.warning,
      );
      return;
    }
    setState(() {
      _exporting = true;
    });
    final SecurityCenter center = SecurityScope.of(context);
    final String stamp = DateTime.now()
        .toIso8601String()
        .substring(0, 19)
        .replaceAll(':', '-');
    final String message = await exportCsvFile(
      filename: 'terra-incidents-$stamp.csv',
      csv: center.buildIncidentCsvFor(rows),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _exporting = false;
    });
    showToast(context, message, tone: ToastTone.success);
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final List<AlertEvent> rows = center.filterIncidents(
      query: _query,
      category: _category,
      severity: _severity,
      status: _status,
      from: _rangeStart(),
      to: _rangeEnd(),
    );
    final List<_LogEntry> log = <_LogEntry>[];
    for (final AlertEvent incident in rows) {
      for (final IncidentUpdate update in incident.history) {
        log.add(_LogEntry(incident: incident, update: update));
      }
    }
    log.sort(
      (_LogEntry a, _LogEntry b) => b.update.time.compareTo(a.update.time),
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
              child: Row(
                children: <Widget>[
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(
                      Icons.arrow_back,
                      size: 19,
                      color: AppColors.textPrimary,
                    ),
                    tooltip: tr('Back'),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        MonoText(
                          'REPORTS',
                          size: 8,
                          color: AppColors.lime,
                          letterSpacing: 1,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('Incident history'),
                          style: AppText.h3.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('Every incident on record. Search, filter and export.'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.micro.copyWith(
                            fontSize: 9.5,
                            color: AppColors.textMuted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GhostButton(
                    label: _exporting ? tr('Exporting') : tr('Export CSV'),
                    icon: Icons.download_outlined,
                    expanded: false,
                    height: 34,
                    fontSize: 10.5,
                    loading: _exporting,
                    onTap: () => _export(rows),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: <Widget>[
                  TextField(
                    controller: _search,
                    style: AppText.bodyBright,
                    cursorColor: AppColors.lime,
                    onChanged: (String value) {
                      setState(() {
                        _query = value;
                      });
                    },
                    decoration: terraInputDecoration(
                      hint: tr('Search id, camera, location, assignee...'),
                      icon: Icons.search,
                    ).copyWith(
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _search.clear();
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

                  // Date range
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        for (int i = 0; i < _rangeLabels.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: TerraChip(
                              label: i == 4 && _range == 4 && _from != null
                                  ? _customLabel()
                                  : _rangeLabels[i],
                              selected: _range == i,
                              onTap: () {
                                if (i == 4) {
                                  _pickCustomRange();
                                  return;
                                }
                                setState(() {
                                  _range = i;
                                  _from = null;
                                  _to = null;
                                });
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  _filterRow<IncidentCategory>(
                    label: tr('Type'),
                    all: IncidentCategory.values,
                    selected: _category,
                    labelOf: incidentCategoryName,
                    onSelected: (IncidentCategory? value) {
                      setState(() {
                        _category = value;
                      });
                    },
                  ),
                  _filterRow<AlertSeverity>(
                    label: tr('Severity'),
                    all: AlertSeverity.values,
                    selected: _severity,
                    labelOf: severityName,
                    onSelected: (AlertSeverity? value) {
                      setState(() {
                        _severity = value;
                      });
                    },
                  ),
                  _filterRow<IncidentStatus>(
                    label: tr('Status'),
                    all: IncidentStatus.values,
                    selected: _status,
                    labelOf: incidentStatusName,
                    onSelected: (IncidentStatus? value) {
                      setState(() {
                        _status = value;
                      });
                    },
                  ),
                  const SizedBox(height: 8),

                  SectionHeader(
                    title: tr('Incidents'),
                    meta: '${rows.length} of ${center.incidents.length}',
                    actionLabel: _hasFilters ? tr('Clear filters') : null,
                    onAction: _hasFilters ? _clearFilters : null,
                  ),
                  const SizedBox(height: 8),

                  Row(
                    children: <Widget>[
                      Expanded(
                        child: _TabButton(
                          label: tr('Incidents (${rows.length})'),
                          selected: _tab == 0,
                          onTap: () => setState(() => _tab = 0),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _TabButton(
                          label: tr('Update log (${log.length})'),
                          selected: _tab == 1,
                          onTap: () => setState(() => _tab = 1),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (_tab == 0)
                    TerraCard(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                      child: rows.isEmpty
                          ?  Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: EmptyState(
                                icon: Icons.history_toggle_off,
                                title: tr('No incidents match'),
                                message: tr('Widen the date range or clear a '
                                    'filter to see older records.'),
                              ),
                            )
                          : Column(
                              children: <Widget>[
                                for (int i = 0; i < rows.length; i++)
                                  IncidentRow(
                                    incident: rows[i],
                                    showDivider: i != rows.length - 1,
                                    onTap: () => IncidentDetailScreen.open(
                                      context,
                                      rows[i].id,
                                    ),
                                  ),
                              ],
                            ),
                    )
                  else
                    TerraCard(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                      child: log.isEmpty
                          ?  Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: EmptyState(
                                icon: Icons.receipt_long_outlined,
                                title: tr('No updates yet'),
                                message: tr('Acknowledgements, assignments and '
                                    'status changes appear here.'),
                              ),
                            )
                          : Column(
                              children: <Widget>[
                                for (int i = 0; i < log.length; i++)
                                  _LogRow(
                                    entry: log[i],
                                    showDivider: i != log.length - 1,
                                  ),
                              ],
                            ),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    tr('${center.syncDetail} Changes are saved on this device '
                    'immediately and mirrored to the server when it is reachable.'),
                    style: AppText.micro.copyWith(
                      fontSize: 8.8,
                      color: AppColors.textMuted,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _customLabel() {
    final DateTime? from = _from;
    final DateTime? to = _to;
    if (from == null || to == null) {
      return tr('Custom');
    }
    return tr('${_shortDate(from)} - ${_shortDate(to)}');
  }

  static String _shortDate(DateTime date) {
    return tr('${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}');
  }

  Widget _filterRow<T>({
    required String label,
    required List<T> all,
    required T? selected,
    required String Function(T value) labelOf,
    required ValueChanged<T?> onSelected,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 58,
              child: MonoText(
                label.toUpperCase(),
                size: 7.5,
                color: AppColors.textMuted,
                letterSpacing: 0.6,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 5),
              child: TerraChip(
                label: tr('All'),
                selected: selected == null,
                onTap: () => onSelected(null),
              ),
            ),
            for (final T value in all)
              Padding(
                padding: const EdgeInsets.only(right: 5),
                child: TerraChip(
                  label: labelOf(value),
                  selected: selected == value,
                  onTap: () => onSelected(value),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LogEntry {
  const _LogEntry({required this.incident, required this.update});

  final AlertEvent incident;
  final IncidentUpdate update;
}

class _LogRow extends StatelessWidget {
  const _LogRow({required this.entry, required this.showDivider});

  final _LogEntry entry;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final IncidentUpdate update = entry.update;
    final Color tone = update.status == null
        ? AppColors.textMuted
        : incidentStatusColor(update.status!);

    final Widget row = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => IncidentDetailScreen.open(context, entry.incident.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              IconTile(
                Icons.timeline,
                size: 30,
                iconSize: 14,
                color: tone,
                background: AppColors.surfaceHigh,
                radius: 8,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        MonoText(
                          entry.incident.id,
                          size: 8,
                          color: AppColors.textMuted,
                          letterSpacing: 0.5,
                        ),
                        Text(
                          tr(update.action),
                          style: AppText.bodyBright.copyWith(fontSize: 11.5),
                        ),
                      ],
                    ),
                    if (update.detail.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        tr(update.detail),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.micro.copyWith(
                          fontSize: 9.5,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 3),
                    Text(
                      tr('${update.timeLabel} - ${update.actorLabel}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.micro.copyWith(
                        fontSize: 8.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right,
                size: 16,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );

    if (!showDivider) {
      return row;
    }
    return Column(
      children: <Widget>[
        row,
        Divider(height: 1, color: AppColors.border),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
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
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.lime : AppColors.surfaceHigh,
            borderRadius: shape,
            border: Border.all(
              color: selected ? AppColors.lime : AppColors.border,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: AppText.button.copyWith(
                fontSize: 10.5,
                color: selected ? AppColors.limeInk : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
