import 'package:flutter/material.dart';

import '../models.dart';
import '../security_center.dart';
import '../theme.dart';
import '../widgets/common.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// PROFILE
/// ---------------------------------------------------------------------------
/// Shows the signed-in user, their role and exactly what that role may do.
/// Signing out clears the in-memory session and returns to the login gate.
///
/// No password, hash or token is shown here because none is kept: the session
/// object holds only the public user record returned at sign-in.
/// ---------------------------------------------------------------------------
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final AppUser? user = center.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: EmptyState(
            icon: Icons.lock_outline,
            title: tr('Not signed in'),
            message: tr('Sign in to see your profile.'),
          ),
        ),
      );
    }

    final List<Permission> granted = rolePermissions(user.role);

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
                          'ACCOUNT',
                          size: 8,
                          color: AppColors.lime,
                          letterSpacing: 1,
                        ),
                        const SizedBox(height: 3),
                        Text(tr('Profile'), style: AppText.h3.copyWith(fontSize: 16)),
                      ],
                    ),
                  ),
                  TerraPill(
                    label: user.roleLabel,
                    icon: roleIcon(user.role),
                    color: roleColor(user.role),
                    background: AppColors.surfaceHigh,
                    size: 8,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 26),
                children: <Widget>[
                  TerraCard(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: AppColors.limeFaint,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: AppColors.limeEdge),
                          ),
                          child: Center(
                            child: Text(
                              user.initials,
                              style: AppText.mono(
                                size: 17,
                                color: AppColors.lime,
                                letterSpacing: 0.5,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                tr(user.name),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.h3.copyWith(fontSize: 16),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.small.copyWith(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 5),
                              MonoText(
                                '${user.roleLabel.toUpperCase()} - '
                                '${user.active ? 'ACTIVE' : 'DISABLED'}',
                                size: 8,
                                color: roleColor(user.role),
                                letterSpacing: 0.6,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                   SectionHeader(title: tr('Permissions')),
                  const SizedBox(height: 8),
                  TerraCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: <Widget>[
                        for (int i = 0; i < Permission.values.length; i++)
                          _PermissionRow(
                            permission: Permission.values[i],
                            granted: granted.contains(Permission.values[i]),
                            showDivider: i != Permission.values.length - 1,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                   SectionHeader(title: tr('Appearance')),
                  const SizedBox(height: 8),
                  TerraCard(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          tr('Theme'),
                          style: AppText.bodyBright.copyWith(fontSize: 12.5),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('The same Terra palette in a dark control room or a '
                          'daylight console. The choice lasts for this session.'),
                          style: AppText.micro.copyWith(
                            fontSize: 9.5,
                            color: AppColors.textMuted,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            TerraChip(
                              label: tr('Dark'),
                              selected: !center.lightTheme,
                              onTap: () => center.setLightTheme(false),
                            ),
                            TerraChip(
                              label: tr('Light'),
                              selected: center.lightTheme,
                              onTap: () => center.setLightTheme(true),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                   SectionHeader(title: tr('Session and security')),
                  const SizedBox(height: 8),
                  TerraCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                         _SecurityLine(
                          icon: Icons.memory,
                          title: tr('In-memory session'),
                          detail:
                              tr('The session lives in the app only. A page reload '
                              'signs you out.'),
                        ),
                        const SizedBox(height: 10),
                         _SecurityLine(
                          icon: Icons.password_outlined,
                          title: tr('No stored credentials'),
                          detail:
                              tr('No password or password hash is written to '
                              'localStorage, cookies or disk.'),
                        ),
                        const SizedBox(height: 10),
                         _SecurityLine(
                          icon: Icons.dns_outlined,
                          title: tr('Backend required'),
                          detail:
                              tr('Frontend checks are not production security. '
                              'Connect the contract in services/auth_service.dart.'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  GhostButton(
                    label: tr('Sign out'),
                    icon: Icons.logout,
                    tint: AppColors.danger,
                    onTap: () async {
                      final NavigatorState navigator = Navigator.of(context);
                      final bool? confirmed = await showDialog<bool>(
                        context: context,
                        builder: (BuildContext dialogContext) {
                          return AlertDialog(
                            backgroundColor: AppColors.surface,
                            title: Text(
                              tr('Sign out?'),
                              style: AppText.h3.copyWith(fontSize: 15),
                            ),
                            content: Text(
                              tr('The demo session ends and you return to the '
                              'sign-in screen.'),
                              style: AppText.small,
                            ),
                            actions: <Widget>[
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(dialogContext).pop(false),
                                child:  Text(tr('Cancel')),
                              ),
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(dialogContext).pop(true),
                                child:  Text(tr('Sign out')),
                              ),
                            ],
                          );
                        },
                      );

                      if (confirmed != true) {
                        return;
                      }
                      // Pop back to the shell before the gate swaps the home
                      // route, otherwise this page would stay on the stack.
                      navigator.popUntil((Route<dynamic> r) => r.isFirst);
                      center.signOut();
                    },
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr('Roles are checked in the UI and again in the state layer, '
                    'so a hidden button is never the only protection.'),
                    style: AppText.micro.copyWith(
                      fontSize: 9,
                      color: AppColors.textMuted,
                      height: 1.45,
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

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.permission,
    required this.granted,
    required this.showDivider,
  });

  final Permission permission;
  final bool granted;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final Color tone = granted ? AppColors.online : AppColors.textMuted;

    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: <Widget>[
          Icon(
            granted ? Icons.check_circle_outline : Icons.remove_circle_outline,
            size: 15,
            color: tone,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              permissionName(permission),
              style: AppText.small.copyWith(
                fontSize: 11.5,
                color: granted ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ),
          MonoText(
            granted ? tr('Allowed') : tr('Blocked'),
            size: 7.5,
            color: tone,
            letterSpacing: 0.4,
          ),
        ],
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

class _SecurityLine extends StatelessWidget {
  const _SecurityLine({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        IconTile(
          icon,
          size: 28,
          iconSize: 14,
          color: AppColors.textSecondary,
          background: AppColors.surfaceHigh,
          radius: 8,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: AppText.bodyBright.copyWith(fontSize: 11.5),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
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
    );
  }
}
