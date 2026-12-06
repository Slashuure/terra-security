import 'package:flutter/material.dart';

import '../actions.dart';
import '../models.dart';
import '../security_center.dart';
import '../sheets.dart';
import '../theme.dart';
import 'common.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// COMMAND PALETTE (global search)
/// ---------------------------------------------------------------------------
/// One field that searches the whole site: camera names, ids, zones, floors,
/// alert text and building sections. Tapping a result closes the sheet and
/// opens that camera's inspector.
///
/// This is the "jump to anything" affordance modern apps have, built with no
/// packages at all: a TextField, a query string in State, and a ListView.
///
/// [goToTab] is optional. When the dashboard opens the palette it passes its
/// tab callback, so search results can jump to the map; the Camera screen
/// opens it without one, and the "Jump to" row is simply hidden.
/// ---------------------------------------------------------------------------
Future<void> showCommandPalette(
  BuildContext context, {
  ValueChanged<int>? goToTab,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    builder: (_) => _CommandPalette(host: context, goToTab: goToTab),
  );
}

class _CommandPalette extends StatefulWidget {
  const _CommandPalette({required this.host, this.goToTab});

  /// The screen that opened the sheet. Follow-up sheets are opened against
  /// THIS context, because the sheet's own context dies when it is popped.
  final BuildContext host;

  final ValueChanged<int>? goToTab;

  @override
  State<_CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends State<_CommandPalette> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Close the palette first, then open the next sheet once this route has
  /// finished popping. Opening two modal routes on the same frame is what
  /// makes a bottom sheet flicker or get stuck.
  void _closeThen(VoidCallback action) {
    Navigator.of(context).pop();
    Future<void>.delayed(const Duration(milliseconds: 240), action);
  }

  /// Everything a camera can be found by.
  String _cameraHaystack(Camera camera) {
    return tr('${camera.id} ${camera.name} ${camera.zone} ${camera.floor} '
            '${camera.floorName} ${cameraKindLabel(camera.kind)} '
            '${cameraStatusLabel(camera.status)}')
        .toLowerCase();
  }

  /// Everything an alert can be found by.
  String _alertHaystack(AlertEvent alert) {
    return tr('${alert.id} ${alert.cameraId} ${alert.cameraName} ${alert.zone} '
            '${alert.locationLabel} ${alertKindLabel(alert.kind)} '
            '${severityLabel(alert.severity)} ${incidentStatusLabel(alert.status)} '
            '${alert.message}')
        .toLowerCase();
  }

  /// Everything a section can be found by.
  String _sectionHaystack(SiteSection section) {
    return tr('${section.name} ${section.summary} floor ${section.floor}')
        .toLowerCase();
  }

