import 'package:flutter/material.dart';

import '../models.dart';
import '../screens/incident_detail_screen.dart';
import '../security_center.dart';
import '../sheets.dart';
import '../theme.dart';
import 'common.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// EMERGENCY ALARM PANEL
/// ---------------------------------------------------------------------------
/// Browsers block audio until the page has been interacted with, so the alarm
/// is armed by an explicit button instead of starting by itself. Once armed, a
/// critical or high emergency sounds the siren; it can be silenced after the
/// triggering incident has been acknowledged.
///
/// Nothing here claims audio is working when it is not: [SecurityCenter] only
/// reports "armed" after the AudioContext actually resumed.
/// ---------------------------------------------------------------------------
class EmergencyAlarmPanel extends StatelessWidget {
  const EmergencyAlarmPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final bool canHandle = center.can(Permission.handleAlerts);

    if (!center.alarmSupported) {
      return TerraCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            IconTile(
              Icons.volume_off_outlined,
              size: 32,
              iconSize: 15,
              color: AppColors.textMuted,
              background: AppColors.surfaceHigh,
              radius: 9,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    tr('Alarm sound unavailable on this build'),
                    style: AppText.cardTitle.copyWith(fontSize: 12),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tr('The siren runs in the web console. Incidents still raise '
                    'in-app and desktop alerts here.'),
                    style: AppText.micro.copyWith(
                      fontSize: 9.5,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final AlertEvent? trigger = center.alarmIncidentId == null
        ? null
        : center.incidentById(center.alarmIncidentId!);
    final bool ringing = center.alarmRinging;
    final bool canSilence = trigger == null || !trigger.isNew;

    if (ringing) {
      return TerraCard(
        padding: const EdgeInsets.all(13),
        borderColor: AppColors.danger.withAlpha(120),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.danger.withAlpha(30), AppColors.surface],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                IconTile(
                  Icons.notifications_active,
                  size: 34,
                  iconSize: 17,
                  color: AppColors.danger,
                  background: AppColors.danger.withAlpha(28),
                  radius: 10,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          MonoText(
                            'ALARM ACTIVE',
                            size: 8,
                            color: AppColors.danger,
                            letterSpacing: 1,
                          ),
                          const SizedBox(width: 7),
                          TerraPill(
                            label: tr('Siren'),
                            color: AppColors.danger,
                            background: AppColors.surfaceHigh,
                            size: 7,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        trigger == null
                            ? tr('An emergency is sounding the alarm.')
                            : tr('${trigger.emergencyCategoryLabel} - '
                                '${trigger.severityLabel}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.cardTitle.copyWith(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (trigger != null) ...<Widget>[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  _Fact(label: tr('${trigger.cameraId} ${trigger.cameraName}')),
                  _Fact(label: trigger.locationLabel),
                  _Fact(label: trigger.timestampLabel),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                canSilence
                    ? tr('Acknowledged. Silence the siren when the team is moving.')
                    : tr('Acknowledge ${trigger.id} first, then silence the siren.'),
                style: AppText.micro.copyWith(
                  fontSize: 9,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                LimeButton(
                  label: tr('Silence alarm'),
                  icon: Icons.volume_off,
                  expanded: false,
                  height: 38,
                  fontSize: 11,
                  color: canSilence ? AppColors.danger : null,
                  onTap: canSilence
                      ? () {
                          final String message = center.silenceAlarm();
                          showToast(
                            context,
                            message,
                            tone: message == 'Alarm silenced.'
                                ? ToastTone.success
                                : ToastTone.warning,
                          );
                        }
                      : null,
                ),
                if (trigger != null)
                  GhostButton(
                    label: tr('Acknowledge'),
                    icon: Icons.visibility_outlined,
                    expanded: false,
                    height: 38,
                    fontSize: 11,
                    onTap: trigger.isNew
                        ? () {
                            center.acknowledgeIncident(trigger.id);
                            showToast(
                              context,
                              tr('${trigger.id} acknowledged. You can silence the '
                              'alarm now.'),
                              tone: ToastTone.success,
                            );
                          }
                        : null,
                  ),
                if (trigger != null)
                  GhostButton(
                    label: tr('Open record'),
                    icon: Icons.open_in_new,
                    expanded: false,
                    height: 38,
                    fontSize: 11,
                    onTap: () =>
                        IncidentDetailScreen.open(context, trigger.id),
                  ),
                if (trigger != null && !trigger.isResolved)
                  GhostButton(
                    label: tr('Assign'),
                    icon: Icons.person_add_alt_1_outlined,
                    expanded: false,
                    height: 38,
                    fontSize: 11,
                    onTap: () => showAssignIncidentSheet(context, trigger.id),
                  ),
              ],
            ),
          ],
        ),
      );
    }

    final bool armed = center.alarmEnabled;
    final Color tone = armed ? AppColors.lime : AppColors.textMuted;

    return TerraCard(
      padding: const EdgeInsets.all(12),
      borderColor: armed ? AppColors.limeEdge : AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconTile(
                armed ? Icons.volume_up_outlined : Icons.volume_off_outlined,
                size: 32,
                iconSize: 15,
                color: tone,
                background: AppColors.surfaceHigh,
                radius: 9,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text(
                          tr('Emergency alarm'),
                          style: AppText.cardTitle.copyWith(fontSize: 12),
                        ),
                        const SizedBox(width: 7),
                        TerraPill(
                          label: armed ? tr('Armed') : tr('Off'),
                          color: tone,
                          background: AppColors.surfaceHigh,
                          size: 7,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      armed
                          ? tr('A critical or high emergency sounds the alarm '
                              'and vibrates the phone.')
                          : tr('Enable the alarm once, then it rings for new '
                              'emergencies.'),
                      style: AppText.micro.copyWith(
                        fontSize: 9.5,
                        color: AppColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (center.alarmMessage != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              center.alarmMessage!,
              style: AppText.micro.copyWith(
                fontSize: 9,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              if (!armed)
                LimeButton(
                  label: tr('Enable alarm sound'),
                  icon: Icons.volume_up_outlined,
                  expanded: false,
                  height: 38,
                  fontSize: 11,
                  onTap: canHandle
                      ? () async {
                          final String? error =
                              await center.enableAlarmSound();
                          if (!context.mounted) {
                            return;
                          }
                          showToast(
                            context,
                            error ??
                                tr('Alarm sound armed. New critical emergencies '
                                    'will ring.'),
                            tone: error == null
                                ? ToastTone.success
                                : ToastTone.error,
                          );
                        }
                      : null,
                )
              else ...<Widget>[
                GhostButton(
                  label: tr('Test siren'),
                  icon: Icons.play_arrow,
                  expanded: false,
                  height: 38,
                  fontSize: 11,
                  onTap: () async {
                    final String? error = await center.testAlarm();
                    if (!context.mounted) {
                      return;
                    }
                    showToast(
                      context,
                      error ?? tr('Siren started. Silence it when you are done.'),
                      tone: error == null ? ToastTone.info : ToastTone.error,
                    );
                  },
                ),
                GhostButton(
                  label: tr('Turn off'),
                  icon: Icons.volume_off,
                  expanded: false,
                  height: 38,
                  fontSize: 11,
                  tint: AppColors.danger,
                  onTap: () {
                    center.disableAlarmSound();
                    showToast(context, tr('Alarm sound turned off.'));
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: AppText.micro.copyWith(
          fontSize: 8.5,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
