import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'page_scaffold.dart';

/// Light-mode glass look shared by the tab pages (home, program): a brushed
/// metal backdrop with frosted white panels on it.
abstract final class GlassTone {
  static const Color ground = Color(0xFFB4B8C0);
  static const Color ink = AppTheme.ink;
  static const Color muted = Color(0xFF6B6B70);
  static const Color limeWash = Color(0xFFEDF8B8);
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

  const FrostPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gap.lg),
    this.onTap,
    this.radius = GlassTone.radius,
    this.borderColor = GlassTone.glassEdge,
    this.borderWidth = 1,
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
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: r,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xB8FFFFFF),
                  Color(0x80F3F5F8),
                  Color(0x5CE2E5EA),
                ],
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
          ),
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
