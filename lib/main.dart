import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // HapticFeedback - part of Flutter

import 'actions.dart';
import 'i18n.dart';
import 'models.dart';
import 'screens/ai_monitoring_screen.dart';
import 'screens/cameras_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/incidents_screen.dart';
import 'screens/login_screen.dart';
import 'screens/security_portal_screen.dart';
import 'screens/site_map_screen.dart';
import 'security_center.dart';
import 'theme.dart';
import 'widgets/common.dart';
import 'widgets/intro.dart';

/// ---------------------------------------------------------------------------
/// ENTRY POINT
/// ---------------------------------------------------------------------------
/// The tree is deliberately simple:
///
///   SecurityScope            <- owns the state (ChangeNotifier)
///     MaterialApp
///       TerraIntro           <- 2.5s animated cold open (runs once)
///       AppShell             <- header + five screens + bottom nav + swipe
///
/// The scope sits ABOVE MaterialApp on purpose: that way it is also above the
/// Navigator, so bottom sheets (which are separate routes) can read the same
/// state and rebuild when it changes.
/// ---------------------------------------------------------------------------
void main() {
  runApp(const TerraApp());
}

class TerraApp extends StatefulWidget {
  const TerraApp({super.key});

  @override
  State<TerraApp> createState() => _TerraAppState();
}

class _TerraAppState extends State<TerraApp> {
  /// Created once, disposed with the app. `late final` keeps the field
  /// non-nullable and assigned exactly once.
  late final SecurityCenter _center;

  /// False while the intro is on screen, true afterwards.
  bool _introDone = false;

  /// Mirrors the session state so the gate swaps between the login screen and
  /// the shell. The app listens for auth changes only, not for the 8 s ticker.
  bool _signedIn = false;
  bool _lightTheme = false;
  bool _arabic = false;
  bool _booting = true;

  @override
  void initState() {
    super.initState();
    _center = SecurityCenter();
    _signedIn = _center.isSignedIn;
    _booting = _center.booting;
    _center.addListener(_handleCenterChange);
    // Restores the HttpOnly-cookie session before the login page is shown, so
    // a reload keeps an administrator signed in. Unauthenticated visitors stay
    // on the login page and every internal route stays unreachable.
    _center.bootstrap();
  }

  void _handleCenterChange() {
    if (!mounted) {
      return;
    }
    final bool signedIn = _center.isSignedIn;
    final bool light = _center.lightTheme;
    final bool arabic = _center.arabic;
    final bool booting = _center.booting;
    if (signedIn == _signedIn &&
        light == _lightTheme &&
        arabic == _arabic &&
        booting == _booting) {
      return;
    }
    setState(() {
      _signedIn = signedIn;
      _lightTheme = light;
      _arabic = arabic;
      _booting = booting;
    });
  }

  @override
  void dispose() {
    _center.removeListener(_handleCenterChange);
    _center.dispose();
    super.dispose();
  }

  /// Called by [TerraIntro] when the timeline finishes, or when it is skipped.
  void _finishIntro() {
    if (!mounted || _introDone) {
      return;
    }
    setState(() {
      _introDone = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    // One palette, two modes. Widgets read AppColors getters while building,
    // so this switch plus the rebuild above changes the whole app.
    AppColors.useLight(_lightTheme);
    TerraI18n.use(
      _arabic ? TerraLanguage.arabic : TerraLanguage.english,
    );
    return SecurityScope(
      notifier: _center,
      child: MaterialApp(
        title: 'Terra Security',
        debugShowCheckedModeBanner: false,
        theme: buildTerraTheme(),
        // The web build flips `dir="rtl"` on the document; wrapping the
        // Navigator here does the same for every route and bottom sheet.
        builder: (BuildContext context, Widget? child) {
          return Directionality(
            textDirection:
                _arabic ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: AnimatedSwitcher(
          duration: const Duration(milliseconds: 520),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            );
          },
          child: !_introDone
              ? TerraIntro(
                  key: const ValueKey<String>('intro'),
                  onFinished: _finishIntro,
                )
              : (_signedIn
                  ? const AppShell(key: ValueKey<String>('shell'))
                  : (_booting
                      ? const _BootScreen(key: ValueKey<String>('boot'))
                      : const LoginScreen(key: ValueKey<String>('login')))),
        ),
      ),
    );
  }
}

/// Shown for the moment it takes to check the stored session. It never shows
/// the console: without a valid admin session the login page follows.
class _BootScreen extends StatelessWidget {
  const _BootScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const TerraLogo(size: 26),
            const SizedBox(height: 18),
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(height: 14),
            MonoText(
              'CHECKING ADMIN SESSION',
              size: 8,
              color: AppColors.textMuted,
              letterSpacing: 1,
            ),
          ],
        ),
      ),
    );
  }
}

