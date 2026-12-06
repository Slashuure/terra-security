import 'package:flutter/material.dart';

import '../emergency.dart';
import '../models.dart';
import '../security_center.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/snapshot.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// INCIDENT DETAIL PAGE
/// ---------------------------------------------------------------------------
/// The complete record for one emergency, opened from the Emergency Center:
/// id, type, severity, camera, location, timestamps, description, assigned
/// member, current status, evidence and the response timeline.
///
/// The timeline is built from real stamps on the record (detected, acknowledged,
/// last status change, resolved). Nothing here is a placeholder - and the page
/// says plainly when an image or an acknowledgement does not exist yet.
/// ---------------------------------------------------------------------------
class IncidentDetailScreen extends StatelessWidget {
  const IncidentDetailScreen({super.key, required this.incidentId});

  final String incidentId;

  /// Single entry point so every caller pushes the same page the same way.
  static Future<void> open(BuildContext context, String incidentId) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext routeContext) =>
            IncidentDetailScreen(incidentId: incidentId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final AlertEvent? incident = center.incidentById(incidentId);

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
                          'INCIDENT RECORD',
                          size: 8,
                          color: AppColors.lime,
                          letterSpacing: 1,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          incident == null ? tr('Not found') : incident.id,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.h3.copyWith(fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                  if (incident != null)
                    TerraPill(
                      label: incidentStatusLabel(incident.status),
                      color: incidentStatusColor(incident.status),
                      background: AppColors.surfaceHigh,
                      size: 8,
                    ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                child: incident == null
                    ?  Padding(
                        padding: EdgeInsets.symmetric(vertical: 30),
                        child: EmptyState(
                          icon: Icons.report_gmailerrorred_outlined,
                          title: tr('Incident not found'),
                          message: tr('It may have been removed from the log.'),
                        ),
                      )
                    : _IncidentDetailBody(incident: incident, center: center),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IncidentDetailBody extends StatelessWidget {
  const _IncidentDetailBody({required this.incident, required this.center});

  final AlertEvent incident;
  final SecurityCenter center;

  @override
  Widget build(BuildContext context) {
    final bool canHandle = center.can(Permission.handleAlerts);
    final Camera? camera = center.cameraById(incident.cameraId);
    final Operator? assignee = _operatorFor(center, incident.assignedTo);
    final Color categoryColor = incidentCategoryColor(incident.emergencyCategory);
    final List<_TimelineEntry> timeline = _timeline(incident);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // ---------------------------------------------------------------
        // Summary
        // ---------------------------------------------------------------
        TerraCard(
          padding: const EdgeInsets.all(13),
          borderColor: categoryColor.withAlpha(70),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[categoryColor.withAlpha(20), AppColors.surface],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  IconTile(
                    incidentCategoryIcon(incident.emergencyCategory),
                    size: 40,
                    iconSize: 19,
                    color: categoryColor,
                    background: AppColors.surfaceHigh,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          tr('${incident.emergencyCategoryLabel} emergency'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.h3.copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr('${incident.cameraId} - ${incident.locationLabel}'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.micro.copyWith(
                            fontSize: 9.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  TerraPill(
                    label: severityLabel(incident.severity),
                    color: severityColor(incident.severity),
                    background: AppColors.surfaceHigh,
                    size: 7.5,
                  ),
                  TerraPill(
                    label: incidentStatusLabel(incident.status),
                    color: incidentStatusColor(incident.status),
                    background: AppColors.surfaceHigh,
                    size: 7.5,
                  ),
                  TerraPill(
                    label: alertKindLabel(incident.kind),
                    color: AppColors.textSecondary,
                    background: AppColors.surfaceHigh,
                    size: 7.5,
                  ),
                  TerraPill(
                    label: incident.ageLabel,
                    color: AppColors.textSecondary,
                    background: AppColors.surfaceHigh,
                    size: 7.5,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ---------------------------------------------------------------
        // Facts
        // ---------------------------------------------------------------
         _SectionLabel(tr('Incident details')),
        const SizedBox(height: 7),
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            const double gap = 8;
            final bool wide = constraints.maxWidth >= 560;
            final double width =
                wide ? (constraints.maxWidth - gap) / 2 : constraints.maxWidth;

            final List<Widget> tiles = <Widget>[
              _DetailTile(label: tr('Incident ID'), value: incident.id),
              _DetailTile(
                label: tr('Type'),
                value: incident.emergencyCategoryLabel,
              ),
              _DetailTile(
                label: tr('Severity'),
                value: severityLabel(incident.severity),
              ),
              _DetailTile(
                label: tr('Status'),
                value: incidentStatusLabel(incident.status),
              ),
              _DetailTile(
                label: tr('Camera ID'),
                value: incident.cameraName.isEmpty
                    ? incident.cameraId
                    : tr('${incident.cameraId} - ${incident.cameraName}'),
              ),
              _DetailTile(label: tr('Location'), value: incident.locationLabel),
              _DetailTile(
                label: tr('Date and time'),
                value: incident.timestampLabel,
              ),
              _DetailTile(
                label: tr('Assigned member'),
                value: assignee == null
                    ? tr('Unassigned')
                    : tr('${assignee.initials} - ${assignee.name}'),
              ),
              _DetailTile(
                label: tr('Response time'),
                value: incident.responseDuration == null
                    ? tr('Awaiting response')
                    : durationLabel(incident.responseDuration!),
              ),
              _DetailTile(
                label: tr('Resolved at'),
                value: incident.resolvedAt == null
                    ? tr('Still active')
                    : dateTimeLabel(incident.resolvedAt!),
              ),
            ];

            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: <Widget>[
                for (final Widget tile in tiles)
                  SizedBox(width: width, child: tile),
              ],
            );
          },
        ),
        const SizedBox(height: 14),

        // ---------------------------------------------------------------
        // Description
        // ---------------------------------------------------------------
         _SectionLabel(tr('Description')),
        const SizedBox(height: 7),
        TerraCard(
          padding: const EdgeInsets.all(12),
          child: Text(
            incident.message.isEmpty
                ? tr('No description was recorded for this incident.')
                : tr(incident.message),
            style: AppText.small.copyWith(
              color: incident.message.isEmpty
                  ? AppColors.textMuted
                  : AppColors.textPrimary,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 14),

        // ---------------------------------------------------------------
        // Evidence
        // ---------------------------------------------------------------
         _SectionLabel(tr('Evidence')),
        const SizedBox(height: 7),
        TerraCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (camera == null)
                 EmptyState(
                  icon: Icons.image_not_supported_outlined,
                  title: tr('No evidence image'),
                  message: tr('The camera on this record is not in the registry, '
                      'so no still can be shown.'),
                )
              else ...<Widget>[
                CameraSnapshot(camera: camera, height: 160, radius: 10),
                const SizedBox(height: 9),
                Row(
                  children: <Widget>[
                    Icon(Icons.info_outline, size: 12, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        tr('Latest still from ${camera.id}, captured '
                        '${camera.ageLabel}. This is the camera reference '
                        'frame, not the recorded incident image.'),
                        style: AppText.micro.copyWith(
                          fontSize: 9,
                          color: AppColors.textMuted,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                GhostButton(
                  label: tr('Open camera record'),
                  icon: Icons.open_in_full,
                  height: 36,
                  fontSize: 11,
                  expanded: false,
                  onTap: () => showCameraDetailSheet(context, camera.id),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                tr('Incident images are stored by the backend evidence endpoint. '
                'Until it is connected, no file is attached to this record.'),
                style: AppText.micro.copyWith(
                  fontSize: 9,
                  color: AppColors.textMuted,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ---------------------------------------------------------------
        // Timeline
        // ---------------------------------------------------------------
         _SectionLabel(tr('Response timeline')),
        const SizedBox(height: 7),
        TerraCard(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < timeline.length; i++)
                _TimelineRow(
                  entry: timeline[i],
                  last: i == timeline.length - 1,
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ---------------------------------------------------------------
        // Resolution notes
        // ---------------------------------------------------------------
         _SectionLabel(tr('Resolution notes')),
        const SizedBox(height: 7),
        TerraCard(
          padding: const EdgeInsets.all(12),
          child: Text(
            incident.resolutionNotes.isEmpty
                ? tr('Nothing recorded yet.')
                : tr(incident.resolutionNotes),
            style: AppText.small.copyWith(
              color: incident.resolutionNotes.isEmpty
                  ? AppColors.textMuted
                  : AppColors.textPrimary,
              height: 1.45,
            ),
          ),
        ),
        const SizedBox(height: 14),

        // ---------------------------------------------------------------
        // Actions
        // ---------------------------------------------------------------
        if (!canHandle) ...<Widget>[
           _SectionLabel(tr('Actions')),
          const SizedBox(height: 7),
          TerraCard(
            padding: const EdgeInsets.all(12),
            child: Text(
              tr('Read-only role. Acknowledging, assigning, moving to in progress '
              'and resolving need a Security Operator or Admin.'),
              style: AppText.micro.copyWith(
                fontSize: 9.5,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ),
        ] else ...<Widget>[
           _SectionLabel(tr('Actions')),
          const SizedBox(height: 7),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              if (incident.isNew)
                LimeButton(
                  label: tr('Acknowledge'),
                  icon: Icons.visibility_outlined,
                  expanded: false,
                  height: 40,
                  fontSize: 11.5,
                  onTap: () => _transition(
                    context,
                    IncidentStatus.acknowledged,
                    '${incident.id} acknowledged.',
                  ),
                ),
              if (!incident.isResolved && !incident.isInProgress)
                GhostButton(
                  label: tr('Mark in progress'),
                  icon: Icons.local_fire_department_outlined,
                  expanded: false,
                  height: 40,
                  fontSize: 11.5,
                  onTap: () => _transition(
                    context,
                    IncidentStatus.inProgress,
                    '${incident.id} is in progress.',
                  ),
                ),
              if (!incident.isResolved)
                GhostButton(
                  label: tr('Assign member'),
                  icon: Icons.person_add_alt_1_outlined,
                  expanded: false,
                  height: 40,
                  fontSize: 11.5,
                  onTap: () => showAssignIncidentSheet(context, incident.id),
                ),
              if (!incident.isResolved)
                LimeButton(
                  label: tr('Resolve'),
                  icon: Icons.task_alt,
                  expanded: false,
                  height: 40,
                  fontSize: 11.5,
                  onTap: () => showResolveIncidentSheet(context, incident.id),
                ),
              if (incident.isResolved)
                GhostButton(
                  label: tr('Reopen'),
                  icon: Icons.refresh,
                  expanded: false,
                  height: 40,
                  fontSize: 11.5,
                  onTap: () => _transition(
                    context,
                    IncidentStatus.open,
                    '${incident.id} reopened.',
                  ),
                ),
              if (incident.needsEmergencyCall && !incident.isResolved)
                GhostButton(
                  label: tr('Call emergency line'),
                  icon: Icons.phone_in_talk_outlined,
                  expanded: false,
                  height: 40,
                  fontSize: 11.5,
                  tint: AppColors.danger,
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
        const SizedBox(height: 12),
        Text(
          tr('Workflow changes are saved on this device and survive a reload. '
          'Shared multi-device storage is provided by the prepared backend API.'),
          style: AppText.micro.copyWith(color: AppColors.textMuted, height: 1.5),
        ),
      ],
    );
  }

  /// One status transition, with a toast that says what actually happened.
  void _transition(
    BuildContext context,
    IncidentStatus status,
    String successMessage,
  ) {
    final bool ok = center.updateIncidentStatus(incident.id, status);
    showToast(
      context,
      ok ? successMessage : tr('That incident is already ${incidentStatusLabel(status).toLowerCase()}.'),
      tone: ok ? ToastTone.success : ToastTone.info,
    );
  }
}

// ---------------------------------------------------------------------------
// PIECES
// ---------------------------------------------------------------------------

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return MonoText(
      text.toUpperCase(),
      size: 8,
      color: AppColors.textMuted,
      letterSpacing: 0.8,
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          MonoText(
            label,
            size: 7.5,
            color: AppColors.textMuted,
            letterSpacing: 0.6,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.bodyBright.copyWith(fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _TimelineEntry {
  const _TimelineEntry({
    required this.label,
    required this.time,
    required this.detail,
    required this.color,
    required this.icon,
    this.pending = false,
  });

  final String label;
  final DateTime? time;
  final String detail;
  final Color color;
  final IconData icon;

  /// True for a step that has not happened yet, so the timeline is honest
  /// about what is still outstanding.
  final bool pending;
}

/// The full response timeline.
///
/// New records carry their own append-only [IncidentUpdate] history, so every
/// acknowledgement, assignment, status change and resolution appears exactly
/// as it happened, with who did it. Records saved before that history existed
/// fall back to the four workflow stamps, and a step that has not happened is
/// still shown as pending rather than invented.
List<_TimelineEntry> _timeline(AlertEvent incident) {
  if (incident.history.isNotEmpty) {
    final List<_TimelineEntry> entries = <_TimelineEntry>[
      for (final IncidentUpdate update in incident.history)
        _TimelineEntry(
          label: tr(update.action),
          time: update.time,
          detail: update.detail.isEmpty
              ? tr('Recorded by ${update.actorLabel}.')
              : tr(update.detail),
          color: update.status == null
              ? AppColors.textSecondary
              : incidentStatusColor(update.status!),
          icon: _updateIcon(update.action),
        ),
    ];
    if (!incident.isResolved) {
      entries.add(
        _TimelineEntry(
          label: tr('Resolved'),
          time: null,
          detail: tr('Incident is still active.'),
          color: AppColors.online,
          icon: Icons.check_circle_outline,
          pending: true,
        ),
      );
    }
    return entries;
  }

  final DateTime? resolvedAt = incident.resolvedAt;
  final DateTime? acknowledgedAt = incident.acknowledgedAt;
  final bool inProgress = incident.isInProgress || incident.isResolved;

  return <_TimelineEntry>[
    _TimelineEntry(
      label: tr('Detected'),
      time: incident.time,
      detail: tr('${incident.cameraId} raised a '
          '${alertKindLabel(incident.kind).toLowerCase()} alert.'),
      color: AppColors.danger,
      icon: Icons.sensors,
    ),
    _TimelineEntry(
      label: tr('Acknowledged'),
      time: acknowledgedAt,
      detail: acknowledgedAt == null
          ? tr('Waiting for an operator to acknowledge.')
          : (incident.assignedTo.isEmpty
              ? tr('Seen by the control room.')
              : tr('Accepted by ${incident.assignedTo}.')),
      color: AppColors.warning,
      icon: Icons.visibility_outlined,
      pending: acknowledgedAt == null,
    ),
    _TimelineEntry(
      label: tr('In progress'),
      time: incident.isInProgress
          ? incident.updatedAt
          : (incident.isResolved ? resolvedAt : null),
      detail: incident.isInProgress
          ? tr('Security team is responding on site.')
          : (incident.isResolved
              ? tr('Handled without a separate in-progress step.')
              : tr('Not started yet.')),
      color: AppColors.attention,
      icon: Icons.local_fire_department_outlined,
      pending: !inProgress,
    ),
    _TimelineEntry(
      label: tr('Resolved'),
      time: resolvedAt,
      detail: resolvedAt == null
          ? tr('Incident is still active.')
          : (incident.resolutionNotes.isEmpty
              ? tr('Closed by an operator.')
              : tr(incident.resolutionNotes)),
      color: AppColors.online,
      icon: Icons.check_circle_outline,
      pending: resolvedAt == null,
    ),
  ];
}

IconData _updateIcon(String action) {
  final String value = action.toLowerCase();
  if (value.contains('detect')) {
    return Icons.sensors;
  }
  if (value.contains('acknowledg')) {
    return Icons.visibility_outlined;
  }
  if (value.contains('assign')) {
    return Icons.person_add_alt_1_outlined;
  }
  if (value.contains('resolv')) {
    return Icons.check_circle_outline;
  }
  if (value.contains('reopen')) {
    return Icons.refresh;
  }
  if (value.contains('progress')) {
    return Icons.local_fire_department_outlined;
  }
  return Icons.timeline;
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.entry, required this.last});

  final _TimelineEntry entry;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final Color tone = entry.pending ? AppColors.textMuted : entry.color;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Column(
            children: <Widget>[
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tone.withAlpha(28),
                  shape: BoxShape.circle,
                  border: Border.all(color: tone.withAlpha(90)),
                ),
                child: Icon(
                  entry.pending ? Icons.more_horiz : entry.icon,
                  size: 11,
                  color: tone,
                ),
              ),
              if (!last)
                Expanded(
                  child: Container(width: 1, color: AppColors.border),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 6 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          entry.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.bodyBright.copyWith(fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        entry.time == null
                            ? tr('pending')
                            : shortClockLabel(entry.time!),
                        style: AppText.mono(
                          size: 8.5,
                          color: AppColors.textMuted,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tr(entry.detail),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.micro.copyWith(
                      fontSize: 9.5,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Operator? _operatorFor(SecurityCenter center, String initials) {
  if (initials.isEmpty) {
    return null;
  }
  for (final Operator operator in center.operators) {
    if (operator.initials == initials) {
      return operator;
    }
  }
  return null;
}
