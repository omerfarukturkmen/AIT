import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/features.dart';
import '../../core/state/navigation_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/state/selected_exercise_store.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';
import '../analysis/start_analysis.dart';
import '../home/home_page.dart';
import '../profile/profile_page.dart';
import '../program/program_coming_soon_page.dart';
import '../program/program_page.dart';
import 'app_menu.dart';

/// App shell: bottom navigation on phones, a side rail on wide screens, and
/// the right-hand menu (progress, history, settings).
class MainNavigationPage extends StatelessWidget {
  const MainNavigationPage({super.key});

  static const double _railBreakpoint = 840;

  static const _pages = [
    HomePage(),
    Features.program ? ProgramPage() : ProgramComingSoonPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final destinations = [
      (Icons.home_outlined, Icons.home_rounded, l10n.navHome),
      (
        Icons.calendar_month_outlined,
        Icons.calendar_month_rounded,
        l10n.navProgram,
      ),
      (Icons.person_outline_rounded, Icons.person_rounded, l10n.navProfile),
    ];

    return ValueListenableBuilder<AppTab>(
      valueListenable: NavigationStore.selected,
      builder: (context, tab, _) {
        final index = tab.index;
        final body = IndexedStack(index: index, children: _pages);
        final isWide = MediaQuery.sizeOf(context).width >= _railBreakpoint;

        if (isWide) {
          return Scaffold(
            key: NavigationStore.shellKey,
            endDrawer: const AppMenuDrawer(),
            body: Row(
              children: [
                Theme(
                  data: _navTheme(),
                  child: NavigationRail(
                    selectedIndex: index,
                    onDestinationSelected: (i) =>
                        NavigationStore.go(AppTab.values[i]),
                    labelType: NavigationRailLabelType.all,
                    backgroundColor: AppTheme.ink,
                    indicatorColor: AppTheme.lime,
                    leading: const Padding(
                      padding: EdgeInsets.symmetric(vertical: Gap.lg),
                      child: BrandMark(size: 40),
                    ),
                    destinations: [
                      for (final (icon, selectedIcon, label) in destinations)
                        NavigationRailDestination(
                          icon: Icon(icon),
                          selectedIcon: Icon(selectedIcon),
                          label: Text(label),
                        ),
                    ],
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          );
        }

        return Scaffold(
          key: NavigationStore.shellKey,
          endDrawer: const AppMenuDrawer(),
          // Light mode: the strip behind the floating bar matches the
          // metal backdrop of the glass tab pages (home, program, profile).
          backgroundColor: Theme.of(context).brightness == Brightness.light
              ? GlassTone.navStrip
              : null,
          body: body,
          bottomNavigationBar: Theme.of(context).brightness == Brightness.dark
              ? _PhoneNavBar(current: tab)
              : _LightNavBar(current: tab),
        );
      },
    );
  }
}

/// Navigation is always black with a lime pill, as in the logo, in both
/// light and dark mode.
ThemeData _navTheme() {
  final dark = AppTheme.dark();
  const muted = Color(0xFF8E8E93);
  return dark.copyWith(
    navigationBarTheme: dark.navigationBarTheme.copyWith(
      backgroundColor: AppTheme.ink,
      indicatorColor: AppTheme.lime,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? AppTheme.ink : muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? Colors.white : muted,
        ),
      ),
    ),
    navigationRailTheme: dark.navigationRailTheme.copyWith(
      backgroundColor: AppTheme.ink,
      indicatorColor: AppTheme.lime,
      selectedIconTheme: const IconThemeData(color: AppTheme.ink),
      unselectedIconTheme: const IconThemeData(color: muted),
      selectedLabelTextStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
      unselectedLabelTextStyle: const TextStyle(fontSize: 12, color: muted),
    ),
  );
}

/// Phone bottom bar: home, analyses, a raised scan button that starts a
/// recording, program and profile. Always black with lime, as in the logo.
class _PhoneNavBar extends StatelessWidget {
  final AppTab current;

  const _PhoneNavBar({required this.current});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget item(
      Key key,
      IconData icon,
      IconData selectedIcon,
      String label,
      VoidCallback onTap, {
      bool selected = false,
    }) => Expanded(
      child: _NavItem(
        key: key,
        icon: selected ? selectedIcon : icon,
        label: label,
        selected: selected,
        onTap: onTap,
      ),
    );

    return Container(
      key: const Key('phone_nav'),
      margin: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.sm),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1D1E1C), Color(0xFF0F0F10)],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
        boxShadow: [
          const BoxShadow(
            color: Color(0x99000000),
            blurRadius: 30,
            offset: Offset(0, 10),
          ),
          BoxShadow(
            color: AppTheme.lime.withValues(alpha: 0.05),
            blurRadius: 24,
            spreadRadius: -6,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 2),
        child: SizedBox(
          height: 72,
          child: Row(
            children: [
              item(
                const Key('nav_home'),
                Icons.home_outlined,
                Icons.home_rounded,
                l10n.navHome,
                () => NavigationStore.go(AppTab.home),
                selected: current == AppTab.home,
              ),
              item(
                const Key('quick_history'),
                Icons.bar_chart_rounded,
                Icons.bar_chart_rounded,
                l10n.navAnalyses,
                () => AppMenu.open(context, MenuPage.history),
              ),
              Expanded(
                child: Center(
                  child: _ScanButton(
                    tooltip: l10n.homeRecordVideo,
                    onTap: () => StartAnalysis.withCamera(
                      context,
                      SelectedExerciseStore.selectedExercise.value,
                    ),
                  ),
                ),
              ),
              item(
                const Key('nav_program'),
                Icons.calendar_month_outlined,
                Icons.calendar_month_rounded,
                l10n.navProgram,
                () => NavigationStore.go(AppTab.program),
                selected: current == AppTab.program,
              ),
              item(
                const Key('nav_profile'),
                Icons.person_outline_rounded,
                Icons.person_rounded,
                l10n.navProfile,
                () => NavigationStore.go(AppTab.profile),
                selected: current == AppTab.profile,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  static const _muted = Color(0xFF8E8E93);

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppTheme.lime : _muted;
    return Semantics(
      button: true,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
        child: Material(
          type: MaterialType.transparency,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: selected
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppTheme.lime.withValues(alpha: 0.22),
                        AppTheme.lime.withValues(alpha: 0.05),
                      ],
                    ),
                    border: Border.all(
                      color: AppTheme.lime.withValues(alpha: 0.55),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.lime.withValues(alpha: 0.18),
                        blurRadius: 14,
                      ),
                    ],
                  )
                : null,
            child: InkWell(
              onTap: onTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 22, color: color),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? Colors.white : _muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanButton extends StatelessWidget {
  final String tooltip;
  final VoidCallback onTap;

  const _ScanButton({required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        key: const Key('nav_scan'),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Radii.md + 2),
          boxShadow: [
            BoxShadow(
              color: AppTheme.lime.withValues(alpha: 0.45),
              blurRadius: 18,
              spreadRadius: -2,
            ),
          ],
        ),
        child: Material(
          color: const Color(0xFF1E260A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md + 2),
            side: const BorderSide(color: AppTheme.lime, width: 1.6),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: const SizedBox(
              width: 56,
              height: 56,
              child: Icon(
                Icons.center_focus_strong_outlined,
                color: AppTheme.lime,
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Light-mode bar: a frosted white capsule with three tabs; the selected
/// one sits on a lime pill.
class _LightNavBar extends StatelessWidget {
  final AppTab current;
  const _LightNavBar({required this.current});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = [
      (AppTab.home, Icons.home_outlined, Icons.home_rounded, l10n.navHome),
      (
        AppTab.program,
        Icons.calendar_month_outlined,
        Icons.calendar_month_rounded,
        l10n.navProgram,
      ),
      (
        AppTab.profile,
        Icons.person_outline_rounded,
        Icons.person_rounded,
        l10n.navProfile,
      ),
    ];
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480 + 2 * Gap.lg),
        child: _lightNavBody(context, items),
      ),
    );
  }

  Widget _lightNavBody(
    BuildContext context,
    List<(AppTab, IconData, IconData, String)> items,
  ) {
    return Container(
      key: const Key('phone_nav'),
      margin: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.sm),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFAFFFFFF), const Color(0xF0E3E6EA)],
        ),
        border: Border.all(color: Colors.white, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 28,
            offset: Offset(0, 10),
            spreadRadius: -6,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 2),
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              for (final (tab, icon, selectedIcon, label) in items)
                Expanded(
                  child: _LightNavItem(
                    key: Key('nav_${tab.name}'),
                    icon: tab == current ? selectedIcon : icon,
                    label: label,
                    selected: tab == current,
                    onTap: () => NavigationStore.go(tab),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LightNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LightNavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? AppTheme.lime : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(icon, size: 22, color: AppTheme.ink),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppTheme.ink : const Color(0xFF6B6B70),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