  /// Tapping a zone: go to the map when we can, otherwise open its first camera.
  void _openSection(SiteSection section) {
    if (widget.goToTab != null) {
      widget.goToTab!(AppTabs.map);
      return;
    }
    if (section.cameraIds.isEmpty) {
      return;
    }
    showCameraDetailSheet(widget.host, section.cameraIds.first);
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final String query = _query.trim().toLowerCase();
    final bool searching = query.isNotEmpty;

    // With no query we show the first few cameras, which doubles as a quick
    // "recently seen" list. As soon as you type, every group is searched.
    final List<Camera> cameras = <Camera>[];
    for (final Camera camera in center.cameras) {
      if (!searching || _cameraHaystack(camera).contains(query)) {
        cameras.add(camera);
      }
      if (cameras.length >= 6) {
        break;
      }
    }

    final List<AlertEvent> alerts = <AlertEvent>[];
    final List<SiteSection> sections = <SiteSection>[];
    if (searching) {
      for (final AlertEvent alert in center.alerts) {
        if (_alertHaystack(alert).contains(query)) {
          alerts.add(alert);
        }
        if (alerts.length >= 5) {
          break;
        }
      }
      for (final SiteSection section in center.sections) {
        if (_sectionHaystack(section).contains(query)) {
          sections.add(section);
        }
        if (sections.length >= 4) {
          break;
        }
      }
    }

    final bool nothing =
        cameras.isEmpty && alerts.isEmpty && sections.isEmpty;

    return Padding(
      // Lifts the sheet above the on-screen keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.84,
        ),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
                padding: const EdgeInsets.fromLTRB(18, 12, 10, 8),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          MonoText('Command', size: 8.5, color: AppColors.lime),
                          const SizedBox(height: 5),
                          Text(
                            tr('Search the site'),
                            style: AppText.h3.copyWith(fontSize: 16.5),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      tooltip: tr('Close'),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: TextField(
                  controller: _controller,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  cursorColor: AppColors.lime,
                  style: AppText.body.copyWith(color: AppColors.textPrimary),
                  decoration: terraInputDecoration(
                    hint: tr('Camera, zone, id or alert'),
                    icon: Icons.search,
                  ).copyWith(
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _controller.clear();
                              setState(() => _query = '');
                            },
                            icon: Icon(
                              Icons.close,
                              size: 16,
                              color: AppColors.textMuted,
                            ),
                            tooltip: tr('Clear'),
                          ),
                  ),
                  onChanged: (String value) {
                    setState(() => _query = value);
                  },
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                  children: <Widget>[
                    if (!searching && widget.goToTab != null) ...<Widget>[
                       SectionHeader(title: tr('Jump to')),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _JumpTile(
                              label: tr('Cameras'),
                              icon: Icons.videocam_outlined,
                              onTap: () => _closeThen(
                                () => widget.goToTab!(AppTabs.cameras),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _JumpTile(
                              label: tr('Site map'),
                              icon: Icons.layers_outlined,
                              onTap: () => _closeThen(
                                () => widget.goToTab!(AppTabs.map),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _JumpTile(
                              label: tr('Alerts'),
                              icon: Icons.notifications_none,
                              onTap: () => _closeThen(
                                () => showAlertsSheet(widget.host),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],

                    // --------------------------- CAMERAS ---------------------------
                    if (cameras.isNotEmpty) ...<Widget>[
                      SectionHeader(
                        title: searching ? tr('Cameras') : tr('Cameras on site'),
                      ),
                      const SizedBox(height: 4),
                      for (final Camera camera in cameras)
                        _ResultRow(
                          icon: cameraKindIcon(camera.kind),
                          title: tr(camera.name),
                          subtitle:
                              tr('${camera.id} - ${camera.zone} - ${camera.ageLabel}'),
                          color: cameraStatusColor(camera.status),
                          trailing: camera.isStale
                              ? TerraPill(
                                  label: cameraStatusLabel(camera.status),
                                  color: AppColors.warning,
                                  background: AppColors.surfaceHigh,
                                  size: 7.5,
                                )
                              : null,
                          onTap: () => _closeThen(
                            () => showCameraDetailSheet(widget.host, camera.id),
                          ),
                        ),
                    ],

                    // --------------------------- ALERTS ----------------------------
                    if (alerts.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                       SectionHeader(title: tr('Alerts')),
                      const SizedBox(height: 4),
                      for (final AlertEvent alert in alerts)
                        _ResultRow(
                          icon: alertKindIcon(alert.kind),
                          title: tr(alert.message),
                          subtitle:
                              tr('${alert.cameraId} - ${alert.cameraName} - ${alert.ageLabel}'),
                          color: alertKindColor(alert.kind),
                          onTap: () => _closeThen(
                            () => showAlertsSheet(widget.host),
                          ),
                        ),
                    ],

                    // --------------------------- SECTIONS --------------------------
                    if (sections.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                       SectionHeader(title: tr('Zones')),
                      const SizedBox(height: 4),
                      for (final SiteSection section in sections)
                        _ResultRow(
                          icon: Icons.layers_outlined,
                          title: tr(section.name),
                          subtitle: tr('Floor ${section.floor} - ${section.summary}'),
                          color: AppColors.lime,
                          onTap: () => _closeThen(() => _openSection(section)),
                        ),
                    ],

                    if (nothing)
                       Padding(
                        padding: EdgeInsets.symmetric(vertical: 26),
                        child: EmptyState(
                          icon: Icons.search_off,
                          title: tr('Nothing matched'),
                          message: tr('Try a camera id like CAM-04, a zone name, '
                              'or a word from an alert.'),
                        ),
                      ),

                    const SizedBox(height: 10),
                    Text(
                      tr('Searches the cameras, alerts and zones loaded on this '
                      'device. Nothing leaves the app.'),
                      style: AppText.micro.copyWith(
                        fontSize: 9,
                        color: AppColors.textMuted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One search result: icon, title, subtitle, optional pill.
class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.color,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final Color foreground = color ?? AppColors.textSecondary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          child: Row(
            children: <Widget>[
              IconTile(
                icon,
                size: 32,
                iconSize: 15,
              color: foreground,
                background: AppColors.surfaceHigh,
                radius: 9,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyBright.copyWith(fontSize: 12.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.micro.copyWith(color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (trailing != null)
                trailing!
              else
                Icon(
                  Icons.arrow_forward_ios,
                  size: 10,
                  color: AppColors.textMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A compact shortcut used by the "Jump to" row.
class _JumpTile extends StatelessWidget {
  const _JumpTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: <Widget>[
              Icon(icon, size: 16, color: AppColors.textSecondary),
              const SizedBox(height: 6),
              Text(
                label,
                style: AppText.micro.copyWith(
                  fontSize: 9.5,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
