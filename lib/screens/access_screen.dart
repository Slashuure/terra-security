import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../models.dart';
import '../security_center.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// ---------------------------------------------------------------------------
/// ACCESS REQUESTS
/// ---------------------------------------------------------------------------
/// The control-room side of the gate. A security member's sign-in creates a
/// pending pass; it stays waiting until an administrator scans (types) the code,
/// checks the request and confirms or declines it.
///
/// The web build encodes the same pass as a QR image. A phone cannot scan its own
/// screen, so the app keeps the code — the part the gate actually types — and
/// shows it in full on both sides.
/// ---------------------------------------------------------------------------
class AccessScreen extends StatefulWidget {
  const AccessScreen({super.key});

  @override
  State<AccessScreen> createState() => _AccessScreenState();
}

class _AccessScreenState extends State<AccessScreen> {
  final TextEditingController _code = TextEditingController();
  String _view = 'all';
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _scan(String value) {
    final SecurityCenter center = SecurityScope.of(context);
    final AccessPass? pass = center.accessPassByCode(value);
    if (pass == null) {
      setState(() {
        _error = tr('No access request matches that code.');
      });
      return;
    }
    setState(() {
      _error = null;
      _code.clear();
    });
    _openPass(context, pass.id);
  }

  Future<void> _openPass(BuildContext context, String id) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) => _PassSheet(passId: id),
    );
  }

  Future<void> _issuePass(BuildContext context) async {
    final SecurityCenter center = SecurityScope.of(context);
    final List<Operator> members = center.activeTeamMembers
        .where((Operator m) => m.email.isNotEmpty)
        .toList();
    if (members.isEmpty) {
      showToast(
        context,
        tr('Add an active member with an email before issuing a pass.'),
        tone: ToastTone.warning,
      );
      return;
    }

    final Operator? picked = await showModalBottomSheet<Operator>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) => Container(
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              MonoText(
                'Gate control',
                size: 8,
                color: AppColors.lime,
                letterSpacing: 1,
              ),
              const SizedBox(height: 4),
              Text(
                tr('Issue a pass'),
                style: AppText.h3.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 4),
              Text(
                tr('Choose the member this pass belongs to.'),
                style: AppText.micro.copyWith(
                  fontSize: 9.5,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 340),
                child: ListView(
                  shrinkWrap: true,
                  children: <Widget>[
                    for (final Operator member in members)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TerraCard(
                          padding: const EdgeInsets.all(11),
                          onTap: () =>
                              Navigator.of(sheetContext).pop(member),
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
                                    Text(
                                      member.email,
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
                              Icon(
                                Icons.arrow_forward,
                                size: 14,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (picked == null || !context.mounted) {
      return;
    }
    final AccessPass? pass = center.issueAccessPass(picked);
    showToast(
      context,
      pass == null
          ? tr('Could not issue a pass for ${picked.name}.')
          : tr('Pass ${pass.code} issued to ${picked.name}.'),
      tone: pass == null ? ToastTone.error : ToastTone.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final bool canDecide = center.can(Permission.manageUsers);
    final List<AccessPass> passes = center.accessPasses;
    final List<AccessPass> waiting =
        passes.where((AccessPass p) => p.isPending).toList();
    final List<AccessPass> decided =
        passes.where((AccessPass p) => !p.isPending).toList();
    final List<AccessPass> shown = _view == 'waiting'
        ? waiting
        : _view == 'decided'
            ? decided
            : passes;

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
                          'GATE CONTROL',
                          size: 8,
                          color: AppColors.lime,
                          letterSpacing: 1,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('Access requests'),
                          style: AppText.h3.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('Nobody enters without a confirmation. Check the pass, then approve or decline.'),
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
                  TerraPill(
                    label: tr('${waiting.length} waiting'),
                    color: waiting.isEmpty
                        ? AppColors.textSecondary
                        : AppColors.warning,
                    background: AppColors.surfaceHigh,
                    size: 7.5,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _code,
                          textCapitalization: TextCapitalization.characters,
                          style: AppText.mono(
                            size: 12.5,
                            color: AppColors.textPrimary,
                            letterSpacing: 1,
                          ),
                          cursorColor: AppColors.lime,
                          textInputAction: TextInputAction.done,
                          onSubmitted: _scan,
                          decoration: terraInputDecoration(
                            hint: tr('Pass code · e.g. 4F7K-2Q9M'),
                            icon: Icons.qr_code_scanner,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      LimeButton(
                        label: tr('Scan'),
                        expanded: false,
                        height: 44,
                        fontSize: 11,
                        onTap: () => _scan(_code.text),
                      ),
                    ],
                  ),
                  if (_error != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      tr(_error!),
                      style: AppText.micro.copyWith(
                        fontSize: 9.5,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                  if (canDecide) ...<Widget>[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: GhostButton(
                        label: tr('Issue a pass'),
                        icon: Icons.badge_outlined,
                        expanded: false,
                        height: 34,
                        fontSize: 10.5,
                        onTap: () => _issuePass(context),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: TerraChip(
                            label: tr('All'),
                            selected: _view == 'all',
                            count: passes.length,
                            onTap: () => setState(() {
                              _view = 'all';
                            }),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: TerraChip(
                            label: tr('Waiting'),
                            selected: _view == 'waiting',
                            count: waiting.length,
                            onTap: () => setState(() {
                              _view = 'waiting';
                            }),
                          ),
                        ),
                        TerraChip(
                          label: tr('Decided'),
                          selected: _view == 'decided',
                          count: decided.length,
                          onTap: () => setState(() {
                            _view = 'decided';
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SectionHeader(
                    title: tr('Access passes'),
                    meta: '${shown.length} shown',
                  ),
                  const SizedBox(height: 9),
                  if (shown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: EmptyState(
                        icon: Icons.shield_outlined,
                        title: tr('No access requests'),
                        message:
                            tr('A security member who signs in appears here with a pass code to confirm.'),
                        actionLabel: canDecide ? tr('Issue a pass') : null,
                        onAction: canDecide ? () => _issuePass(context) : null,
                      ),
                    )
                  else
                    for (final AccessPass pass in shown) ...<Widget>[
                      _PassRow(
                        pass: pass,
                        onOpen: canDecide
                            ? () => _openPass(context, pass.id)
                            : null,
                      ),
                      const SizedBox(height: 8),
                    ],
                  const SizedBox(height: 6),
                   DemoFooter(
                    text: tr('Access passes are kept on this device and are a '
                        'prototype gate, not a server-side authorisation check.'),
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

class _PassRow extends StatelessWidget {
  const _PassRow({required this.pass, this.onOpen});

  final AccessPass pass;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final Color tone = _statusColor(pass.status);
    final String initials = pass.name.isEmpty
        ? pass.email.isEmpty
            ? '?'
            : pass.email.substring(0, 1).toUpperCase()
        : pass.name
            .trim()
            .split(RegExp(r'\s+'))
            .map((String part) => part.isEmpty ? '' : part.substring(0, 1))
            .take(2)
            .join()
            .toUpperCase();

    return TerraCard(
      padding: const EdgeInsets.all(12),
      borderColor: pass.isPending ? AppColors.warning.withAlpha(80) : AppColors.border,
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tone.withAlpha(22),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tone.withAlpha(70)),
                ),
                child: Center(
                  child: MonoText(
                    initials,
                    size: 10,
                    color: tone,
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
                      tr(pass.name.isEmpty ? pass.email : pass.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.cardTitle.copyWith(fontSize: 11.5),
                    ),
                    Text(
                      pass.email.isEmpty ? tr('No email on file') : pass.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.mono(
                        size: 8,
                        color: AppColors.textMuted,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr('${pass.role} · requested ${pass.requestedLabel}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.micro.copyWith(
                        fontSize: 8.8,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TerraPill(
                label: pass.statusLabel,
                color: tone,
                background: AppColors.surfaceHigh,
                size: 7,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: <Widget>[
              if (onOpen != null)
                GhostButton(
                  label: tr('Open request'),
                  expanded: false,
                  height: 32,
                  fontSize: 10,
                  onTap: onOpen,
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  pass.code,
                  textAlign: TextAlign.end,
                  style: AppText.mono(
                    size: 10,
                    color: AppColors.textMuted,
                    letterSpacing: 0.8,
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

class _PassSheet extends StatelessWidget {
  const _PassSheet({required this.passId});

  final String passId;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final AccessPass? pass = center.accessPassById(passId);

    if (pass == null) {
      return const SizedBox.shrink();
    }
    final Color tone = _statusColor(pass.status);
    final bool canDecide = center.can(Permission.manageUsers);

    return Container(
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
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        MonoText(
                          'Access request',
                          size: 8,
                          color: AppColors.lime,
                          letterSpacing: 1,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr(pass.name.isEmpty ? pass.email : pass.name),
                          style: AppText.h3.copyWith(fontSize: 18),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('${pass.role} · ${pass.email}'),
                          style: AppText.micro.copyWith(
                            fontSize: 9.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TerraPill(
                    label: pass.statusLabel,
                    color: tone,
                    background: AppColors.surfaceHigh,
                    size: 8,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TerraCard(
                padding: const EdgeInsets.all(14),
                borderColor: tone.withAlpha(80),
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.confirmation_number_outlined,
                      size: 42,
                      color: tone,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      pass.code,
                      style: AppText.mono(
                        size: 20,
                        color: AppColors.textPrimary,
                        letterSpacing: 2,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr("Member's pass code"),
                      style: AppText.micro.copyWith(
                        fontSize: 9,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    GhostButton(
                      label: tr('Copy code'),
                      icon: Icons.copy_outlined,
                      expanded: false,
                      height: 32,
                      fontSize: 10,
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: pass.code));
                        showToast(context, tr('Pass code copied.'),
                            tone: ToastTone.success);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              TerraCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: <Widget>[
                    _kv(tr('Requested'), pass.requestedLabel),
                    const SizedBox(height: 8),
                    _kv(
                      tr('Status'),
                      pass.statusLabel,
                    ),
                    if (pass.decidedAt != null) ...<Widget>[
                      const SizedBox(height: 8),
                      _kv(
                        tr('Decided by'),
                        tr('${pass.decidedBy.isEmpty ? 'Control room' : pass.decidedBy} · '
                            '${dateTimeLabel(pass.decidedAt!)}'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                pass.isPending
                    ? tr('${tr('Check that the pass belongs to')} '
                        '${tr(pass.name.isEmpty ? pass.email : pass.name)}. '
                        '${tr('Confirming lets this member into the responder portal.')}')
                    : pass.isApproved
                        ? tr('Confirmed. The member can show this code at the gate.')
                        : tr('Declined. Issue a new pass if the member should come in.'),
                style: AppText.micro.copyWith(
                  fontSize: 9.5,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              if (canDecide && pass.isPending) ...<Widget>[
                LimeButton(
                  label: tr('Confirm this member'),
                  icon: Icons.check,
                  onTap: () async {
                    final AccessPass? updated = center.decideAccessPass(
                      pass.id,
                      true,
                    );
                    if (!context.mounted) {
                      return;
                    }
                    if (updated != null) {
                      showToast(
                        context,
                        tr('${updated.name} confirmed · pass ${updated.code}'),
                        tone: ToastTone.success,
                      );
                      Navigator.of(context).pop();
                    }
                  },
                ),
                const SizedBox(height: 9),
                GhostButton(
                  label: tr('Decline'),
                  icon: Icons.close,
                  tint: AppColors.danger,
                  onTap: () {
                    final AccessPass? updated =
                        center.decideAccessPass(pass.id, false);
                    if (updated == null) {
                      return;
                    }
                    showToast(
                      context,
                      tr('${updated.name.isEmpty ? updated.email : updated.name} declined.'),
                      tone: ToastTone.warning,
                    );
                    Navigator.of(context).pop();
                  },
                ),
              ] else if (canDecide) ...<Widget>[
                GhostButton(
                  label: tr('Reissue pass'),
                  icon: Icons.refresh,
                  onTap: () {
                    final AccessPass? updated =
                        center.reissueAccessPass(pass.id);
                    if (updated == null) {
                      return;
                    }
                    showToast(
                      context,
                      tr('New pass ${updated.code} waiting for confirmation.'),
                      tone: ToastTone.info,
                    );
                    Navigator.of(context).pop();
                  },
                ),
              ],
              const SizedBox(height: 9),
              GhostButton(
                label: tr('Close'),
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kv(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: 84,
          child: MonoText(
            label,
            size: 7.5,
            color: AppColors.textMuted,
            letterSpacing: 0.6,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppText.micro.copyWith(
              fontSize: 9.5,
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

Color _statusColor(AccessStatus status) {
  switch (status) {
    case AccessStatus.pending:
      return AppColors.warning;
    case AccessStatus.approved:
      return AppColors.online;
    case AccessStatus.declined:
      return AppColors.danger;
  }
}
