import 'package:flutter/material.dart';

import '../models.dart';
import '../security_center.dart';
import '../sheets.dart';
import '../theme.dart';
import '../widgets/common.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// NOTIFICATION CENTER
/// ---------------------------------------------------------------------------
/// In-app notification history with unread count, per-item mark-as-read and
/// mark-all-as-read. Each severity gets its own colour, icon tint, border and
/// (for unread critical items) a tinted background.
///
/// DELIVERY STATUS: these are in-app records only. No push notification has
/// been sent and no realtime stream is connected unless an admin configured an
/// endpoint in System settings and the status card says "Connected".
/// ---------------------------------------------------------------------------
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _unreadOnly = false;
  AlertSeverity? _severity;

  List<AppNotification> _visible(SecurityCenter center) {
    final List<AppNotification> result = <AppNotification>[];
    for (final AppNotification notification in center.notifications) {
      if (_unreadOnly && notification.read) {
        continue;
      }
      if (_severity != null && notification.severity != _severity) {
        continue;
      }
      result.add(notification);
    }
    return result;
  }

  int _countSeverity(SecurityCenter center, AlertSeverity severity) {
    int count = 0;
    for (final AppNotification notification in center.notifications) {
      if (notification.severity == severity && (!_unreadOnly || !notification.read)) {
        count++;
      }
    }
    return count;
  }

  void _open(AppNotification notification) {
    final SecurityCenter center = SecurityScope.of(context);
    center.markNotificationRead(notification.id);
    if (notification.incidentId.isNotEmpty) {
      showIncidentDetailSheet(context, notification.incidentId);
    } else if (notification.cameraId.isNotEmpty) {
      showCameraDetailSheet(context, notification.cameraId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final List<AppNotification> visible = _visible(center);
    final int unread = center.unreadNotificationCount;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 6),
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
                          'INBOX',
                          size: 8,
                          color: AppColors.lime,
                          letterSpacing: 1,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          unread == 0 ? tr('Notifications') : tr('Notifications ($unread)'),
                          style: AppText.h3.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('Alerts raised by incidents, escalations and assignments.'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.micro.copyWith(
                            fontSize: 9.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (unread > 0)
                    GhostButton(
                      label: tr('Mark all read'),
                      icon: Icons.done_all,
                      expanded: false,
                      height: 34,
                      fontSize: 10.5,
                      onTap: () {
                        center.markAllNotificationsRead();
                        showToast(
                          context,
                          tr('All notifications marked as read.'),
                          tone: ToastTone.success,
                        );
                      },
                    ),
                  if (center.notifications.isNotEmpty) ...<Widget>[
                    const SizedBox(width: 6),
                    GhostButton(
                      label: tr('Clear all'),
                      icon: Icons.delete_outline,
                      expanded: false,
                      height: 34,
                      fontSize: 10.5,
                      tint: AppColors.danger,
                      onTap: () {
                        center.clearAllNotifications();
                        showToast(
                          context,
                          tr('Notifications cleared.'),
                          tone: ToastTone.success,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
                children: <Widget>[
                  _DeliveryCard(center: center),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          tr('In-app history. Desktop alerts fire only when you '
                          'enable them.'),
                          style: AppText.micro.copyWith(
                            fontSize: 9.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TerraPill(
                        label: tr('${center.notifications.length} total'),
                        color: AppColors.textSecondary,
                        background: AppColors.surfaceHigh,
                        size: 7.5,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: TerraChip(
                            label: tr('All'),
                            selected: !_unreadOnly,
                            count: center.notifications.length,
                            onTap: () => setState(() {
                              _unreadOnly = false;
                            }),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: TerraChip(
                            label: tr('Unread'),
                            selected: _unreadOnly,
                            count: unread,
                            onTap: () => setState(() {
                              _unreadOnly = true;
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: TerraChip(
                            label: tr('Any severity'),
                            selected: _severity == null,
                            onTap: () => setState(() {
                              _severity = null;
                            }),
                          ),
                        ),
                        for (final AlertSeverity severity in AlertSeverity.values)
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: TerraChip(
                              label: severityLabel(severity),
                              selected: _severity == severity,
                              count: _countSeverity(center, severity),
                              onTap: () => setState(() {
                                _severity = severity;
                              }),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionHeader(
                    title: tr('All notifications'),
                    meta: '$unread unread',
                  ),
                  const SizedBox(height: 10),
                  if (visible.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 34),
                      child: EmptyState(
                        icon: Icons.notifications_none,
                        title: tr('Nothing to show'),
                        message: tr('No notification matches this filter.'),
                        actionLabel: tr('Clear filters'),
                        onAction: () {
                          setState(() {
                            _unreadOnly = false;
                            _severity = null;
                          });
                        },
                      ),
                    )
                  else
                    for (final AppNotification notification in visible)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _NotificationCard(
                          notification: notification,
                          onTap: () => _open(notification),
                          onMarkRead: notification.read
                              ? null
                              : () {
                                  center.markNotificationRead(notification.id);
                                  showToast(context, tr('Marked as read.'), tone: ToastTone.success);
                                },
                        ),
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
// DELIVERY STATUS
// ---------------------------------------------------------------------------

class _DeliveryCard extends StatefulWidget {
  const _DeliveryCard({required this.center});

  final SecurityCenter center;

  @override
  State<_DeliveryCard> createState() => _DeliveryCardState();
}

class _DeliveryCardState extends State<_DeliveryCard> {
  bool _askedServer = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_askedServer) {
      return;
    }
    _askedServer = true;
    // One post-frame request to the admin push status endpoint. It reports
    // "unreachable" or "not configured" rather than pretending delivery works.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.center.refreshPushStatus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = widget.center;
    final Color realtimeTone = realtimeStateColor(center.realtimeState);
    final bool granted = center.browserNotificationsGranted;
    final bool blocked =
        center.browserNotificationPermission == 'denied';
    final Color browserTone = granted
        ? AppColors.online
        : (blocked ? AppColors.danger : AppColors.textMuted);

    return TerraCard(
      padding: const EdgeInsets.all(12),
      borderColor: realtimeTone.withAlpha(70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconTile(
                Icons.wifi_tethering,
                size: 32,
                iconSize: 15,
                color: realtimeTone,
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
                          tr('Realtime delivery'),
                          style: AppText.cardTitle.copyWith(fontSize: 12),
                        ),
                        const SizedBox(width: 7),
                        TerraPill(
                          label: realtimeStateLabel(center.realtimeState),
                          color: realtimeTone,
                          background: AppColors.surfaceHigh,
                          size: 7,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      center.realtimeDetail,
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
          const SizedBox(height: 10),
          Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),

          // -------------------------------------------------------------
          // Browser notifications (the admin, on this computer)
          // -------------------------------------------------------------
          Row(
            children: <Widget>[
              IconTile(
                Icons.desktop_windows_outlined,
                size: 30,
                iconSize: 14,
                color: browserTone,
                background: AppColors.surfaceHigh,
                radius: 9,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text(
                          tr('Desktop alerts'),
                          style: AppText.cardTitle.copyWith(fontSize: 12),
                        ),
                        const SizedBox(width: 7),
                        TerraPill(
                          label: granted
                              ? tr('Enabled')
                              : (blocked
                                  ? tr('Blocked')
                                  : (center.browserNotificationsSupported
                                      ? tr('Not enabled')
                                      : tr('Unsupported'))),
                          color: browserTone,
                          background: AppColors.surfaceHigh,
                          size: 7,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      center.browserNotificationDetail,
                      style: AppText.micro.copyWith(
                        fontSize: 9,
                        color: AppColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (center.browserNotificationsSupported && !granted) ...<Widget>[
            const SizedBox(height: 8),
            GhostButton(
              label: blocked ? tr('How to unblock') : tr('Enable desktop alerts'),
              icon: blocked ? Icons.info_outline : Icons.notifications_active,
              expanded: false,
              height: 36,
              fontSize: 10.5,
              onTap: blocked
                  ? () => showToast(
                        context,
                        tr('Open the browser site settings for this origin and '
                        'allow notifications, then reload the app.'),
                        tone: ToastTone.warning,
                      )
                  : () async {
                      final String message =
                          await center.enableBrowserNotifications();
                      if (!context.mounted) {
                        return;
                      }
                      showToast(
                        context,
                        message,
                        tone: message.contains('enabled')
                            ? ToastTone.success
                            : ToastTone.warning,
                      );
                    },
            ),
          ],

          const SizedBox(height: 10),
          Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),

          // -------------------------------------------------------------
          // Server push (FCM) for the Android app and other devices
          // -------------------------------------------------------------
          Row(
            children: <Widget>[
              IconTile(
                Icons.phone_android,
                size: 30,
                iconSize: 14,
                color: center.pushState == 'configured'
                    ? AppColors.online
                    : AppColors.textMuted,
                background: AppColors.surfaceHigh,
                radius: 9,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text(
                          tr('Device push (FCM)'),
                          style: AppText.cardTitle.copyWith(fontSize: 12),
                        ),
                        const SizedBox(width: 7),
                        TerraPill(
                          label: _pushLabel(center.pushState),
                          color: center.pushState == 'configured'
                              ? AppColors.online
                              : (center.pushState == 'unreachable'
                                  ? AppColors.warning
                                  : AppColors.textMuted),
                          background: AppColors.surfaceHigh,
                          size: 7,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      center.pushDetail,
                      style: AppText.micro.copyWith(
                        fontSize: 9,
                        color: AppColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                    if (center.pushDeviceCount > 0) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        tr('${center.pushDeviceCount} registered device(s).'),
                        style: AppText.micro.copyWith(
                          fontSize: 8.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              InkWell(
                onTap: () => center.refreshPushStatus(),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 2,
                  ),
                  child: MonoText(
                    'Check again',
                    size: 8,
                    color: AppColors.lime,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
              if (center.pushState == 'configured')
                InkWell(
                  onTap: () async {
                    final String result = await center.sendTestPush();
                    if (!context.mounted) {
                      return;
                    }
                    showToast(context, result);
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 2,
                    ),
                    child: MonoText(
                      'Send test push',
                      size: 8,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _pushLabel(String state) {
    switch (state) {
      case 'configured':
        return tr('Configured');
      case 'not_configured':
        return tr('Not configured');
      case 'checking':
        return tr('Checking');
      case 'unreachable':
        return tr('API offline');
      default:
        return tr('Not checked');
    }
  }
}

// ---------------------------------------------------------------------------
// CARD
// ---------------------------------------------------------------------------

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.onTap,
    required this.onMarkRead,
  });

  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback? onMarkRead;

  @override
  Widget build(BuildContext context) {
    final Color tone = severityColor(notification.severity);
    final bool unread = !notification.read;
    final bool criticalUnread =
        unread && notification.severity == AlertSeverity.critical;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: criticalUnread ? AppColors.dangerSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: criticalUnread ? tone.withAlpha(120) : AppColors.border,
            ),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Severity stripe - the strongest visual difference between
              // critical, high, medium and low notifications.
              Container(
                width: 3,
                decoration: BoxDecoration(
                  color: tone,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(14),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(11, 11, 10, 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          IconTile(
                            notificationKindIcon(notification.kind),
                            size: 30,
                            iconSize: 14,
                            color: tone,
                            background: AppColors.surfaceHigh,
                            radius: 9,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    if (unread)
                                      Padding(
                                        padding: const EdgeInsets.only(right: 6),
                                        child: StatusDot(color: tone, size: 5),
                                      ),
                                    Expanded(
                                      child: Text(
                                        tr(notification.title),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppText.cardTitle.copyWith(
                                          fontSize: 12,
                                          color: unread
                                              ? AppColors.textPrimary
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    MonoText(
                                      notification.ageLabel,
                                      size: 8,
                                      color: AppColors.textMuted,
                                      letterSpacing: 0.3,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  tr(notification.body),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.small.copyWith(
                                    fontSize: 11,
                                    height: 1.4,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: <Widget>[
                                    TerraPill(
                                      label: severityLabel(notification.severity),
                                      color: tone,
                                      background: AppColors.surfaceHigh,
                                      size: 7,
                                    ),
                                    TerraPill(
                                      label: notificationKindLabel(notification.kind),
                                      color: AppColors.textSecondary,
                                      background: AppColors.surfaceHigh,
                                      size: 7,
                                    ),
                                    if (unread && onMarkRead != null)
                                      InkWell(
                                        onTap: onMarkRead,
                                        borderRadius: BorderRadius.circular(6),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 3,
                                            vertical: 2,
                                          ),
                                          child: MonoText(
                                            'Mark read',
                                            size: 7.5,
                                            color: AppColors.lime,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}
