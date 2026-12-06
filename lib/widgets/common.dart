import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../i18n.dart';
import '../models.dart';
import '../theme.dart';

/// ---------------------------------------------------------------------------
/// SHARED WIDGETS
/// ---------------------------------------------------------------------------
/// Every screen is built from these pieces, which is why the three mock screens
/// look like one product: same card, same pill, same buttons, same logo.
/// Nothing here imports a package - only `flutter/material.dart`.
/// ---------------------------------------------------------------------------

/// A rounded dark panel with a hairline border. The base of nearly every block.
class TerraCard extends StatelessWidget {
  const TerraCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(15),
    this.radius = 20,
    this.color,
    this.borderColor,
    this.gradient,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? borderColor;

  /// Optional gradient (used by the emergency strip and the stat cards).
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final BorderRadius shape = BorderRadius.circular(radius);
    final Color cardColor = color ?? AppColors.surface;
    final Color edgeColor = borderColor ?? AppColors.border;

    final Widget content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? cardColor : null,
        gradient: gradient,
        borderRadius: shape,
        border: Border.all(color: edgeColor),
      ),
      child: child,
    );

    if (onTap == null) {
      return content;
    }

    // Material + InkWell gives the ripple, and the border radius keeps the
    // splash inside the rounded card.
    return Material(
      color: Colors.transparent,
      borderRadius: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: shape,
        onTap: onTap,
        child: content,
      ),
    );
  }
}

/// A small square icon holder with a soft tinted background.
class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    super.key,
    this.size = 36,
    this.iconSize = 17,
    this.background,
    this.color,
    this.radius = 11,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final Color? background;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: color ?? AppColors.textPrimary,
      ),
    );
  }
}

/// Uppercase monospace text - the "system label" voice of the design.
class MonoText extends StatelessWidget {
  const MonoText(
    this.text, {
    super.key,
    this.size = 9.5,
    this.color,
    this.weight = FontWeight.w600,
    this.letterSpacing = 0.9,
    this.uppercase = true,
    this.maxLines = 1,
    this.textAlign,
  });

  final String text;
  final double size;
  final Color? color;
  final FontWeight weight;
  final double letterSpacing;
  final bool uppercase;
  final int maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return Text(
      uppercase ? tr(text).toUpperCase() : tr(text),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      style: AppText.mono(
        size: size,
        color: color,
        weight: weight,
        // Arabic is a joined script: tracked-out letters read as broken words.
        letterSpacing: TerraI18n.isArabic ? 0 : letterSpacing,
      ),
    );
  }
}

/// A tiny status dot.
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.color, this.size = 6});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// A rounded label, e.g. "FIRE" in red or "G" for a floor.
class TerraPill extends StatelessWidget {
  const TerraPill({
    super.key,
    required this.label,
    this.color,
    this.background,
    this.icon,
    this.size = 9,
  });

  final String label;
  final Color? color;
  final Color? background;
  final IconData? icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Color foreground = color ?? AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: background ?? AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: size + 2, color: foreground),
            const SizedBox(width: 4),
          ],
          MonoText(
            label,
            size: size,
            color: foreground,
            letterSpacing: 0.7,
          ),
        ],
      ),
    );
  }
}

/// A filter chip used on the camera screen.
class TerraChip extends StatelessWidget {
  const TerraChip({
    super.key,
    required this.label,
    required this.selected,
    this.count,
    this.onTap,
  });

