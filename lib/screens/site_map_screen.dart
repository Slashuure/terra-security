import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../models.dart';
import '../security_center.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/painters.dart';
import '../widgets/snapshot.dart';
import 'incident_detail_screen.dart';

/// ---------------------------------------------------------------------------
/// SITE MAP
/// ---------------------------------------------------------------------------
/// One schematic plan per floor, with a marker for every camera on that floor.
/// The four floors are the same four codes the camera data uses (G, L1, P1, R),
/// which is what fixes the old mismatch where cameras lived on floors the map
/// did not have.
///
/// The drawing is a CustomPainter fed by the same Camera objects as every other
/// screen, so marker colours always match the camera list. It is an
/// illustrative layout, not an architectural drawing.
/// ---------------------------------------------------------------------------
class SiteMapScreen extends StatefulWidget {
  const SiteMapScreen({super.key});

  @override
  State<SiteMapScreen> createState() => _SiteMapScreenState();
}

class _SiteMapScreenState extends State<SiteMapScreen> {
  int _floorIndex = 0;
  String? _selectedCameraId;

  void _selectFloor(int index) {
    setState(() {
      _floorIndex = index;
      _selectedCameraId = null;
    });
  }

  /// Nearest marker within a small radius wins, so taps feel accurate without
  /// needing a widget per dot.
  void _handleMapTap(Offset position, Size box, FloorPlan plan) {
    if (box.width <= 0 || box.height <= 0) {
      return;
    }
    final double x = position.dx / box.width;
    final double y = position.dy / box.height;

    MapMarker? best;
    double bestDistance = 0.075;
    for (final MapMarker marker in plan.markers) {
      final double dx = marker.x - x;
      final double dy = marker.y - y;
      final double distance = math.sqrt(dx * dx + dy * dy);
      if (distance < bestDistance) {
        bestDistance = distance;
        best = marker;
      }
    }

    setState(() {
      _selectedCameraId = best?.cameraId;
    });
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final List<FloorPlan> plans = center.floorPlans;

    if (plans.isEmpty) {
      return  Center(
        child: EmptyState(
          icon: Icons.layers_outlined,
          title: tr('No floor plans'),
          message: tr('Add a blueprint to show the site map.'),
        ),
      );
    }

    final int safeIndex = _floorIndex < plans.length ? _floorIndex : 0;
    final FloorPlan plan = plans[safeIndex];

    final Map<String, Color> dotColors = <String, Color>{};
    for (final Camera camera in center.cameras) {
      dotColors[camera.id] = cameraDotColor(camera.status, camera.freshness);
    }

    final Camera? selected = _selectedCameraId == null
        ? null
        : center.cameraById(_selectedCameraId!);

    final List<SiteSection> floorSections = <SiteSection>[];
    for (final SiteSection section in center.sections) {
      if (section.floor == plan.floor) {
        floorSections.add(section);
      }
    }

    final int floorCameras = center.camerasOnFloor(plan.floor).length;
    final int floorOnline = center.onlineOnFloor(plan.floor);
    final int floorOffline = center.offlineOnFloor(plan.floor);
    final int floorStale = center.staleOnFloor(plan.floor);
    final int floorAlerts = center.activeIncidentsOnFloor(plan.floor);

    // Emergency rings, keyed by the camera that raised them. When a camera has
    // more than one open incident the most severe severity wins.
    final List<AlertEvent> floorEmergencies =
        center.activeIncidentsForFloor(plan.floor);
    final Map<String, Color> incidentColors = <String, Color>{};
    final Set<String> criticalCameras = <String>{};
    final Map<String, int> cameraSeverity = <String, int>{};
    for (final AlertEvent incident in floorEmergencies) {
      final int rank = severityRank(incident.severity);
      final int? current = cameraSeverity[incident.cameraId];
      if (current == null || rank < current) {
        cameraSeverity[incident.cameraId] = rank;
        incidentColors[incident.cameraId] =
            severityColor(incident.severity);
      }
      if (incident.severity == AlertSeverity.critical) {
        criticalCameras.add(incident.cameraId);
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    MonoText(
                      'SITE MAP',
                      size: 8.5,
                      color: AppColors.lime,
                      letterSpacing: 1.1,
                    ),
                    const SizedBox(height: 7),
                    Text(tr('Site map'), style: AppText.h1),
                    const SizedBox(height: 5),
                    Text(
                      tr('Tap a camera marker to see the last frame from that room.'),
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

          // Floors
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (int i = 0; i < plans.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: TerraChip(
                      label: tr(plans[i].name),
                      selected: safeIndex == i,
                      count: center.camerasOnFloor(plans[i].floor).length,
                      onTap: () => _selectFloor(i),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Floor summary
          TerraCard(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    IconTile(
                      floorIcon(plan.floor),
                      size: 34,
                      iconSize: 16,
                      color: AppColors.lime,
                      background: AppColors.limeFaint,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            tr(plan.name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.cardTitle.copyWith(fontSize: 13),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tr('$floorCameras cameras - ${SiteFloor.shortLabel(plan.floor)}'),
                            style: AppText.micro.copyWith(
                              fontSize: 9.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (floorAlerts > 0)
                      TerraPill(
                        label: tr('$floorAlerts active'),
                        color: AppColors.danger,
                        background: AppColors.surfaceHigh,
                        size: 7.5,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _FloorMetric(label: tr('Cameras'), value: '$floorCameras'),
                    ),
                    Expanded(
                      child: _FloorMetric(
                        label: tr('Online'),
                        value: '$floorOnline',
                        color: AppColors.online,
                      ),
                    ),
                    Expanded(
                      child: _FloorMetric(
                        label: tr('Offline'),
                        value: '$floorOffline',
                        color: floorOffline == 0
                            ? AppColors.textMuted
                            : AppColors.danger,
                      ),
                    ),
                    Expanded(
                      child: _FloorMetric(
                        label: tr('Stale'),
                        value: '$floorStale',
                        color: floorStale == 0
                            ? AppColors.textMuted
                            : AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Blueprint
          TerraCard(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    color: const Color(0xFF0A130F),
                    child: AspectRatio(
                      aspectRatio: 1.16,
                      child: LayoutBuilder(
                        builder: (BuildContext context, BoxConstraints constraints) {
                          final Size box = Size(
                            constraints.maxWidth,
                            constraints.maxHeight,
                          );

                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTapUp: (TapUpDetails details) =>
                                _handleMapTap(details.localPosition, box, plan),
                            child: CustomPaint(
                              painter: BlueprintPainter(
                                plan: plan,
                                dotColors: dotColors,
                                selectedCameraId: _selectedCameraId,
                                incidentColors: incidentColors,
                                criticalCameraIds: criticalCameras,
                              ),
                              child: SizedBox(
                                width: box.width,
                                height: box.height,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: <Widget>[
                    _LegendDot(color: AppColors.online, label: tr('Online')),
                    _LegendDot(color: AppColors.warning, label: tr('Stale')),
                    _LegendDot(color: AppColors.attention, label: tr('Maintenance')),
                    _LegendDot(color: AppColors.offline, label: tr('Offline')),
                    _LegendDot(color: AppColors.danger, label: tr('Emergency')),
                  ],
                ),
                const SizedBox(height: 9),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        tr('Illustrative plan - not architectural.'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.mono(
                          size: 7.5,
                          color: AppColors.textMuted,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    MonoText(
                      floorAlerts > 0
                          ? tr('$floorAlerts ON THIS FLOOR')
                          : tr('TAP TO INSPECT'),
                      size: 7.5,
                      color: floorAlerts > 0
                          ? AppColors.danger
                          : AppColors.textMuted,
                      letterSpacing: 0.4,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Selected camera, or a hint
          if (selected == null)
            TerraCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: <Widget>[
                  IconTile(
                    Icons.touch_app,
                    size: 30,
                    iconSize: 15,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr('No camera selected. Tap any marker on the plan to inspect ''that camera.'),
                      style: AppText.micro.copyWith(
                        fontSize: 10,
                        color: AppColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            TerraCard(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CameraSnapshot(
                    camera: selected,
                    height: 150,
                    radius: 10,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        flex: 3,
                        child:
                            _MapKv(label: tr('Camera'), value: tr(selected.name)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: _MapKv(
                          label: tr('Status'),
                          value: cameraStatusLabel(selected.status),
                          color: cameraStatusColor(selected.status),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _MapKv(
                          label: tr('ID - floor'),
                          value: '${selected.id} - ${selected.floorName}',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MapKv(
                          label: tr('Last frame'),
                          value:
                              '${clockLabel(selected.lastCapture)} - ${selected.ageLabel}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _MapKv(
                          label: tr('Zone'),
                          value: tr(selected.zone),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MapKv(
                          label: tr('Resolution'),
                          value: selected.resolution,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: LimeButton(
                          label: tr('Open inspector'),
                          icon: Icons.open_in_full,
                          height: 38,
                          fontSize: 11.5,
                          onTap: () =>
                              showCameraDetailSheet(context, selected.id),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GhostButton(
                          label: tr('Report'),
                          icon: Icons.outlined_flag,
                          height: 38,
                          fontSize: 11.5,
                          onTap: () => showReportIssueSheet(
                            context,
                            cameraId: selected.id,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          if (floorEmergencies.isNotEmpty) ...<Widget>[
            const SizedBox(height: 18),
            SectionHeader(title: tr('Emergencies - ${plan.name}')),
            const SizedBox(height: 10),
            for (final AlertEvent incident in floorEmergencies)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TerraCard(
                  padding: const EdgeInsets.all(11),
                  borderColor: severityColor(incident.severity).withAlpha(70),
                  onTap: () => IncidentDetailScreen.open(context, incident.id),
                  child: Row(
                    children: <Widget>[
                      IconTile(
                        alertKindIcon(incident.kind),
                        size: 34,
                        iconSize: 16,
                        color: severityColor(incident.severity),
                        background: AppColors.surfaceHigh,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                MonoText(
                                  incident.id,
                                  size: 8.5,
                                  color: AppColors.lime,
                                  letterSpacing: 0.6,
                                ),
                                const SizedBox(width: 6),
                                TerraPill(
                                  label: severityLabel(incident.severity),
                                  color: severityColor(incident.severity),
                                  background: AppColors.surfaceHigh,
                                  size: 7,
                                ),
                                const SizedBox(width: 6),
                                TerraPill(
                                  label: incidentStatusLabel(incident.status),
                                  color: incidentStatusColor(incident.status),
                                  background: AppColors.surfaceHigh,
                                  size: 7,
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              tr(incident.message),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.small.copyWith(
                                color: AppColors.textPrimary,
                                fontSize: 11.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tr('${incident.cameraId} - ${incident.zone}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.micro.copyWith(
                                fontSize: 9,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: 18),

          // Sections on this floor
          SectionHeader(
            title: tr('Sections - ${plan.name}'),
            actionLabel: tr('Refresh'),
            onAction: () {
              center.reloadCameraData();
              showToast(context, tr('Camera data reloaded.'), tone: ToastTone.success);
            },
          ),
          const SizedBox(height: 10),
          if (floorSections.isEmpty)
             EmptyState(
              icon: Icons.layers_outlined,
              title: tr('No sections on this floor'),
              message: tr('Every camera on the map is still tappable.'),
            )
          else
            for (final SiteSection section in floorSections)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _SectionTile(section: section, center: center),
              ),
          const SizedBox(height: 8),
           DemoFooter(
            text: tr('Schematic floor plans - illustrative, not architectural.'),
          ),
        ],
      ),
    );
  }
}

class _FloorMetric extends StatelessWidget {
  const _FloorMetric({required this.label, required this.value, this.color});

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
          letterSpacing: 0.6,
          maxLines: 1,
        ),
        const SizedBox(height: 4),
        Text(
          tr(value),
          maxLines: 1,
          style: AppText.bodyBright.copyWith(
            fontSize: 14,
            color: color ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// One labelled value in the selected-camera card, like the browser's kv grid.
class _MapKv extends StatelessWidget {
  const _MapKv({required this.label, required this.value, this.color});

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
          letterSpacing: 0.5,
          maxLines: 1,
        ),
        const SizedBox(height: 3),
        Text(
          tr(value),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.bodyBright.copyWith(
            fontSize: 12,
            color: color ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        StatusDot(color: color, size: 5),
        const SizedBox(width: 5),
        MonoText(label, size: 7.5, color: AppColors.textMuted, letterSpacing: 0.6),
      ],
    );
  }
}

/// One row in the section list: name, floor, camera counts and a small thumb.
class _SectionTile extends StatelessWidget {
  const _SectionTile({required this.section, required this.center});

  final SiteSection section;
  final SecurityCenter center;

  @override
  Widget build(BuildContext context) {
    final List<Camera> cameras = center.camerasInSection(section);
    int online = 0;
    int stale = 0;
    for (final Camera camera in cameras) {
      if (camera.status == CameraStatus.online) {
        online++;
      }
      if (camera.isStale) {
        stale++;
      }
    }

    final Camera? first = cameras.isEmpty ? null : cameras.first;

    return TerraCard(
      padding: const EdgeInsets.all(10),
      onTap: first == null
          ? null
          : () => showCameraDetailSheet(context, first.id),
      child: Row(
        children: <Widget>[
          if (first != null)
            SizedBox(
              width: 74,
              child: CameraSnapshot(
                camera: first,
                height: 46,
                radius: 8,
                showLabels: false,
              ),
            )
          else
            const IconTile(Icons.layers_outlined, size: 46, iconSize: 18),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        tr(section.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.cardTitle.copyWith(fontSize: 12.5),
                      ),
                    ),
                    const SizedBox(width: 6),
                    TerraPill(
                      label: SiteFloor.shortLabel(section.floor),
                      color: AppColors.textSecondary,
                      background: AppColors.surfaceHigh,
                      size: 7.5,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  tr(section.summary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.micro.copyWith(
                    fontSize: 9.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: <Widget>[
                    StatusDot(color: AppColors.online, size: 4.5),
                    const SizedBox(width: 4),
                    MonoText(
                      '$online/${cameras.length} ONLINE',
                      size: 7.5,
                      color: AppColors.online,
                      letterSpacing: 0.5,
                    ),
                    if (stale > 0) ...<Widget>[
                      const SizedBox(width: 8),
                      MonoText(
                        '$stale STALE',
                        size: 7.5,
                        color: AppColors.warning,
                        letterSpacing: 0.5,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right,
            size: 16,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
