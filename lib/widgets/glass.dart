import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/state/navigation_store.dart';
import '../core/theme/app_theme.dart';
import 'common.dart';
import 'page_scaffold.dart';

/// Light-mode glass look shared by the tab pages (home, program): a brushed
/// metal backdrop with frosted white panels on it.
abstract final class GlassTone {
  static const Color ground = Color(0xFFB4B8C0);
  static const Color ink = AppTheme.ink;
  static const Color muted = Color(0xFF6B6B70);
  static const Color limeWash = Color(0xFFEDF8B8);

  /// Secondary text on the frosted panels, dark enough for the grey glass
  /// at the top of the backdrop.
  static const Color body = Color(0xFF46464C);
  static const double radius = 22;

  /// Frosted glass for tiles and buttons: brighter at the top like light
  /// on a curved surface, letting the metal show through below.
  static const LinearGradient softFill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xD9FFFFFF), Color(0x8CF2F4F7), Color(0x73E4E7EC)],
    stops: [0, 0.55, 1],
  );

  /// Black with a metallic sheen for the main action.
  static const LinearGradient blackMetal = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF44464B), Color(0xFF1A1B1D), Color(0xFF0A0A0B)],
    stops: [0, 0.5, 1],
  );

  /// Dark tile for a selected item on the glass (an exercise, today).
  static const LinearGradient selectedFill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF34363A), Color(0xFF151618), Color(0xFF0C0C0D)],
    stops: [0, 0.55, 1],
  );

  /// Thin translucent white edge of the glass.
  static const Color glassEdge = Color(0xA6FFFFFF);

  /// The design is a phone screen; wider windows keep that width, centred.
  static const double maxWidth = 480;

  /// Color of the strip behind the floating bottom bar on glass pages.
  static const Color navStrip = Color(0xFFA9ADB5);
}

/// Brushed-metal backdrop: a satin silver texture under an antracite top, a
/// soft light from the upper right, diagonal reflections and a slight
/// darkening at the edges for depth. [child] is drawn on top.
class MetalBackdrop extends StatelessWidget {
  final Widget child;

  const MetalBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/home/metal_bg.jpg',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xF21C1F24),
                  Color(0xD92A2E35),
                  Color(0x80434750),
                  Color(0x14FFFFFF),
                  Color(0x00FFFFFF),
                  Color(0x261A1D22),
                ],
                stops: [0, 0.1, 0.2, 0.32, 0.7, 1],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.75, -0.3),
                radius: 0.95,
                colors: [Color(0x40FFFFFF), Color(0x00FFFFFF)],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0x00FFFFFF),
                  Color(0x1AFFFFFF),
                  Color(0x00FFFFFF),
                  Color(0x14000000),
                  Color(0x00FFFFFF),
                  Color(0x14FFFFFF),
                  Color(0x00FFFFFF),
                ],
                stops: [0.3, 0.4, 0.48, 0.56, 0.64, 0.74, 0.84],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 1.25,
                colors: [Color(0x00000000), Color(0x33101215)],
                stops: [0.6, 1],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Frosted white panel with a white hairline and a soft, wide shadow.
class FrostPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;

  /// Edge of the glass; a lime edge marks the panel (today's workout).
  final Color borderColor;
  final double borderWidth;

  /// Blurs what lies behind the panel. Each blur is an extra layer to draw,
  /// so small tiles in a long list turn it off and keep only the frosted
  /// fill, which looks the same on the smooth lower part of the backdrop.
  final bool blur;

  const FrostPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gap.lg),
    this.onTap,
    this.radius = GlassTone.radius,
    this.borderColor = GlassTone.glassEdge,
    this.borderWidth = 1,
    this.blur = true,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 28,
            offset: Offset(0, 14),
            spreadRadius: -10,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: blur
            ? BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: _surface(r),
              )
            : _surface(r),
      ),
    );
  }

  Widget _surface(BorderRadius r) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xB8FFFFFF), Color(0x80F3F5F8), Color(0x5CE2E5EA)],
          stops: [0, 0.5, 1],
        ),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Small grey capitals above a group, with an optional olive link.
