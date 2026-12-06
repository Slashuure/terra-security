import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../models.dart';
import '../security_center.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// ---------------------------------------------------------------------------
/// SECURITY PORTAL
/// ---------------------------------------------------------------------------
/// The web console split into two experiences: administrators keep the console,
/// security members get this responder portal (My shift / Alerts / Assigned /
/// Contacts / Notifications). It reads the same incident queue, camera names,
/// team roster, contacts and notifications, so an acknowledgement made here is
/// the same acknowledgement the control room sees.
///
/// Everything on this page is real workflow state. There is no auto-confirmed
/// access and no simulated detection.
/// ---------------------------------------------------------------------------
class PortalTabs {
  const PortalTabs._();

  static const int shift = 0;
  static const int alerts = 1;
  static const int assigned = 2;
  static const int contacts = 3;
  static const int inbox = 4;
  static const int count = 5;

  static  List<String> titles = <String>[
    tr('My shift'),
    tr('Alerts'),
    tr('Assigned'),
    tr('Contacts'),
    tr('Notifications'),
  ];
}

class SecurityPortalScreen extends StatelessWidget {
  const SecurityPortalScreen({
    super.key,
    required this.view,
    required this.onNavigate,
  });

  final int view;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    switch (view) {
      case PortalTabs.alerts:
        return const _AlertsView();
      case PortalTabs.assigned:
        return _AssignedView(onNavigate: onNavigate);
      case PortalTabs.contacts:
        return const _ContactsView();
      case PortalTabs.inbox:
        return const _InboxView();
      default:
        return _ShiftView(onNavigate: onNavigate);
    }
  }
}

/// Shared page scaffold: kicker, title, subtitle, optional action row, content.
class _PortalPage extends StatelessWidget {
  const _PortalPage({
    required this.kicker,
    required this.title,
    required this.subtitle,
    required this.children,
    this.actions = const <Widget>[],
  });

  final String kicker;
  final String title;
  final String subtitle;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final Widget list = ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: <Widget>[
        MonoText(
          kicker,
          size: 8,
          color: AppColors.lime,
          letterSpacing: 1.2,
        ),
        const SizedBox(height: 6),
        Text(
          tr(title),
          style: AppText.h3.copyWith(fontSize: 22),
        ),
        const SizedBox(height: 5),
        Text(
          tr(subtitle),
          style: AppText.micro.copyWith(
            fontSize: 10.5,
            color: AppColors.textMuted,
            height: 1.45,
          ),
        ),
        if (actions.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
        const SizedBox(height: 16),
        ...children,
      ],
    );

    return list;
  }
}

// ---------------------------------------------------------------------------
// MY SHIFT
// ---------------------------------------------------------------------------

