import 'package:flutter/material.dart';

import '../models.dart';
import '../security_center.dart';
import '../theme.dart';
import '../widgets/backend_status_card.dart';
import '../widgets/common.dart';
import 'emergency_contacts_screen.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// SYSTEM SETTINGS AND USER MANAGEMENT (ADMIN)
/// ---------------------------------------------------------------------------
/// System tab:
///   * site name
///   * emergency number used by the call sheets
///   * security team number used by "Contact security"
///   * the optional Server-Sent Events endpoint (prepared, opt-in)
///
/// Users tab:
///   * every account the backend returns, its role and whether it is active
///   * role changes and enable/disable, both enforced again by the API and by
///     SecurityCenter
///
/// Accounts and roles live in the server database. The screen reports a real
/// error when the user list cannot be read instead of showing demo people.
/// ---------------------------------------------------------------------------
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _site = TextEditingController();
  final TextEditingController _endpoint = TextEditingController();

  int _tab = 0;
  bool _inApp = true;
  bool _loaded = false;
  String? _siteError;
  String? _endpointError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) {
      return;
    }
    final SystemSettings settings = SecurityScope.of(context).settings;
    _site.text = settings.siteName;
    _endpoint.text = settings.realtimeEndpoint;
    _inApp = settings.inAppNotifications;
    _loaded = true;
  }

  @override
  void dispose() {
    _site.dispose();
    _endpoint.dispose();
    super.dispose();
  }

  void _save(SecurityCenter center) {
    final String site = _site.text.trim();
    final String endpoint = _endpoint.text.trim();

    final String? siteError = site.isEmpty ? tr('Enter the site name.') : null;
    String? endpointError;
    if (endpoint.isNotEmpty &&
        !endpoint.startsWith('http://') &&
        !endpoint.startsWith('https://')) {
      endpointError = tr('Start the endpoint with http:// or https://.');
    }

    setState(() {
      _siteError = siteError;
      _endpointError = endpointError;
    });

    if (siteError != null || endpointError != null) {
      return;
    }

    final bool ok = center.updateSettings(
      center.settings.copyWith(
        siteName: site,
        realtimeEndpoint: endpoint,
        inAppNotifications: _inApp,
      ),
    );

    showToast(
      context,
      ok
          ? tr('System settings saved for this session.')
          : tr('Only an Admin can change system settings.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final bool allowed =
        center.can(Permission.manageSettings) || center.can(Permission.manageUsers);

    if (!allowed) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(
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
                    Text(tr('Settings'), style: AppText.h3.copyWith(fontSize: 16)),
                  ],
                ),
              ),
               Expanded(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: EmptyState(
                      icon: Icons.lock_outline,
                      title: tr('Admin only'),
                      message:
                          tr('System settings and user management require the '
                          'Admin role.'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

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
                          'ADMINISTRATION',
                          size: 8,
                          color: AppColors.lime,
                          letterSpacing: 1,
                        ),
                        const SizedBox(height: 3),
                        Text(tr('Settings'), style: AppText.h3.copyWith(fontSize: 16)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: _TabButton(
                        label: tr('System'),
                        selected: _tab == 0,
                        onTap: () => setState(() {
                          _tab = 0;
                        }),
                      ),
                    ),
                    Expanded(
                      child: _TabButton(
                        label: tr('Users'),
                        selected: _tab == 1,
                        onTap: () => setState(() {
                          _tab = 1;
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
                children: _tab == 0 ? _systemTab(center) : _usersTab(center),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // SYSTEM
  // -------------------------------------------------------------------------

  List<Widget> _systemTab(SecurityCenter center) {
    final Color stateTone = realtimeStateColor(center.realtimeState);

    return <Widget>[
       SectionHeader(title: tr('Site')),
      const SizedBox(height: 8),
      TextField(
        controller: _site,
        style: AppText.bodyBright,
        cursorColor: AppColors.lime,
        decoration: terraInputDecoration(
          hint: tr('Site name'),
          icon: Icons.apartment_outlined,
        ).copyWith(
          errorText: _siteError,
          errorStyle: AppText.micro.copyWith(color: AppColors.danger),
        ),
      ),
      const SizedBox(height: 14),
       SectionHeader(title: tr('Emergency contacts')),
      const SizedBox(height: 4),
      Text(
        tr('The four national lines are managed on their own page, together with '
        'the site security team. Call Now opens the dialer - nothing is dialled '
        'automatically.'),
        style: AppText.micro.copyWith(
          fontSize: 9.5,
          color: AppColors.textMuted,
          height: 1.45,
        ),
      ),
      const SizedBox(height: 8),
      TerraCard(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final EmergencyContact contact in center.contacts)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: <Widget>[
                    Icon(
                      emergencyIcon(contact.type),
                      size: 14,
                      color: emergencyColor(contact.type),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        contact.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.small.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    MonoText(
                      contact.number,
                      size: 10,
                      color: AppColors.textPrimary,
                      letterSpacing: 0.6,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            GhostButton(
              label: tr('Manage emergency contacts'),
              icon: Icons.contact_phone_outlined,
              expanded: false,
              height: 38,
              fontSize: 11,
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (BuildContext routeContext) =>
                      const EmergencyContactsScreen(),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
       SectionHeader(title: tr('Notifications')),
      const SizedBox(height: 8),
      TerraCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                IconTile(
                  Icons.notifications_active_outlined,
                  size: 30,
                  iconSize: 15,
                  color: AppColors.lime,
                  background: AppColors.limeFaint,
                  radius: 9,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        tr('In-app notifications'),
                        style: AppText.bodyBright.copyWith(fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr('Records incidents and maintenance inside the app.'),
                        style: AppText.micro.copyWith(
                          fontSize: 9,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _inApp,
                  activeColor: AppColors.lime,
                  onChanged: (bool value) {
                    setState(() {
                      _inApp = value;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    tr('Realtime (Server-Sent Events)'),
                    style: AppText.bodyBright.copyWith(fontSize: 12),
                  ),
                ),
                const SizedBox(width: 8),
                TerraPill(
                  label: realtimeStateLabel(center.realtimeState),
                  color: stateTone,
                  background: AppColors.surfaceHigh,
                  size: 7.5,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              center.realtimeDetail,
              style: AppText.micro.copyWith(
                fontSize: 9,
                color: AppColors.textMuted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _endpoint,
              style: AppText.bodyBright,
              cursorColor: AppColors.lime,
              decoration: terraInputDecoration(
                hint: tr('https://api.example.com/events'),
                icon: Icons.link,
              ).copyWith(
                errorText: _endpointError,
                errorStyle: AppText.micro.copyWith(color: AppColors.danger),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                GhostButton(
                  label: tr('Connect'),
                  icon: Icons.wifi_tethering,
                  expanded: false,
                  height: 34,
                  fontSize: 10.5,
                  onTap: () {
                    if (_endpoint.text.trim().isEmpty) {
                      setState(() {
                        _endpointError =
                            tr('Save an SSE endpoint before connecting.');
                      });
                      return;
                    }
                    _save(center);
                    final bool started = center.connectRealtime();
                    showToast(
                      context,
                      started
                          ? tr('Opening the event stream...')
                          : tr('No endpoint configured. In-app notifications only.'),
                    );
                  },
                ),
                GhostButton(
                  label: tr('Disconnect'),
                  icon: Icons.link_off,
                  expanded: false,
                  height: 34,
                  fontSize: 10.5,
                  onTap: () {
                    center.disconnectRealtime();
                    showToast(context, tr('Realtime stream closed.'));
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              tr('Push notifications are not integrated. The stream only carries '
              'events while the app stays open, and no delivery is claimed until '
              'the status says Connected.'),
              style: AppText.micro.copyWith(
                fontSize: 9,
                color: AppColors.textMuted,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
       SectionHeader(title: tr('Backend connection')),
      const SizedBox(height: 4),
      Text(
        tr('The API layer is prepared for FastAPI. Checking the connection only '
        'reads /health; no demo data is sent or replaced.'),
        style: AppText.micro.copyWith(
          fontSize: 9.5,
          color: AppColors.textMuted,
          height: 1.45,
        ),
      ),
      const SizedBox(height: 8),
      const BackendStatusCard(),
      const SizedBox(height: 14),
      LimeButton(
        label: tr('Save settings'),
        icon: Icons.save_outlined,
        onTap: () => _save(center),
      ),
      const SizedBox(height: 10),
       DemoFooter(
        text: tr('Settings are session-only demo state. Connect your backend to '
            'persist them.'),
      ),
    ];
  }

  // -------------------------------------------------------------------------
  // USERS
  // -------------------------------------------------------------------------

  List<Widget> _usersTab(SecurityCenter center) {
    return <Widget>[
       SectionHeader(title: tr('Users and roles')),
      const SizedBox(height: 4),
      Text(
        tr('Admins manage users and settings. Security Operators monitor cameras, '
        'handle alerts, create incidents and submit maintenance. Viewers can '
        'only read.'),
        style: AppText.micro.copyWith(
          fontSize: 9.5,
          color: AppColors.textMuted,
          height: 1.45,
        ),
      ),
      const SizedBox(height: 10),
      if (center.userDirectoryError != null) ...<Widget>[
        TerraErrorBanner(
          title: tr('User list unavailable'),
          message: center.userDirectoryError!,
        ),
        const SizedBox(height: 10),
      ],
      for (final AppUser user in center.users)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _UserCard(user: user),
        ),
      const SizedBox(height: 4),
       DemoFooter(
        text: tr('Accounts live in the backend database and every role change is '
            're-checked server-side. Only administrators can sign in to this '
            'console; team members receive app notifications.'),
      ),
    ];
  }
}

// ---------------------------------------------------------------------------
// PIECES
// ---------------------------------------------------------------------------

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius shape = BorderRadius.circular(9);

    return Material(
      color: Colors.transparent,
      borderRadius: shape,
      child: InkWell(
        borderRadius: shape,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.lime : Colors.transparent,
            borderRadius: shape,
          ),
          child: Center(
            child: Text(
              label,
              style: AppText.button.copyWith(
                fontSize: 11.5,
                color: selected ? AppColors.limeInk : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final bool isSelf =
        center.currentUser != null && center.currentUser!.id == user.id;
    final Color tone = roleColor(user.role);

    return TerraCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Center(
                  child: Text(
                    user.initials,
                    style: AppText.mono(
                      size: 11,
                      color: tone,
                      letterSpacing: 0.4,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            tr(user.name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.bodyBright.copyWith(fontSize: 12.5),
                          ),
                        ),
                        if (isSelf) ...<Widget>[
                          const SizedBox(width: 6),
                          TerraPill(
                            label: tr('You'),
                            color: AppColors.lime,
                            background: AppColors.limeFaint,
                            size: 7,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.email,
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
              TerraPill(
                label: user.active ? tr('Active') : tr('Disabled'),
                color: user.active ? AppColors.online : AppColors.danger,
                background: AppColors.surfaceHigh,
                size: 7,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final UserRole role in UserRole.values)
                TerraChip(
                  label: roleName(role),
                  selected: user.role == role,
                  onTap: () {
                    if (isSelf && role != UserRole.admin) {
                      showToast(
                        context,
                        tr('You cannot remove your own Admin role.'),
                      );
                      return;
                    }
                    () async {
                      final String? error =
                          await center.updateUserRole(user.id, role);
                      if (!context.mounted) {
                        return;
                      }
                      showToast(
                        context,
                        error ?? tr('${user.name} is now ${roleName(role)}.'),
                        tone: error == null
                            ? ToastTone.success
                            : ToastTone.error,
                      );
                    }();
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  tr('${rolePermissions(user.role).length} permissions'),
                  style: AppText.micro.copyWith(
                    fontSize: 9,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  if (isSelf) {
                    showToast(context, tr('You cannot disable your own account.'));
                    return;
                  }
                  () async {
                    final String? error =
                        await center.setUserActive(user.id, !user.active);
                    if (!context.mounted) {
                      return;
                    }
                    showToast(
                      context,
                      error ??
                          tr('${user.name} '
                              '${user.active ? 'disabled' : 'enabled'}.'),
                      tone: error == null
                          ? ToastTone.success
                          : ToastTone.error,
                    );
                  }();
                },
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: MonoText(
                    user.active ? tr('Disable account') : tr('Enable account'),
                    size: 8,
                    color: user.active ? AppColors.danger : AppColors.lime,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