class GlassSectionLabel extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  /// Lighter text where the label sits on the dark top of the backdrop.
  final Color color;

  const GlassSectionLabel(
    this.title, {
    super.key,
    this.action,
    this.onAction,
    this.color = GlassTone.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Gap.xl, bottom: Gap.sm),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                displayUpper(title, Localizations.localeOf(context)),
                style: TextStyle(
                  fontSize: 11.5,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
          if (action != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  '$action ›',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.limeDeep,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Light-mode tab page on the metal backdrop: the logo and menu on the dark
/// top, the lime dash, the title and subtitle, then [children] on a phone
/// width column that scrolls above the bottom bar.
class GlassTabPage extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;

  /// Built lazily under [children] on the same width, for long lists.
  final List<Widget> slivers;

  /// Pull to refresh, when the page's data can be reloaded.
  final Future<void> Function()? onRefresh;

  /// Fixed under the scrolling content, above the home indicator (a main
  /// action). The content ends above it, never behind it.
  final Widget? bottomBar;

  const GlassTabPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.slivers = const [],
    this.onRefresh,
    this.bottomBar,
  });

  @override
  Widget build(BuildContext context) {
    // Not ModalRoute.canPop: an open drawer also makes that true.
    final route = ModalRoute.of(context);
    final canPop = route != null && !route.isFirst;
    final showBrandBar =
        !canPop &&
        MediaQuery.sizeOf(context).width < PageScaffold.wideBreakpoint;

    // A pushed page has no bottom bar below it: keep clear of the home
    // indicator.
    final bottom = bottomBar != null
        ? Gap.lg
        : Gap.xxl + (canPop ? MediaQuery.paddingOf(context).bottom : 0);

    final scroll = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverSafeArea(
          bottom: false,
          sliver: SliverPadding(
            padding: EdgeInsets.fromLTRB(
              Gap.lg,
              Gap.md,
              Gap.lg,
              slivers.isEmpty ? bottom : 0,
            ),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: GlassTone.maxWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GlassPageHeader(
                        title: title,
                        subtitle: subtitle,
                        showBrandBar: showBrandBar,
                        canPop: canPop,
                      ),
                      const SizedBox(height: Gap.lg),
                      ...children,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        for (final sliver in slivers)
          SliverSafeArea(
            top: false,
            bottom: false,
            // Same width as the header: phone width, centred on wide screens.
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) => SliverPadding(
                padding: EdgeInsets.symmetric(
                  horizontal: math.max(
                    Gap.lg,
                    (constraints.crossAxisExtent - GlassTone.maxWidth) / 2,
                  ),
                ),
                sliver: sliver,
              ),
            ),
          ),
        if (slivers.isNotEmpty)
          SliverToBoxAdapter(child: SizedBox(height: bottom)),
      ],
    );

    return Scaffold(
      backgroundColor: GlassTone.ground,
      body: MetalBackdrop(
        child: _withBottomBar(
          onRefresh == null
              ? scroll
              : RefreshIndicator(
                  onRefresh: onRefresh!,
                  color: GlassTone.ink,
                  backgroundColor: Colors.white,
                  child: scroll,
                ),
        ),
      ),
    );
  }
}

extension on GlassTabPage {
  Widget _withBottomBar(Widget content) {
    final bar = bottomBar;
    if (bar == null) return content;
    return Column(
      children: [
        Expanded(child: content),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, Gap.md),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: GlassTone.maxWidth,
                ),
                child: bar,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Logo and menu on the dark top of the backdrop, the lime dash, the title
/// and the subtitle, as on the home page.
class GlassPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showBrandBar;
  final bool canPop;

  const GlassPageHeader({
    super.key,
    required this.title,
    required this.showBrandBar,
    required this.canPop,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    // Dark theme on the antracite top: white AIT, lime COACH, white icons.
    return Theme(
      data: AppTheme.dark(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showBrandBar) ...[
            Row(
              children: [
                const BrandMark(size: 30),
                const SizedBox(width: Gap.sm),
                const Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wordmark(size: 20),
                  ),
                ),
                if (NavigationStore.hasMenu) const MenuButton(),
              ],
            ),
            const SizedBox(height: Gap.lg),
          ],
          if (canPop)
            const Padding(
              padding: EdgeInsets.only(bottom: Gap.md),
              child: GlassBackButton(),
            ),
          Container(
            width: 22,
            height: 3,
            decoration: BoxDecoration(
              color: AppTheme.lime,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: Gap.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: context.text.headlineMedium?.copyWith(
                          fontSize: 30,
                          height: 1.08,
                          color: Colors.white,
                          shadows: const [
                            Shadow(color: Color(0x40000000), blurRadius: 12),
                          ],
                        ),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: Color(0xDDFFFFFF),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Wide screens have no brand bar: the menu sits by the title.
              if (!canPop && !showBrandBar && NavigationStore.hasMenu)
                const MenuButton(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Back arrow on a small frosted square, for glass pages opened over a tab.
/// Still a [BackButton], so it pops the route the same way.
class GlassBackButton extends StatelessWidget {
  const GlassBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(14);
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: r,
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x40FFFFFF), Color(0x1FFFFFFF)],
            ),
            border: Border.all(color: const Color(0x59FFFFFF)),
          ),
          child: const SizedBox(
            width: 48,
            height: 48,
            child: Center(child: BackButton(color: Colors.white)),
          ),
        ),
      ),
    );
  }
}

