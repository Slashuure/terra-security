import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Clipboard - part of Flutter, not a package

import 'emergency.dart';
import 'models.dart';
import 'security_center.dart';
import 'theme.dart';
import 'widgets/common.dart';
import 'widgets/snapshot.dart';

import 'i18n.dart';
/// ---------------------------------------------------------------------------
/// BOTTOM SHEETS
/// ---------------------------------------------------------------------------
/// Every pop-up panel in the app lives here: alerts, activity, camera detail,
/// the emergency call flow, "send update", "report issue", "call for assist"
/// and the site switcher.
///
/// They all share `_showSheet`, so they get the same rounded sheet, handle,
/// title row and scrolling behaviour - which is what keeps the design
/// consistent across the three original mock screens.
/// ---------------------------------------------------------------------------

/// One reusable sheet shell.
///
/// `body` receives a context that is *inside* the sheet, so `SecurityScope.of`
/// works there. The body is wrapped in an AnimatedBuilder on the
/// [SecurityCenter], so ticking timers and acknowledgements update the open
/// sheet immediately.
Future<void> _showSheet(
  BuildContext context, {
  required String title,
  String? subtitle,
  String? eyebrow,
  required WidgetBuilder body,
  double maxHeight = 0.88,
}) async {
  final SecurityCenter center = SecurityScope.of(context);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    barrierLabel: tr('Close dialog'),
    constraints: const BoxConstraints(maxWidth: 620),
    builder: (BuildContext sheetContext) {
      return Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * maxHeight,
        ),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: AppColors.borderStrong)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(height: 8),
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (eyebrow != null) ...<Widget>[
                            MonoText(eyebrow, size: 8.5, color: AppColors.lime),
                            const SizedBox(height: 5),
                          ],
                          Text(title, style: AppText.h3.copyWith(fontSize: 16.5)),
                          if (subtitle != null) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: AppText.small.copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      tooltip: tr('Close'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: AnimatedBuilder(
                  animation: center,
                  builder: (BuildContext innerContext, Widget? ignored) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                      child: body(innerContext),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// A small two-line label/value block used on the camera detail sheet.
class _MetaTile extends StatelessWidget {
  const _MetaTile({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          MonoText(label, size: 7.5, color: AppColors.textMuted, letterSpacing: 0.7),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.bodyBright.copyWith(fontSize: 12, color: color),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SITE SWITCHER
// ---------------------------------------------------------------------------

Future<void> showSiteSwitchSheet(BuildContext context) {
  final List<String> sites = <String>[
    tr('Riverside Tower'),
    tr('Harbour Point'),
    tr('North Gate Depot'),
  ];

  return _showSheet(
    context,
    eyebrow: tr('Sites'),
    title: tr('Switch site'),
    subtitle: tr('Demo data is the same for every site.'),
    maxHeight: 0.6,
    body: (BuildContext sheetContext) {
      return Column(
        children: <Widget>[
          for (int i = 0; i < sites.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TerraCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  showToast(context, tr('${sites[i]} selected (demo).'));
                },
                child: Row(
                  children: <Widget>[
                    IconTile(
                      i == 0 ? Icons.apartment_outlined : Icons.domain_outlined,
                      size: 32,
                      iconSize: 15,
                    ),
                    const SizedBox(width: 11),
                    Expanded(child: Text(sites[i], style: AppText.cardTitle)),
                    MonoText(
                      i == 0 ? tr('Active') : tr('Idle'),
                      size: 8,
                      color: i == 0 ? AppColors.lime : AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

// ---------------------------------------------------------------------------
// ALERTS
// ---------------------------------------------------------------------------

Future<void> showAlertsSheet(BuildContext context) {
  final SecurityCenter center = SecurityScope.of(context);
  final int open = center.activeAlertCount;
  final bool canHandle = center.can(Permission.handleAlerts);

  return _showSheet(
    context,
    eyebrow: tr('Alert log'),
    title: open == 0
        ? tr('No open alerts')
        : '$open ${open == 1 ? tr('open alert') : tr('open alerts')}',
    subtitle: tr('Everything the cameras detected, newest first.'),
    body: (BuildContext sheetContext) {
      final List<AlertEvent> alerts = center.alerts;

      if (alerts.isEmpty) {
        return  Padding(
          padding: EdgeInsets.symmetric(vertical: 26),
          child: EmptyState(
            icon: Icons.check_circle_outline,
            title: tr('Nothing to review'),
            message: tr('Your site has no alerts right now.'),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < alerts.length; i++)
            AlertRow(
              alert: alerts[i],
              showDivider: i != alerts.length - 1,
              onAcknowledge:
                  canHandle && alerts[i].status == IncidentStatus.open
                      ? () => center.acknowledgeIncident(alerts[i].id)
                      : null,
              onResolve: canHandle && !alerts[i].isResolved
                  ? () => showResolveIncidentSheet(context, alerts[i].id)
                  : null,
              onOpen: () => showIncidentDetailSheet(context, alerts[i].id),
              onCall: canHandle &&
                      alerts[i].needsEmergencyCall &&
                      !alerts[i].isResolved
                  ? () {
                      final EmergencyType type = alerts[i].emergency!;
                      showEmergencyCallSheet(
                        context,
                        type: type,
                        cameraName: alerts[i].cameraName,
                        reason: EmergencyService.reasonFor(alerts[i]),
                      );
                    }
                  : null,
            ),
          const SizedBox(height: 14),
          if (open > 0 && canHandle)
            GhostButton(
              label: tr('Acknowledge all'),
              icon: Icons.done_all,
              onTap: () {
                center.acknowledgeAll();
                showToast(context, tr('All alerts acknowledged.'), tone: ToastTone.success);
              },
            ),
        ],
      );
    },
  );
}

// ---------------------------------------------------------------------------
// ACTIVITY
// ---------------------------------------------------------------------------

Future<void> showActivitySheet(BuildContext context) {
  final SecurityCenter center = SecurityScope.of(context);

  return _showSheet(
    context,
    eyebrow: tr('Shift log'),
    title: tr('Recent activity'),
    subtitle: tr('Newest first. Updates every time you take an action.'),
    body: (BuildContext sheetContext) {
      final List<ActivityEntry> entries = center.activity;
      return Column(
        children: <Widget>[
          for (int i = 0; i < entries.length; i++)
            ActivityRow(entry: entries[i], showDivider: i != entries.length - 1),
        ],
      );
    },
  );
}

// ---------------------------------------------------------------------------
// CAMERA DETAIL
// ---------------------------------------------------------------------------

Future<void> showCameraDetailSheet(BuildContext context, String cameraId) {
  return _showSheet(
    context,
    eyebrow: tr('Camera inspector'),
    title: tr('Last captured frame'),
    subtitle: tr('Stills only - nothing here is a live stream.'),
    maxHeight: 0.92,
    body: (BuildContext sheetContext) {
      final SecurityCenter center = SecurityScope.of(sheetContext);
      final Camera? maybeCamera = center.cameraById(cameraId);

      if (maybeCamera == null) {
        return  Padding(
          padding: EdgeInsets.symmetric(vertical: 26),
          child: EmptyState(
            icon: Icons.videocam_off_outlined,
            title: tr('Camera not found'),
            message: tr('It may have been removed from the site.'),
          ),
        );
      }

      final Camera camera = maybeCamera;
      final SiteSection? section = center.sectionFor(camera);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // The promise the whole feature rests on: this is a still, not a feed.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.photo_camera_outlined,
                  size: 13,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    tr('Static snapshot - not live video. This is the newest frame '
                    'the camera uploaded.'),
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
          const SizedBox(height: 9),
          CameraSnapshot(camera: camera, radius: 14),
          const SizedBox(height: 12),

          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      tr(camera.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.cardTitle.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 3),
                    MonoText(
                      camera.id,
                      size: 9,
                      color: AppColors.textMuted,
                      letterSpacing: 0.7,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TerraPill(
                label: cameraStatusLabel(camera.status),
                color: cameraStatusColor(camera.status),
                background: AppColors.surfaceHigh,
                size: 8,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _MetaTile(
                  label: tr('Building location'),
                  value: section == null ? tr(camera.zone) : tr(section.name),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetaTile(label: tr('Floor'), value: camera.floorName),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: _MetaTile(
                  label: tr('Last image'),
                  value: camera.ageLabel,
                  color: camera.freshness == CameraFreshness.fresh
                      ? AppColors.online
                      : AppColors.warning,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetaTile(
                  label: tr('Timestamp'),
                  value: clockLabel(camera.lastCapture),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: _MetaTile(label: tr('Resolution'), value: camera.resolution),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetaTile(
                  label: tr('Link'),
                  value: '${camera.signal}/4 bars',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Health + maintenance
          TerraCard(
            padding: const EdgeInsets.all(11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: MonoText(
                        'Camera health',
                        size: 8,
                        color: AppColors.textMuted,
                        letterSpacing: 0.7,
                      ),
                    ),
                    Text(
                      tr('${camera.health}%'),
                      style: AppText.bodyBright.copyWith(
                        fontSize: 13,
                        color: healthColor(camera.health),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: camera.health / 100,
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: healthColor(camera.health),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.build_outlined,
                      size: 12,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        camera.maintenanceLabel,
                        style: AppText.micro.copyWith(
                          fontSize: 9.5,
                          color: camera.flagged ||
                                  camera.status != CameraStatus.online
                              ? AppColors.warning
                              : AppColors.textMuted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: LimeButton(
                  label: tr('Refresh frame'),
                  icon: Icons.refresh,
                  onTap: camera.status == CameraStatus.online
                      ? () {
                          center.refreshSnapshot(camera.id);
                          showToast(context, tr('${camera.id} refreshed.'), tone: ToastTone.success);
                        }
                      : null,
                ),
              ),
              if (center.can(Permission.submitMaintenance)) ...<Widget>[
                const SizedBox(width: 8),
                Expanded(
                  child: GhostButton(
                    label: camera.flagged ? tr('Flagged') : tr('Report'),
                    icon: camera.flagged
                        ? Icons.flag
                        : Icons.outlined_flag,
                    onTap: () =>
                        showReportIssueSheet(context, cameraId: camera.id),
                  ),
                ),
              ],
            ],
          ),
          if (center.can(Permission.manageCameras)) ...<Widget>[
            const SizedBox(height: 8),
            GhostButton(
              label: tr('Edit camera record'),
              icon: Icons.tune,
              onTap: () => showEditCameraSheet(context, camera.id),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            camera.flagged && camera.flagReason.isNotEmpty
                ? tr('Open issue: ${camera.flagReason}')
                : tr('Thumbnails are the newest still from each camera, refreshed '
                    'as the site uploads them.'),
            style: AppText.micro.copyWith(color: AppColors.textMuted, height: 1.5),
          ),
        ],
      );
    },
  );
}

// ---------------------------------------------------------------------------
// EMERGENCY CALL
// ---------------------------------------------------------------------------

/// Confirmation + dialing sheet.
///
/// Always shown before a call: a security app must never dial a public
/// emergency line by accident.
Future<void> showEmergencyCallSheet(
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

  return _showSheet(
    context,
    eyebrow: tr('Emergency line'),
    title: tr('Call ${emergencyLabel(type)}?'),
    subtitle: tr('Confirm the number before you dial.'),
    maxHeight: 0.8,
    body: (BuildContext sheetContext) {
      return _EmergencyCallBody(
        type: type,
        cameraName: cameraName,
        reason: reason,
      );
    },
  );
}

class _EmergencyCallBody extends StatefulWidget {
  const _EmergencyCallBody({
    required this.type,
    this.cameraName,
    this.reason,
  });

  final EmergencyType type;
  final String? cameraName;
  final String? reason;

  @override
  State<_EmergencyCallBody> createState() => _EmergencyCallBodyState();
}

class _EmergencyCallBodyState extends State<_EmergencyCallBody> {
  bool _busy = false;
  bool _copied = false;
  String? _outcome;
  bool _wasLaunched = false;

  Future<void> _call() async {
    if (_busy) {
      return;
    }

    // Read the scope BEFORE the await: using a BuildContext after an async gap
    // is flagged by the analyzer (use_build_context_synchronously).
    final SecurityCenter center = SecurityScope.of(context);
    final EmergencyContact contact =
        EmergencyService.contactFor(center.contacts, widget.type);

    setState(() {
      _busy = true;
    });

    final CallOutcome outcome = await EmergencyService.dial(contact.number);
    center.recordEmergencyCall(contact.type, outcome.number, cameraName: widget.cameraName);

    if (!outcome.launched) {
      // No dialer on this platform: put the number on the clipboard instead so
      // the operator can still make the call from a phone.
      await Clipboard.setData(ClipboardData(text: outcome.number));
      if (!mounted) {
        return;
      }
      setState(() {
        _copied = true;
      });
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _busy = false;
      _outcome = outcome.message;
      _wasLaunched = outcome.launched;
    });
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final EmergencyContact contact =
        EmergencyService.contactFor(center.contacts, widget.type);
    final Color color = emergencyColor(widget.type);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TerraCard(
          padding: const EdgeInsets.all(14),
          color: AppColors.surface,
          borderColor: color.withAlpha(90),
          child: Row(
            children: <Widget>[
              IconTile(
                emergencyIcon(widget.type),
                size: 44,
                iconSize: 21,
                background: color.withAlpha(34),
                color: color,
                radius: 13,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      emergencyServiceName(widget.type),
                      style: AppText.cardTitle.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tr(contact.note),
                      style: AppText.micro.copyWith(color: AppColors.textMuted, height: 1.4),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      contact.number,
                      style: AppText.metric.copyWith(fontSize: 26, height: 1),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (widget.cameraName != null || widget.reason != null) ...<Widget>[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.limeFaint,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.limeEdge.withAlpha(70)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.videocam_outlined, size: 14, color: AppColors.lime),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      MonoText(
                        'Triggered by a camera',
                        size: 8,
                        color: AppColors.lime,
                        letterSpacing: 0.7,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(widget.reason ?? widget.cameraName ?? ''),
                        style: AppText.micro.copyWith(
                          color: AppColors.textPrimary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (_outcome == null) ...<Widget>[
          LimeButton(
            label: _busy ? tr('Opening dialer...') : tr('Call ${contact.number} now'),
            icon: Icons.phone_in_talk_outlined,
            color: color,
            inkColor: Colors.white,
            onTap: _busy ? null : _call,
          ),
          const SizedBox(height: 8),
          GhostButton(
            label: tr('Cancel'),
            onTap: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 12),
          Text(
            tr('Calls are logged in the activity feed. Only use this for a real '
            'emergency - if you are unsure, use "Call for assist" instead.'),
            style: AppText.micro.copyWith(color: AppColors.textMuted, height: 1.5),
          ),
        ] else ...<Widget>[
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  _wasLaunched ? Icons.check_circle_outline : Icons.content_copy_outlined,
                  size: 15,
                  color: _wasLaunched ? AppColors.online : AppColors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _outcome!,
                    style: AppText.micro.copyWith(
                      color: AppColors.textPrimary,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_copied) ...<Widget>[
            const SizedBox(height: 6),
            MonoText(
              'Number copied to clipboard',
              size: 8,
              color: AppColors.textMuted,
            ),
          ],
          const SizedBox(height: 12),
          LimeButton(
            label: tr('Done'),
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// EMERGENCY CONTACTS ("Call for assist" list)
// ---------------------------------------------------------------------------

Future<void> showAssistSheet(BuildContext context) {
  final SecurityCenter center = SecurityScope.of(context);

  return _showSheet(
    context,
    eyebrow: tr('Reach someone'),
    title: tr('Call for assist'),
    subtitle: tr('Pick the line you need. Emergency calls are always confirmed first.'),
    maxHeight: 0.85,
    body: (BuildContext sheetContext) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final EmergencyContact contact in center.contacts)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TerraCard(
                padding: const EdgeInsets.all(12),
                onTap: () => showEmergencyCallSheet(
                  context,
                  type: contact.type,
                  reason: tr('Requested from the dashboard assist panel'),
                ),
                child: Row(
                  children: <Widget>[
                    IconTile(
                      emergencyIcon(contact.type),
                      size: 36,
                      iconSize: 17,
                      color: emergencyColor(contact.type),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            emergencyServiceName(contact.type),
                            style: AppText.cardTitle,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tr(contact.note),
                            style: AppText.micro.copyWith(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    MonoText(
                      contact.number,
                      size: 11,
                      color: AppColors.textPrimary,
                      letterSpacing: 0.5,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          TerraCard(
            padding: const EdgeInsets.all(12),
            onTap: () {
              Navigator.of(sheetContext).pop();
              showSendUpdateSheet(context);
            },
            child: Row(
              children: <Widget>[
                IconTile(
                  Icons.support_agent_outlined,
                  size: 36,
                  iconSize: 17,
                  color: AppColors.lime,
                  background: AppColors.limeFaint,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(tr('Front desk'), style: AppText.cardTitle),
                      const SizedBox(height: 3),
                      Text(
                        tr('Send a note instead of calling'),
                        style: AppText.micro.copyWith(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

// ---------------------------------------------------------------------------
// SEND UPDATE
// ---------------------------------------------------------------------------

Future<void> showSendUpdateSheet(BuildContext context) {
  return _showSheet(
    context,
    eyebrow: tr('Shift note'),
    title: tr('Send an update'),
    subtitle: tr('Everyone on the current shift sees this in the activity feed.'),
    body: (BuildContext sheetContext) {
      return const _SendUpdateBody();
    },
  );
}

class _SendUpdateBody extends StatefulWidget {
  const _SendUpdateBody();

  @override
  State<_SendUpdateBody> createState() => _SendUpdateBodyState();
}

class _SendUpdateBodyState extends State<_SendUpdateBody> {
  final TextEditingController _controller = TextEditingController();
  static List<String> get _templates => <String>[
    tr('All quiet on site.'),
    tr('Lift maintenance in progress.'),
    tr('Crew leaving the parking deck.'),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: _controller,
          maxLines: 4,
          minLines: 3,
          style: AppText.bodyBright,
          cursorColor: AppColors.lime,
          decoration: terraInputDecoration(
            hint: tr('What should the team know?'),
            icon: Icons.edit_note_outlined,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final String template in _templates)
              TerraChip(
                label: template,
                selected: false,
                onTap: () {
                  _controller.text = template;
                  _controller.selection = TextSelection.fromPosition(
                    TextPosition(offset: _controller.text.length),
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
        LimeButton(
          label: tr('Post update'),
          icon: Icons.send_outlined,
          onTap: () {
            final String message = _controller.text.trim();
            if (message.isEmpty) {
              showToast(context, tr('Write something first.'));
              return;
            }
            SecurityScope.of(context).postUpdate(message);
            // Show the toast BEFORE popping: the sheet's context is gone once
            // the route closes, and using it afterwards would throw.
            showToast(context, tr('Update posted to the shift log.'), tone: ToastTone.success);
            Navigator.of(context).pop();
          },
        ),
        const SizedBox(height: 10),
        Text(
          tr('Notes are stored in the demo state only. Wire postUpdate() to your '
          'API to make them real.'),
          style: AppText.micro.copyWith(color: AppColors.textMuted, height: 1.5),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// REPORT ISSUE
// ---------------------------------------------------------------------------

/// Kept as the entry point used by the camera inspector. It now opens the
/// full maintenance request form (type, description, technician, timestamp).
Future<void> showReportIssueSheet(BuildContext context, {String? cameraId}) {
  return showMaintenanceRequestSheet(context, cameraId: cameraId);
}

// ---------------------------------------------------------------------------
// INCIDENT DETAIL
// ---------------------------------------------------------------------------

Future<void> showIncidentDetailSheet(BuildContext context, String incidentId) {
  return _showSheet(
    context,
    eyebrow: tr('Incident record'),
    title: tr('Incident detail'),
    subtitle: tr('Everything the site recorded, and what was done about it.'),
    maxHeight: 0.9,
    body: (BuildContext sheetContext) {
      return _IncidentDetailBody(incidentId: incidentId);
    },
  );
}

class _IncidentDetailBody extends StatelessWidget {
  const _IncidentDetailBody({required this.incidentId});

  final String incidentId;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final AlertEvent? incident = center.incidentById(incidentId);

    if (incident == null) {
      return  Padding(
        padding: EdgeInsets.symmetric(vertical: 26),
        child: EmptyState(
          icon: Icons.report_gmailerrorred_outlined,
          title: tr('Incident not found'),
          message: tr('It may have been removed from the log.'),
        ),
      );
    }

    final Operator? assignee = _operatorFor(center, incident.assignedTo);
    final bool canHandle = center.can(Permission.handleAlerts);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  MonoText(
                    incident.id,
                    size: 9,
                    color: AppColors.lime,
                    letterSpacing: 0.8,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    tr('${incident.categoryLabel} incident'),
                    style: AppText.h3.copyWith(fontSize: 15),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                TerraPill(
                  label: severityLabel(incident.severity),
                  color: severityColor(incident.severity),
                  background: AppColors.surfaceHigh,
                  size: 8,
                ),
                const SizedBox(height: 5),
                TerraPill(
                  label: incidentStatusLabel(incident.status),
                  color: incidentStatusColor(incident.status),
                  background: AppColors.surfaceHigh,
                  size: 8,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        TerraCard(
          padding: const EdgeInsets.all(12),
          child: Text(
            tr(incident.message),
            style: AppText.small.copyWith(
              color: AppColors.textPrimary,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _MetaTile(
                label: tr('Camera'),
                value: tr('${incident.cameraId} ${incident.cameraName}'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetaTile(label: tr('Floor'), value: incident.floorName),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: _MetaTile(label: tr('Location'), value: tr(incident.zone)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetaTile(
                label: tr('Timestamp'),
                value: dateTimeLabel(incident.time),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: _MetaTile(
                label: tr('Assigned operator'),
                value: assignee == null
                    ? tr('Unassigned')
                    : tr('${assignee.initials} - ${assignee.name}'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetaTile(label: tr('Age'), value: incident.ageLabel),
            ),
          ],
        ),
        const SizedBox(height: 12),
        MonoText(
          'Resolution notes',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            incident.resolutionNotes.isEmpty
                ? tr('No resolution notes yet.')
                : tr(incident.resolutionNotes),
            style: AppText.small.copyWith(
              color: incident.resolutionNotes.isEmpty
                  ? AppColors.textMuted
                  : AppColors.textPrimary,
              height: 1.45,
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (canHandle) ...<Widget>[
          MonoText(
            'Assign to',
            size: 8,
            color: AppColors.textMuted,
            letterSpacing: 0.7,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final Operator operator in center.operators)
                TerraChip(
                  label: tr('${operator.initials} - ${operator.name}'),
                  selected: incident.assignedTo == operator.initials,
                  onTap: () {
                    center.assignIncident(incident.id, operator.initials);
                    showToast(
                      context,
                      tr('${incident.id} assigned to ${operator.initials}.'),
                    );
                  },
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        if (!canHandle)
          Text(
            tr('Viewer role: read-only. Acknowledge, resolve, assign and call '
            'actions need a Security Operator or Admin.'),
            style: AppText.micro.copyWith(
              fontSize: 9.5,
              color: AppColors.textMuted,
              height: 1.45,
            ),
          ),
        if (canHandle)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              if (incident.status == IncidentStatus.open)
              LimeButton(
                label: tr('Acknowledge'),
                icon: Icons.visibility_outlined,
                expanded: false,
                height: 40,
                fontSize: 11.5,
                onTap: () {
                  center.acknowledgeIncident(incident.id);
                  showToast(context, tr('${incident.id} acknowledged.'), tone: ToastTone.success);
                },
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
                onTap: () {
                  center.reopenIncident(incident.id);
                  showToast(context, tr('${incident.id} reopened.'), tone: ToastTone.success);
                },
              ),
            if (incident.needsEmergencyCall && !incident.isResolved)
              GhostButton(
                label: tr('Call line'),
                icon: Icons.phone_in_talk_outlined,
                expanded: false,
                height: 40,
                fontSize: 11.5,
                onTap: () => showEmergencyCallSheet(
                  context,
                  type: incident.emergency ?? EmergencyType.police,
                  cameraName: incident.cameraName,
                  reason: EmergencyService.reasonFor(incident),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          tr('Incident records live in the demo state on this device. Connect a '
          'backend to make them permanent.'),
          style: AppText.micro.copyWith(color: AppColors.textMuted, height: 1.5),
        ),
      ],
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

// ---------------------------------------------------------------------------
// RESOLVE INCIDENT
// ---------------------------------------------------------------------------

/// ---------------------------------------------------------------------------
/// ASSIGN INCIDENT
/// ---------------------------------------------------------------------------
/// One tap per team member. The assignment is written to the incident record,
/// so the list, the detail page and the CSV export all read the same value.
/// ---------------------------------------------------------------------------
Future<void> showAssignIncidentSheet(BuildContext context, String incidentId) {
  final SecurityCenter center = SecurityScope.of(context);
  if (!center.can(Permission.handleAlerts)) {
    showToast(context, center.denyMessage(Permission.handleAlerts));
    return Future<void>.value();
  }
  final AlertEvent? incident = center.incidentById(incidentId);
  if (incident == null) {
    showToast(context, tr('That incident is no longer in the log.'));
    return Future<void>.value();
  }

  return _showSheet(
    context,
    eyebrow: tr('Dispatch'),
    title: tr('Assign team member'),
    subtitle: tr('Who is taking ${incident.id}? The assignment is saved with it.'),
    body: (BuildContext sheetContext) {
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setSheetState) {
          final SecurityCenter live = SecurityScope.of(context);
          final AlertEvent? current = live.incidentById(incidentId);
          final String assigned = current == null ? '' : current.assignedTo;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final Operator operator in live.operators)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TerraCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    onTap: () {
                      final bool ok =
                          live.assignIncident(incidentId, operator.initials);
                      if (!ok) {
                        showToast(
                          context,
                          live.denyMessage(Permission.handleAlerts),
                        );
                        return;
                      }
                      showToast(
                        context,
                        tr('${incident.id} assigned to ${operator.name}.'),
                        tone: ToastTone.success,
                      );
                      setSheetState(() {});
                    },
                    borderColor: assigned == operator.initials
                        ? AppColors.lime
                        : AppColors.border,
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 32,
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: assigned == operator.initials
                                ? AppColors.lime
                                : AppColors.surfaceHigh,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: MonoText(
                            operator.initials,
                            size: 9,
                            color: assigned == operator.initials
                                ? AppColors.limeInk
                                : AppColors.textSecondary,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                tr(operator.name),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.bodyBright.copyWith(fontSize: 12),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tr(operator.role),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.micro.copyWith(
                                  fontSize: 9.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (assigned == operator.initials)
                          Icon(
                            Icons.check_circle,
                            size: 16,
                            color: AppColors.lime,
                          )
                        else
                          Icon(
                            Icons.chevron_right,
                            size: 16,
                            color: AppColors.textMuted,
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 2),
              GhostButton(
                label: tr('Unassign'),
                icon: Icons.person_off_outlined,
                height: 40,
                fontSize: 11.5,
                onTap: () {
                  final bool ok = live.assignIncident(incidentId, '');
                  showToast(
                    context,
                    ok
                        ? tr('${incident.id} is unassigned.')
                        : live.denyMessage(Permission.handleAlerts),
                  );
                  setSheetState(() {});
                },
              ),
            ],
          );
        },
      );
    },
  );
}

Future<void> showResolveIncidentSheet(BuildContext context, String incidentId) {
  return _showSheet(
    context,
    eyebrow: tr('Close incident'),
    title: tr('Resolve incident'),
    subtitle: tr('The note is stored on the incident and included in the CSV export.'),
    body: (BuildContext sheetContext) {
      return _ResolveIncidentBody(incidentId: incidentId);
    },
  );
}

class _ResolveIncidentBody extends StatefulWidget {
  const _ResolveIncidentBody({required this.incidentId});

  final String incidentId;

  @override
  State<_ResolveIncidentBody> createState() => _ResolveIncidentBodyState();
}

class _ResolveIncidentBodyState extends State<_ResolveIncidentBody> {
  final TextEditingController _notes = TextEditingController();
  String _operator = '';
  bool _loaded = false;

  static List<String> get _templates => <String>[
    tr('Checked the camera, false alarm.'),
    tr('Security attended and cleared the area.'),
    tr('Maintenance booked with the contractor.'),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) {
      return;
    }
    final SecurityCenter center = SecurityScope.of(context);
    final AlertEvent? incident = center.incidentById(widget.incidentId);
    _operator = incident == null ? '' : incident.assignedTo;
    _loaded = true;
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final AlertEvent? incident = center.incidentById(widget.incidentId);

    if (incident == null) {
      return  Padding(
        padding: EdgeInsets.symmetric(vertical: 26),
        child: EmptyState(
          icon: Icons.report_gmailerrorred_outlined,
          title: tr('Incident not found'),
          message: tr('It may have been removed from the log.'),
        ),
      );
    }

    if (incident.isResolved) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            tr('${incident.id} is already resolved.'),
            style: AppText.bodyBright,
          ),
          const SizedBox(height: 8),
          Text(
            tr(incident.resolutionNotes),
            style: AppText.small.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          LimeButton(
            label: tr('Close'),
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            MonoText(incident.id, size: 9, color: AppColors.lime),
            TerraPill(
              label: severityLabel(incident.severity),
              color: severityColor(incident.severity),
              background: AppColors.surfaceHigh,
              size: 7.5,
            ),
            TerraPill(
              label: incident.cameraId,
              color: AppColors.textSecondary,
              background: AppColors.surfaceHigh,
              size: 7.5,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          tr(incident.message),
          style: AppText.small.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        MonoText(
          'Resolution notes',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _notes,
          maxLines: 4,
          minLines: 3,
          style: AppText.bodyBright,
          cursorColor: AppColors.lime,
          decoration: terraInputDecoration(
            hint: tr('What did you find, and what did you do?'),
            icon: Icons.edit_note_outlined,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final String template in _templates)
              TerraChip(
                label: template,
                selected: false,
                onTap: () {
                  _notes.text = template;
                  _notes.selection = TextSelection.fromPosition(
                    TextPosition(offset: _notes.text.length),
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: 12),
        MonoText(
          'Assign to',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final Operator operator in center.operators)
              TerraChip(
                label: operator.initials,
                selected: _operator == operator.initials,
                onTap: () {
                  setState(() {
                    _operator = operator.initials;
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
        LimeButton(
          label: tr('Mark resolved'),
          icon: Icons.task_alt,
          onTap: () {
            final bool ok = center.resolveIncident(
              incident.id,
              notes: _notes.text,
              assignedTo: _operator.isEmpty ? null : _operator,
            );
            showToast(
              context,
              ok ? tr('${incident.id} resolved.') : tr('That incident already moved on.'),
            );
            Navigator.of(context).pop();
          },
        ),
        const SizedBox(height: 8),
        GhostButton(
          label: tr('Cancel'),
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// MAINTENANCE REQUEST (create)
// ---------------------------------------------------------------------------

Future<void> showMaintenanceRequestSheet(
  BuildContext context, {
  String? cameraId,
}) {
  final SecurityCenter center = SecurityScope.of(context);
  if (!center.can(Permission.submitMaintenance)) {
    showToast(context, center.denyMessage(Permission.submitMaintenance));
    return Future<void>.value();
  }

  return _showSheet(
    context,
    eyebrow: tr('Maintenance'),
    title: tr('New maintenance request'),
    subtitle:
        tr('Record the fault, the camera and the report time. Technicians update it later.'),
    body: (BuildContext sheetContext) {
      return _MaintenanceRequestBody(cameraId: cameraId);
    },
  );
}

class _MaintenanceRequestBody extends StatefulWidget {
  const _MaintenanceRequestBody({this.cameraId});

  final String? cameraId;

  @override
  State<_MaintenanceRequestBody> createState() =>
      _MaintenanceRequestBodyState();
}

class _MaintenanceRequestBodyState extends State<_MaintenanceRequestBody> {
  final TextEditingController _description = TextEditingController();
  final TextEditingController _technician = TextEditingController();

  String? _selectedCameraId;
  MaintenanceType _type = MaintenanceType.cameraProblem;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedCameraId = widget.cameraId;
  }

  @override
  void dispose() {
    _description.dispose();
    _technician.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MonoText(
          'Camera',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              for (final Camera camera in center.cameras)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: TerraChip(
                    label: tr('${camera.id} ${camera.name}'),
                    selected: _selectedCameraId == camera.id,
                    onTap: () => setState(() {
                      _selectedCameraId = camera.id;
                      _error = null;
                    }),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        MonoText(
          'What is wrong?',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final MaintenanceType type in MaintenanceType.values)
              TerraChip(
                label: maintenanceTypeName(type),
                selected: _type == type,
                onTap: () => setState(() {
                  _type = type;
                }),
              ),
          ],
        ),
        const SizedBox(height: 14),
        MonoText(
          'Description',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _description,
          maxLines: 3,
          minLines: 3,
          style: AppText.bodyBright,
          cursorColor: AppColors.lime,
          decoration: terraInputDecoration(
            hint: tr('What did you see, and when did it start?'),
            icon: Icons.edit_note_outlined,
          ).copyWith(
            errorText: _error,
            errorStyle: AppText.micro.copyWith(color: AppColors.danger),
          ),
        ),
        const SizedBox(height: 12),
        MonoText(
          'Assign technician (optional)',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _technician,
          style: AppText.bodyBright,
          cursorColor: AppColors.lime,
          decoration: terraInputDecoration(
            hint: tr('Initials or name, e.g. JT'),
            icon: Icons.build_outlined,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr('The report is timestamped when you submit it and appears in the '
          'Pending list with the camera flagged.'),
          style: AppText.micro.copyWith(
            fontSize: 9,
            color: AppColors.textMuted,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 14),
        LimeButton(
          label: tr('Create request'),
          icon: Icons.build_outlined,
          onTap: () {
            final String? id = _selectedCameraId;
            if (id == null) {
              setState(() {
                _error = tr('Pick a camera first.');
              });
              return;
            }
            if (_description.text.trim().length < 6) {
              setState(() {
                _error = tr('Describe the problem in a few words (6+ characters).');
              });
              return;
            }
            final MaintenanceRequest? request = center.createMaintenanceRequest(
              cameraId: id,
              type: _type,
              description: _description.text,
              technician: _technician.text,
            );
            if (request == null) {
              setState(() {
                _error = tr('That camera no longer exists, or your role cannot '
                    'create requests.');
              });
              return;
            }
            showToast(
              context,
              tr('${request.id} created for ${request.cameraId}.'),
              tone: ToastTone.success,
            );
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// MAINTENANCE REQUEST (detail + workflow)
// ---------------------------------------------------------------------------

Future<void> showMaintenanceDetailSheet(BuildContext context, String requestId) {
  return _showSheet(
    context,
    eyebrow: tr('Maintenance record'),
    title: tr('Request detail'),
    subtitle: tr('Report time, status, technician and notes.'),
    maxHeight: 0.9,
    body: (BuildContext sheetContext) {
      return _MaintenanceDetailBody(requestId: requestId);
    },
  );
}

class _MaintenanceDetailBody extends StatelessWidget {
  const _MaintenanceDetailBody({required this.requestId});

  final String requestId;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final MaintenanceRequest? request = center.maintenanceById(requestId);

    if (request == null) {
      return  Padding(
        padding: EdgeInsets.symmetric(vertical: 26),
        child: EmptyState(
          icon: Icons.build_outlined,
          title: tr('Request not found'),
          message: tr('It may have been removed from the list.'),
        ),
      );
    }

    final Color tone = maintenanceStatusColor(request.status);
    final bool canWork = center.can(Permission.handleAlerts);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            IconTile(
              maintenanceTypeIcon(request.type),
              size: 40,
              iconSize: 19,
              color: maintenanceTypeColor(request.type),
              background: AppColors.surfaceHigh,
              radius: 12,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  MonoText(
                    request.id,
                    size: 8.5,
                    color: AppColors.lime,
                    letterSpacing: 0.7,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tr('${request.typeLabel} - ${request.cameraId}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.cardTitle.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TerraPill(
              label: request.statusLabel,
              color: tone,
              background: AppColors.surfaceHigh,
              size: 8,
            ),
          ],
        ),
        const SizedBox(height: 12),
        TerraCard(
          padding: const EdgeInsets.all(12),
          child: Text(
            tr(request.description),
            style: AppText.small.copyWith(
              color: AppColors.textPrimary,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: _MetaTile(
                label: tr('Camera'),
                value: tr('${request.cameraId} ${request.cameraName}'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetaTile(label: tr('Floor'), value: request.floorName),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: _MetaTile(
                label: tr('Reported by'),
                value: request.reportedBy.isEmpty ? tr('Unknown') : request.reportedBy,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetaTile(
                label: tr('Report created'),
                value: request.createdLabel,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: _MetaTile(
                label: tr('Technician'),
                value: request.technician.isEmpty
                    ? tr('Unassigned')
                    : tr(request.technician),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetaTile(
                label: tr('Completed'),
                value: request.completedAt == null
                    ? tr('Not yet')
                    : dateTimeLabel(request.completedAt!),
                color: request.completedAt == null ? null : AppColors.online,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        MonoText(
          'Technician notes',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            request.technicianNotes.isEmpty
                ? tr('No technician notes yet.')
                : tr(request.technicianNotes),
            style: AppText.small.copyWith(
              color: request.technicianNotes.isEmpty
                  ? AppColors.textMuted
                  : AppColors.textPrimary,
              height: 1.45,
            ),
          ),
        ),
        if (request.updatedAt != null) ...<Widget>[
          const SizedBox(height: 6),
          MonoText(
            'Last update ${dateTimeLabel(request.updatedAt!)}',
            size: 8,
            color: AppColors.textMuted,
            letterSpacing: 0.3,
          ),
        ],
        const SizedBox(height: 14),
        if (!canWork)
          Text(
            center.denyMessage(Permission.handleAlerts) +
                tr(' You can read the request but not change its status.'),
            style: AppText.micro.copyWith(
              fontSize: 9.5,
              color: AppColors.textMuted,
              height: 1.45,
            ),
          )
        else ...<Widget>[
          if (request.status == MaintenanceStatus.pending)
            LimeButton(
              label: tr('Start work'),
              icon: Icons.play_arrow_outlined,
              onTap: () {
                final bool ok = center.updateMaintenanceStatus(
                  request.id,
                  MaintenanceStatus.inProgress,
                  technician: request.technician.isEmpty
                      ? (center.currentUser == null
                          ? ''
                          : center.currentUser!.initials)
                      : request.technician,
                  notes: request.technicianNotes,
                );
                showToast(
                  context,
                  ok ? tr('${request.id} marked in progress.') : tr('Could not update it.'),
                );
              },
            ),
          if (request.status == MaintenanceStatus.inProgress)
            LimeButton(
              label: tr('Mark completed'),
              icon: Icons.task_alt,
              onTap: () => showMaintenanceCompleteSheet(context, request.id),
            ),
          if (request.status == MaintenanceStatus.completed)
            Text(
              tr('Completed ${request.completedAt == null ? '' : dateTimeLabel(request.completedAt!)}. '
              'The camera flag is cleared and the request stays in history.'),
              style: AppText.micro.copyWith(
                fontSize: 9.5,
                color: AppColors.textMuted,
                height: 1.45,
              ),
            ),
        ],
      ],
    );
  }
}

Future<void> showMaintenanceCompleteSheet(
  BuildContext context,
  String requestId,
) {
  return _showSheet(
    context,
    eyebrow: tr('Close request'),
    title: tr('Complete maintenance'),
    subtitle: tr('The notes are stored on the request and kept in history.'),
    body: (BuildContext sheetContext) {
      return _MaintenanceCompleteBody(requestId: requestId);
    },
  );
}

class _MaintenanceCompleteBody extends StatefulWidget {
  const _MaintenanceCompleteBody({required this.requestId});

  final String requestId;

  @override
  State<_MaintenanceCompleteBody> createState() =>
      _MaintenanceCompleteBodyState();
}

class _MaintenanceCompleteBodyState extends State<_MaintenanceCompleteBody> {
  final TextEditingController _notes = TextEditingController();
  final TextEditingController _technician = TextEditingController();
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) {
      return;
    }
    final SecurityCenter center = SecurityScope.of(context);
    final MaintenanceRequest? request =
        center.maintenanceById(widget.requestId);
    if (request != null) {
      _technician.text = request.technician;
      _notes.text = request.technicianNotes;
    }
    _loaded = true;
  }

  @override
  void dispose() {
    _notes.dispose();
    _technician.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final MaintenanceRequest? request =
        center.maintenanceById(widget.requestId);

    if (request == null) {
      return  EmptyState(
        icon: Icons.build_outlined,
        title: tr('Request not found'),
        message: tr('It may have been removed from the list.'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MonoText(
          'Technician',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _technician,
          style: AppText.bodyBright,
          cursorColor: AppColors.lime,
          decoration: terraInputDecoration(
            hint: tr('Initials or name'),
            icon: Icons.build_outlined,
          ),
        ),
        const SizedBox(height: 12),
        MonoText(
          'Technician notes',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _notes,
          maxLines: 4,
          minLines: 3,
          style: AppText.bodyBright,
          cursorColor: AppColors.lime,
          decoration: terraInputDecoration(
            hint: tr('What was fixed, and how was it verified?'),
            icon: Icons.edit_note_outlined,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final String template in  <String>[
              tr('Reseated the cable and verified the stream.'),
              tr('Replaced the unit, view realigned.'),
              tr('Restarted the encoder, monitored for 20 minutes.'),
            ])
              TerraChip(
                label: template,
                selected: false,
                onTap: () {
                  _notes.text = template;
                  _notes.selection = TextSelection.fromPosition(
                    TextPosition(offset: _notes.text.length),
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
        LimeButton(
          label: tr('Mark completed'),
          icon: Icons.task_alt,
          onTap: () {
            if (_notes.text.trim().isEmpty) {
              showToast(context, tr('Add a short note before closing the request.'));
              return;
            }
            final bool ok = center.updateMaintenanceStatus(
              request.id,
              MaintenanceStatus.completed,
              technician: _technician.text.trim(),
              notes: _notes.text.trim(),
            );
            showToast(
              context,
              ok ? tr('${request.id} completed.') : tr('Could not complete the request.'),
            );
            if (ok) {
              Navigator.of(context).pop();
            }
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// EMERGENCY INCIDENT CREATION
// ---------------------------------------------------------------------------

Future<void> showEmergencyIncidentSheet(BuildContext context) {
  final SecurityCenter center = SecurityScope.of(context);
  if (!center.can(Permission.createIncidents)) {
    showToast(context, center.denyMessage(Permission.createIncidents));
    return Future<void>.value();
  }

  return _showSheet(
    context,
    eyebrow: tr('Quick action'),
    title: tr('Raise an emergency incident'),
    subtitle:
        tr('This records an incident in the log. It does not call anybody - use the confirmed call sheet for that.'),
    maxHeight: 0.92,
    body: (BuildContext sheetContext) {
      return const _EmergencyIncidentBody();
    },
  );
}

class _EmergencyIncidentBody extends StatefulWidget {
  const _EmergencyIncidentBody();

  @override
  State<_EmergencyIncidentBody> createState() => _EmergencyIncidentBodyState();
}

class _EmergencyIncidentBodyState extends State<_EmergencyIncidentBody> {
  final TextEditingController _message = TextEditingController();

  AlertKind _kind = AlertKind.intrusion;
  IncidentCategory _category = IncidentCategory.suspicious;
  AlertSeverity _severity = AlertSeverity.high;
  String? _cameraId;
  String? _error;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final List<Camera> cameras = center.cameras;
    if (_cameraId == null && cameras.isNotEmpty) {
      _cameraId = cameras.first.id;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MonoText(
          'Severity',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final AlertSeverity severity in AlertSeverity.values)
              TerraChip(
                label: severityLabel(severity),
                selected: _severity == severity,
                onTap: () => setState(() {
                  _severity = severity;
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        MonoText(
          'Emergency type',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final IncidentCategory category in IncidentCategory.values)
              TerraChip(
                label: incidentCategoryLabel(category),
                selected: _category == category,
                onTap: () => setState(() {
                  _category = category;
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        MonoText(
          'Detected by',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final AlertKind kind in AlertKind.values)
              TerraChip(
                label: alertKindName(kind),
                selected: _kind == kind,
                onTap: () => setState(() {
                  _kind = kind;
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        MonoText(
          'Camera',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              for (final Camera camera in cameras)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: TerraChip(
                    label: camera.id,
                    selected: _cameraId == camera.id,
                    onTap: () => setState(() {
                      _cameraId = camera.id;
                    }),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        MonoText(
          'What is happening?',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _message,
          maxLines: 3,
          minLines: 3,
          style: AppText.bodyBright,
          cursorColor: AppColors.lime,
          decoration: terraInputDecoration(
            hint: tr('Short factual description for the log'),
            icon: Icons.edit_note_outlined,
          ).copyWith(
            errorText: _error,
            errorStyle: AppText.micro.copyWith(color: AppColors.danger),
          ),
        ),
        const SizedBox(height: 12),
        LimeButton(
          label: tr('Raise incident'),
          icon: Icons.warning_amber_outlined,
          color: AppColors.danger,
          inkColor: Colors.white,
          onTap: () {
            final String? cameraId = _cameraId;
            if (cameraId == null) {
              setState(() {
                _error = tr('Pick a camera first.');
              });
              return;
            }
            if (_message.text.trim().length < 5) {
              setState(() {
                _error = tr('Describe the incident (at least 5 characters).');
              });
              return;
            }
            final AlertEvent? incident = center.raiseIncident(
              cameraId: cameraId,
              kind: _kind,
              severity: _severity,
              message: _message.text.trim(),
              category: _category,
            );
            if (incident == null) {
              setState(() {
                _error = tr('Your role cannot raise incidents.');
              });
              return;
            }
            showToast(
              context,
              tr('${incident.id} raised and added to the queue.'),
              tone: ToastTone.success,
            );
            Navigator.of(context).pop();
          },
        ),
        const SizedBox(height: 8),
        Text(
          tr('Creating an incident never dials a number. Emergency calls always go '
          'through the confirmation sheet.'),
          style: AppText.micro.copyWith(
            fontSize: 9,
            color: AppColors.textMuted,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// EDIT CAMERA RECORD (ADMIN)
// ---------------------------------------------------------------------------

Future<void> showEditCameraSheet(BuildContext context, String cameraId) {
  final SecurityCenter center = SecurityScope.of(context);
  if (!center.can(Permission.manageCameras)) {
    showToast(context, center.denyMessage(Permission.manageCameras));
    return Future<void>.value();
  }

  return _showSheet(
    context,
    eyebrow: tr('Admin'),
    title: tr('Edit camera record'),
    subtitle: tr('Display name and resolution. Changes are demo state only.'),
    body: (BuildContext sheetContext) {
      return _EditCameraBody(cameraId: cameraId);
    },
  );
}

class _EditCameraBody extends StatefulWidget {
  const _EditCameraBody({required this.cameraId});

  final String cameraId;

  @override
  State<_EditCameraBody> createState() => _EditCameraBodyState();
}

class _EditCameraBodyState extends State<_EditCameraBody> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _resolution = TextEditingController();
  bool _loaded = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) {
      return;
    }
    final Camera? camera = SecurityScope.of(context).cameraById(widget.cameraId);
    if (camera != null) {
      _name.text = camera.name;
      _resolution.text = camera.resolution;
    }
    _loaded = true;
  }

  @override
  void dispose() {
    _name.dispose();
    _resolution.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final Camera? camera = center.cameraById(widget.cameraId);

    if (camera == null) {
      return  EmptyState(
        icon: Icons.videocam_off_outlined,
        title: tr('Camera not found'),
        message: tr('It may have been removed from the site.'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MonoText(
          'Display name',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _name,
          style: AppText.bodyBright,
          cursorColor: AppColors.lime,
          decoration: terraInputDecoration(
            hint: tr('Lobby north'),
            icon: Icons.badge_outlined,
          ).copyWith(
            errorText: _error,
            errorStyle: AppText.micro.copyWith(color: AppColors.danger),
          ),
        ),
        const SizedBox(height: 12),
        MonoText(
          'Resolution',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _resolution,
          style: AppText.bodyBright,
          cursorColor: AppColors.lime,
          decoration: terraInputDecoration(
            hint: tr('1080p'),
            icon: Icons.aspect_ratio_outlined,
          ),
        ),
        const SizedBox(height: 12),
        LimeButton(
          label: tr('Save camera'),
          icon: Icons.save_outlined,
          onTap: () {
            if (_name.text.trim().isEmpty) {
              setState(() {
                _error = tr('The display name cannot be empty.');
              });
              return;
            }
            final bool ok = center.updateCamera(
              camera.id,
              name: _name.text,
              resolution: _resolution.text.trim().isEmpty
                  ? camera.resolution
                  : _resolution.text.trim(),
            );
            if (!ok) {
              setState(() {
                _error = tr('Only an Admin can edit a camera record.');
              });
              return;
            }
            showToast(context, tr('${camera.id} updated.'), tone: ToastTone.success);
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}
