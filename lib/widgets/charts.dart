import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import 'common.dart';

/// ---------------------------------------------------------------------------
/// CHARTS
/// ---------------------------------------------------------------------------
/// Four small chart widgets, drawn with Flutter's own canvas. No chart package
/// is added, which keeps `pub get` dependency-free.
///
/// Every chart takes the values it draws from the caller, so the dashboard's
/// numbers and its charts can never disagree.
/// ---------------------------------------------------------------------------

/// One slice / bar of a chart.
class ChartSegment {
  const ChartSegment({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}

// ---------------------------------------------------------------------------
// TREND (line + area)
// ---------------------------------------------------------------------------

class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.points,
    this.color,
    this.height = 150,
  });

  final List<ChartPoint> points;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final Color lineColor = color ?? AppColors.lime;
    return SizedBox(
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (BuildContext context, double value, Widget? child) {
          return CustomPaint(
            painter: _TrendPainter(
              points: points,
              color: lineColor,
              progress: value,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter({
    required this.points,
    required this.color,
    required this.progress,
  });

  final List<ChartPoint> points;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 || size.width < 60 || size.height < 50) {
      return;
    }

    const double left = 24;
    const double right = 4;
    const double top = 8;
    const double bottom = 18;
    final double chartWidth = size.width - left - right;
    final double chartHeight = size.height - top - bottom;
    if (chartWidth <= 0 || chartHeight <= 0) {
      return;
    }

    double maxValue = 1;
    for (final ChartPoint point in points) {
      if (point.value > maxValue) {
        maxValue = point.value;
      }
    }

    final Paint grid = Paint()
      ..color = const Color(0x14FFFFFF)
      ..strokeWidth = 0.8;

    for (int i = 0; i <= 4; i++) {
      final double y = top + chartHeight * i / 4;
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), grid);
      _drawLabel(
        canvas,
        (maxValue * (1 - i / 4)).round().toString(),
        Offset(left - 5, y - 5),
        size: 7,
        align: TextAlign.right,
      );
    }

    final double baseline = top + chartHeight;
    final List<Offset> nodes = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final double x = left + chartWidth * (i / (points.length - 1));
      final double ratio = points[i].value / maxValue;
      final double y = baseline - chartHeight * ratio * progress;
      nodes.add(Offset(x, y));
    }

    // Filled area under the line
    final Path area = Path()..moveTo(nodes.first.dx, baseline);
    for (final Offset node in nodes) {
      area.lineTo(node.dx, node.dy);
    }
    area
      ..lineTo(nodes.last.dx, baseline)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[color.withAlpha(64), color.withAlpha(0)],
        ).createShader(
          Rect.fromLTWH(left, top, chartWidth, chartHeight),
        ),
    );

    // The line itself
    final Path line = Path()..moveTo(nodes.first.dx, nodes.first.dy);
    for (int i = 1; i < nodes.length; i++) {
      line.lineTo(nodes[i].dx, nodes[i].dy);
    }
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Points
    for (int i = 0; i < nodes.length; i++) {
      if (i != 0 && i != nodes.length - 1 && i % 2 != 0) {
        continue;
      }
      canvas.drawCircle(nodes[i], 2.4, Paint()..color = color);
    }

    // X labels (every other one, plus the last)
    final int step = points.length > 8 ? 2 : 1;
    for (int i = 0; i < points.length; i++) {
      if (i % step != 0 && i != points.length - 1) {
        continue;
      }
      _drawLabel(
        canvas,
        points[i].label,
        Offset(nodes[i].dx, size.height - 12),
        size: 6.8,
        align: TextAlign.center,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.points != points ||
        oldDelegate.color != color;
  }
}

// ---------------------------------------------------------------------------
// VERTICAL BARS
// ---------------------------------------------------------------------------

class BarsChart extends StatelessWidget {
  const BarsChart({
    super.key,
    required this.points,
    this.color,
    this.height = 150,
  });

  final List<ChartPoint> points;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final Color barColor = color ?? AppColors.lime;
    return SizedBox(
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (BuildContext context, double value, Widget? child) {
          return CustomPaint(
            painter: _BarsPainter(
              points: points,
              color: barColor,
              progress: value,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  const _BarsPainter({
    required this.points,
    required this.color,
    required this.progress,
  });

  final List<ChartPoint> points;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.width < 40 || size.height < 40) {
      return;
    }

    const double top = 14;
    const double bottom = 18;
    final double chartHeight = size.height - top - bottom;
    if (chartHeight <= 0) {
      return;
    }

    double maxValue = 1;
    for (final ChartPoint point in points) {
      if (point.value > maxValue) {
        maxValue = point.value;
      }
    }

    final double slot = size.width / points.length;
    final double barWidth = slot * 0.52;
    final double baseline = top + chartHeight;

    final Paint track = Paint()..color = const Color(0x10FFFFFF);
    for (int i = 0; i < points.length; i++) {
      final double centerX = slot * (i + 0.5);
      final double x = centerX - barWidth / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, top, barWidth, chartHeight),
          const Radius.circular(4),
        ),
        track,
      );

      final double ratio = points[i].value / maxValue;
      final double barHeight = chartHeight * ratio * progress;
      if (barHeight > 0.5) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, baseline - barHeight, barWidth, barHeight),
            const Radius.circular(4),
          ),
          Paint()..color = color,
        );
      }

      if (points[i].value > 0) {
        _drawLabel(
          canvas,
          points[i].value.round().toString(),
          Offset(centerX, baseline - barHeight - 11),
          size: 7,
          color: AppColors.textSecondary,
          align: TextAlign.center,
          bold: true,
        );
      }

      _drawLabel(
        canvas,
        points[i].label,
        Offset(centerX, size.height - 12),
        size: 6.5,
        align: TextAlign.center,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarsPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.points != points ||
        oldDelegate.color != color;
  }
}

