import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import 'common.dart';
import 'painters.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// CAMERA SNAPSHOT ("YouTube thumbnail, not live video")
/// ---------------------------------------------------------------------------
/// Shows the newest still frame from one camera, with:
///   * a burnt-in timecode (drawn by the painter)
///   * a freshness badge: FRESH / STALE / OFFLINE
///   * the relative age, e.g. "captured 42s ago"
///   * a thin bar that shrinks as the frame gets older than ~2 minutes
///
/// The rule from the brief - "the last image captured in about the last
/// 2 minutes" - lives in Camera.freshness, so every screen agrees on it.
/// ---------------------------------------------------------------------------
class CameraSnapshot extends StatelessWidget {
  const CameraSnapshot({
    super.key,
    required this.camera,
    this.height,
    this.radius = 12,
    this.showLabels = true,
    this.dim = false,
  });

  final Camera camera;

  /// Fixed pixel height. When null the widget keeps a 16:9 shape.
  final double? height;

  final double radius;

  /// Hide the overlay text (used for tiny thumbnails).
  final bool showLabels;

  /// Darken the frame slightly (used for the non-selected map dots).
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final CameraFreshness freshness = camera.freshness;
    final bool inMaintenance = camera.status == CameraStatus.maintenance;
    final Color accent = inMaintenance
        ? const Color(0xFFF2994A)
        : (freshness == CameraFreshness.fresh
            ? const Color(0xFF7BE38B)
            : (freshness == CameraFreshness.stale
                ? const Color(0xFFF2C14B)
                : const Color(0xFFF2685C)));

    final String badge = inMaintenance
        ? tr('Maintenance')
        : (freshness == CameraFreshness.fresh
            ? tr('Fresh')
            : (freshness == CameraFreshness.stale ? tr('Stale') : tr('No signal')));

    // 1.0 when the frame is brand new, 0.0 once it is two minutes old.
    final double raw = 1 - (camera.captureAge.inSeconds / 120);
    final double barWidth = raw < 0 ? 0.0 : (raw > 1 ? 1.0 : raw);

    final Widget scene = Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // The frame itself
        CustomPaint(
          painter: CameraScenePainter(
            camera: camera,
            stamp: '${camera.id}  ${clockLabel(camera.lastCapture)}',
          ),
        ),

        // Slight darkening so overlay text stays readable
        if (dim)
          Container(color: AppColors.softScrim),

        // Bottom gradient behind the name/age
        if (showLabels)
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0x00000000), AppColors.darkScrim],
                  stops: <double>[0.45, 1],
                ),
              ),
            ),
          ),

        // Camera id, top left
        if (showLabels)
          Positioned(
            left: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.darkScrim,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: AppColors.onImageFaint),
              ),
              child: MonoText(
                camera.id,
                size: 8,
                color: AppColors.onImage,
                letterSpacing: 0.6,
              ),
            ),
          ),

        // Freshness badge, top right
        if (showLabels)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.darkScrim,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: accent.withAlpha(120)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  StatusDot(color: accent, size: 4.5),
                  const SizedBox(width: 4),
                  MonoText(badge, size: 8, color: accent, letterSpacing: 0.6),
                ],
              ),
            ),
          ),

        // Centred message when there is nothing current to show
        if (freshness == CameraFreshness.lost)
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.darkScrim,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.borderStrong),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.videocam_off_outlined,
                    size: 13,
                    color: AppColors.onImageMuted,
                  ),
                  const SizedBox(width: 6),
                  MonoText(
                    camera.status == CameraStatus.offline
                        ? tr('CAMERA OFFLINE')
                        : (inMaintenance ? tr('UNDER MAINTENANCE') : tr('FRAME IS OLD')),
                    size: 8,
                    color: AppColors.onImageMuted,
                    letterSpacing: 0.8,
                  ),
                ],
              ),
            ),
          ),

        // Name + age, bottom left
        if (showLabels)
          Positioned(
            left: 9,
            right: 9,
            bottom: 8,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        tr(camera.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyBright.copyWith(
                          fontSize: 11.5,
                          height: 1.1,
                          color: AppColors.onImage,
                        ),
                      ),
                      const SizedBox(height: 2),
                      MonoText(
                        'CAPTURED ${camera.ageLabel}',
                        size: 7.5,
                        color: accent,
                        letterSpacing: 0.5,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                TerraPill(
                  label: camera.floor,
                  color: AppColors.onImage,
                  background: AppColors.darkScrim,
                  size: 8,
                ),
              ],
            ),
          ),

        // Freshness bar along the bottom edge
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: barWidth,
              child: Container(height: 2, color: accent),
            ),
          ),
        ),
      ],
    );

    // ClipRRect rounds every overlay corner in one go.
    final Widget frame = height == null
        ? AspectRatio(aspectRatio: 16 / 9, child: scene)
        : SizedBox(height: height, width: double.infinity, child: scene);

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: frame,
    );
  }
}
