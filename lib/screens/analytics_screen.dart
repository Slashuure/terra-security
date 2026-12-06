import 'package:flutter/material.dart';

import '../models.dart';
import '../security_center.dart';
import '../services/csv_export.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// ANALYTICS AND REPORTS
/// ---------------------------------------------------------------------------
/// Every number on this page is calculated from the same incident, camera and
/// maintenance lists the rest of the app uses. Nothing is hardcoded.
///
/// The range chips filter the incident, maintenance and trend calculations.
/// Camera uptime is an estimated demo heuristic (connection + freshness +
/// maintenance state), not a vendor SLA, and the page says so.
/// ---------------------------------------------------------------------------
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  AnalyticsRange _range = AnalyticsRange.week;
  bool _exporting = false;

  Future<void> _export(String filename, String csv) async {
    if (_exporting) {
      return;
    }
    setState(() {
      _exporting = true;
    });
    final String message = await exportCsvFile(filename: filename, csv: csv);
    if (!mounted) {
      return;
    }
    setState(() {
      _exporting = false;
    });
    showToast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final List<AlertEvent> incidents = center.incidentsInRange(_range);
    final List<ChartSegment> categories = <ChartSegment>[
      for (final AlertKind kind in AlertKind.values)
        ChartSegment(
          label: alertKindLabel(kind),
          value: (center.incidentCountByCategory[kind] ?? 0).toDouble(),
          color: alertKindColor(kind),
        ),
    ];
    final List<CameraActivity> active = center.mostActiveCameras(_range);
    final List<CameraActivity> problematic =
        center.mostProblematicCameras(_range);

    final List<ChartSegment> activeSegments = <ChartSegment>[
      for (final CameraActivity activity in active)
        ChartSegment(
          label: activity.cameraId,
          value: activity.incidents.toDouble(),
          color: AppColors.lime,
        ),
    ];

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
                          'ANALYTICS AND REPORTS',
                          size: 8,
                          color: AppColors.lime,
                          letterSpacing: 1,
                        ),
                        const SizedBox(height: 3),
                        Text(tr('Analytics'), style: AppText.h3.copyWith(fontSize: 16)),
                      ],
                    ),
                  ),
                  GhostButton(
                    label: _exporting ? tr('Exporting...') : tr('Export'),
                    icon: Icons.download_outlined,
                    expanded: false,
                    height: 34,
                    fontSize: 10.5,
                    onTap: _exporting
                        ? null
                        : () => _export(
                              'terra-analytics-${analyticsRangeDays(_range)}d.csv',
                              center.buildAnalyticsCsv(_range),
                            ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 26),
                children: <Widget>[
                  // -------------------------------------------------------
                  // Date filters
                  // -------------------------------------------------------
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        for (final AnalyticsRange range in AnalyticsRange.values)
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: TerraChip(
                              label: analyticsRangeName(range),
                              selected: _range == range,
                              onTap: () => setState(() {
                                _range = range;
                              }),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('Since ${dateTimeLabel(center.rangeStart(_range))} - '
                    '${incidents.length} incident${incidents.length == 1 ? '' : 's'} in range'),
                    style: AppText.micro.copyWith(
                      fontSize: 9.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // -------------------------------------------------------
                  // Headline stats
                  // -------------------------------------------------------
                  LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints constraints) {
                      const double gap = 10;
                      final int columns = constraints.maxWidth >= 900
                          ? 3
                          : (constraints.maxWidth >= 600 ? 2 : 2);
                      final double width =
                          (constraints.maxWidth - gap * (columns - 1)) / columns;

                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: <Widget>[
                          SizedBox(
                            width: width,
                            child: _MetricCard(
                              label: tr('Daily incidents'),
                              value: '${center.incidentsTodayCount()}',
                              note: tr('Since midnight'),
                              icon: Icons.today_outlined,
                              tone: AppColors.info,
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _MetricCard(
                              label: tr('Weekly incidents'),
                              value: '${center.incidentsThisWeekCount()}',
                              note: tr('Last 7 days'),
                              icon: Icons.date_range_outlined,
                              tone: AppColors.lime,
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _MetricCard(
                              label: tr('Monthly incidents'),
                              value: '${center.incidentsThisMonthCount()}',
                              note: tr('Last 30 days'),
                              icon: Icons.calendar_today_outlined,
                              tone: AppColors.warning,
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _MetricCard(
                              label: tr('Resolution rate'),
                              value: '${(center.resolutionRate(_range) * 100).round()}%',
                              note: tr('${(center.acknowledgementRate(_range) * 100).round()}% acknowledged'),
                              icon: Icons.task_alt,
                              tone: AppColors.online,
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _MetricCard(
                              label: tr('Mean time to resolve'),
                              value: durationLabel(center.meanTimeToResolve(_range)),
                              note: tr('From logged to resolved'),
                              icon: Icons.timer_outlined,
                              tone: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: _MetricCard(
                              label: tr('Camera uptime'),
                              value: '${center.siteUptimePercent}%',
                              note: tr('Estimated across ${center.totalCount} cameras'),
                              icon: Icons.sensors,
                              tone: healthColor(center.siteUptimePercent),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),

                  // -------------------------------------------------------
                  // Trend
                  // -------------------------------------------------------
                  _Panel(
                    title: tr('Incident trend'),
                    subtitle: analyticsRangeName(_range),
                    icon: Icons.timeline,
                    trailing: TerraPill(
                      label: tr('${incidents.length} logged'),
                      color: AppColors.textSecondary,
                      background: AppColors.surfaceHigh,
                      size: 7,
                    ),
                    child: TrendChart(
                      points: center.incidentTrend(_range),
                      height: 170,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // -------------------------------------------------------
                  // Categories + uptime
                  // -------------------------------------------------------
                  _ResponsivePair(
                    left: _Panel(
                      title: tr('Incident categories'),
                      subtitle: tr('All logged incidents'),
                      icon: Icons.category_outlined,
                      child: HBarChart(segments: categories),
                    ),
                    right: _Panel(
                      title: tr('Camera uptime'),
                      subtitle: tr('Estimated demo heuristic'),
                      icon: Icons.speed,
                      child: _UptimeBlock(center: center),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // -------------------------------------------------------
                  // Cameras
                  // -------------------------------------------------------
                  _ResponsivePair(
                    left: _Panel(
                      title: tr('Most active cameras'),
                      subtitle: analyticsRangeName(_range),
                      icon: Icons.local_fire_department_outlined,
                      child: activeSegments.isEmpty
                          ?  EmptyState(
                              icon: Icons.videocam_outlined,
                              title: tr('No incidents in range'),
                              message: tr('No camera raised an incident in this '
                                  'window.'),
                            )
                          : HBarChart(
                              segments: activeSegments,
                              labelWidth: 70,
                            ),
                    ),
                    right: _Panel(
                      title: tr('Most problematic cameras'),
                      subtitle: tr('Incidents + maintenance weight'),
                      icon: Icons.build_outlined,
                      child: problematic.isEmpty
                          ?  EmptyState(
                              icon: Icons.check_circle_outline,
                              title: tr('Nothing flagged'),
                              message: tr('No camera needed attention in this '
                                  'window.'),
                            )
                          : Column(
                              children: <Widget>[
                                for (int i = 0; i < problematic.length; i++)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      bottom: i == problematic.length - 1 ? 0 : 9,
                                    ),
                                    child: _ProblemRow(activity: problematic[i]),
                                  ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // -------------------------------------------------------
                  // Performance
                  // -------------------------------------------------------
                  _Panel(
                    title: tr('Security performance overview'),
                    subtitle: tr('Response quality for ${analyticsRangeName(_range).toLowerCase()}'),
                    icon: Icons.show_chart,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _PerformanceBar(
                          label: tr('Incidents resolved'),
                          value: center.resolutionRate(_range),
                          display:
                              '${(center.resolutionRate(_range) * 100).round()}%',
                          color: AppColors.online,
                        ),
                        const SizedBox(height: 10),
                        _PerformanceBar(
                          label: tr('Incidents acknowledged'),
                          value: center.acknowledgementRate(_range),
                          display:
                              '${(center.acknowledgementRate(_range) * 100).round()}%',
                          color: AppColors.warning,
                        ),
                        const SizedBox(height: 10),
                        _PerformanceBar(
                          label: tr('Camera availability'),
                          value: center.siteUptimePercent / 100,
                          display: '${center.siteUptimePercent}%',
                          color: AppColors.lime,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            TerraPill(
                              label:
                                  tr('${center.criticalActiveCount} critical open'),
                              color: center.criticalActiveCount == 0
                                  ? AppColors.online
                                  : AppColors.danger,
                              background: AppColors.surfaceHigh,
                              size: 7.5,
                            ),
                            TerraPill(
                              label: tr('${center.openMaintenanceCount} open maintenance'),
                              color: center.openMaintenanceCount == 0
                                  ? AppColors.online
                                  : AppColors.warning,
                              background: AppColors.surfaceHigh,
                              size: 7.5,
                            ),
                            TerraPill(
                              label:
                                  tr('${center.staleCount} stale camera${center.staleCount == 1 ? '' : 's'}'),
                              color: center.staleCount == 0
                                  ? AppColors.online
                                  : AppColors.warning,
                              background: AppColors.surfaceHigh,
                              size: 7.5,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // -------------------------------------------------------
                  // Export options
                  // -------------------------------------------------------
                  TerraCard(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          tr('Export reports'),
                          style: AppText.cardTitle.copyWith(fontSize: 12.5),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('CSV downloads generated from the same records the '
                          'charts use.'),
                          style: AppText.micro.copyWith(
                            fontSize: 9.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            GhostButton(
                              label: tr('Analytics CSV'),
                              icon: Icons.show_chart,
                              expanded: false,
                              height: 36,
                              fontSize: 10.5,
                              onTap: _exporting
                                  ? null
                                  : () => _export(
                                        'terra-analytics-${analyticsRangeDays(_range)}d.csv',
                                        center.buildAnalyticsCsv(_range),
                                      ),
                            ),
                            GhostButton(
                              label: tr('Incident CSV'),
                              icon: Icons.receipt_long_outlined,
                              expanded: false,
                              height: 36,
                              fontSize: 10.5,
                              onTap: _exporting
                                  ? null
                                  : () => _export(
                                        'terra-incidents.csv',
                                        center.buildIncidentCsv(),
                                      ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                   DemoFooter(
                    text: tr('Uptime is an estimated heuristic over the demo data, '
                        'not a vendor SLA. Export is real CSV.'),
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
// LAYOUT HELPERS
// ---------------------------------------------------------------------------

/// Two panels side by side on wide screens, stacked on phones.
class _ResponsivePair extends StatelessWidget {
  const _ResponsivePair({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        const double gap = 10;
        final bool wide = constraints.maxWidth >= 760;
        final double width =
            wide ? (constraints.maxWidth - gap) / 2 : constraints.maxWidth;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            SizedBox(width: width, child: left),
            SizedBox(width: width, child: right),
          ],
        );
      },
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return TerraCard(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconTile(
                icon,
                size: 28,
                iconSize: 14,
                color: AppColors.lime,
                background: AppColors.limeFaint,
                radius: 9,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.cardTitle.copyWith(fontSize: 12.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 6),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.note,
    required this.icon,
    required this.tone,
  });

  final String label;
  final String value;
  final String note;
  final IconData icon;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return TerraCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: MonoText(
                  label,
                  size: 7.6,
                  color: AppColors.textMuted,
                  letterSpacing: 0.5,
                  maxLines: 2,
                ),
              ),
              IconTile(
                icon,
                size: 24,
                iconSize: 13,
                radius: 8,
                color: tone,
                background: AppColors.surfaceHigh,
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AppText.metric.copyWith(fontSize: 26, color: tone),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            note,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.micro.copyWith(
              fontSize: 9,
              color: AppColors.textMuted,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _UptimeBlock extends StatelessWidget {
  const _UptimeBlock({required this.center});

  final SecurityCenter center;

  @override
  Widget build(BuildContext context) {
    int excellent = 0;
    int fair = 0;
    int poor = 0;
    Camera? worst;
    int worstScore = 101;

    for (final Camera camera in center.cameras) {
      final int score = center.estimatedUptime(camera);
      if (score >= 90) {
        excellent++;
      } else if (score >= 60) {
        fair++;
      } else {
        poor++;
      }
      if (score < worstScore) {
        worstScore = score;
        worst = camera;
      }
    }

    final Camera? lowest = worst;
    final List<ChartSegment> segments = <ChartSegment>[
      ChartSegment(
        label: '90-100%',
        value: excellent.toDouble(),
        color: AppColors.online,
      ),
      ChartSegment(label: '60-89%', value: fair.toDouble(), color: AppColors.warning),
      ChartSegment(label: tr('Below 60%'), value: poor.toDouble(), color: AppColors.danger),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            DonutChart(
              segments: segments,
              size: 104,
              centerValue: '${center.siteUptimePercent}%',
              centerLabel: 'Estimated',
            ),
            const SizedBox(width: 8),
            Expanded(child: ChartLegend(segments: segments, wrap: false)),
          ],
        ),
        if (lowest != null) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.arrow_downward,
                  size: 12,
                  color: healthColor(worstScore),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tr('Lowest: ${lowest.id} ${lowest.name} at $worstScore%'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.micro.copyWith(
                      fontSize: 9,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ProblemRow extends StatelessWidget {
  const _ProblemRow({required this.activity});

  final CameraActivity activity;

  @override
  Widget build(BuildContext context) {
    final int score =
        activity.incidents + activity.maintenanceRequests * 2;
    final Color tone = healthColor(activity.uptimePercent);

    return Row(
      children: <Widget>[
        IconTile(
          Icons.videocam_outlined,
          size: 28,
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
              Text(
                tr('${activity.cameraId} ${activity.cameraName}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.bodyBright.copyWith(fontSize: 11.5),
              ),
              const SizedBox(height: 2),
              Text(
                tr('${activity.incidents} incident${activity.incidents == 1 ? '' : 's'} - '
                '${activity.maintenanceRequests} maintenance - '
                '${activity.uptimePercent}% uptime'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.micro.copyWith(
                  fontSize: 8.8,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        TerraPill(
          label: tr('score $score'),
          color: tone,
          background: AppColors.surfaceHigh,
          size: 7,
        ),
      ],
    );
  }
}

class _PerformanceBar extends StatelessWidget {
  const _PerformanceBar({
    required this.label,
    required this.value,
    required this.display,
    required this.color,
  });

  final String label;
  final double value;
  final String display;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final double clamped = value < 0 ? 0 : (value > 1 ? 1 : value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: AppText.micro.copyWith(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            MonoText(
              display,
              size: 9,
              color: color,
              letterSpacing: 0.2,
            ),
          ],
        ),
        const SizedBox(height: 5),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: clamped),
          duration: const Duration(milliseconds: 750),
          curve: Curves.easeOutCubic,
          builder: (BuildContext context, double animated, Widget? child) {
            return Container(
              height: 7,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: animated,
                  child: Container(
                    height: 7,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
