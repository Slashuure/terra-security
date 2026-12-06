import 'package:flutter/material.dart';

import '../i18n.dart';
import '../models.dart';
import '../security_center.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// ---------------------------------------------------------------------------
/// SECURITY TEAM (ROSTER)
/// ---------------------------------------------------------------------------
/// The web build's Team page: search the roster, filter by role, add or edit a
/// member, switch emergency notifications per member, disable a member (they
/// stop being offered for assignment) and delete one. Administrators manage the
/// roster; everybody else reads it.
///
/// Changes are kept on this device through SecurityCenter (localStorage on the
/// web build) and feed incident assignment, the portal's "team on duty" list and
/// the dashboard's security-team counter.
/// ---------------------------------------------------------------------------
class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  final TextEditingController _search = TextEditingController();
  String _role = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final bool canManage = center.can(Permission.manageUsers);
    final List<Operator> roster = center.teamRoster;
    final List<String> roles = <String>[tr('All')];
    for (final Operator member in roster) {
      if (!roles.contains(member.role)) {
        roles.add(member.role);
      }
    }

    final String query = _search.text.trim().toLowerCase();
    final List<Operator> shown = <Operator>[];
    for (final Operator member in roster) {
      if (_role != 'All' && member.role != _role) {
        continue;
      }
      final String haystack = <String>[
        tr(member.name),
        member.email,
        member.phone,
        tr(member.role),
        tr(member.title),
      ].join(' ').toLowerCase();
      if (query.isNotEmpty && !_haystackMatches(haystack, query)) {
        continue;
      }
      shown.add(member);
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
                          'ROSTER',
                          size: 8,
                          color: AppColors.lime,
                          letterSpacing: 1,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('Security Team'),
                          style: AppText.h3.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('Members, roles and who receives emergency notifications.'),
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
                  if (canManage)
                    GhostButton(
                      label: tr('Add member'),
                      icon: Icons.person_add_alt_1_outlined,
                      expanded: false,
                      height: 34,
                      fontSize: 10.5,
                      onTap: () => _openForm(context, null),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: <Widget>[
                  if (!canManage)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TerraCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.lock_outline,
                              size: 15,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                tr('Managing members needs an administrator role. '
                                'You can still see who is on the roster.'),
                                style: AppText.micro.copyWith(
                                  fontSize: 9.5,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    style: AppText.bodyBright,
                    cursorColor: AppColors.lime,
                    decoration: terraInputDecoration(
                      hint: tr('Search by name, email, phone or role'),
                      icon: Icons.search,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        for (final String role in roles)
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: TerraChip(
                              label: role,
                              selected: _role == role,
                              count: role == 'All'
                                  ? roster.length
                                  : roster
                                      .where((Operator m) => m.role == role)
                                      .length,
                              onTap: () => setState(() {
                                _role = role;
                              }),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SectionHeader(
                    title: tr('Members'),
                    meta: '${shown.length} shown · '
                        '${center.notifiedTeamCount} receive notifications',
                  ),
                  const SizedBox(height: 9),
                  if (shown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: EmptyState(
                        icon: Icons.groups_outlined,
                        title: tr('No members match'),
                        message: tr('Try another search or role filter.'),
                        actionLabel:
                            query.isEmpty && _role == 'All' ? null : tr('Clear filters'),
                        onAction: () {
                          _search.clear();
                          setState(() {
                            _role = 'All';
                          });
                        },
                      ),
                    )
                  else
                    for (final Operator member in shown) ...<Widget>[
                      _MemberCard(
                        member: member,
                        canManage: canManage,
                        onEdit: () => _openForm(context, member),
                        onDelete: () => _confirmDelete(context, member),
                      ),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 6),
                  DemoFooter(
                    text: canManage
                        ? tr('The roster is saved on this device. Every assignment '
                            'and the portal read the same list.')
                        : tr('Read-only roster. Ask an administrator to make changes.'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _haystackMatches(String haystack, String query) {
    for (final String word in query.split(RegExp(r'\s+'))) {
      if (word.isNotEmpty && !haystack.contains(word)) {
        return false;
      }
    }
    return true;
  }

  Future<void> _openForm(BuildContext context, Operator? member) async {
    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) => _MemberFormSheet(member: member),
    );
    if (!context.mounted || saved != true) {
      return;
    }
    showToast(
      context,
      member == null
          ? tr('Member added to the team.')
          : tr('${member.name} updated.'),
      tone: ToastTone.success,
    );
  }

  Future<void> _confirmDelete(BuildContext context, Operator member) async {
    final SecurityCenter center = SecurityScope.of(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.border),
        ),
        title: Text(
          tr('Remove ${member.name}?'),
          style: AppText.cardTitle.copyWith(fontSize: 14),
        ),
        content: Text(
          tr('The member is removed from the roster and from assignment lists. '
              'Incidents already assigned keep their history.'),
          style: AppText.small.copyWith(
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              tr('Cancel'),
              style: AppText.button.copyWith(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              tr('Remove'),
              style: AppText.button.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final bool removed = center.removeTeamMember(member.initials);
    showToast(
      context,
      removed ? tr('${member.name} removed from the team.') : tr('Could not remove this member.'),
      tone: removed ? ToastTone.success : ToastTone.error,
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
  });

  final Operator member;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);

    return TerraCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: member.active
                      ? AppColors.limeFaint
                      : AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: member.active ? AppColors.limeEdge : AppColors.border,
                  ),
                ),
                child: Center(
                  child: MonoText(
                    member.initials,
                    size: 10,
                    color: member.active
                        ? AppColors.lime
                        : AppColors.textMuted,
                    letterSpacing: 0.4,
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
                            tr(member.name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.cardTitle.copyWith(fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 6),
                        TerraPill(
                          label: member.active ? tr('Active') : tr('Disabled'),
                          color: member.active
                              ? AppColors.online
                              : AppColors.textMuted,
                          background: AppColors.surfaceHigh,
                          size: 7,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      member.displayRole,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.micro.copyWith(
                        fontSize: 9,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr('${member.phone.isEmpty ? '' : '${member.phone} · '}'
                      '${member.email.isEmpty ? tr('No email on file') : member.email}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.mono(
                        size: 8,
                        color: AppColors.textMuted,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: <Widget>[
              GhostButton(
                label: member.notifications
                    ? tr('Notifications on')
                    : tr('Notifications off'),
                icon: member.notifications
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
                expanded: false,
                height: 32,
                fontSize: 10,
                tint: member.notifications
                    ? AppColors.lime
                    : AppColors.textMuted,
                onTap: canManage
                    ? () {
                        final bool ok = center.updateTeamMember(
                          member.initials,
                          notifications: !member.notifications,
                        );
                        showToast(
                          context,
                          ok
                              ? tr('${member.name} notifications '
                                  '${member.notifications ? 'disabled' : 'enabled'}.')
                              : tr('Only an administrator can change the roster.'),
                          tone: ok ? ToastTone.success : ToastTone.warning,
                        );
                      }
                    : null,
              ),
              if (canManage) ...<Widget>[
                GhostButton(
                  label: tr('Edit'),
                  icon: Icons.edit_outlined,
                  expanded: false,
                  height: 32,
                  fontSize: 10,
                  onTap: onEdit,
                ),
                GhostButton(
                  label: tr('Delete'),
                  icon: Icons.delete_outline,
                  expanded: false,
                  height: 32,
                  fontSize: 10,
                  tint: AppColors.danger,
                  onTap: onDelete,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MemberFormSheet extends StatefulWidget {
  const _MemberFormSheet({this.member});

  final Operator? member;

  @override
  State<_MemberFormSheet> createState() => _MemberFormSheetState();
}

class _MemberFormSheetState extends State<_MemberFormSheet> {
  late final TextEditingController _name;
  late final TextEditingController _role;
  late final TextEditingController _title;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late bool _notifications;
  late bool _active;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final Operator? member = widget.member;
    _name = TextEditingController(text: member?.name ?? '');
    _role = TextEditingController(
      text: member?.role ?? tr('Security member'),
    );
    _title = TextEditingController(text: member?.title ?? '');
    _phone = TextEditingController(text: member?.phone ?? '');
    _email = TextEditingController(text: member?.email ?? '');
    _notifications = member?.notifications ?? true;
    _active = member?.active ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    _title.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) {
      return;
    }
    final SecurityCenter center = SecurityScope.of(context);
    final String name = _name.text.trim();
    final String role = _role.text.trim();
    final String email = _email.text.trim();

    String? error;
    if (name.isEmpty) {
      error = tr('Enter the member name.');
    } else if (role.isEmpty) {
      error = tr('Enter a role.');
    } else if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      error = tr('Enter a valid email address.');
    } else {
      for (final Operator other in center.teamRoster) {
        if (other.initials != widget.member?.initials &&
            other.email.toLowerCase() == email.toLowerCase() &&
            email.isNotEmpty) {
          error = tr('Another member already uses that email.');
          break;
        }
      }
    }

    if (error != null) {
      setState(() {
        _error = error;
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final bool ok;
    if (widget.member == null) {
      ok = center.addTeamMember(
        name: name,
        role: role,
        phone: _phone.text,
        email: email,
        title: _title.text,
        notifications: _notifications,
        active: _active,
      );
    } else {
      ok = center.updateTeamMember(
        widget.member!.initials,
        name: name,
        role: role,
        phone: _phone.text,
        email: email,
        title: _title.text,
        notifications: _notifications,
        active: _active,
      );
    }

    if (!mounted) {
      return;
    }
    if (!ok) {
      setState(() {
        _busy = false;
        _error = tr('Only an administrator can change the roster.');
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final bool editing = widget.member != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 38,
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                MonoText(
                  editing ? tr('Edit member') : tr('New member'),
                  size: 8,
                  color: AppColors.lime,
                  letterSpacing: 1,
                ),
                const SizedBox(height: 4),
                Text(
                  tr(editing ? tr('Edit team member') : tr('Add team member')),
                  style: AppText.h3.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 4),
                Text(
                  tr('Only administrators can change the roster.'),
                  style: AppText.micro.copyWith(
                    fontSize: 9.5,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                _fieldLabel('Full name *'),
                TextField(
                  controller: _name,
                  style: AppText.bodyBright,
                  cursorColor: AppColors.lime,
                  textInputAction: TextInputAction.next,
                  decoration: terraInputDecoration(hint: tr('e.g. Admin 6')),
                ),
                const SizedBox(height: 10),
                _fieldLabel('Email *'),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  style: AppText.bodyBright,
                  cursorColor: AppColors.lime,
                  textInputAction: TextInputAction.next,
                  decoration: terraInputDecoration(hint: tr('name@terra.security')),
                ),
                const SizedBox(height: 10),
                _fieldLabel('Role *'),
                TextField(
                  controller: _role,
                  style: AppText.bodyBright,
                  cursorColor: AppColors.lime,
                  textInputAction: TextInputAction.next,
                  decoration:
                      terraInputDecoration(hint: tr('e.g. Security member')),
                ),
                const SizedBox(height: 10),
                _fieldLabel('Job title'),
                TextField(
                  controller: _title,
                  style: AppText.bodyBright,
                  cursorColor: AppColors.lime,
                  textInputAction: TextInputAction.next,
                  decoration: terraInputDecoration(hint: tr('e.g. Patrol, parking')),
                ),
                const SizedBox(height: 10),
                _fieldLabel('Phone number (optional)'),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  style: AppText.bodyBright,
                  cursorColor: AppColors.lime,
                  textInputAction: TextInputAction.done,
                  decoration: terraInputDecoration(hint: '+20 100 123 4567'),
                ),
                const SizedBox(height: 14),
                _ToggleRow(
                  icon: _notifications
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  title: tr('Emergency notifications'),
                  subtitle: _notifications
                      ? tr('Enabled for this member')
                      : tr('Disabled for this member'),
                  value: _notifications,
                  onChanged: (bool value) => setState(() {
                    _notifications = value;
                  }),
                ),
                const SizedBox(height: 8),
                _ToggleRow(
                  icon: _active ? Icons.check_circle_outline : Icons.cancel_outlined,
                  title: tr('Member status'),
                  subtitle: _active
                      ? tr('Active and assignable')
                      : tr('Disabled — not offered for assignment'),
                  value: _active,
                  onChanged: (bool value) => setState(() {
                    _active = value;
                  }),
                ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 10),
                  TerraErrorBanner(
                    title: tr('Check the details'),
                    message: _error!,
                  ),
                ],
                const SizedBox(height: 16),
                LimeButton(
                  label: editing ? tr('Save changes') : tr('Add member'),
                  icon: Icons.check,
                  loading: _busy,
                  onTap: _save,
                ),
                const SizedBox(height: 9),
                GhostButton(
                  label: tr('Cancel'),
                  onTap: () => Navigator.of(context).pop(false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: MonoText(
        text,
        size: 8,
        color: AppColors.textMuted,
        letterSpacing: 0.7,
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return TerraCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      onTap: () => onChanged(!value),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 16, color: value ? AppColors.lime : AppColors.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  tr(title),
                  style: AppText.bodyBright.copyWith(fontSize: 11),
                ),
                const SizedBox(height: 1),
                Text(
                  tr(subtitle),
                  style: AppText.micro.copyWith(
                    fontSize: 8.8,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: AppColors.lime,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