/// Full-width main action on the glass: black metal with a lime label, like
/// the record button on the home page.
class GlassPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  const GlassPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: Colors.transparent,
      foregroundColor: AppTheme.lime,
      shape: const StadiumBorder(),
      elevation: 0,
      shadowColor: Colors.transparent,
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    );
    return DecoratedBox(
      decoration: const ShapeDecoration(
        shape: StadiumBorder(side: BorderSide(color: Color(0x33FFFFFF))),
        gradient: GlassTone.blackMetal,
        shadows: [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 16,
            offset: Offset(0, 8),
            spreadRadius: -6,
          ),
        ],
      ),
      child: SizedBox(
        height: 52,
        child: icon == null
            ? FilledButton(
                style: style,
                onPressed: onPressed,
                child: Text(label, textAlign: TextAlign.center),
              )
            : FilledButton.icon(
                style: style,
                onPressed: onPressed,
                icon: Icon(icon, color: AppTheme.lime),
                label: Text(label, textAlign: TextAlign.center),
              ),
      ),
    );
  }
}

/// Neon lime pill with black text, for an inviting action inside a panel
/// ("Add measurement").
class GlassLimeButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  const GlassLimeButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: AppTheme.lime,
      foregroundColor: GlassTone.ink,
      shape: const StadiumBorder(),
      minimumSize: const Size(0, 50),
      padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
      elevation: 0,
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: AppTheme.lime.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 6),
            spreadRadius: -6,
          ),
        ],
      ),
      child: icon == null
          ? FilledButton(style: style, onPressed: onPressed, child: Text(label))
          : FilledButton.icon(
              style: style,
              onPressed: onPressed,
              icon: Icon(icon),
              label: Text(label),
            ),
    );
  }
}

/// Rounded white edge around a glass text field. Not an outline border, so
/// the label sits inside the field, above the value, instead of on the edge.
class GlassFieldBorder extends InputBorder {
  final double radius;

  const GlassFieldBorder({
    super.borderSide = const BorderSide(color: GlassTone.glassEdge),
    this.radius = 18,
  });

  @override
  bool get isOutline => false;

  @override
  GlassFieldBorder copyWith({BorderSide? borderSide}) => GlassFieldBorder(
    borderSide: borderSide ?? this.borderSide,
    radius: radius,
  );

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(borderSide.width);

  @override
  ShapeBorder scale(double t) =>
      GlassFieldBorder(borderSide: borderSide.scale(t), radius: radius * t);

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is GlassFieldBorder) {
      return GlassFieldBorder(
        borderSide: BorderSide.lerp(a.borderSide, borderSide, t),
        radius: radius,
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is GlassFieldBorder) {
      return GlassFieldBorder(
        borderSide: BorderSide.lerp(borderSide, b.borderSide, t),
        radius: radius,
      );
    }
    return super.lerpTo(b, t);
  }

  RRect _shape(Rect rect) =>
      RRect.fromRectAndRadius(rect, Radius.circular(radius));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_shape(rect).deflate(borderSide.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_shape(rect));

  @override
  void paintInterior(
    Canvas canvas,
    Rect rect,
    Paint paint, {
    TextDirection? textDirection,
  }) {
    canvas.drawRRect(_shape(rect), paint);
  }

  @override
  bool get preferPaintInterior => true;

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    if (borderSide.style == BorderStyle.none) return;
    canvas.drawRRect(
      _shape(rect).deflate(borderSide.width / 2),
      borderSide.toPaint(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GlassFieldBorder &&
      other.borderSide == borderSide &&
      other.radius == radius;

  @override
  int get hashCode => Object.hash(borderSide, radius);
}

/// Theme for forms on the glass: frosted fields with a white edge and the
/// label inside, a lime edge while focused, bold values, black buttons with
/// lime labels and lime selected segments. Wrap a form, dialog or sheet in
/// `Theme(data: glassFormTheme(Theme.of(context)), ...)`.
ThemeData glassFormTheme(ThemeData base) {
  final error = base.colorScheme.error;
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      // Text fields draw their value in bodyLarge.
      bodyLarge: base.textTheme.bodyLarge?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: GlassTone.ink,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0x8CFFFFFF),
      floatingLabelBehavior: FloatingLabelBehavior.always,
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      labelStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: GlassTone.muted,
      ),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.error)
              ? error
              : states.contains(WidgetState.focused)
              ? AppTheme.limeDeep
              : GlassTone.muted,
        ),
      ),
      suffixStyle: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: GlassTone.ink,
      ),
      hintStyle: const TextStyle(color: GlassTone.muted),
      errorStyle: TextStyle(fontSize: 12, color: error),
      errorMaxLines: 3,
      border: const GlassFieldBorder(),
      enabledBorder: const GlassFieldBorder(),
      focusedBorder: const GlassFieldBorder(
        borderSide: BorderSide(color: AppTheme.lime, width: 2),
      ),
      errorBorder: GlassFieldBorder(borderSide: BorderSide(color: error)),
      focusedErrorBorder: GlassFieldBorder(
        borderSide: BorderSide(color: error, width: 2),
      ),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: GlassTone.ink,
      selectionColor: Color(0x80D4FF00),
      selectionHandleColor: GlassTone.ink,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppTheme.lime
              : const Color(0x8CFFFFFF),
        ),
        foregroundColor: const WidgetStatePropertyAll(GlassTone.ink),
        iconColor: const WidgetStatePropertyAll(GlassTone.ink),
        side: const WidgetStatePropertyAll(
          BorderSide(color: GlassTone.glassEdge),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: GlassTone.ink,
        foregroundColor: AppTheme.lime,
        shape: const StadiumBorder(),
        minimumSize: const Size(0, 50),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: GlassTone.ink,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
  );
}

