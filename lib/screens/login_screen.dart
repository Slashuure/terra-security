import 'package:flutter/material.dart';

import '../i18n.dart';
import '../models.dart';
import '../security_center.dart';
import '../services/auth_service.dart';
import '../services/demo_auth.dart';
import '../services/image_source.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// ---------------------------------------------------------------------------
/// SIGN IN
/// ---------------------------------------------------------------------------
/// Same three steps as the web build:
///
///   1. a locked landing page ("Sign in to continue"),
///   2. "Log in" opens the two doors - Administrator or Security member,
///   3. the door's own form.
///
/// An administrator signs in with email and password and lands in the console.
/// A security member signs in with email, password and a photo of their ID card;
/// that creates the pending access pass the control room confirms.
///
/// The backend still decides who gets in, and the door is checked after the
/// server answers: an administrator account is refused at the member door and
/// the other way round. There are no demo credentials in this file.
/// ---------------------------------------------------------------------------

enum _Step { landing, doors, admin, member }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _photoPath = TextEditingController();

  _Step _step = _Step.landing;

  bool _busy = false;
  bool _obscure = true;
  PickedImage? _photo;
  String? _formError;
  String? _emailError;
  String? _passwordError;
  String? _photoError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _photoPath.dispose();
    super.dispose();
  }

  // -------------------------------------------------------------------------
  // STEPS
  // -------------------------------------------------------------------------

  void _go(_Step step) {
    setState(() {
      _step = step;
      _formError = null;
      _emailError = null;
      _passwordError = null;
      _photoError = null;
    });
  }

  // -------------------------------------------------------------------------
  // ID CARD PHOTO
  // -------------------------------------------------------------------------

  Future<void> _choosePhoto() async {
    final PickedImage? picked = await pickImageFromDevice();
    if (!mounted || picked == null) {
      return;
    }
    setState(() {
      _photo = picked;
      _photoError = null;
    });
  }

  Future<void> _readPhotoPath() async {
    final PickedImage? picked = await readImageFromPath(_photoPath.text);
    if (!mounted) {
      return;
    }
    if (picked == null) {
      setState(() {
        _photoError = tr('That file could not be read. Check the path and try again.');
      });
      return;
    }
    setState(() {
      _photo = picked;
      _photoError = null;
    });
  }

  // -------------------------------------------------------------------------
  // SUBMIT
  // -------------------------------------------------------------------------

  /// Shared checks. The photo is only demanded at the security door.
  bool _validate({required bool needPhoto}) {
    final String email = _email.text.trim();
    final String password = _password.text;
    final String? emailError = validateEmail(email);
    final String? passwordError =
        password.isEmpty ? tr('Enter your password.') : null;
    final String? photoError =
        needPhoto && _photo == null ? tr('Attach your ID card photo first.') : null;

    setState(() {
      _emailError = emailError;
      _passwordError = passwordError;
      _photoError = photoError;
      _formError = null;
    });

    return emailError == null && passwordError == null && photoError == null;
  }

  Future<void> _submitAdmin() async {
    if (_busy || !_validate(needPhoto: false)) {
      return;
    }

    final SecurityCenter center = SecurityScope.of(context);
    setState(() {
      _busy = true;
    });

    final String? error = await center.signIn(
      email: _email.text.trim(),
      password: _password.text,
      asRole: UserRole.admin,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      _formError = error;
    });
  }

  Future<void> _submitMember() async {
    if (_busy || !_validate(needPhoto: true)) {
      return;
    }

    final SecurityCenter center = SecurityScope.of(context);
    setState(() {
      _busy = true;
    });

    final String? error = await center.signIn(
      email: _email.text.trim(),
      password: _password.text,
      asRole: UserRole.operator,
    );
    // There is no photo-upload endpoint, so the card is kept with the request
    // on this device: the console's activity feed names the file the control
    // room is meant to check before confirming the pass.
    if (error == null && _photo != null) {
      center.addActivity(
        ActivityKind.system,
        tr('ID card photo attached'),
        '${_photo!.name} - waiting for the control room.',
      );
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      _formError = error;
    });
  }

  // -------------------------------------------------------------------------
  // BUILD
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final bool wide = MediaQuery.of(context).size.width >= 760;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 560 : 460),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: KeyedSubtree(
                  key: ValueKey<_Step>(_step),
                  child: _screenFor(_step),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _screenFor(_Step step) {
    switch (step) {
      case _Step.landing:
        return _landing();
      case _Step.doors:
        return _doors();
      case _Step.admin:
        return _adminForm();
      case _Step.member:
        return _memberForm();
    }
  }

  // -------------------------------------------------------------------------
  // 1. LANDING
  // -------------------------------------------------------------------------

  Widget _landing() {
    final SecurityCenter center = SecurityScope.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            const TerraLogo(size: 22),
            const Spacer(),
            _RoundButton(
              onTap: center.toggleLanguage,
              tooltip: center.arabic ? tr('Switch to English') : tr('التبديل إلى العربية'),
              child: Text(
                center.arabic ? tr('EN') : tr('ع'),
                style: AppText.mono(
                  size: 11,
                  color: AppColors.textPrimary,
                  letterSpacing: 0.4,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            _RoundButton(
              onTap: center.toggleTheme,
              tooltip: tr(center.lightTheme
                  ? tr('Switch to dark theme')
                  : tr('Switch to light theme')),
              child: Icon(
                center.lightTheme
                    ? Icons.dark_mode_outlined
                    : Icons.light_mode_outlined,
                size: 16,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            LimeButton(
              label: tr('Log in'),
              height: 36,
              fontSize: 11,
              expanded: false,
              onTap: () => _go(_Step.doors),
            ),
          ],
        ),
        const SizedBox(height: 54),
        Center(
          child: IconTile(
            Icons.verified_user_outlined,
            size: 74,
            iconSize: 30,
            color: AppColors.lime,
            background: AppColors.limeFaint,
            radius: 22,
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: MonoText(
            'RESTRICTED',
            size: 8.5,
            color: AppColors.lime,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          tr('Sign in to continue'),
          textAlign: TextAlign.center,
          style: AppText.h1.copyWith(fontSize: 28, height: 1.1),
        ),
        const SizedBox(height: 10),
        Text(
          tr('Terra Security shows nothing until a sign-in is confirmed. '
              'Administrators are confirmed by the backend, security members '
              'upload an ID card photo and are confirmed by the control room.'),
          textAlign: TextAlign.center,
          style: AppText.small.copyWith(
            color: AppColors.textSecondary,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 24),
        LimeButton(
          label: tr('Log in'),
          height: 52,
          fontSize: 13,
          onTap: () => _go(_Step.doors),
        ),
        const SizedBox(height: 22),
        ...<String>[
          tr('No public sign-up'),
          tr('ID card required for field staff'),
          tr('QR pass for every shift'),
        ]
            .map(
              (String line) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      Icons.check,
                      size: 11,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      tr(line),
                      style: AppText.mono(
                        size: 8.5,
                        color: AppColors.textMuted,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // 2. TWO DOORS
  // -------------------------------------------------------------------------

  Widget _doors() {
    return TerraCard(
      padding: const EdgeInsets.all(18),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              MonoText(
                'ACCESS',
                size: 8.5,
                color: AppColors.lime,
                letterSpacing: 1.3,
              ),
              const Spacer(),
              IconButton(
                onPressed: () => _go(_Step.landing),
                icon: Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                tooltip: tr('Close'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(tr('Log in'), style: AppText.h1.copyWith(fontSize: 26)),
          const SizedBox(height: 6),
          Text(
            tr('Two doors, two checks. Choose who you are to continue.'),
            style: AppText.small.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _DoorCard(
                  icon: Icons.admin_panel_settings_outlined,
                  color: AppColors.lime,
                  title: tr('Administrator'),
                  description: tr('Control dashboard, cameras, team and access '
                      'approvals.'),
                  onTap: () => _go(_Step.admin),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DoorCard(
                  icon: Icons.assignment_ind_outlined,
                  color: AppColors.warning,
                  title: tr('Security member'),
                  description:
                      tr('ID card photo, then a QR pass confirmed at the gate.'),
                  onTap: () => _go(_Step.member),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.remove_circle,
                  size: 15,
                  color: AppColors.danger,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    tr('No public sign-up and no entry without a confirmation. '
                        'Administrators need a backend check, security members '
                        'need an approved ID card and pass.'),
                    style: AppText.micro.copyWith(
                      fontSize: 9,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // 3A. ADMINISTRATOR
  // -------------------------------------------------------------------------

  Widget _adminForm() {
    return TerraCard(
      padding: const EdgeInsets.all(18),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _FormHeader(
            eyebrow: tr('ADMINISTRATOR'),
            eyebrowColor: AppColors.lime,
            title: tr('Administrator sign-in'),
            subtitle: tr('Email and password, then a backend confirmation before '
                'the dashboard opens.'),
            onClose: () => _go(_Step.doors),
          ),
          const SizedBox(height: 18),
          _emailField(),
          const SizedBox(height: 12),
          _passwordField(),
          const SizedBox(height: 16),
          LimeButton(
            label: tr('Continue to backend check'),
            icon: Icons.login,
            loading: _busy,
            onTap: _submitAdmin,
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: tr('Back to the two doors'),
            icon: Icons.arrow_back,
            onTap: _busy ? null : () => _go(_Step.doors),
          ),
          const SizedBox(height: 14),
          _formErrorBanner(),
          _demoAccountsCard(UserRole.admin),
          const SizedBox(height: 10),
          Text(
            tr('Server: ${SecurityScope.of(context).serverLabel}'),
            style: AppText.micro.copyWith(
              fontSize: 8.5,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // 3B. SECURITY MEMBER
  // -------------------------------------------------------------------------

  Widget _memberForm() {
    final bool hasPhoto = _photo != null;

    return TerraCard(
      padding: const EdgeInsets.all(18),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _FormHeader(
            eyebrow: tr('SECURITY MEMBER'),
            eyebrowColor: AppColors.warning,
            title: tr('Security sign-in'),
            subtitle: tr('Your ID card photo is checked by the control room. You '
                'get a QR pass to show at the gate.'),
            onClose: () => _go(_Step.doors),
          ),
          const SizedBox(height: 18),
          _emailField(),
          const SizedBox(height: 12),
          _passwordField(),
          const SizedBox(height: 14),

          // ID card photo ---------------------------------------------------
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _photoError != null
                    ? AppColors.danger
                    : AppColors.borderStrong,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    MonoText(
                      'ID CARD PHOTO · REQUIRED',
                      size: 7.5,
                      color: AppColors.textMuted,
                      letterSpacing: 0.8,
                    ),
                    const Spacer(),
                    if (hasPhoto)
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _photo = null;
                          });
                        },
                        child: Text(
                          tr('Remove photo'),
                          style: AppText.micro.copyWith(
                            fontSize: 9,
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (!hasPhoto) ...<Widget>[
                  Row(
                    children: <Widget>[
                      IconTile(
                        Icons.badge_outlined,
                        size: 44,
                        iconSize: 20,
                        color: AppColors.textSecondary,
                        background: AppColors.surfaceStrong,
                        radius: 11,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (canPickFromDevice)
                              GhostButton(
                                label: tr('Upload card photo'),
                                icon: Icons.add_photo_alternate_outlined,
                                height: 38,
                                fontSize: 11,
                                onTap: _choosePhoto,
                              )
                            else ...<Widget>[
                              TextField(
                                controller: _photoPath,
                                style: AppText.bodyBright.copyWith(fontSize: 12),
                                cursorColor: AppColors.lime,
                                onSubmitted: (_) => _readPhotoPath(),
                                decoration: terraInputDecoration(
                                  hint: tr('Photo file path'),
                                  icon: Icons.image_outlined,
                                ).copyWith(
                                  isDense: true,
                                  suffixIcon: IconButton(
                                    onPressed: _readPhotoPath,
                                    icon: Icon(
                                      Icons.check,
                                      size: 16,
                                      color: AppColors.lime,
                                    ),
                                    tooltip: tr('Read photo'),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                tr('Flutter has no photo picker without a '
                                    'package: type the path of the ID card '
                                    'image on this device.'),
                                style: AppText.micro.copyWith(
                                  fontSize: 8.5,
                                  color: AppColors.textMuted,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('The whole card, readable. The control room checks it '
                        'before confirming your pass.'),
                    style: AppText.micro.copyWith(
                      fontSize: 8.8,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ] else
                  Row(
                    children: <Widget>[
                      IconTile(
                        Icons.check_circle_outline,
                        size: 38,
                        iconSize: 18,
                        color: AppColors.lime,
                        background: AppColors.limeFaint,
                        radius: 10,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              _photo!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.bodyBright.copyWith(fontSize: 12),
                            ),
                            const SizedBox(height: 2),
                            MonoText(
                              'ID CARD ATTACHED',
                              size: 7.5,
                              color: AppColors.lime,
                              letterSpacing: 0.6,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                if (_photoError != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    tr(_photoError!),
                    style: AppText.micro.copyWith(
                      fontSize: 9,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),
          LimeButton(
            label: tr('Request access'),
            icon: Icons.vpn_key_outlined,
            loading: _busy,
            onTap: _submitMember,
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: tr('Back to the two doors'),
            icon: Icons.arrow_back,
            onTap: _busy ? null : () => _go(_Step.doors),
          ),
          const SizedBox(height: 14),
          _formErrorBanner(),
          _demoAccountsCard(UserRole.operator),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // SHARED FORM PIECES
  // -------------------------------------------------------------------------

  Widget _emailField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MonoText(
          'Email address',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          style: AppText.bodyBright,
          cursorColor: AppColors.lime,
          decoration: terraInputDecoration(
            hint: tr('admin@site.com'),
            icon: Icons.alternate_email,
          ).copyWith(
            errorText: _emailError,
            errorStyle: AppText.micro.copyWith(color: AppColors.danger),
          ),
        ),
      ],
    );
  }

  Widget _passwordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MonoText(
          'Password',
          size: 8,
          color: AppColors.textMuted,
          letterSpacing: 0.7,
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _password,
          obscureText: _obscure,
          textInputAction: TextInputAction.done,
          style: AppText.bodyBright,
          cursorColor: AppColors.lime,
          onSubmitted: (_) =>
              _step == _Step.admin ? _submitAdmin() : _submitMember(),
          decoration: terraInputDecoration(
            hint: tr('Your password'),
            icon: Icons.lock_outline,
          ).copyWith(
            errorText: _passwordError,
            errorStyle: AppText.micro.copyWith(color: AppColors.danger),
            suffixIcon: IconButton(
              onPressed: () {
                setState(() {
                  _obscure = !_obscure;
                });
              },
              icon: Icon(
                _obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 17,
                color: AppColors.textMuted,
              ),
              tooltip: tr(_obscure ? tr('Show password') : tr('Hide password')),
            ),
          ),
        ),
      ],
    );
  }

  /// The offline demo accounts. Tapping one fills the email and password so
  /// the two experiences can be checked without a running backend.
  Widget _demoAccountsCard(UserRole door) {
    final List<DemoAccount> yours = DemoAccounts.forRole(door);
    final List<DemoAccount> other = <DemoAccount>[];
    for (final DemoAccount account in DemoAccounts.all) {
      if (account.role != door) {
        other.add(account);
      }
    }

    Widget rowFor(DemoAccount account) {
      return InkWell(
        onTap: _busy
            ? null
            : () {
                setState(() {
                  _email.text = account.email;
                  _password.text = account.password;
                  _emailError = null;
                  _passwordError = null;
                  _formError = null;
                });
              },
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      account.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bodyBright.copyWith(fontSize: 11.5),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      tr('${account.name} · ${account.roleLabel}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.micro.copyWith(
                        fontSize: 8.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.north_west,
                size: 13,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          MonoText(
            'DEMO ACCOUNTS · ${DemoAccounts.password}',
            size: 7.5,
            color: AppColors.textMuted,
            letterSpacing: 0.7,
          ),
          const SizedBox(height: 6),
          for (final DemoAccount account in yours) rowFor(account),
          if (other.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Divider(color: AppColors.border, height: 1),
            const SizedBox(height: 4),
            for (final DemoAccount account in other) rowFor(account),
          ],
          const SizedBox(height: 6),
          Text(
            tr('Tap an account to fill the form. Used only when the admin API '
                'is offline.'),
            style: AppText.micro.copyWith(
              fontSize: 8.5,
              color: AppColors.textMuted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _formErrorBanner() {
    final String? error = _formError;
    if (error == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TerraErrorBanner(
        title: tr('Could not sign in'),
        message: error,
      ),
    );
  }
}

/// Header shared by both door forms: eyebrow, title, sentence and close X.
class _FormHeader extends StatelessWidget {
  const _FormHeader({
    required this.eyebrow,
    required this.eyebrowColor,
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  final String eyebrow;
  final Color eyebrowColor;
  final String title;
  final String subtitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            MonoText(
              eyebrow,
              size: 8,
              color: eyebrowColor,
              letterSpacing: 1.1,
            ),
            const Spacer(),
            IconButton(
              onPressed: onClose,
              icon: Icon(Icons.close, size: 18, color: AppColors.textSecondary),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              tooltip: tr('Close'),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(tr(title), style: AppText.h1.copyWith(fontSize: 24)),
        const SizedBox(height: 6),
        Text(
          tr(subtitle),
          style: AppText.small.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// One of the two doors on the chooser card.
class _DoorCard extends StatelessWidget {
  const _DoorCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: TerraCard(
        padding: const EdgeInsets.all(13),
        radius: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            IconTile(
              icon,
              size: 38,
              iconSize: 18,
              color: color,
              background: color.withAlpha(26),
              radius: 10,
            ),
            const SizedBox(height: 12),
            Text(
              tr(title),
              style: AppText.bodyBright.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              tr(description),
              style: AppText.micro.copyWith(
                fontSize: 9.5,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Flexible(
                  child: Text(
                    tr('Continue'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.micro.copyWith(
                      fontSize: 9.5,
                      color: AppColors.lime,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.arrow_forward, size: 13, color: AppColors.lime),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Small square icon button used in the landing header.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.onTap,
    required this.tooltip,
    required this.child,
  });

  final VoidCallback onTap;
  final String tooltip;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: onTap,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.border),
            ),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
