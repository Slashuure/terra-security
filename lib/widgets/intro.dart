import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// ANIMATED INTRO  ("cold open")
/// ---------------------------------------------------------------------------
/// A ~2.5 second opening sequence, built with nothing but Flutter's own
/// animation classes - no assets, no packages, so it runs identically in
/// FlutLab's web preview and on a phone:
///
///   1. a hairline technical grid fades in behind everything
///   2. the lime aperture ring draws itself, tick by tick
///   3. the "terra" wordmark rises into place
///   4. "SECURITY" tracks out to its final letter spacing
///   5. a thin progress bar fills, then the whole frame fades away
///
/// HOW IT WORKS
/// There is exactly ONE [AnimationController] running 0 -> 1. Every element
/// reads that single value through its own [_segment] window, like a timeline
/// with layers. One controller means the whole sequence is always in sync,
/// and it is far cheaper than five controllers fighting each other.
///
/// Tapping anywhere (or the SKIP hint) jumps to the end, so the intro can never
/// trap the user.
/// ---------------------------------------------------------------------------
class TerraIntro extends StatefulWidget {
  const TerraIntro({super.key, required this.onFinished});

  /// Called exactly once, when the sequence ends or the user skips it.
  final VoidCallback onFinished;

  @override
  State<TerraIntro> createState() => _TerraIntroState();
}