/// Frosted surface for a dialog or bottom sheet on the glass pages: more
/// opaque than a panel, as it sits on the dimmed page. One blur only.
class GlassSheet extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;

  const GlassSheet({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(26)),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xF5FFFFFF), Color(0xEBF1F3F6), Color(0xE0E2E5EA)],
              stops: [0, 0.5, 1],
            ),
            border: Border.all(color: GlassTone.glassEdge),
          ),
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

/// Light lime square behind an icon, as on the home page.
class GlassIconTile extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;

  const GlassIconTile({
    super.key,
    required this.icon,
    this.size = 52,
    this.color = GlassTone.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: GlassTone.limeWash,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: AppTheme.lime.withValues(alpha: 0.6)),
      ),
      child: Icon(icon, size: size * 0.5, color: color),
    );
  }
}

/// Frosted card with a lime icon, a title, a line of text and an optional
/// lime action, centred.
class GlassEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  const GlassEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return FrostPanel(
      blur: false,
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.xl, Gap.lg, Gap.xl),
      child: Column(
        children: [
          GlassIconTile(icon: icon, size: 56),
          const SizedBox(height: Gap.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: GlassTone.ink,
            ),
          ),
          const SizedBox(height: Gap.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: GlassTone.body,
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: Gap.lg),
            GlassLimeButton(
              label: actionLabel!,
              icon: actionIcon,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

/// One option of a [GlassSegmented].
class GlassSegment<T> {
  final T value;
  final String label;
  final IconData? icon;

  const GlassSegment({required this.value, required this.label, this.icon});
}

/// Rounded segmented control on the glass, in the Apple style: a metallic
/// grey track and a lime thumb that slides to the selected option.
class GlassSegmented<T> extends StatelessWidget {
  final List<GlassSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  const GlassSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  static const _thumbFill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF3FFB8), Color(0xFFDDF75A)],
  );

  @override
  Widget build(BuildContext context) {
    final count = segments.length;
    final index = math.max(
      0,
      segments.indexWhere((s) => s.value == selected),
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    const shape = StadiumBorder();

    return DecoratedBox(
      decoration: const ShapeDecoration(
        shape: StadiumBorder(side: BorderSide(color: GlassTone.glassEdge)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x59C9CCD2), Color(0x4DA3A7AF)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: SizedBox(
          height: 42,
          child: Stack(
            children: [
              AnimatedAlign(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: Alignment(
                  count == 1 ? 0 : -1 + 2 * index / (count - 1),
                  0,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / count,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: AppTheme.lime.withValues(alpha: 0.9),
                        ),
                      ),
                      gradient: _thumbFill,
                      shadows: [
                        BoxShadow(
                          color: AppTheme.lime.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                          spreadRadius: -4,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final segment in segments)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: segment.value == selected,
                        child: Material(
                          type: MaterialType.transparency,
                          shape: shape,
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            customBorder: shape,
                            onTap: segment.value == selected
                                ? null
                                : () => onChanged(segment.value),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Gap.sm,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (segment.icon != null) ...[
                                    Icon(
                                      segment.icon,
                                      size: 18,
                                      color: GlassTone.ink,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Flexible(
                                    child: Text(
                                      segment.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: segment.value == selected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: GlassTone.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// On/off switch on the glass: an antracite track with a lime thumb when
/// on, neutral grey when off. Material's own switch, so the animation,
/// dragging and accessibility stay as they are.
class GlassSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  const GlassSwitch({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Switch(
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppTheme.lime,
      activeTrackColor: const Color(0xFF1F2125),
      inactiveThumbColor: const Color(0xFFF4F5F7),
      inactiveTrackColor: const Color(0xFFB9BCC2),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? const Color(0xFF1F2125)
            : const Color(0x80FFFFFF),
      ),
    );
  }
}
