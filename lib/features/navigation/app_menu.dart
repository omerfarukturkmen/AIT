import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/state/auth_store.dart';
import '../../core/state/profile_photo_store.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/auth_session_model.dart';
import '../../widgets/app_card.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';
import '../../widgets/glow_card.dart';
import '../history/history_page.dart';
import '../profile/profile_photo.dart';
import '../progress/progress_page.dart';
import '../settings/settings_page.dart';

/// Pages reached from the right-hand menu.
enum MenuPage { progress, history, settings }

abstract final class AppMenu {
  static Future<void> open(BuildContext context, MenuPage page) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => switch (page) {
          MenuPage.progress => const ProgressPage(),
          MenuPage.history => const HistoryPage(),
          MenuPage.settings => const SettingsPage(),
        },
      ),
    );
  }
}

/// Right-hand drawer: a personal greeting and the secondary pages.
class AppMenuDrawer extends StatelessWidget {
  const AppMenuDrawer({super.key});

  /// The three pages of the menu: page, icon, title and one-line summary.
  static List<(MenuPage, IconData, String, String)> _items(
    AppLocalizations l10n,
  ) => [
    (
      MenuPage.progress,
      Icons.insights_rounded,
      l10n.navProgress,
      l10n.menuProgressBody,
    ),
    (
      MenuPage.history,
      Icons.history_rounded,
      l10n.navHistory,
      l10n.menuHistoryBody,
    ),
    (
      MenuPage.settings,
      Icons.settings_outlined,
      l10n.settingsTitle,
      l10n.menuSettingsBody,
    ),
  ];

  /// Closes the menu, then opens the page over the current tab.
  static void _go(BuildContext context, MenuPage page) {
    Navigator.of(context).pop();
    AppMenu.open(context, page);
  }

  @override
  Widget build(BuildContext context) {
    // Light mode: a frosted metal panel like the glass tab pages; dark mode
    // keeps the standard drawer.
    if (!context.isDark) return const _GlassMenuDrawer();
    final items = _items(context.l10n);

    return Drawer(
      key: const Key('app_menu'),
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(Radii.lg)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(Gap.lg),
              child: ValueListenableBuilder<AuthSession?>(
                valueListenable: AuthStore.session,
                builder: (context, session, _) =>
                    _MenuHeader(user: session?.user),
              ),
            ),
            for (final (page, icon, title, body) in items)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Gap.sm,
                  vertical: 2,
                ),
                child: ListTile(
                  key: Key('menu_${page.name}'),
                  leading: IconBadge(icon: icon, size: 38),
                  title: Text(title, style: context.text.titleSmall),
                  subtitle: Text(body, style: context.text.bodySmall),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: context.tokens.textTertiary,
                  ),
                  onTap: () => _go(context, page),
                ),
              ),
            const Spacer(),
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(Gap.lg),
              child: Row(
                children: [
                  const BrandMark(size: 28),
                  const SizedBox(width: Gap.sm),
                  // Shrinks instead of overflowing on narrow screens or large text.
                  const Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Wordmark(size: 16),
                      ),
                    ),
                  ),
                  Text('v$appVersion', style: context.text.labelSmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuHeader extends StatelessWidget {
  final AuthUser? user;

  const _MenuHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = this.user;
    return HeroCard(
      padding: const EdgeInsets.all(Gap.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.35),
              border: Border.all(color: AppTheme.lime, width: 1.5),
            ),
            child: user == null
                ? const Icon(Icons.person_rounded, color: AppTheme.lime)
                : ValueListenableBuilder(
                    valueListenable: ProfilePhotoStore.photo,
                    builder: (context, photo, _) => photo == null
                        ? Text(
                            user.initials,
                            style: context.text.titleMedium?.copyWith(
                              color: AppTheme.lime,
                            ),
                          )
                        : CircleAvatar(
                            radius: 26,
                            backgroundImage: MemoryImage(photo),
                          ),
                  ),
          ),
          const SizedBox(height: Gap.md),
          Text(
            user == null ? l10n.menuTitle : l10n.homeGreeting(user.firstName),
            style: context.text.titleLarge?.copyWith(
              color: HeroCard.foreground,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.menuSubtitle,
            style: context.text.bodySmall?.copyWith(color: HeroCard.muted),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Light mode: a frosted metal panel over the current page.
// ---------------------------------------------------------------------------

/// Light text on the dark top of the panel.
const Color _onPanel = Color(0xDDFFFFFF);

class _GlassMenuDrawer extends StatelessWidget {
  const _GlassMenuDrawer();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Part of the page stays in view on the left; wide windows keep the
    // panel at phone width.
    final width = math.min(MediaQuery.sizeOf(context).width * 0.84, 380.0);
    const radius = BorderRadius.horizontal(left: Radius.circular(28));

    return Drawer(
      key: const Key('app_menu'),
      width: width,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      // The only blur of the menu: the page seen through the panel.
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            // Antracite at the top, satin silver below, as on the pages.
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xF02A2D33),
                Color(0xDE555A63),
                Color(0xD9A9AEB7),
                Color(0xE6D5D8DE),
              ],
              stops: [0, 0.22, 0.5, 1],
            ),
            border: Border.all(color: const Color(0x8CFFFFFF)),
          ),
          child: DecoratedBox(
            // A soft diagonal reflection across the metal.
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0x00FFFFFF),
                  Color(0x1FFFFFFF),
                  Color(0x00FFFFFF),
                  Color(0x14FFFFFF),
                  Color(0x00FFFFFF),
                ],
                stops: [0.2, 0.34, 0.5, 0.7, 0.85],
              ),
            ),
            child: SafeArea(
              left: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        Gap.lg,
                        Gap.sm,
                        Gap.md,
                        Gap.lg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ValueListenableBuilder<AuthSession?>(
                            valueListenable: AuthStore.session,
                            builder: (context, session, _) =>
                                _GlassMenuHeader(user: session?.user),
                          ),
                          const SizedBox(height: Gap.xl),
                          for (final (i, (page, icon, title, body))
                              in AppMenuDrawer._items(l10n).indexed) ...[
                            if (i > 0) const SizedBox(height: Gap.md),
                            _GlassMenuItem(
                              key: Key('menu_${page.name}'),
                              icon: icon,
                              title: title,
                              body: body,
                              highlighted: page == MenuPage.progress,
                              onTap: () => AppMenuDrawer._go(context, page),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const _GlassMenuFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Photo or initials in a lime ring, the greeting and the close button.
class _GlassMenuHeader extends StatelessWidget {
  final AuthUser? user;

  const _GlassMenuHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = this.user;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: Gap.sm),
              child: user == null
                  ? Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: GlassTone.limeWash,
                        border: Border.all(color: AppTheme.lime, width: 2),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 34,
                        color: AppTheme.limeDeep,
                      ),
                    )
                  : GlassProfilePhoto(
                      user: user,
                      size: 72,
                      ringWidth: 2,
                      tapKey: const Key('menu_photo'),
                    ),
            ),
            const Spacer(),
            const _GlassCloseButton(),
          ],
        ),
        const SizedBox(height: Gap.md),
        Text(
          user == null ? l10n.menuTitle : l10n.homeGreeting(user.firstName),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.text.headlineMedium?.copyWith(
            fontSize: 26,
            height: 1.1,
            color: Colors.white,
            shadows: const [Shadow(color: Color(0x40000000), blurRadius: 12)],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.menuSubtitle,
          style: const TextStyle(fontSize: 14, height: 1.35, color: _onPanel),
        ),
      ],
    );
  }
}