class _ShiftView extends StatelessWidget {
  const _ShiftView({required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final AppUser? user = center.currentUser;
    if (user == null) {
      return const SizedBox.shrink();
    }

    final List<AlertEvent> mine = _byPriority(center.assignedIncidents);
    final List<AlertEvent> open = _byPriority(center.activeIncidents);
    final List<AlertEvent> critical = open
        .where((AlertEvent i) => i.severity == AlertSeverity.critical)
        .toList();
    final List<AppNotification> notifs = _portalNotifications(center);
    final int unread = notifs.where((AppNotification n) => !n.read).length;
    final AccessPass? pass = center.myAccessPass;

    return _PortalPage(
      kicker: tr('Security portal'),
      title: tr('${tr(_greeting())}, ${_firstName(user.name)}'),
      subtitle: tr('${user.roleLabel} · '
          '${center.onDutyCount} on duty · ${dateTimeLabel(DateTime.now())}'),
      actions: <Widget>[
        GhostButton(
          label: tr('Test alarm'),
          icon: Icons.volume_up_outlined,
          expanded: false,
          height: 34,
          fontSize: 10.5,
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
      ],
      children: <Widget>[
        _PassCard(pass: pass),
        if (critical.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          _CriticalStrip(
            incidents: critical,
            onView: () => onNavigate(PortalTabs.alerts),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: _StatTile(
                label: tr('Assigned to me'),
                value: '${mine.length}',
                note: mine.isEmpty
                    ? tr('Nothing waiting')
                    : tr('${mine.where((AlertEvent i) => i.isNew).length} still new'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                label: tr('Open alerts'),
                value: '${open.length}',
                note: tr('Site-wide'),
                tone: open.isEmpty ? null : AppColors.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: _StatTile(
                label: tr('Unread'),
                value: '$unread',
                note: tr('Notifications'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _StatTile(
                label: tr('On duty'),
                value: '${center.onDutyCount}',
                note: tr('Security team'),
                tone: AppColors.online,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SectionHeader(
          title: tr('Your queued work'),
          meta: '${mine.length} open',
          actionLabel: mine.isEmpty ? null : tr('All alerts'),
          onAction: () => onNavigate(PortalTabs.alerts),
        ),
        const SizedBox(height: 9),
        if (mine.isEmpty)
           Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: EmptyState(
              icon: Icons.assignment_ind_outlined,
              title: tr('Nothing assigned to you'),
              message:
                  tr('New assignments from the control room appear here with the camera and severity.'),
            ),
          )
        else
          for (final AlertEvent incident in mine.take(3)) ...<Widget>[
            _RespondCard(incident: incident, user: user),
            const SizedBox(height: 9),
          ],
        const SizedBox(height: 9),
         SectionHeader(title: tr('Emergency lines')),
        const SizedBox(height: 9),
        _EmergencyLines(
          onAll: () => onNavigate(PortalTabs.contacts),
        ),
      ],
    );
  }
}

class _PassCard extends StatelessWidget {
  const _PassCard({required this.pass});

  final AccessPass? pass;

  @override
  Widget build(BuildContext context) {
    final Color tone = pass == null
        ? AppColors.textMuted
        : pass!.isApproved
            ? AppColors.online
            : pass!.isDeclined
                ? AppColors.danger
                : AppColors.warning;

    return TerraCard(
      padding: const EdgeInsets.all(13),
      borderColor: pass == null ? AppColors.border : tone.withAlpha(90),
      child: Row(
        children: <Widget>[
          IconTile(
            Icons.badge_outlined,
            size: 38,
            iconSize: 17,
            color: tone,
            background: tone.withAlpha(24),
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
                      'Access pass',
                      size: 8,
                      color: AppColors.textMuted,
                      letterSpacing: 0.8,
                    ),
                    const SizedBox(width: 7),
                    TerraPill(
                      label: pass == null ? tr('None') : pass!.statusLabel,
                      color: tone,
                      background: AppColors.surfaceHigh,
                      size: 7,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                if (pass == null)
                  Text(
                    tr('Created when a security member signs in.'),
                    style: AppText.micro.copyWith(
                      fontSize: 9.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  )
                else ...<Widget>[
                  Text(
                    pass!.code,
                    style: AppText.mono(
                      size: 16,
                      color: AppColors.textPrimary,
                      letterSpacing: 1.4,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    pass!.isApproved
                        ? tr('${tr('Confirmed by')} '
                            '${pass!.decidedBy.isEmpty ? tr('control room') : pass!.decidedBy}'
                            '${pass!.decidedAt == null ? '' : ' · ${dateTimeLabel(pass!.decidedAt!)}'}')
                        : pass!.isDeclined
                            ? tr('${tr('Declined by')} '
                                '${pass!.decidedBy.isEmpty ? tr('control room') : pass!.decidedBy}')
                            : tr('Waiting for the control room to confirm this pass.'),
                    style: AppText.micro.copyWith(
                      fontSize: 9,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (pass != null)
            IconButton(
              tooltip: tr('Copy pass code'),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: pass!.code));
                showToast(context, tr('Pass code copied.'), tone: ToastTone.success);
              },
              icon: Icon(
                Icons.copy_outlined,
                size: 16,
                color: AppColors.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}

class _CriticalStrip extends StatelessWidget {
  const _CriticalStrip({required this.incidents, required this.onView});

  final List<AlertEvent> incidents;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final AlertEvent first = incidents.first;
    return TerraCard(
      padding: const EdgeInsets.all(11),
      borderColor: AppColors.danger.withAlpha(90),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[AppColors.danger.withAlpha(26), AppColors.surface],
      ),
      child: Row(
        children: <Widget>[
          IconTile(
            Icons.error_outline,
            size: 32,
            iconSize: 15,
            color: AppColors.danger,
            background: AppColors.danger.withAlpha(26),
            radius: 9,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  tr('${incidents.length} critical alert'
                  '${incidents.length == 1 ? '' : 's'} need a response'),
                  style: AppText.cardTitle.copyWith(fontSize: 11.5),
                ),
                const SizedBox(height: 2),
                Text(
                  tr('${first.id} · ${first.emergencyCategoryLabel} · '
                  '${first.locationLabel} · ${first.ageLabel}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.micro.copyWith(
                    fontSize: 9,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          GhostButton(
            label: tr('View'),
            expanded: false,
            height: 32,
            fontSize: 10,
            onTap: onView,
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.note,
    this.tone,
  });

  final String label;
  final String value;
  final String note;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    return TerraCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          MonoText(
            label,
            size: 7.5,
            color: AppColors.textMuted,
            letterSpacing: 0.6,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppText.metric.copyWith(
              fontSize: 26,
              color: tone ?? AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            tr(note),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.micro.copyWith(
              fontSize: 8.8,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// ALERTS / ASSIGNED
// ---------------------------------------------------------------------------

class _AlertsView extends StatelessWidget {
  const _AlertsView();

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final AppUser? user = center.currentUser;
    final List<AlertEvent> alerts = _byPriority(center.activeIncidents);

    return _PortalPage(
      kicker: tr('Emergency alerts'),
      title: tr('Open alerts'),
      subtitle:
          tr('Every incident still open on site, highest severity first. Acknowledge, respond, or call the right line.'),
      children: <Widget>[
        if (alerts.isEmpty)
           Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: EmptyState(
              icon: Icons.check_circle_outline,
              title: tr('No open alerts'),
              message: tr('Site is clear. New detections appear here immediately.'),
            ),
          )
        else
          for (final AlertEvent incident in alerts) ...<Widget>[
            _RespondCard(
              incident: incident,
              user: user,
              allowCall: true,
            ),
            const SizedBox(height: 9),
          ],
      ],
    );
  }
}

class _AssignedView extends StatelessWidget {
  const _AssignedView({required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final AppUser? user = center.currentUser;
    final List<AlertEvent> mine = _byPriority(center.assignedIncidents);
    final int openOnSite = center.activeIncidents.length;

    return _PortalPage(
      kicker: tr('My caseload'),
      title: tr('Assigned incidents'),
      subtitle:
          tr('Work the control room has given you. Resolving an incident closes it for everyone.'),
      children: <Widget>[
        if (mine.isEmpty) ...<Widget>[
           Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: EmptyState(
              icon: Icons.assignment_ind_outlined,
              title: tr('No incidents assigned to you'),
              message:
                  tr('When an administrator assigns you an incident it shows up here with its location and severity.'),
            ),
          ),
          if (openOnSite > 0)
            TerraCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.schedule,
                    size: 15,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('There ${openOnSite == 1 ? 'is' : 'are'} $openOnSite open '
                      'alert${openOnSite == 1 ? '' : 's'} on site. Open Alerts '
                      'to acknowledge one and take it.'),
                      style: AppText.micro.copyWith(
                        fontSize: 9.5,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ),
                  GhostButton(
                    label: tr('Alerts'),
                    expanded: false,
                    height: 32,
                    fontSize: 10,
                    onTap: () => onNavigate(PortalTabs.alerts),
                  ),
                ],
              ),
            ),
        ] else
          for (final AlertEvent incident in mine) ...<Widget>[
            _RespondCard(
              incident: incident,
              user: user,
              allowCall: true,
            ),
            const SizedBox(height: 9),
          ],
      ],
    );
  }
}

class _RespondCard extends StatelessWidget {
  const _RespondCard({
    required this.incident,
    required this.user,
    this.allowCall = false,
  });

  final AlertEvent incident;
  final AppUser? user;
  final bool allowCall;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final Color tone = severityColor(incident.severity);
    final bool mine = user != null && incident.assignedTo == user!.initials;
    final Operator? assignee = incident.assignedTo.isEmpty
        ? null
        : center.operatorByInitials(incident.assignedTo);

    return TerraCard(
      padding: const EdgeInsets.all(13),
      borderColor: tone.withAlpha(80),
      onTap: () => showIncidentDetailSheet(context, incident.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              IconTile(
                incidentCategoryIcon(incident.emergencyCategory),
                size: 40,
                iconSize: 18,
                color: tone,
                background: tone.withAlpha(22),
                radius: 11,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        MonoText(
                          incident.id,
                          size: 9.5,
                          color: AppColors.textPrimary,
                          letterSpacing: 0.6,
                        ),
                        TerraPill(
                          label: incident.severityLabel,
                          color: tone,
                          background: AppColors.surfaceHigh,
                          size: 7,
                        ),
                        TerraPill(
                          label: incident.statusLabel,
                          color: incidentStatusColor(incident.status),
                          background: AppColors.surfaceHigh,
                          size: 7,
                        ),
                        if (mine)
                          TerraPill(
                            label: tr('Yours'),
                            color: AppColors.lime,
                            background: AppColors.limeFaint,
                            size: 7,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      incident.emergencyCategoryLabel,
                      style: AppText.cardTitle.copyWith(fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr(incident.message),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
          const SizedBox(height: 8),
          Text(
            tr('${incident.cameraId} ${incident.cameraName} · '
            '${incident.locationLabel}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.mono(
              size: 8.5,
              color: AppColors.textSecondary,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            tr('${incident.timestampLabel} · ${incident.ageLabel}'),
            style: AppText.mono(
              size: 8.5,
              color: AppColors.textMuted,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              TerraPill(
                label: incident.assignedTo.isEmpty
                    ? tr('Unassigned')
                    : tr('Assigned · '
                        '${assignee == null ? incident.assignedTo : tr(assignee.name)}'),
                color: AppColors.textSecondary,
                background: AppColors.surfaceHigh,
                size: 7,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: <Widget>[
              if (incident.isNew)
                LimeButton(
                  label: tr('Acknowledge'),
                  icon: Icons.check,
                  expanded: false,
                  height: 34,
                  fontSize: 10.5,
                  onTap: () {
                    final bool ok = center.acknowledgeIncident(incident.id);
                    showToast(
                      context,
                      ok
                          ? tr('${incident.id} acknowledged.')
                          : tr('Only a new incident can be acknowledged.'),
                      tone: ok ? ToastTone.success : ToastTone.warning,
                    );
                  },
                ),
              if (incident.status == IncidentStatus.acknowledged)
                LimeButton(
                  label: tr('Start response'),
                  icon: Icons.play_arrow,
                  expanded: false,
                  height: 34,
                  fontSize: 10.5,
                  onTap: () {
                    final bool ok = center.updateIncidentStatus(
                      incident.id,
                      IncidentStatus.inProgress,
                    );
                    showToast(
                      context,
                      ok
                          ? tr('${incident.id} marked in progress.')
                          : tr('This incident cannot move to in progress.'),
                      tone: ok ? ToastTone.success : ToastTone.warning,
                    );
                  },
                ),
              if (incident.status == IncidentStatus.inProgress)
                LimeButton(
                  label: tr('Resolve'),
                  icon: Icons.done_all,
                  expanded: false,
                  height: 34,
                  fontSize: 10.5,
                  onTap: () => showResolveIncidentSheet(context, incident.id),
                ),
              if (allowCall)
                GhostButton(
                  label: tr('Call line'),
                  icon: Icons.phone_outlined,
                  expanded: false,
                  height: 34,
                  fontSize: 10.5,
                  onTap: () => showEmergencyCallSheet(
                    context,
                    type: _serviceFor(incident.emergencyCategory),
                    cameraName: incident.cameraName,
                    reason:
                        tr('${incident.id} · ${incident.emergencyCategoryLabel}'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// CONTACTS
// ---------------------------------------------------------------------------

class _ContactsView extends StatelessWidget {
  const _ContactsView();

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final List<Operator> onDuty = center.activeTeamMembers;

    return _PortalPage(
      kicker: tr('Emergency services'),
      title: tr('Call list'),
      subtitle:
          tr('Official emergency numbers and the team on duty. Calling always asks for confirmation first — Terra never dials on its own.'),
      children: <Widget>[
        for (final EmergencyContact contact in center.contacts) ...<Widget>[
          TerraCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: <Widget>[
                IconTile(
                  _contactIcon(contact.type),
                  size: 38,
                  iconSize: 17,
                  color: _contactColor(contact.type),
                  background: _contactColor(contact.type).withAlpha(22),
                  radius: 10,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        tr(contact.name),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.cardTitle.copyWith(fontSize: 11.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr(contact.note.isEmpty ? contact.typeLabel : contact.note),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.micro.copyWith(
                          fontSize: 9,
                          color: AppColors.textMuted,
                          height: 1.35,
                        ),
                      ),
                      if (contact.number.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          contact.number,
                          style: AppText.mono(
                            size: 13,
                            color: AppColors.textPrimary,
                            letterSpacing: 1,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (contact.number.isNotEmpty)
                  GhostButton(
                    label: tr('Call'),
                    icon: Icons.phone_outlined,
                    expanded: false,
                    height: 34,
                    fontSize: 10.5,
                    onTap: () => showEmergencyCallSheet(
                      context,
                      type: contact.type,
                      reason: tr('Called from the security portal'),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 10),
        SectionHeader(
          title: tr('Team on duty'),
          meta: '${onDuty.length} active',
        ),
        const SizedBox(height: 9),
        if (onDuty.isEmpty)
           Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: EmptyState(
              icon: Icons.groups_outlined,
              title: tr('No active members'),
              message:
                  tr('An administrator can enable members on the Team page.'),
            ),
          )
        else
          TerraCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: <Widget>[
                for (final Operator member in onDuty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.limeFaint,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Center(
                            child: MonoText(
                              member.initials,
                              size: 9.5,
                              color: AppColors.lime,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                tr(member.name),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.bodyBright.copyWith(
                                  fontSize: 11.5,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                member.displayRole,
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
                        if (center.currentUser?.initials == member.initials)
                          TerraPill(
                            label: tr('You'),
                            color: AppColors.lime,
                            background: AppColors.limeFaint,
                            size: 7,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// NOTIFICATIONS
// ---------------------------------------------------------------------------

class _InboxView extends StatelessWidget {
  const _InboxView();

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final List<AppNotification> items = _portalNotifications(center);
    final int unread = items.where((AppNotification n) => !n.read).length;

    return _PortalPage(
      kicker: tr('Inbox'),
      title: tr('Notifications'),
      subtitle:
          tr('Alerts and assignments sent to you. Clearing them only removes them from this list.'),
      actions: <Widget>[
        if (unread > 0)
          GhostButton(
            label: tr('Mark all read'),
            icon: Icons.done_all,
            expanded: false,
            height: 34,
            fontSize: 10.5,
            onTap: () {
              for (final AppNotification item in items) {
                if (!item.read) {
                  center.markNotificationRead(item.id);
                }
              }
              showToast(context, tr('All notifications marked as read.'),
                  tone: ToastTone.success);
            },
          ),
        if (items.isNotEmpty)
          GhostButton(
            label: tr('Clear notifications'),
            icon: Icons.delete_outline,
            expanded: false,
            height: 34,
            fontSize: 10.5,
            tint: AppColors.danger,
            onTap: () {
              final int removed = center.clearNotifications(
                items.map((AppNotification n) => n.id),
              );
              showToast(
                context,
                removed == 0 ? tr('Nothing to clear.') : tr('Notifications cleared.'),
                tone: removed == 0 ? ToastTone.info : ToastTone.success,
              );
            },
          ),
      ],
      children: <Widget>[
        if (items.isEmpty)
           Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: EmptyState(
              icon: Icons.mail_outline,
              title: tr('No notifications'),
              message:
                  tr('Critical alerts and assignments addressed to you land here.'),
            ),
          )
        else
          for (final AppNotification item in items) ...<Widget>[
            TerraCard(
              padding: const EdgeInsets.all(12),
              borderColor: item.severity == AlertSeverity.critical
                  ? AppColors.danger.withAlpha(70)
                  : AppColors.border,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      TerraPill(
                        label: severityLabel(item.severity),
                        color: severityColor(item.severity),
                        background: AppColors.surfaceHigh,
                        size: 7,
                      ),
                      const Spacer(),
                      Text(
                        tr('${item.ageLabel} · ${shortClockLabel(item.time)}'),
                        style: AppText.mono(
                          size: 8,
                          color: AppColors.textMuted,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(item.title),
                    style: AppText.cardTitle.copyWith(
                      fontSize: 11.5,
                      color: item.read
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tr(item.body),
                    style: AppText.micro.copyWith(
                      fontSize: 9.3,
                      color: AppColors.textMuted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: <Widget>[
                      if (!item.read)
                        GhostButton(
                          label: tr('Mark read'),
                          expanded: false,
                          height: 32,
                          fontSize: 10,
                          onTap: () => center.markNotificationRead(item.id),
                        ),
                      if (item.incidentId.isNotEmpty)
                        GhostButton(
                          label: tr('Open'),
                          icon: Icons.open_in_new,
                          expanded: false,
                          height: 32,
                          fontSize: 10,
                          onTap: () =>
                              showIncidentDetailSheet(context, item.incidentId),
                        ),
                      GhostButton(
                        label: tr('Clear'),
                        expanded: false,
                        height: 32,
                        fontSize: 10,
                        tint: AppColors.danger,
                        onTap: () =>
                            center.clearNotifications(<String>[item.id]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// HELPERS
// ---------------------------------------------------------------------------

String _greeting() {
  final int hour = DateTime.now().hour;
  if (hour < 12) {
    return tr('Good morning');
  }
  if (hour < 18) {
    return tr('Good afternoon');
  }
  return tr('Good evening');
}

String _firstName(String name) {
  final String trimmed = name.trim();
  if (trimmed.isEmpty) {
    return tr('operator');
  }
  return trimmed.split(RegExp(r'\s+')).first;
}

List<AlertEvent> _byPriority(List<AlertEvent> incidents) {
  final List<AlertEvent> copy = List<AlertEvent>.from(incidents);
  copy.sort((AlertEvent a, AlertEvent b) {
    final int bySeverity = a.severity.index.compareTo(b.severity.index);
    if (bySeverity != 0) {
      return bySeverity;
    }
    return b.time.compareTo(a.time);
  });
  return copy;
}

/// Alerts and assignments that concern one responder: their own caseload plus
/// every critical or high incident site-wide.
List<AppNotification> _portalNotifications(SecurityCenter center) {
  final AppUser? user = center.currentUser;
  if (user == null) {
    return const <AppNotification>[];
  }
  final List<AppNotification> result = <AppNotification>[];
  for (final AppNotification notification in center.notifications) {
    if (notification.incidentId.isEmpty) {
      continue;
    }
    final AlertEvent? incident = center.incidentById(notification.incidentId);
    if (incident == null) {
      continue;
    }
    final bool mine = incident.assignedTo == user.initials;
    final bool urgent = incident.severity == AlertSeverity.critical ||
        incident.severity == AlertSeverity.high;
    if (mine || urgent) {
      result.add(notification);
    }
  }
  return result;
}

EmergencyType _serviceFor(IncidentCategory category) {
  switch (category) {
    case IncidentCategory.fire:
      return EmergencyType.fire;
    case IncidentCategory.accident:
      return EmergencyType.ambulance;
    case IncidentCategory.violence:
    case IncidentCategory.intrusion:
    case IncidentCategory.suspicious:
    case IncidentCategory.other:
      return EmergencyType.police;
  }
}

IconData _contactIcon(EmergencyType type) {
  switch (type) {
    case EmergencyType.ambulance:
      return Icons.medical_services_outlined;
    case EmergencyType.fire:
      return Icons.local_fire_department_outlined;
    case EmergencyType.police:
      return Icons.local_police_outlined;
    case EmergencyType.gas:
      return Icons.propane_tank_outlined;
    case EmergencyType.civilProtection:
      return Icons.health_and_safety_outlined;
    case EmergencyType.security:
      return Icons.shield_outlined;
  }
}

Color _contactColor(EmergencyType type) {
  switch (type) {
    case EmergencyType.ambulance:
      return AppColors.online;
    case EmergencyType.fire:
      return AppColors.danger;
    case EmergencyType.police:
      return AppColors.info;
    case EmergencyType.gas:
      return AppColors.warning;
    case EmergencyType.civilProtection:
      return AppColors.attention;
    case EmergencyType.security:
      return AppColors.lime;
  }
}

/// Emergency lines block used on My shift: the first four official numbers.
class _EmergencyLines extends StatelessWidget {
  const _EmergencyLines({required this.onAll});

  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final List<EmergencyContact> lines = center.contacts.take(4).toList();

    return TerraCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(
        children: <Widget>[
          for (final EmergencyContact contact in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: <Widget>[
                  Icon(
                    _contactIcon(contact.type),
                    size: 16,
                    color: _contactColor(contact.type),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr(contact.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyBright.copyWith(fontSize: 11),
                    ),
                  ),
                  if (contact.number.isNotEmpty)
                    Text(
                      contact.number,
                      style: AppText.mono(
                        size: 11,
                        color: AppColors.textPrimary,
                        letterSpacing: 0.8,
                        weight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: onAll,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 28),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: MonoText(
                'All contacts',
                size: 8.5,
                color: AppColors.lime,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