class _TerraIntroState extends State<TerraIntro>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  /// Guards against `onFinished` firing twice (status listener + a tap at the
  /// same moment). The parent uses it to swap in the app shell.
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );
    _controller.addStatusListener(_handleStatus);
    _controller.forward();
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _finish();
    }
  }

  void _finish() {
    if (_finished || !mounted) {
      return;
    }
    _finished = true;
    widget.onFinished();
  }

  void _skip() {
    if (_finished) {
      return;
    }
    _controller.animateTo(
      1,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatus);
    _controller.dispose();
    super.dispose();
  }

  /// Maps the global 0..1 value onto a local 0..1 window: [_segment] returns 0
  /// before [begin], 1 after [end], and a smooth value in between. This is how
  /// one controller drives a staggered timeline.
  static double _segment(double t, double begin, double end) {
    if (end <= begin) {
      return t >= end ? 1 : 0;
    }
    final double value = (t - begin) / (end - begin);
    if (value < 0) {
      return 0;
    }
    if (value > 1) {
      return 1;
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skip,
      // The background colour is AppColors.bg - the exact same token the rest
      // of the app uses, so the intro never flashes a different shade.
      child: ColoredBox(
        color: AppColors.bg,
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? child) {
              final double t = _controller.value;

              // Each layer of the timeline.
              final double ring =
                  Curves.easeInOutCubic.transform(_segment(t, 0.04, 0.62));
              final double word =
                  Curves.easeOutCubic.transform(_segment(t, 0.26, 0.68));
              final double label =
                  Curves.easeOutCubic.transform(_segment(t, 0.42, 0.80));
              final double bar = _segment(t, 0.50, 0.96);
              final double exit =
                  Curves.easeInCubic.transform(_segment(t, 0.93, 1.0));
              final double visible = 1 - exit;

              return Stack(
                children: <Widget>[
                  // 1. Grid + glow + scan sweep.
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _IntroBackdropPainter(progress: t),
                    ),
                  ),

                  // 2 + 3 + 4. Mark, wordmark, label.
                  Center(
                    child: Transform.translate(
                      offset: Offset(0, -18 * exit),
                      child: Opacity(
                        opacity: visible,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            SizedBox(
                              width: 112,
                              height: 112,
                              child: CustomPaint(
                                painter: _IntroRingPainter(
                                  progress: ring,
                                  glow: label,
                                ),
                              ),
                            ),
                            const SizedBox(height: 30),
                            Opacity(
                              opacity: word,
                              child: Transform.translate(
                                offset: Offset(0, (1 - word) * 16),
                                child: Text(
                                  tr('terra'),
                                  style: AppText.h1.copyWith(
                                    fontSize: 46,
                                    letterSpacing: -2.0,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            // The tracking widens as the label appears - the
                            // classic "modern" title reveal.
                            Opacity(
                              opacity: label,
                              child: Text(
                                tr('SECURITY'),
                                style: AppText.mono(
                                  size: 9,
                                  color: AppColors.lime,
                                  weight: FontWeight.w600,
                                  letterSpacing: 3 + 6 * (1 - label),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 5. Status line + progress bar.
                  Positioned(
                    left: 32,
                    right: 32,
                    bottom: 44,
                    child: Opacity(
                      opacity: visible,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Text(
                                tr('LINKING CAMERAS'),
                                style: AppText.mono(
                                  size: 8,
                                  color: AppColors.textMuted,
                                  letterSpacing: 1.4,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                tr('${(bar * 100).round()}%'),
                                style: AppText.mono(
                                  size: 8,
                                  color: AppColors.lime,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 9),
                          // Same proven "fill from the left" pattern as the
                          // dashboard stat cards.
                          Container(
                            height: 2,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceHigh,
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: bar,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.lime,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: Opacity(
                              opacity: label * 0.9,
                              child: Text(
                                tr('TAP ANYWHERE TO SKIP'),
                                style: AppText.mono(
                                  size: 7.5,
                                  color: AppColors.textMuted,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The background layer: technical grid, soft lime glow, and a slow scan band.
/// Everything scales with [progress] so it arrives with the rest of the intro.
class _IntroBackdropPainter extends CustomPainter {
  const _IntroBackdropPainter({required this.progress});

  final double progress;

  static const Color _transparent = Color(0x00000000);

  @override
  void paint(Canvas canvas, Size size) {
    // -- 1. hairline grid ---------------------------------------------------
    final double gridFade =
        (progress * 2.2).clamp(0.0, 1.0).toDouble();
    if (gridFade > 0) {
      final Paint grid = Paint()
        ..strokeWidth = 1
        ..color = Color.lerp(_transparent, const Color(0x0DFFFFFF), gridFade)!;

      const double step = 26;
      for (double x = 0; x <= size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
      }
      for (double y = 0; y <= size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
      }
    }

    // -- 2. soft radial glow ------------------------------------------------
    final double glow =
        Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0).toDouble());
    final Offset center = Offset(size.width / 2, size.height * 0.42);
    final double radius = size.shortestSide * 0.85;
    final Rect glowRect = Rect.fromCircle(center: center, radius: radius);

    final Paint glowPaint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          Color.lerp(_transparent, AppColors.limeFaint, glow)!,
          _transparent,
        ],
      ).createShader(glowRect);
    canvas.drawCircle(center, radius, glowPaint);

    // -- 3. scan band -------------------------------------------------------
    // A wide, very faint lime band that travels down the screen once. It is
    // what gives the frame the feeling of a system booting up.
    final double sweep = Curves.easeInOutCubic.transform(
      progress.clamp(0.0, 1.0).toDouble(),
    );
    final double y = size.height * (0.12 + 0.76 * sweep);
    final Rect band = Rect.fromLTWH(0, y - 30, size.width, 60);
    final Paint bandPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[_transparent, AppColors.limeFaint, _transparent],
      ).createShader(band);
    canvas.drawRect(band, bandPaint);
  }

  @override
  bool shouldRepaint(covariant _IntroBackdropPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

/// The aperture mark: tick ring, progress arc, blades, centre dot.
/// [progress] drives the arc and the blades; [glow] fades the halo in.
class _IntroRingPainter extends CustomPainter {
  const _IntroRingPainter({required this.progress, required this.glow});

  final double progress;
  final double glow;

  static const Color _transparent = Color(0x00000000);

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 4;
    if (radius <= 2) {
      return;
    }

    // Halo
    if (glow > 0.01) {
      final Paint halo = Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            Color.lerp(_transparent, AppColors.limeSoft, glow)!,
            _transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: center, radius: radius * 1.9),
        );
      canvas.drawCircle(center, radius * 1.9, halo);
    }

    // Tick ring, brighter on the right so it reads as a dial.
    final Paint tick = Paint()..strokeWidth = 1;
    for (int i = 0; i < 48; i++) {
      final double angle = i * (2 * math.pi / 48);
      final bool major = i % 4 == 0;
      final double inner = radius - (major ? 6 : 3);
      final Offset direction = Offset(math.cos(angle), math.sin(angle));
      tick.color = Color.lerp(
        AppColors.border,
        AppColors.textMuted,
        i / 48,
      )!;
      canvas.drawLine(
        center + direction * inner,
        center + direction * radius,
        tick,
      );
    }

    // Progress arc
    if (progress > 0.001) {
      final Paint arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = AppColors.lime;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - 13),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arc,
      );
    }

    // Aperture blades, opening as the ring fills.
    final Paint blade = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = Color.lerp(
        AppColors.surfaceHigh,
        AppColors.lime,
        0.25 + 0.55 * progress,
      )!;

    for (int i = 0; i < 3; i++) {
      final double angle =
          -math.pi / 2 + i * (2 * math.pi / 3) + (1 - progress) * 0.6;
      final Offset start = center +
          Offset(math.cos(angle), math.sin(angle)) * (radius * 0.20);
      final Offset end = center +
          Offset(math.cos(angle + 1.05), math.sin(angle + 1.05)) *
              (radius * (0.20 + 0.55 * progress));
      canvas.drawLine(start, end, blade);
    }

    // Centre dot
    canvas.drawCircle(
      center,
      1.4 + 1.6 * progress,
      Paint()..color = AppColors.lime,
    );
  }

  @override
  bool shouldRepaint(covariant _IntroRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.glow != glow;
  }
}
