import 'package:flutter/material.dart';

import '../models.dart';
import '../security_center.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/common.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// MAINTENANCE MANAGEMENT
/// ---------------------------------------------------------------------------
/// The full request workflow on top of the camera fault reports:
///
///   pending -> in progress -> completed
///
/// Each request carries the camera, the fault type (problem, connection
/// failure, frozen frame, damaged camera), the reporter, the creation
/// timestamp, the technician and their notes. Completed requests stay in the
/// same list as history and can be reopened by an admin/operator from the
/// detail sheet.
///
/// All records are demo state held in memory; nothing is sent to a backend.
/// ---------------------------------------------------------------------------
class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  final TextEditingController _search = TextEditingController();

  String _query = '';
  MaintenanceStatus? _status;
  MaintenanceType? _type;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<MaintenanceRequest> _filter(List<MaintenanceRequest> source) {
    final String query = _query.trim().toLowerCase();
    final List<MaintenanceRequest> result = <MaintenanceRequest>[];

    for (final MaintenanceRequest request in source) {
      if (_status != null && request.status != _status) {
        continue;
      }
      if (_type != null && request.type != _type) {
        continue;
      }
      if (query.isNotEmpty) {
        final String haystack = '${request.id} ${request.cameraId} '
                '${tr(request.cameraName)} ${tr(request.description)} '
                '${tr(request.technician)} ${tr(request.technicianNotes)} '
                '${request.typeLabel} ${request.statusLabel} '
                '${request.floorName}'
            .toLowerCase();
        if (!haystack.contains(query)) {
          continue;
        }
      }
      result.add(request);
    }
    return result;
  }

  int _countType(List<MaintenanceRequest> source, MaintenanceType type) {
    int count = 0;
    for (final MaintenanceRequest request in source) {
      if (request.type == type) {
        count++;
      }
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final List<MaintenanceRequest> visible = _filter(center.maintenanceRequests);
    final bool canCreate = center.can(Permission.submitMaintenance);
    final bool hasFilters = _query.trim().isNotEmpty ||
        _status != null ||
        _type != null;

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
                          'CAMERA MAINTENANCE',
                          size: 8,
                          color: AppColors.lime,
                          letterSpacing: 1,
                        ),
                        const SizedBox(height: 3),
                        Text(tr('Maintenance'), style: AppText.h3.copyWith(fontSize: 16)),
                      ],
                    ),
                  ),
                  if (canCreate)
                    LimeButton(
                      label: tr('New request'),
                      icon: Icons.add,
                      expanded: false,
                      height: 34,
                      fontSize: 10.5,
                      onTap: () => showMaintenanceRequestSheet(context),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 26),
                children: <Widget>[
                  TerraCard(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _MiniStat(
                            label: tr('Pending'),
                            value: '${center.countMaintenanceStatus(MaintenanceStatus.pending)}',
                            color: AppColors.warning,
                          ),
                        ),
                        Expanded(
                          child: _MiniStat(
                            label: tr('In progress'),
                            value: '${center.countMaintenanceStatus(MaintenanceStatus.inProgress)}',
                            color: AppColors.info,
                          ),
                        ),
                        Expanded(
                          child: _MiniStat(
                            label: tr('Completed'),
                            value: '${center.countMaintenanceStatus(MaintenanceStatus.completed)}',
                            color: AppColors.online,
                          ),
                        ),
                        Expanded(
                          child: _MiniStat(
                            label: tr('Open cameras'),
                            value: '${center.attentionCount}',
                            color: AppColors.attention,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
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
                      hint: tr('Search request, camera, fault or technician'),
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
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: TerraChip(
                            label: tr('All requests'),
                            selected: _status == null,
                            count: center.maintenanceRequests.length,
                            onTap: () => setState(() {
                              _status = null;
                            }),
                          ),
                        ),
                        for (final MaintenanceStatus status
                            in MaintenanceStatus.values)
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: TerraChip(
                              label: maintenanceStatusName(status),
                              selected: _status == status,
                              count: center.countMaintenanceStatus(status),
                              onTap: () => setState(() {
                                _status = status;
                              }),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: TerraChip(
                            label: tr('Any fault'),
                            selected: _type == null,
                            onTap: () => setState(() {
                              _type = null;
                            }),
                          ),
                        ),
                        for (final MaintenanceType type in MaintenanceType.values)
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: TerraChip(
                              label: maintenanceTypeName(type),
                              selected: _type == type,
                              count: _countType(center.maintenanceRequests, type),
                              onTap: () => setState(() {
                                _type = type;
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
                          tr('${visible.length} request${visible.length == 1 ? '' : 's'}'
                          '${_status == MaintenanceStatus.completed ? ' in history' : ''}'),
                          style: AppText.micro.copyWith(
                            fontSize: 9.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      if (hasFilters)
                        InkWell(
                          onTap: () {
                            _search.clear();
                            setState(() {
                              _query = '';
                              _status = null;
                              _type = null;
                            });
                          },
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
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (visible.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 30),
                      child: EmptyState(
                        icon: Icons.build_outlined,
                        title: tr('No requests'),
                        message: tr('Nothing matches this filter. New requests '
                            'appear here the moment they are created.'),
                        actionLabel: tr('Clear filters'),
                        onAction: () {
                          _search.clear();
                          setState(() {
                            _query = '';
                            _status = null;
                            _type = null;
                          });
                        },
                      ),
                    )
                  else
                    for (final MaintenanceRequest request in visible)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _RequestCard(
                          request: request,
                          onTap: () => showMaintenanceDetailSheet(
                            context,
                            request.id,
                          ),
                        ),
                      ),
                  const SizedBox(height: 8),
                   DemoFooter(
                    text: tr('Maintenance records are demo state. Technician notes '
                        'and status changes are kept for this session only.'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// PIECES
// ---------------------------------------------------------------------------

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: MonoText(
            label,
            size: 7.2,
            color: AppColors.textMuted,
            letterSpacing: 0.4,
            maxLines: 1,
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            value,
            style: AppText.h2.copyWith(fontSize: 17, color: color),
          ),
        ),
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request, required this.onTap});

  final MaintenanceRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color statusTone = maintenanceStatusColor(request.status);
    final Color typeTone = maintenanceTypeColor(request.type);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  width: 3,
                decoration: BoxDecoration(
                  color: statusTone,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(14),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 11, 11, 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          IconTile(
                            maintenanceTypeIcon(request.type),
                            size: 32,
                            iconSize: 15,
                            color: typeTone,
                            background: AppColors.surfaceHigh,
                            radius: 9,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    MonoText(
                                      request.id,
                                      size: 8,
                                      color: AppColors.textMuted,
                                      letterSpacing: 0.5,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        tr('${request.cameraId} ${request.cameraName}'),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppText.cardTitle.copyWith(
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  tr(request.description),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.small.copyWith(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 7),
                          TerraPill(
                            label: request.statusLabel,
                            color: statusTone,
                            background: AppColors.surfaceHigh,
                            size: 7,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          TerraPill(
                            label: request.typeLabel,
                            color: typeTone,
                            background: AppColors.surfaceHigh,
                            size: 7,
                          ),
                          MonoText(
                            'Created ${request.createdLabel}',
                            size: 7.5,
                            color: AppColors.textMuted,
                            letterSpacing: 0.2,
                          ),
                          MonoText(
                            request.technician.isEmpty
                                ? tr('Unassigned')
                                : tr('Tech ${request.technician}'),
                            size: 7.5,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.2,
                          ),
                        ],
                      ),
                      if (request.technicianNotes.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceHigh,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(
                                Icons.build_outlined,
                                size: 11,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  tr(request.technicianNotes),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.micro.copyWith(
                                    fontSize: 9,
                                    color: AppColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}
