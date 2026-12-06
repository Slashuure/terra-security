import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../emergency.dart';
import '../models.dart';
import '../security_center.dart';
import '../theme.dart';
import '../widgets/common.dart';

import '../i18n.dart';
/// ---------------------------------------------------------------------------
/// EMERGENCY CONTACTS
/// ---------------------------------------------------------------------------
/// Police 122, Ambulance 123, Civil Protection / Fire 180, Gas 129, plus the
/// site security team. Every row has a Call Now button that opens a real
/// `tel:` link on a phone (and says so when the platform cannot dial).
///
/// Nothing is dialled automatically: the operator taps the button. An admin
/// can edit a contact or add a new one; the list is saved on the device.
/// ---------------------------------------------------------------------------
class EmergencyContactsScreen extends StatelessWidget {
  const EmergencyContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final bool isAdmin = center.can(Permission.manageSettings);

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
                          'EMERGENCY SERVICES',
                          size: 8,
                          color: AppColors.lime,
                          letterSpacing: 1,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('Emergency contacts'),
                          style: AppText.h3.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('On-site lines and the official emergency numbers.'),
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
                  if (isAdmin)
                    GhostButton(
                      label: tr('Add contact'),
                      icon: Icons.add,
                      expanded: false,
                      height: 34,
                      fontSize: 10.5,
                      onTap: () => showEmergencyContactSheet(context),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                children: <Widget>[
                  TerraCard(
                    padding: const EdgeInsets.all(12),
                    borderColor: AppColors.warning.withAlpha(70),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.phone_in_talk_outlined,
                          size: 16,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            tr('Calling is your decision. Call Now opens the phone '
                            'dialer with the number filled in - the app never '
                            'places a call by itself.'),
                            style: AppText.micro.copyWith(
                              fontSize: 9.5,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final EmergencyContact contact in center.contacts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ContactCard(
                        contact: contact,
                        isAdmin: isAdmin,
                        onCall: () => _call(context, center, contact),
                        onEdit: () => showEmergencyContactSheet(
                          context,
                          existing: contact,
                        ),
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    tr('Saved on this device. The FastAPI backend has matching '
                    '/api/v1/contacts routes for a shared deployment.'),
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

  Future<void> _call(
    BuildContext context,
    SecurityCenter center,
    EmergencyContact contact,
  ) async {
    final CallOutcome outcome = await EmergencyService.dial(contact.number);
    if (!outcome.launched && outcome.number.isNotEmpty) {
      await Clipboard.setData(ClipboardData(text: outcome.number));
    }
    if (outcome.launched) {
      center.recordEmergencyCall(contact.type, outcome.number);
    }
    if (!context.mounted) {
      return;
    }
    showToast(
      context,
      outcome.message,
      tone: outcome.launched ? ToastTone.success : ToastTone.warning,
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.contact,
    required this.isAdmin,
    required this.onCall,
    required this.onEdit,
  });

  final EmergencyContact contact;
  final bool isAdmin;
  final VoidCallback onCall;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final Color tone = emergencyColor(contact.type);

    return TerraCard(
      padding: const EdgeInsets.all(14),
      borderColor: tone.withAlpha(60),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconTile(
                emergencyIcon(contact.type),
                size: 36,
                iconSize: 17,
                color: tone,
                background: AppColors.surfaceHigh,
                radius: 10,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  contact.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodyBright.copyWith(fontSize: 13),
                ),
              ),
              const SizedBox(width: 6),
              TerraPill(
                label: emergencyServiceName(contact.type),
                color: tone,
                background: AppColors.surfaceHigh,
                size: 7,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tr(contact.note),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.micro.copyWith(
              fontSize: 9.5,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            contact.number,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.mono(
              size: 19,
              color: tone,
              letterSpacing: 1.4,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: LimeButton(
                  label: tr('Call now'),
                  icon: Icons.call,
                  height: 38,
                  fontSize: 11.5,
                  color: tone,
                  onTap: onCall,
                ),
              ),
              if (isAdmin) ...<Widget>[
                const SizedBox(width: 8),
                GhostButton(
                  label: tr('Edit'),
                  icon: Icons.edit_outlined,
                  expanded: false,
                  height: 38,
                  fontSize: 11,
                  onTap: onEdit,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// ADD / EDIT CONTACT
// ---------------------------------------------------------------------------

Future<void> showEmergencyContactSheet(
  BuildContext context, {
  EmergencyContact? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99000000),
    builder: (BuildContext sheetContext) =>
        _ContactEditor(existing: existing),
  );
}

class _ContactEditor extends StatefulWidget {
  const _ContactEditor({this.existing});

  final EmergencyContact? existing;

  @override
  State<_ContactEditor> createState() => _ContactEditorState();
}

class _ContactEditorState extends State<_ContactEditor> {
  late final TextEditingController _name;
  late final TextEditingController _number;
  late final TextEditingController _note;
  late EmergencyType _type;
  String? _error;

  @override
  void initState() {
    super.initState();
    final EmergencyContact? existing = widget.existing;
    _name = TextEditingController(text: existing?.name ?? '');
    _number = TextEditingController(text: existing?.number ?? '');
    _note = TextEditingController(text: existing?.note ?? '');
    _type = existing?.type ?? EmergencyType.police;
  }

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final SecurityCenter center = SecurityScope.of(context);
    final String name = _name.text.trim();
    final String number = _number.text.trim();
    final String? validation = center.contactValidationMessage(name, number);
    if (validation != null) {
      setState(() {
        _error = validation;
      });
      return;
    }

    final EmergencyContact? existing = widget.existing;
    final bool ok = existing == null
        ? center.addEmergencyContact(
            name: name,
            type: _type,
            number: number,
            note: _note.text.trim(),
          )
        : center.updateEmergencyContact(
            existing.copyWith(
              name: name,
              number: number,
              note: _note.text.trim(),
              type: _type,
            ),
          );

    if (!ok) {
      setState(() {
        _error = tr('Only an Admin can change emergency contacts.');
      });
      return;
    }

    showToast(
      context,
      existing == null ? tr('Contact added.') : tr('Contact updated.'),
      tone: ToastTone.success,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final double bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.borderStrong)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottom),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        widget.existing == null
                            ? tr('Add emergency contact')
                            : tr('Edit contact'),
                        style: AppText.h3.copyWith(fontSize: 16),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                      tooltip: tr('Close'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                MonoText(
                  'SERVICE TYPE',
                  size: 8,
                  color: AppColors.textMuted,
                  letterSpacing: 0.8,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    for (final EmergencyType type in EmergencyType.values)
                      TerraChip(
                        label: emergencyLabel(type),
                        selected: _type == type,
                        onTap: () {
                          setState(() {
                            _type = type;
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _label('CONTACT NAME'),
                const SizedBox(height: 6),
                TextField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  style: AppText.bodyBright,
                  cursorColor: AppColors.lime,
                  decoration: terraInputDecoration(
                    hint: tr('e.g. Police'),
                    icon: Icons.badge_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                _label('PHONE NUMBER'),
                const SizedBox(height: 6),
                TextField(
                  controller: _number,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  style: AppText.bodyBright,
                  cursorColor: AppColors.lime,
                  decoration: terraInputDecoration(
                    hint: tr('e.g. 122'),
                    icon: Icons.phone_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                _label('WHEN TO USE IT'),
                const SizedBox(height: 6),
                TextField(
                  controller: _note,
                  maxLines: 2,
                  style: AppText.bodyBright,
                  cursorColor: AppColors.lime,
                  decoration: terraInputDecoration(
                    hint: tr('Short guidance for the operator'),
                    icon: Icons.notes_outlined,
                  ),
                ),
                if (_error != null) ...<Widget>[
                  const SizedBox(height: 12),
                  TerraErrorBanner(
                    title: tr('Could not save the contact'),
                    message: _error!,
                  ),
                ],
                const SizedBox(height: 16),
                LimeButton(
                  label: widget.existing == null ? tr('Add contact') : tr('Save changes'),
                  icon: Icons.check,
                  onTap: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return MonoText(
      text,
      size: 8,
      color: AppColors.textMuted,
      letterSpacing: 0.8,
    );
  }
}
