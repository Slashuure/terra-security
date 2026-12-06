import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // HapticFeedback - part of Flutter itself

import '../models.dart';
import '../theme.dart';
import 'common.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// SECURITY MODE CARD
/// ---------------------------------------------------------------------------
/// The signature control of a security app: arm the site, switch to "home",
/// or stand the system down.
///
/// It is a three-way segmented control whose highlight SLIDES between options
/// (AnimatedPositioned) instead of blinking, and the card recolours itself to
/// match: lime when armed, amber at home, grey when disarmed.
///
/// No package is used - only `flutter/material.dart` and one haptic call from
/// `flutter/services.dart`, which ships with Flutter.
/// ---------------------------------------------------------------------------
class SecurityModeCard extends StatelessWidget {
  const SecurityModeCard({
    super.key,
    required this.mode,
    required this.sinceLabel,
    required this.onChanged,
    this.openAlerts = 0,
  });

  final SecurityMode mode;

  /// "21:04" - the time the current mode was set.
  final String sinceLabel;

  final ValueChanged<SecurityMode> onChanged;

  /// Shown as a red pill while the site is armed and something is open.
  final int openAlerts;

  @override
  Widget build(BuildContext context) {
    final Color accent = securityModeColor(mode);
    final bool quiet = mode == SecurityMode.disarmed;

    return TerraCard(
      padding: const EdgeInsets.all(13),
      borderColor: accent.withAlpha(quiet ? 50 : 90),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          accent.withAlpha(quiet ? 12 : 22),
          AppColors.surface,
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              // The badge around the shield recolours with the mode.
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withAlpha(26),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: accent.withAlpha(90)),
                ),
                child: Icon(securityModeIcon(mode), size: 18, color: accent),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    MonoText('System', size: 8, color: accent, letterSpacing: 0.8),
                    const SizedBox(height: 4),
                    // The headline swaps with a short cross-fade.
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      child: Text(
                        securityModeTitle(mode),
                        key: ValueKey<SecurityMode>(mode),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.cardTitle.copyWith(fontSize: 13.5),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      securityModeHint(mode),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.micro.copyWith(
                        fontSize: 9.5,
                        color: AppColors.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  MonoText(
                    'Since $sinceLabel',
                    size: 7.5,
                    color: AppColors.textMuted,
                    letterSpacing: 0.5,
                    uppercase: false,
                  ),
                  if (openAlerts > 0) ...<Widget>[
                    const SizedBox(height: 5),
                    TerraPill(
                      label: tr('$openAlerts open'),
                      color: AppColors.danger,
                      background: AppColors.surfaceHigh,
                      size: 7.5,
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 11),
          _ModeSwitch(mode: mode, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// The three segments. Kept private because it only exists for this card.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final SecurityMode mode;
  final ValueChanged<SecurityMode> onChanged;

  @override
  Widget build(BuildContext context) {
    const List<SecurityMode> modes = SecurityMode.values;
    final Color accent = securityModeColor(mode);
    final bool quiet = mode == SecurityMode.disarmed;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        const double inset = 3;
        // The track is padded by `inset` on both sides, so the highlight is
        // measured inside that padding, not the full width.
        final double segment = (constraints.maxWidth - inset * 2) / modes.length;
        final int index = modes.indexOf(mode);

        return Container(
          height: 40,
          padding: const EdgeInsets.all(inset),
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Stack(
            children: <Widget>[
              // The highlight travels between the three options.
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: segment * index,
                top: 0,
                bottom: 0,
                width: segment,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: quiet ? accent.withAlpha(46) : accent,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: quiet ? accent.withAlpha(130) : accent,
                    ),
                  ),
                ),
              ),
              Row(
                children: <Widget>[
                  for (final SecurityMode item in modes)
                    Expanded(
                      child: GestureDetector(
                        // opaque so the whole segment is tappable, not just
                        // the label text.
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (item == mode) {
                            return;
                          }
                          // A tiny tactile tick - a no-op on devices that have
                          // no haptics, so it is safe everywhere.
                          HapticFeedback.selectionClick();
                          onChanged(item);
                        },
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: AppText.mono(
                              size: 8.5,
                              color: item == mode
                                  ? (quiet
                                      ? AppColors.textPrimary
                                      : AppColors.limeInk)
                                  : AppColors.textMuted,
                              weight: item == mode
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              letterSpacing: 0.7,
                            ),
                            child: Text(securityModeLabel(item).toUpperCase()),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
