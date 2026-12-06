import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import 'common.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// INCIDENT WIDGETS
/// ---------------------------------------------------------------------------
/// Shared rows and pills for the dashboard's recent incidents, the alert queue
/// and the incident history. Keeping them in one file means a severity looks
/// the same everywhere.
/// ---------------------------------------------------------------------------

/// Coloured severity label: Critical / High / Medium / Low.
class SeverityPill extends StatelessWidget {
  const SeverityPill({super.key, required this.severity, this.size = 8});

  final AlertSeverity severity;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TerraPill(
      label: severityLabel(severity),
      color: severityColor(severity),
      background: AppColors.surfaceHigh,
      size: size,
    );
  }
}

/// Open / Acknowledged / Resolved.
class IncidentStatusPill extends StatelessWidget {
  const IncidentStatusPill({super.key, required this.status, this.size = 8});

  final IncidentStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TerraPill(
      label: incidentStatusLabel(status),
      color: incidentStatusColor(status),
      background: AppColors.surfaceHigh,
      size: size,
    );
  }
}

/// One incident line: id, severity, category, description, camera, location,
/// timestamp and status. Used on the dashboard and in the incident screens.
class IncidentRow extends StatelessWidget {
  const IncidentRow({
    super.key,
    required this.incident,
    this.onTap,
    this.showDivider = false,
    this.dense = false,
  });

  final AlertEvent incident;
  final VoidCallback? onTap;
  final bool showDivider;

  /// One-line description instead of two lines (dashboard preview).
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final Color color = alertKindColor(incident.kind);

    final Widget row = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              IconTile(
                alertKindIcon(incident.kind),
                size: 34,
                iconSize: 16,
                color: color,
                background: AppColors.surfaceHigh,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        MonoText(
                          incident.id,
                          size: 8.5,
                          color: AppColors.textMuted,
                          letterSpacing: 0.6,
                        ),
                        SeverityPill(severity: incident.severity, size: 7.5),
                        TerraPill(
                          label: incident.categoryLabel,
                          color: color,
                          background: AppColors.surfaceHigh,
                          size: 7.5,
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      tr(incident.message),
                      maxLines: dense ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.small.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr('${incident.cameraId} - ${incident.locationLabel}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.micro.copyWith(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      incident.timestampLabel,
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
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  IncidentStatusPill(status: incident.status, size: 7),
                  const SizedBox(height: 6),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (!showDivider) {
      return row;
    }

    return Column(
      children: <Widget>[
        row,
        Divider(height: 1, color: AppColors.border),
      ],
    );
  }
}

/// A compact action used on incident cards (Acknowledge / Resolve / Reopen).
class IncidentAction extends StatelessWidget {
  const IncidentAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.color,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final BorderRadius shape = BorderRadius.circular(8);
    final Color foreground = color ?? AppColors.textSecondary;

    return Material(
      color: Colors.transparent,
      borderRadius: shape,
      child: InkWell(
        borderRadius: shape,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surfaceStrong,
            borderRadius: shape,
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 12, color: foreground),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppText.button.copyWith(
                  fontSize: 10.5,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
