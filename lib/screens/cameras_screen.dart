import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // HapticFeedback - part of Flutter

import '../i18n.dart';
import '../models.dart';
import '../security_center.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/snapshot.dart';

/// ---------------------------------------------------------------------------
/// CAMERA MANAGEMENT
/// ---------------------------------------------------------------------------
/// A searchable, filterable, sortable list of every registered camera.
///
/// Each tile is a thumbnail of the newest STILL the camera uploaded - like a
/// YouTube thumbnail, not a live feed - and it says exactly how old that frame
/// is. A frame older than ~2 minutes is marked STALE, and a camera that is
/// offline or has not sent anything for 8 minutes is marked NO SIGNAL. That
/// honesty is the core of the feature.
///
/// Tapping a tile opens the full inspection panel (sheets.dart).
/// ---------------------------------------------------------------------------
class CamerasScreen extends StatefulWidget {
  const CamerasScreen({super.key});

  @override
  State<CamerasScreen> createState() => _CamerasScreenState();
}

class _CamerasScreenState extends State<CamerasScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final List<Camera> cameras = center.visibleCameras;
    final bool hasFilters = center.statusFilter != CameraStatusFilter.all ||
        center.floorFilter != CameraFloorFilter.all ||
        center.searchQuery.trim().isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // ---------------------------------------------------------------
          // Header
          // ---------------------------------------------------------------
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    MonoText(
                      'CAMERA MANAGEMENT',
                      size: 8.5,
                      color: AppColors.lime,
                      letterSpacing: 1.1,
                    ),
                    const SizedBox(height: 7),
                    Text(tr('Cameras'), style: AppText.h1),
                    const SizedBox(height: 5),
                    Text(
                      tr('Newest still from every camera. Nothing here is live.'),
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
                height: 36,
                fontSize: 11.5,
                onTap: () {
                  center.reloadCameraData();
                  showToast(context, tr('Camera data reloaded.'), tone: ToastTone.success);
                },
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ---------------------------------------------------------------
          // Search
          // ---------------------------------------------------------------
          TextField(
            controller: _searchController,
            cursorColor: AppColors.lime,
            style: AppText.bodyBright,
            textInputAction: TextInputAction.search,
            onChanged: (String value) {
              center.setSearchQuery(value);
              setState(() {});
            },
            decoration: terraInputDecoration(
              hint: tr('Search by name, ID, location or floor'),
              icon: Icons.search,
            ).copyWith(
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        center.setSearchQuery('');
                        setState(() {});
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
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  tr('${cameras.length} of ${center.totalCount} cameras'),
                  style: AppText.micro.copyWith(
                    fontSize: 9.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              if (hasFilters)
                InkWell(
                  onTap: () {
                    _searchController.clear();
                    center.clearCameraFilters();
                    setState(() {});
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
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

          // ---------------------------------------------------------------
          // Floor filters
          // ---------------------------------------------------------------
          MonoText(
            'Floor',
            size: 8,
            color: AppColors.textMuted,
            letterSpacing: 0.8,
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final CameraFloorFilter filter in CameraFloorFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: TerraChip(
                      label: cameraFloorFilterLabel(filter),
                      selected: center.floorFilter == filter,
                      count: center.countForFloorFilter(filter),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        center.setFloorFilter(filter);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ---------------------------------------------------------------
          // Status filters
          // ---------------------------------------------------------------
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
                for (final CameraStatusFilter filter in CameraStatusFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: TerraChip(
                      label: cameraStatusFilterLabel(filter),
                      selected: center.statusFilter == filter,
                      count: center.countForStatusFilter(filter),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        center.setStatusFilter(filter);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ---------------------------------------------------------------
          // Sort
          // ---------------------------------------------------------------
          Row(
            children: <Widget>[
              MonoText(
                'Sort',
                size: 8,
                color: AppColors.textMuted,
                letterSpacing: 0.8,
              ),
              const SizedBox(width: 8),
              for (final CameraSort sort in CameraSort.values)
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: TerraChip(
                    label: cameraSortLabel(sort),
                    selected: center.sort == sort,
                    onTap: () => center.setSort(sort),
                  ),
                ),
              const Spacer(),
              IconButton(
                onPressed: center.toggleSortDirection,
                icon: Icon(
                  center.sortAscending
                      ? Icons.arrow_upward
                      : Icons.arrow_downward,
                  size: 15,
                  color: AppColors.textSecondary,
                ),
                tooltip: center.sortAscending
                    ? tr('Ascending - tap for descending')
                    : tr('Descending - tap for ascending'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // ---------------------------------------------------------------
          // Snapshot explainer
          // ---------------------------------------------------------------
          TerraCard(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            borderColor: AppColors.border,
            child: Row(
              children: <Widget>[
                Icon(Icons.schedule, size: 13, color: AppColors.textMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr('Static snapshots, not live video. Frames arrive within ''~2 minutes; anything older is flagged as stale so it is ''never mistaken for live footage.'),
                    style: AppText.micro.copyWith(
                      fontSize: 9.5,
                      color: AppColors.textMuted,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ---------------------------------------------------------------
          // The grid
          // ---------------------------------------------------------------
          if (cameras.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 26),
              child: Column(
                children: <Widget>[
                   EmptyState(
                    icon: Icons.videocam_off_outlined,
                    title: tr('No cameras match'),
                    message: tr('Try another floor or status, or clear the search.'),
                  ),
                  const SizedBox(height: 12),
                  if (hasFilters)
                    GhostButton(
                      label: tr('Clear filters'),
                      icon: Icons.filter_alt_outlined,
                      expanded: false,
                      height: 34,
                      fontSize: 11,
                      onTap: () {
                        _searchController.clear();
                        center.clearCameraFilters();
                        setState(() {});
                      },
                    ),
                ],
              ),
            )
          else
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final int columns = constraints.maxWidth >= 1000
                    ? 3
                    : (constraints.maxWidth >= 620 ? 2 : 1);
                const double gap = 12;
                final double itemWidth =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;

                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: <Widget>[
                    for (final Camera camera in cameras)
                      SizedBox(
                        width: itemWidth,
                        child: _CameraTile(
                          camera: camera,
                          onTap: () => showCameraDetailSheet(context, camera.id),
                        ),
                      ),
                  ],
                );
              },
            ),
          const SizedBox(height: 18),
           DemoFooter(
            text: tr('Stills refresh from the local demo dataset.'),
          ),
        ],
      ),
    );
  }
}

/// One camera card: snapshot, status, identity, frame age, floor, resolution
/// and a small health bar.
class _CameraTile extends StatelessWidget {
  const _CameraTile({required this.camera, required this.onTap});

  final Camera camera;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color statusColor = cameraStatusColor(camera.status);
    final Color healthTone = healthColor(camera.health);

    return TerraCard(
      padding: const EdgeInsets.all(9),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CameraSnapshot(camera: camera, radius: 10),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              StatusDot(color: statusColor, size: 5.5),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  cameraStatusLabel(camera.status),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.micro.copyWith(
                    fontSize: 9.5,
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              if (camera.isStaleButOnline)
                TerraPill(
                  label: tr('Stale'),
                  color: AppColors.warning,
                  background: AppColors.surfaceHigh,
                  size: 7,
                ),
              if (camera.flagged) ...<Widget>[
                const SizedBox(width: 5),
                TerraPill(
                  label: tr('Flagged'),
                  color: AppColors.warning,
                  background: AppColors.surfaceHigh,
                  size: 7,
                ),
              ],
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  tr(camera.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.cardTitle.copyWith(fontSize: 12.5),
                ),
              ),
              const SizedBox(width: 6),
              MonoText(
                camera.id,
                size: 8,
                color: AppColors.textMuted,
                letterSpacing: 0.4,
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            tr('${camera.zone} - ${camera.floorName} - ${camera.resolution}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.micro.copyWith(
              fontSize: 9.5,
              color: AppColors.textMuted,
            ),
          ),
          if (camera.status == CameraStatus.offline) ...<Widget>[
            const SizedBox(height: 7),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.dangerFaint,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.danger.withAlpha(70)),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.signal_wifi_off,
                    size: 11,
                    color: AppColors.danger,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      tr('No signal - last frame ${camera.ageLabel}. Check power '
                      'and network before trusting this view.'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.micro.copyWith(
                        fontSize: 9,
                        color: AppColors.danger,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Icon(Icons.schedule, size: 11, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  tr('Last update ${camera.ageLabel} '
                  '(${shortClockLabel(camera.lastCapture)})'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.micro.copyWith(
                    fontSize: 9.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                tr('${camera.health}% health'),
                style: AppText.mono(
                  size: 8,
                  color: healthTone,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(2),
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: camera.health / 100,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: healthTone,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  tr(camera.zone),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.micro.copyWith(
                    fontSize: 9,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 10,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