/// The visible frame of the app: brand header, the five screens, bottom nav.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _tab = AppTabs.dashboard;

  /// +1 when moving forward (next tab), -1 when moving back. Drives the
  /// direction of the page transition.
  int _direction = 1;

  /// Accumulated horizontal drag, so a slow swipe works as well as a flick.
  double _dragDistance = 0;

  void _goToTab(int index) {
    if (!mounted) {
      return;
    }
    // Administrators page through the five console tabs; security members page
    // through the five responder sections. The swipe handler below is shared.
    final bool member = SecurityScope.of(context).isSecurityMember;
    final int count = member ? PortalTabs.count : AppTabs.count;
    final int clamped = index < 0 ? 0 : (index >= count ? count - 1 : index);
    if (clamped == _tab) {
      return;
    }
    // A small tick when the page changes, like a native app's tab bar.
    HapticFeedback.selectionClick();
    setState(() {
      _direction = clamped > _tab ? 1 : -1;
      _tab = clamped;
    });
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    _dragDistance += details.delta.dx;
  }

  /// Swipe left -> next page, swipe right -> previous page.
  ///
  /// Vertical scrolling and the horizontal filter rows keep working: those
  /// scrollables win the gesture arena for drags that start on them, so this
  /// only fires on an otherwise empty horizontal drag.
  void _handleDragEnd(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0;
    final double distance = _dragDistance;
    _dragDistance = 0;

    if (velocity < -180 || distance < -60) {
      _goToTab(_tab + 1);
    } else if (velocity > 180 || distance > 60) {
      _goToTab(_tab - 1);
    }
  }

  void _closeDrawerThen(VoidCallback action) {
    _scaffoldKey.currentState?.closeDrawer();
    action();
  }

  _NavPanel _navPanel(BuildContext context, {required bool closeDrawer}) {
    void run(VoidCallback action) {
      if (closeDrawer) {
        _closeDrawerThen(action);
      } else {
        action();
      }
    }

    final bool member = SecurityScope.of(context).isSecurityMember;

    return _NavPanel(
      current: _tab,
      member: member,
      showClose: closeDrawer,
      onSelectTab: (int index) => run(() => _goToTab(index)),
      onNotifications: () => run(() {
        if (member) {
          _goToTab(PortalTabs.inbox);
        } else {
          openNotificationsPage(context);
        }
      }),
      onAnalytics: () => run(() => openAnalyticsPage(context)),
      onHistory: () => run(() => openIncidentHistoryPage(context)),
      onContacts: () => run(() => openEmergencyContactsPage(context)),
      onMaintenance: () => run(() => openMaintenancePage(context)),
      onTeam: () => run(() => openTeamPage(context)),
      onAccess: () => run(() => openAccessPage(context)),
      onProfile: () => run(() => openProfilePage(context)),
      onSettings: () => run(() => openSettingsPage(context)),
      onSignOut: () => run(() => SecurityScope.of(context).signOut()),
    );
  }

  Widget _tabStack(bool member) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: _handleDragUpdate,
      onHorizontalDragEnd: _handleDragEnd,
      child: IndexedStack(
        index: _tab,
        children: member
            ? <Widget>[
                for (int i = 0; i < PortalTabs.count; i++)
                  _TabScene(
                    active: _tab == i,
                    direction: _direction,
                    child: SecurityPortalScreen(
                      view: i,
                      onNavigate: _goToTab,
                    ),
                  ),
              ]
            : <Widget>[
                _TabScene(
                  active: _tab == AppTabs.dashboard,
                  direction: _direction,
                  child: DashboardScreen(goToTab: _goToTab),
                ),
                _TabScene(
                  active: _tab == AppTabs.cameras,
                  direction: _direction,
                  child: const CamerasScreen(),
                ),
                _TabScene(
                  active: _tab == AppTabs.map,
                  direction: _direction,
                  child: const SiteMapScreen(),
                ),
                _TabScene(
                  active: _tab == AppTabs.ai,
                  direction: _direction,
                  child: const AiMonitoringScreen(),
                ),
                _TabScene(
                  active: _tab == AppTabs.alerts,
                  direction: _direction,
                  child: const IncidentsScreen(),
                ),
              ],
      ),
    );
  }

  Widget _frame(
    BuildContext context, {
    required bool desktop,
    required bool member,
  }) {
    return Column(
      children: <Widget>[
        _AppHeader(
          onMenu: desktop
              ? null
              : () => _scaffoldKey.currentState?.openDrawer(),
          title: desktop ? _tabTitle(_tab, member) : null,
          onNotifications: () {
            if (member) {
              _goToTab(PortalTabs.inbox);
            } else {
              openNotificationsPage(context);
            }
          },
          onProfile: () => openProfilePage(context),
        ),
        Expanded(
          // IndexedStack keeps every screen alive (scroll positions, the
          // selected map camera and the search fields survive a tab switch).
          child: desktop
              ? Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1560),
                    child: SizedBox.expand(child: _tabStack(member)),
                  ),
                )
              : _tabStack(member),
        ),
      ],
    );
  }

  String _tabTitle(int index, bool member) {
    if (member) {
      return PortalTabs.titles[
          index < 0 ? 0 : (index >= PortalTabs.count ? 0 : index)];
    }
    switch (index) {
      case AppTabs.cameras:
        return tr('Cameras');
      case AppTabs.map:
        return tr('Site map');
      case AppTabs.ai:
        return tr('AI detection');
      case AppTabs.alerts:
        return tr('Emergency center');
      default:
        return tr('Dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool desktop = constraints.maxWidth >= 1120;
        final bool member = SecurityScope.of(context).isSecurityMember;

        if (desktop) {
          return Scaffold(
            backgroundColor: AppColors.bg,
            body: Row(
              children: <Widget>[
                SizedBox(
                  width: 276,
                  child: _navPanel(context, closeDrawer: false),
                ),
                Container(width: 1, height: double.infinity, color: AppColors.border),
                Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: _frame(context, desktop: true, member: member),
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          key: _scaffoldKey,
          backgroundColor: AppColors.bg,
          drawer: Drawer(
            backgroundColor: AppColors.bg,
            child: _navPanel(context, closeDrawer: true),
          ),
          body: SafeArea(
            bottom: false,
            child: _frame(context, desktop: false, member: member),
          ),
          bottomNavigationBar: _BottomNav(
            current: _tab,
            onSelect: _goToTab,
            member: member,
          ),
        );
      },
    );
  }
}

/// ---------------------------------------------------------------------------
/// TAB TRANSITION
/// ---------------------------------------------------------------------------
/// A screen that fades and slides into place the moment it becomes active.
///
/// Why not AnimatedSwitcher around the screens? Because that would destroy the
/// screen you just left, losing its scroll position and its state. This widget
/// animates on top of the existing IndexedStack instead, so nothing is rebuilt.
/// ---------------------------------------------------------------------------
class _TabScene extends StatefulWidget {
  const _TabScene({
    required this.active,
    required this.direction,
    required this.child,
  });

  final bool active;
  final int direction;
  final Widget child;

  @override
  State<_TabScene> createState() => _TabSceneState();
}

class _TabSceneState extends State<_TabScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      // The first screen starts hidden so it animates in with the app; the
      // others are already "settled" and only animate when first selected.
      value: widget.active ? 0 : 1,
    );
    _buildAnimations();
    if (widget.active) {
      _controller.forward();
    }
  }

  void _buildAnimations() {
    _fade = _controller.drive(CurveTween(curve: Curves.easeOutCubic));
    _slide = _controller.drive(
      Tween<Offset>(
        begin: Offset(0.055 * widget.direction, 0.02),
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
    );
  }

  @override
  void didUpdateWidget(covariant _TabScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _buildAnimations();
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

// ---------------------------------------------------------------------------
// HEADER
// ---------------------------------------------------------------------------

class _AppHeader extends StatelessWidget {
  const _AppHeader({
    this.onMenu,
    this.title,
    required this.onNotifications,
    required this.onProfile,
  });

  final VoidCallback? onMenu;
  final String? title;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final int unread = center.unreadNotificationCount;
    final bool member = center.isSecurityMember;
    final AppUser? user = center.currentUser;
    final SecurityMode mode = center.mode;
    final Color modeColor = securityModeColor(mode);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          // On a narrow phone the wordmark, the status pill, the theme
          // button and the two round buttons compete for this row: the small
          // SECURITY label goes first, then the wordmark (the aperture mark
          // stays), so the light/dark button always fits.
          final bool showLabel = constraints.maxWidth >= 470;
          final bool showWordmark = constraints.maxWidth >= 380;

          return Row(
            children: <Widget>[
              // Menu: secondary pages (Analytics, Maintenance, Notifications,
              // Profile, Settings) live in the drawer so the five primary tabs
              // keep their space.
              if (onMenu != null)
                IconButton(
                  onPressed: onMenu,
                  icon: Icon(
                    Icons.menu,
                    size: 19,
                    color: AppColors.textPrimary,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 34,
                    minHeight: 34,
                  ),
                  tooltip: tr('Open menu'),
                ),
              if (title != null) ...<Widget>[
                const SizedBox(width: 6),
                Text(
                  tr(title!),
                  style: AppText.h3.copyWith(fontSize: 15),
                ),
              ] else ...<Widget>[
                const SizedBox(width: 4),
                TerraLogo(size: 24, showWordmark: showWordmark),
                if (showLabel) ...<Widget>[
                  const SizedBox(width: 10),
                  MonoText(
                    'SECURITY',
                    size: 8,
                    color: AppColors.textMuted,
                    letterSpacing: 1.2,
                  ),
                ],
              ],
              const Spacer(),

              // Connection pill - administrators only. A responder's header
              // gives the space to the pass / inbox instead.
              if (!member && constraints.maxWidth >= 330)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.limeFaint,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: AppColors.limeEdge),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      StatusDot(color: modeColor, size: 5),
                      const SizedBox(width: 5),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        child: MonoText(
                          securityModeLabel(mode),
                          key: ValueKey<SecurityMode>(mode),
                          size: 8.5,
                          color: modeColor,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(width: 8),

              // English / Arabic: the same single button the web header uses
              // ("ع" while English, "EN" while Arabic).
              Tooltip(
                message: center.arabic
                    ? tr('Switch to English')
                    : tr('التبديل إلى العربية'),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      center.toggleLanguage();
                    },
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Center(
                        child: Text(
                          center.arabic ? tr('EN') : tr('ع'),
                          style: AppText.mono(
                            size: 12,
                            color: AppColors.textPrimary,
                            letterSpacing: 0.4,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Light / dark, on every width: the wordmark gives up its
              // space on the narrowest phones instead.
              ...<Widget>[
                Tooltip(
                  message: tr(center.lightTheme
                      ? tr('Switch to dark theme')
                      : tr('Switch to light theme')),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        center.toggleTheme();
                      },
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Center(
                          child: Icon(
                            center.lightTheme
                                ? Icons.dark_mode_outlined
                                : Icons.light_mode_outlined,
                            size: 17,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],

              // Bell with badge
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onNotifications,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: <Widget>[
                        Icon(
                          unread > 0
                              ? Icons.notifications_active
                              : Icons.notifications_none,
                          size: 17,
                          color: unread > 0
                              ? AppColors.lime
                              : AppColors.textPrimary,
                        ),
                        if (unread > 0)
                          PositionedDirectional(
                            start: 5,
                            top: 5,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                                vertical: 0.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.danger,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                unread > 9 ? '9+' : '$unread',
                                style: AppText.mono(
                                  size: 7,
                                  color: Colors.white,
                                  letterSpacing: 0,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Signed-in operator avatar -> profile
              GestureDetector(
                onTap: onProfile,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceStrong,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderStrong),
                  ),
                  child: Center(
                    child: Text(
                      user == null ? '?' : user.initials,
                      style: AppText.mono(
                        size: 10,
                        color: AppColors.lime,
                        letterSpacing: 0.5,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// BOTTOM NAVIGATION
// ---------------------------------------------------------------------------

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.current,
    required this.onSelect,
    this.member = false,
  });

  final int current;
  final ValueChanged<int> onSelect;
  final bool member;

  static const List<IconData> _icons = <IconData>[
    Icons.grid_view_rounded,
    Icons.videocam_outlined,
    Icons.layers_outlined,
    Icons.center_focus_strong_outlined,
    Icons.notifications_active_outlined,
  ];

  static List<String> get _labels => <String>[
    tr('Dashboard'),
    tr('Cameras'),
    tr('Map'),
    tr('AI'),
    tr('Emergency'),
  ];

  static const List<IconData> _portalIcons = <IconData>[
    Icons.space_dashboard_outlined,
    Icons.warning_amber_rounded,
    Icons.assignment_ind_outlined,
    Icons.call_outlined,
    Icons.mail_outline,
  ];

  static List<String> get _portalLabels => <String>[
    tr('Shift'),
    tr('Alerts'),
    tr('Assigned'),
    tr('Contacts'),
    tr('Inbox'),
  ];

  int _badgeFor(SecurityCenter center, int index) {
    if (member) {
      if (index == PortalTabs.alerts) {
        return center.activeAlertCount;
      }
      if (index == PortalTabs.assigned) {
        return center.assignedIncidents.length;
      }
      if (index == PortalTabs.inbox) {
        return center.unreadNotificationCount;
      }
      return 0;
    }
    if (index == AppTabs.cameras) {
      return center.attentionCount;
    }
    if (index == AppTabs.alerts) {
      return center.activeAlertCount;
    }
    return 0;
  }

  Color _badgeColorFor(int index) {
    if (member) {
      return index == PortalTabs.inbox || index == PortalTabs.alerts
          ? AppColors.danger
          : AppColors.warning;
    }
    return index == AppTabs.alerts ? AppColors.danger : AppColors.warning;
  }

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final List<IconData> icons = member ? _portalIcons : _icons;
    final List<String> labels = member ? _portalLabels : _labels;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.bg,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 9, 8, 8),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final int count = labels.length;
              final double itemWidth = constraints.maxWidth / count;

              return Stack(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      for (int i = 0; i < count; i++)
                        Expanded(
                          child: _NavItem(
                            icon: icons[i],
                            label: labels[i],
                            selected: current == i,
                            badge: _badgeFor(center, i),
                            badgeColor: _badgeColorFor(i),
                            onTap: () => onSelect(i),
                          ),
                        ),
                    ],
                  ),

                  // The "you are here" underline slides to the selected item
                  // instead of blinking from one to the other.
                  AnimatedPositionedDirectional(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    start: itemWidth * current + itemWidth * 0.30,
                    top: 0,
                    width: itemWidth * 0.40,
                    height: 2,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.lime,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
/// ---------------------------------------------------------------------------
/// DRAWER
/// ---------------------------------------------------------------------------
/// The five primary tabs stay on the bottom bar. Analytics, maintenance,
/// notifications, profile and admin settings live here, with role checks on
/// every entry.
/// ---------------------------------------------------------------------------
class _NavPanel extends StatelessWidget {
  const _NavPanel({
    required this.current,
    required this.onSelectTab,
    required this.onNotifications,
    required this.onAnalytics,
    required this.onHistory,
    required this.onContacts,
    required this.onMaintenance,
    required this.onTeam,
    required this.onAccess,
    required this.onProfile,
    required this.onSettings,
    required this.onSignOut,
    this.member = false,
    this.showClose = true,
  });

  final int current;
  final bool member;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onNotifications;
  final VoidCallback onAnalytics;
  final VoidCallback onHistory;
  final VoidCallback onContacts;
  final VoidCallback onMaintenance;
  final VoidCallback onTeam;
  final VoidCallback onAccess;
  final VoidCallback onProfile;
  final VoidCallback onSettings;
  final VoidCallback onSignOut;
  final bool showClose;

  @override
  Widget build(BuildContext context) {
    final SecurityCenter center = SecurityScope.of(context);
    final AppUser? user = center.currentUser;
    final bool canSettings = center.can(Permission.manageSettings) ||
        center.can(Permission.manageUsers);
    final bool canManage = center.can(Permission.manageUsers);

    return Material(
      color: AppColors.bg,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
          children: <Widget>[
            Row(
              children: <Widget>[
                const TerraLogo(size: 22),
                const Spacer(),
                if (showClose)
                  IconButton(
                    onPressed: () => Scaffold.of(context).closeDrawer(),
                    icon: Icon(
                      Icons.close,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    tooltip: tr('Close menu'),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TerraCard(
              padding: const EdgeInsets.all(11),
              radius: 14,
              child: Row(
                children: <Widget>[
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.limeFaint,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: AppColors.limeEdge),
                    ),
                    child: Center(
                      child: Text(
                        user == null ? '?' : user.initials,
                        style: AppText.mono(
                          size: 11,
                          color: AppColors.lime,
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
                        Text(
                          user == null ? tr('Not signed in') : tr(user.name),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.bodyBright.copyWith(fontSize: 12.5),
                        ),
                        const SizedBox(height: 2),
                        MonoText(
                          user == null ? '' : user.roleLabel.toUpperCase(),
                          size: 7.5,
                          color: user == null
                              ? AppColors.textMuted
                              : roleColor(user.role),
                          letterSpacing: 0.5,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (member) ...<Widget>[
              const _DrawerLabel('Responder'),
              _DrawerItem(
                icon: Icons.space_dashboard_outlined,
                label: tr('My shift'),
                selected: current == PortalTabs.shift,
                onTap: () => onSelectTab(PortalTabs.shift),
              ),
              _DrawerItem(
                icon: Icons.warning_amber_rounded,
                label: tr('Alerts'),
                badge: center.activeAlertCount,
                badgeColor: AppColors.danger,
                selected: current == PortalTabs.alerts,
                onTap: () => onSelectTab(PortalTabs.alerts),
              ),
              _DrawerItem(
                icon: Icons.assignment_ind_outlined,
                label: tr('Assigned incidents'),
                badge: center.assignedIncidents.length,
                selected: current == PortalTabs.assigned,
                onTap: () => onSelectTab(PortalTabs.assigned),
              ),
              _DrawerItem(
                icon: Icons.call_outlined,
                label: tr('Emergency contacts'),
                selected: current == PortalTabs.contacts,
                onTap: () => onSelectTab(PortalTabs.contacts),
              ),
              _DrawerItem(
                icon: Icons.mail_outline,
                label: tr('Notifications'),
                badge: center.unreadNotificationCount,
                badgeColor: AppColors.danger,
                selected: current == PortalTabs.inbox,
                onTap: () => onSelectTab(PortalTabs.inbox),
              ),
            ] else ...<Widget>[
              const _DrawerLabel('Workspace'),
              _DrawerItem(
                icon: Icons.grid_view_rounded,
                label: tr('Dashboard'),
                selected: current == AppTabs.dashboard,
                onTap: () => onSelectTab(AppTabs.dashboard),
              ),
              _DrawerItem(
                icon: Icons.videocam_outlined,
                label: tr('Cameras'),
                badge: center.attentionCount,
                selected: current == AppTabs.cameras,
                onTap: () => onSelectTab(AppTabs.cameras),
              ),
              _DrawerItem(
                icon: Icons.layers_outlined,
                label: tr('Site map'),
                selected: current == AppTabs.map,
                onTap: () => onSelectTab(AppTabs.map),
              ),
              _DrawerItem(
                icon: Icons.center_focus_strong_outlined,
                label: tr('AI detection'),
                selected: current == AppTabs.ai,
                onTap: () => onSelectTab(AppTabs.ai),
              ),
              _DrawerItem(
                icon: Icons.notifications_active_outlined,
                label: tr('Emergency center'),
                badge: center.activeAlertCount,
                badgeColor: AppColors.danger,
                selected: current == AppTabs.alerts,
                onTap: () => onSelectTab(AppTabs.alerts),
              ),
              const SizedBox(height: 14),
              const _DrawerLabel('Operations'),
              _DrawerItem(
                icon: Icons.show_chart,
                label: tr('Analytics'),
                onTap: onAnalytics,
              ),
              _DrawerItem(
                icon: Icons.history,
                label: tr('Incident history'),
                onTap: onHistory,
              ),
              _DrawerItem(
                icon: Icons.contact_phone_outlined,
                label: tr('Emergency contacts'),
                onTap: onContacts,
              ),
              _DrawerItem(
                icon: Icons.groups_outlined,
                label: tr('Security team'),
                badge: center.teamRoster.length,
                badgeColor: AppColors.textSecondary,
                onTap: onTeam,
              ),
              if (canManage)
                _DrawerItem(
                  icon: Icons.badge_outlined,
                  label: tr('Access requests'),
                  badge: center.pendingAccessCount,
                  onTap: onAccess,
                ),
              _DrawerItem(
                icon: Icons.build_outlined,
                label: tr('Maintenance'),
                badge: center.openMaintenanceCount,
                badgeColor: AppColors.attention,
                onTap: onMaintenance,
              ),
              _DrawerItem(
                icon: Icons.notifications_none,
                label: tr('Notifications'),
                badge: center.unreadNotificationCount,
                badgeColor: AppColors.danger,
                onTap: onNotifications,
              ),
            ],
            const SizedBox(height: 14),
            const _DrawerLabel('Account'),
            _DrawerItem(
              icon: Icons.translate,
              label: center.arabic ? tr('English') : tr('العربية'),
              onTap: center.toggleLanguage,
            ),
            _DrawerItem(
              icon: center.lightTheme
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined,
              label: center.lightTheme
                  ? tr('Switch to dark theme')
                  : tr('Switch to light theme'),
              onTap: center.toggleTheme,
            ),
            _DrawerItem(
              icon: Icons.person_outline,
              label: tr('Profile and roles'),
              onTap: onProfile,
            ),
            if (canSettings && !member)
              _DrawerItem(
                icon: Icons.settings_outlined,
                label: tr('System settings'),
                onTap: onSettings,
              ),
            const SizedBox(height: 18),
            Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 10),
            _DrawerItem(
              icon: Icons.logout,
              label: tr('Sign out'),
              color: AppColors.danger,
              onTap: onSignOut,
            ),
            const SizedBox(height: 12),
            Text(
              member
                  ? tr('Responder session. Your access pass, assignments and '
                      'notifications are read from the same incident queue the '
                      'control room uses.')
                  : 'Session verified by the server. Roles are enforced in the UI '
                      'and in the state layer.',
              style: AppText.micro.copyWith(
                fontSize: 8.8,
                color: AppColors.textMuted,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class _DrawerLabel extends StatelessWidget {
  const _DrawerLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
      child: MonoText(
        text,
        size: 7.5,
        color: AppColors.textMuted,
        letterSpacing: 1,
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.badge = 0,
    this.badgeColor,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final int badge;
  final Color? badgeColor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color tone =
        selected ? AppColors.lime : (color ?? AppColors.textSecondary);
    final Color badgeTone = badgeColor ?? AppColors.warning;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
          margin: const EdgeInsets.only(bottom: 2),
          decoration: BoxDecoration(
            color: selected ? AppColors.limeFaint : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 16, color: tone),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr(label),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodyBright.copyWith(
                    fontSize: 12,
                    color: tone,
                  ),
                ),
              ),
              if (badge > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: badgeTone,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    badge > 9 ? '9+' : '$badge',
                    style: AppText.mono(
                      size: 7.5,
                      color: Colors.white,
                      letterSpacing: 0,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
    this.badgeColor,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// 0 hides the badge. Anything above shows a tiny count over the icon.
  final int badge;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final Color color = selected ? AppColors.lime : AppColors.textMuted;
    final Color badgeTone = badgeColor ?? AppColors.warning;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.limeFaint : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Icon(icon, size: 18, color: color),
                  if (badge > 0)
                    PositionedDirectional(
                      start: -7,
                      top: -3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: badgeTone,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          badge > 9 ? '9+' : '$badge',
                          style: AppText.mono(
                            size: 7,
                            color: AppColors.limeInk,
                            letterSpacing: 0,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                tr(label),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.mono(
                  size: 9.2,
                  color: color,
                  letterSpacing: 0.2,
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