  final String label;
  final bool selected;
  final int? count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius shape = BorderRadius.circular(999);
    return Material(
      color: Colors.transparent,
      borderRadius: shape,
      child: InkWell(
        borderRadius: shape,
        onTap: onTap,
        // AnimatedContainer fades the fill and the border when the selection
        // changes, so picking a filter feels smooth instead of snapping.
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.lime : AppColors.surfaceStrong,
            borderRadius: shape,
            border: Border.all(
              color: selected ? AppColors.lime : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                tr(label),
                style: AppText.button.copyWith(
                  fontSize: 11.5,
                  color: selected ? AppColors.limeInk : AppColors.textSecondary,
                ),
              ),
              if (count != null) ...<Widget>[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.limeInk : AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    tr('$count'),
                    style: AppText.mono(
                      size: 8.5,
                      color: selected ? AppColors.lime : AppColors.textSecondary,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Primary action: lime fill, dark text.
class LimeButton extends StatelessWidget {
  const LimeButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.loading = false,
    this.height = 46,
    this.fontSize = 12.5,
    this.trailingArrow = false,
    this.expanded = true,
    this.color,
    this.inkColor,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool loading;
  final double height;
  final double fontSize;
  final bool trailingArrow;
  final bool expanded;
  final Color? color;
  final Color? inkColor;

  @override
  Widget build(BuildContext context) {
    final BorderRadius shape = BorderRadius.circular(14);
    final Color fill = color ?? AppColors.lime;
    final Color ink = inkColor ?? AppColors.limeInk;
    final bool disabled = onTap == null || loading;
    final double opacity = disabled ? 0.55 : 1.0;

    final Widget button = SizedBox(
      height: height,
      child: Material(
        color: fill,
        borderRadius: shape,
        child: InkWell(
          borderRadius: shape,
          onTap: disabled ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
              children: <Widget>[
                if (loading) ...<Widget>[
                  SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: ink.withAlpha((255 * opacity).round()),
                    ),
                  ),
                  const SizedBox(width: 7),
                ] else if (icon != null) ...<Widget>[
                  Icon(icon, size: 16, color: ink.withAlpha((255 * opacity).round())),
                  const SizedBox(width: 7),
                ],
                Flexible(
                  child: Text(
                    tr(label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.button.copyWith(
                      fontSize: fontSize,
                      color: ink.withAlpha((255 * opacity).round()),
                    ),
                  ),
                ),
                if (trailingArrow) ...<Widget>[
                  const SizedBox(width: 7),
                  Icon(Icons.arrow_forward, size: 14, color: ink),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Secondary action: outlined, neutral.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.loading = false,
    this.height = 46,
    this.fontSize = 12.5,
    this.expanded = true,
    this.tint,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool loading;
  final double height;
  final double fontSize;
  final bool expanded;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final BorderRadius shape = BorderRadius.circular(14);
    final Color foreground = tint ?? AppColors.textPrimary;
    final bool disabled = onTap == null || loading;

    final Widget button = SizedBox(
      height: height,
      child: Material(
        color: AppColors.surfaceStrong,
        borderRadius: shape,
        child: InkWell(
          borderRadius: shape,
          onTap: disabled ? null : onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: shape,
              border: Border.all(color: AppColors.borderStrong),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
              children: <Widget>[
                if (loading) ...<Widget>[
                  SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: foreground,
                    ),
                  ),
                  const SizedBox(width: 7),
                ] else if (icon != null) ...<Widget>[
                  Icon(icon, size: 16, color: foreground),
                  const SizedBox(width: 7),
                ],
                Flexible(
                  child: Text(
                    tr(label),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.button.copyWith(
                      fontSize: fontSize,
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// The "terra" wordmark with its aperture glyph.
class TerraLogo extends StatelessWidget {
  const TerraLogo({super.key, this.size = 20, this.showWordmark = true});

  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        CustomPaint(
          size: Size(size, size),
          painter: const ApertureMarkPainter(),
        ),
        if (showWordmark) ...<Widget>[
          const SizedBox(width: 8),
          Text(
            tr('terra'),
            style: AppText.h2.copyWith(
              fontSize: size + 1,
              letterSpacing: -0.7,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

/// Draws the little aperture/blade logo in lime. Pure canvas maths, no asset.
class ApertureMarkPainter extends CustomPainter {
  const ApertureMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 1) {
      return;
    }
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.width / 2 - 1;

    final Paint stroke = Paint()
      ..color = AppColors.lime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawCircle(center, radius, stroke);

    for (int i = 0; i < 3; i++) {
      final double angle = -math.pi / 2 + i * (2 * math.pi / 3);
      final Offset start = center +
          Offset(math.cos(angle), math.sin(angle)) * (radius * 0.42);
      final Offset end = center +
          Offset(math.cos(angle + 1.05), math.sin(angle + 1.05)) *
              (radius * 0.96);
      canvas.drawLine(start, end, stroke);
    }

    canvas.drawCircle(center, radius * 0.16, Paint()..color = AppColors.lime);
  }

  @override
  bool shouldRepaint(covariant ApertureMarkPainter oldDelegate) => false;
}

/// The "site" selector from the mockups: icon, name, meta line, chevron.
class SiteSelectorCard extends StatelessWidget {
  const SiteSelectorCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.footnote,
    this.icon = Icons.apartment_outlined,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String footnote;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TerraCard(
      onTap: onTap,
      radius: 16,
      padding: const EdgeInsets.all(13),
      child: Row(
        children: <Widget>[
          IconTile(icon, size: 34, iconSize: 16),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: AppText.cardTitle),
                const SizedBox(height: 3),
                MonoText(subtitle, size: 8.5, color: AppColors.textMuted),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    StatusDot(color: AppColors.online, size: 5),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        footnote,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.small.copyWith(
                          fontSize: 10.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            Icons.keyboard_arrow_down,
            size: 18,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

/// "Recent activity" / "Quick actions" style heading with an optional action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.meta,
    this.actionLabel,
    this.onAction,
    this.padding = EdgeInsets.zero,
  });

  final String title;

  /// Optional right-aligned mono note, e.g. "12 of 80" or "3 unread".
  final String? meta;

  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: <Widget>[
          Flexible(
            child: Text(
              tr(title),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.h3.copyWith(fontSize: 14.5),
            ),
          ),
          const Spacer(),
          if (meta != null) ...<Widget>[
            MonoText(
              meta!,
              size: 8,
              color: AppColors.textMuted,
              letterSpacing: 0.5,
            ),
            if (actionLabel != null) const SizedBox(width: 8),
          ],
          if (actionLabel != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(
                  children: <Widget>[
                    MonoText(
                      actionLabel!,
                      size: 9,
                      color: AppColors.lime,
                      letterSpacing: 0.8,
                    ),
                    const SizedBox(width: 3),
                    Icon(Icons.arrow_forward, size: 11, color: AppColors.lime),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One alert line. Used by the dashboard preview, the alerts sheet and the
/// alert queue. It shows the severity, the category, the camera, the location
/// and the status, and offers the workflow actions the caller passes in.
class AlertRow extends StatelessWidget {
  const AlertRow({
    super.key,
    required this.alert,
    this.onAcknowledge,
    this.onResolve,
    this.onCall,
    this.onOpen,
    this.showDivider = false,
  });

  final AlertEvent alert;
  final VoidCallback? onAcknowledge;
  final VoidCallback? onResolve;
  final VoidCallback? onCall;
  final VoidCallback? onOpen;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final Color color = alertKindColor(alert.kind);
    final bool resolved = alert.isResolved;

    final Widget row = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              IconTile(
                alertKindIcon(alert.kind),
                size: 34,
                iconSize: 16,
                color: resolved ? AppColors.textMuted : color,
                background: AppColors.surfaceHigh,
              ),
              const SizedBox(width: 11),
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
                          alert.id,
                          size: 8.5,
                          color: AppColors.textMuted,
                          letterSpacing: 0.7,
                        ),
                        TerraPill(
                          label: severityLabel(alert.severity),
                          color: severityColor(alert.severity),
                          background: AppColors.surfaceHigh,
                          size: 7.5,
                        ),
                        TerraPill(
                          label: alertKindLabel(alert.kind),
                          color: resolved ? AppColors.textMuted : color,
                          background: AppColors.surfaceHigh,
                          size: 7.5,
                        ),
                        TerraPill(
                          label: incidentStatusLabel(alert.status),
                          color: incidentStatusColor(alert.status),
                          background: AppColors.surface,
                          size: 7.5,
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      tr(alert.message),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.small.copyWith(
                        color: AppColors.textPrimary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr('${alert.cameraName} - ${alert.locationLabel} - ${alert.ageLabel}'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.micro.copyWith(color: AppColors.textMuted),
                    ),
                    if (onAcknowledge != null ||
                        onResolve != null ||
                        onCall != null ||
                        onOpen != null) ...<Widget>[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          if (onOpen != null)
                            _AlertAction(
                              label: tr('Details'),
                              icon: Icons.open_in_new,
                              onTap: onOpen!,
                            ),
                          if (onAcknowledge != null)
                            _AlertAction(
                              label: tr('Acknowledge'),
                              icon: Icons.visibility_outlined,
                              onTap: onAcknowledge!,
                            ),
                          if (onResolve != null)
                            _AlertAction(
                              label: tr('Resolve'),
                              icon: Icons.task_alt,
                              onTap: onResolve!,
                              color: AppColors.online,
                            ),
                          if (onCall != null)
                            _AlertAction(
                              label: tr('Call'),
                              icon: Icons.phone_in_talk_outlined,
                              onTap: onCall!,
                              color: color,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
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
        Padding(
          padding: EdgeInsets.only(left: 45, top: 8, bottom: 8),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ],
    );
  }
}

/// Small pill-shaped action used inside [AlertRow].
class _AlertAction extends StatelessWidget {
  const _AlertAction({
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.surfaceStrong,
            borderRadius: shape,
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 11, color: foreground),
              const SizedBox(width: 4),
              Text(
                label,
                style: AppText.button.copyWith(
                  fontSize: 10,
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

/// One activity line in the dashboard feed.
class ActivityRow extends StatelessWidget {
  const ActivityRow({super.key, required this.entry, this.showDivider = false});

  final ActivityEntry entry;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final Color color = activityKindColor(entry.kind);

    final Widget row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        IconTile(
          activityKindIcon(entry.kind),
          size: 30,
          iconSize: 15,
          color: color,
          background: AppColors.surfaceHigh,
          radius: 9,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                tr(entry.title),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.bodyBright.copyWith(fontSize: 12.5),
              ),
              const SizedBox(height: 2),
              Text(
                tr(entry.detail),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.micro.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        MonoText(entry.ageLabel, size: 8.5, color: AppColors.textMuted, letterSpacing: 0.4),
      ],
    );

    if (!showDivider) {
      return row;
    }

    return Column(
      children: <Widget>[
        row,
        Padding(
          padding: EdgeInsets.only(left: 40, top: 9, bottom: 9),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ],
    );
  }
}

/// A quiet centred note, used for empty lists.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Icon(icon, size: 22, color: AppColors.textMuted),
        const SizedBox(height: 8),
        Text(tr(title), style: AppText.bodyBright.copyWith(fontSize: 12.5)),
        const SizedBox(height: 4),
        Text(
          tr(message),
          textAlign: TextAlign.center,
          style: AppText.micro.copyWith(color: AppColors.textMuted, height: 1.4),
        ),
        if (actionLabel != null && onAction != null) ...<Widget>[
          const SizedBox(height: 10),
          GhostButton(
            label: actionLabel!,
            expanded: false,
            height: 34,
            fontSize: 10.5,
            onTap: onAction,
          ),
        ],
      ],
    );
  }
}

/// The small "demo" footnote at the bottom of a screen.
class DemoFooter extends StatelessWidget {
  const DemoFooter({
    super.key,
    this.text = 'Snapshot demo. Connect your site to go live.',
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(Icons.info_outline, size: 12, color: AppColors.textMuted),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            tr(text),
            textAlign: TextAlign.center,
            style: AppText.micro.copyWith(fontSize: 10, color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}

/// Rounded, dark input styling shared by all text fields.
InputDecoration terraInputDecoration({String hint = '', IconData? icon}) {
  return InputDecoration(
    hintText: tr(hint),
    hintStyle: AppText.small.copyWith(color: AppColors.textMuted),
    prefixIcon: icon == null ? null : Icon(icon, size: 18, color: AppColors.textMuted),
    prefixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 38),
    filled: true,
    fillColor: AppColors.surface,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide(color: AppColors.lime),
    ),
  );
}

/// Short message at the bottom of the screen.
/// Callers must check `mounted` before calling this after an await.
enum ToastTone { info, success, warning, error }

IconData _toastIcon(ToastTone tone) {
  switch (tone) {
    case ToastTone.info:
      return Icons.info_outline;
    case ToastTone.success:
      return Icons.check_circle_outline;
    case ToastTone.warning:
      return Icons.warning_amber_outlined;
    case ToastTone.error:
      return Icons.error_outline;
  }
}

Color _toastColor(ToastTone tone) {
  switch (tone) {
    case ToastTone.info:
      return AppColors.info;
    case ToastTone.success:
      return AppColors.online;
    case ToastTone.warning:
      return AppColors.warning;
    case ToastTone.error:
      return AppColors.danger;
  }
}

/// One consistent floating confirmation for every action in the app.
void showToast(
  BuildContext context,
  String message, {
  ToastTone tone = ToastTone.info,
}) {
  final Color toneColor = _toastColor(tone);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: <Widget>[
            Icon(_toastIcon(tone), size: 16, color: toneColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                tr(message),
                style: AppText.bodyBright.copyWith(fontSize: 12.5),
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        duration: const Duration(seconds: 3),
      ),
    );
}

/// Inline error block for forms and connection failures.
class TerraErrorBanner extends StatelessWidget {
  const TerraErrorBanner({
    super.key,
    required this.message,
    this.title = 'Something needs attention',
  });

  final String message;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.dangerFaint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.danger.withAlpha(90)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.error_outline, size: 15, color: AppColors.danger),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  tr(title),
                  style: AppText.bodyBright.copyWith(
                    fontSize: 10.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tr(message),
                  style: AppText.micro.copyWith(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Small centred loading state for a panel or a page section.
class TerraLoading extends StatelessWidget {
  const TerraLoading({super.key, this.label = 'Loading...', this.height = 120});

  final String label;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppColors.lime,
              ),
            ),
            const SizedBox(height: 9),
            MonoText(label, size: 8, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

/// The "search anything" bar sitting under the header of a screen.
/// Tapping it opens the command palette (see widgets/command_palette.dart).
class TerraSearchBar extends StatelessWidget {
  const TerraSearchBar({
    super.key,
    required this.onTap,
    this.hint = 'Search cameras, zones or alerts',
  });

  final VoidCallback onTap;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return TerraCard(
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      onTap: onTap,
      child: Row(
        children: <Widget>[
          Icon(Icons.search, size: 17, color: AppColors.textMuted),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              tr(hint),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.small.copyWith(color: AppColors.textMuted),
            ),
          ),
          Icon(
            Icons.arrow_forward_ios,
            size: 10,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