// ---------------------------------------------------------------------------
// DONUT
// ---------------------------------------------------------------------------

class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.segments,
    this.size = 148,
    this.centerValue = '',
    this.centerLabel = '',
  });

  final List<ChartSegment> segments;
  final double size;
  final String centerValue;
  final String centerLabel;

  @override
  Widget build(BuildContext context) {
    double total = 0;
    for (final ChartSegment segment in segments) {
      total += segment.value;
    }

    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (BuildContext context, double value, Widget? child) {
          return Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Positioned.fill(
                child: CustomPaint(
                  painter: _DonutPainter(
                    segments: segments,
                    total: total,
                    progress: value,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    centerValue,
                    style: AppText.h2.copyWith(fontSize: 22),
                  ),
                  const SizedBox(height: 2),
                  MonoText(
                    centerLabel,
                    size: 7,
                    color: AppColors.textMuted,
                    letterSpacing: 0.7,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.segments,
    required this.total,
    required this.progress,
  });

  final List<ChartSegment> segments;
  final double total;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 10;
    if (radius <= 4) {
      return;
    }
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..color = AppColors.surfaceHigh,
    );

    if (total <= 0) {
      return;
    }

    double start = -math.pi / 2;
    for (final ChartSegment segment in segments) {
      if (segment.value <= 0) {
        continue;
      }
      final double full = (segment.value / total) * math.pi * 2;
      final double sweep = full * progress;
      final double gap = sweep > 0.08 ? 0.035 : 0;
      final double drawSweep = sweep - gap;
      if (drawSweep > 0) {
        canvas.drawArc(
          rect,
          start + gap / 2,
          drawSweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 13
            ..strokeCap = StrokeCap.butt
            ..color = segment.color,
        );
      }
      start += full;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.total != total ||
        oldDelegate.segments != segments;
  }
}

// ---------------------------------------------------------------------------
// HORIZONTAL BARS (categories / floors)
// ---------------------------------------------------------------------------

class HBarChart extends StatelessWidget {
  const HBarChart({
    super.key,
    required this.segments,
    this.labelWidth = 92,
  });

  final List<ChartSegment> segments;
  final double labelWidth;

  @override
  Widget build(BuildContext context) {
    double total = 0;
    for (final ChartSegment segment in segments) {
      if (segment.value > total) {
        total = segment.value;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < segments.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == segments.length - 1 ? 0 : 11),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: labelWidth,
                  child: Text(
                    segments[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.micro.copyWith(
                      fontSize: 10,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _HBar(
                    fraction: total <= 0 ? 0 : segments[i].value / total,
                    color: segments[i].color,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 22,
                  child: Text(
                    segments[i].value.round().toString(),
                    textAlign: TextAlign.right,
                    style: AppText.mono(
                      size: 9,
                      color: AppColors.textPrimary,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _HBar extends StatelessWidget {
  const _HBar({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final double target = fraction < 0 ? 0 : (fraction > 1 ? 1 : fraction);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double value, Widget? child) {
        return Container(
          height: 8,
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: value,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// LEGEND
// ---------------------------------------------------------------------------

class ChartLegend extends StatelessWidget {
  const ChartLegend({super.key, required this.segments, this.wrap = true});

  final List<ChartSegment> segments;

  /// True inside a Wrap-friendly row; false stacks the items vertically.
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final List<Widget> items = <Widget>[
      for (final ChartSegment segment in segments)
        Padding(
          padding: const EdgeInsets.only(right: 12, bottom: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              StatusDot(color: segment.color, size: 6),
              const SizedBox(width: 5),
              Text(
                segment.label,
                style: AppText.micro.copyWith(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                segment.value.round().toString(),
                style: AppText.mono(
                  size: 9,
                  color: AppColors.textPrimary,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
    ];

    if (!wrap) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items,
      );
    }
    return Wrap(children: items);
  }
}

// ---------------------------------------------------------------------------
// TEXT HELPER
// ---------------------------------------------------------------------------

void _drawLabel(
  Canvas canvas,
  String text,
  Offset position, {
  double size = 7,
  Color? color,
  TextAlign align = TextAlign.left,
  bool bold = false,
}) {
  final TextPainter painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'monospace',
        fontFamilyFallback: AppText.monoFallback,
        fontSize: size,
        color: color ?? AppColors.textMuted,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        letterSpacing: 0.2,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  double dx = position.dx;
  if (align == TextAlign.center) {
    dx -= painter.width / 2;
  } else if (align == TextAlign.right) {
    dx -= painter.width;
  }
  painter.paint(canvas, Offset(dx, position.dy));
}