/// Round frosted button that closes the menu.
class _GlassCloseButton extends StatelessWidget {
  const _GlassCloseButton();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: IconButton(
        key: const Key('menu_close'),
        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
        icon: const Icon(Icons.close_rounded, color: Colors.white),
        onPressed: () => Scaffold.maybeOf(context)?.closeEndDrawer(),
      ),
    );
  }
}

/// One page of the menu as a whole tappable frosted card.
class _GlassMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  /// Lime icon tile for the first entry, as in the design.
  final bool highlighted;
  final VoidCallback onTap;

  const _GlassMenuItem({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.highlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FrostPanel(
      radius: 22,
      // The panel is already blurred; a second blur would cost a layer.
      blur: false,
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.sm, Gap.md),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                color: highlighted ? GlassTone.limeWash : null,
                gradient: highlighted ? null : GlassTone.softFill,
                border: Border.all(
                  color: highlighted
                      ? AppTheme.lime.withValues(alpha: 0.7)
                      : GlassTone.glassEdge,
                ),
              ),
              child: Icon(icon, size: 26, color: AppTheme.limeDeep),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: GlassTone.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    body,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.3,
                      color: GlassTone.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: GlassTone.ink),
          ],
        ),
      ),
    );
  }
}

/// Logo, wordmark and app version under a hairline.
class _GlassMenuFooter extends StatelessWidget {
  const _GlassMenuFooter();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(height: 1, thickness: 1, color: Color(0x99FFFFFF)),
          const SizedBox(height: Gap.md),
          Row(
            children: [
              const BrandMark(size: 36),
              const SizedBox(width: Gap.sm),
              // Shrinks instead of overflowing on narrow screens.
              const Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Wordmark(size: 20),
                  ),
                ),
              ),
              Text(
                'v$appVersion',
                style: const TextStyle(fontSize: 13, color: GlassTone.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
