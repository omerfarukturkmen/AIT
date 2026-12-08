import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Accent for text and icons: lime on dark backgrounds, deep olive on light
/// ones (lime is unreadable on white).
extension GlowAccent on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get accent => isDark ? AppTheme.lime : AppTheme.limeDeep;
}

/// Premium palette for the dark home screen.
abstract final class Glow {
  static const double radius = 22;

  /// Lime that fades into a softer lime, for fills that should feel lit.
  static const LinearGradient limeFill = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE6FF5C), AppTheme.lime, Color(0xFFB8E000)],
    stops: [0, 0.5, 1],
  );

  /// Card body: a cool graphite that darkens towards the bottom right.
  static const List<Color> cardDark = [Color(0xFF1E1F1D), Color(0xFF111112)];

  /// Main action card: graphite with a hint of lime.
  static const List<Color> cardHighlight = [
    Color(0xFF262E0E),
    Color(0xFF151711),
    Color(0xFF111112),
  ];
}

/// Dark glass panel: graphite gradient, a light edge that is brightest at
/// the top left (as if lit from above) and a soft drop shadow. [highlight]
/// adds a lime edge and glow for the one primary action. In light mode it is
/// a white card with a hairline border and a soft shadow.
class GlowCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool highlight;

  const GlowCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gap.lg),
    this.onTap,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final radius = BorderRadius.circular(Glow.radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: dark
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: highlight ? Glow.cardHighlight : Glow.cardDark,
              )
            : null,
        color: dark ? null : context.colors.surface,
        boxShadow: [
          if (dark)
            const BoxShadow(
              color: Color(0x99000000),
              blurRadius: 24,
              offset: Offset(0, 12),
              spreadRadius: -8,
            ),
          if (highlight && dark)
            BoxShadow(
              color: AppTheme.lime.withValues(alpha: 0.16),
              blurRadius: 32,
              spreadRadius: -6,
            ),
          if (!dark) ...const [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
            BoxShadow(
              color: Color(0x12000000),
              blurRadius: 18,
              offset: Offset(0, 8),
              spreadRadius: -4,
            ),
          ],
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _EdgePainter(
          radius: Glow.radius,
          dark: dark,
          highlight: highlight,
          lightBorder: context.tokens.border,
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: RoundedRectangleBorder(borderRadius: radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashColor: AppTheme.lime.withValues(alpha: 0.06),
            highlightColor: Colors.white.withValues(alpha: 0.02),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Hairline edge with a gradient: light at the top left, fading out towards
/// the bottom right; lime for the highlighted card.
class _EdgePainter extends CustomPainter {
  final double radius;
  final bool dark;
  final bool highlight;
  final Color lightBorder;

  const _EdgePainter({
    required this.radius,
    required this.dark,
    required this.highlight,
    required this.lightBorder,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.5);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = highlight ? 1.3 : 1;
    if (!dark) {
      paint.color = highlight
          ? AppTheme.limeDeep.withValues(alpha: 0.5)
          : lightBorder;
    } else {
      paint.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: highlight
            ? [
                const Color(0xFFEFFF8A),
                AppTheme.lime.withValues(alpha: 0.7),
                AppTheme.lime.withValues(alpha: 0.25),
              ]
            : [
                Colors.white.withValues(alpha: 0.16),
                Colors.white.withValues(alpha: 0.05),
                AppTheme.lime.withValues(alpha: 0.08),
              ],
      ).createShader(rect);
    }
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _EdgePainter old) =>
      old.dark != dark ||
      old.highlight != highlight ||
      old.lightBorder != lightBorder;
}

/// Round lime button with a lit gradient and a glow. With [pulse] the glow
/// breathes slowly (off when the system asks for reduced motion).
class GlowCircleButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  final bool pulse;

  const GlowCircleButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = 48,
    this.pulse = false,
  });

  @override
  State<GlowCircleButton> createState() => _GlowCircleButtonState();
}

class _GlowCircleButtonState extends State<GlowCircleButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = widget.pulse && !MediaQuery.of(context).disableAnimations;
    if (animate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!animate) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glow = context.isDark ? 0.45 : 0.3;
    return Tooltip(
      message: widget.tooltip,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = Curves.easeInOut.transform(_controller.value);
          return DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.lime.withValues(
                    alpha: glow * (0.7 + 0.5 * t),
                  ),
                  blurRadius: 14 + 12 * t,
                  spreadRadius: -2 + 3 * t,
                ),
              ],
            ),
            child: child,
          );
        },
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: Glow.limeFill,
            ),
            child: InkWell(
              onTap: widget.onPressed,
              child: SizedBox.square(
                dimension: widget.size,
                child: Icon(
                  widget.icon,
                  color: AppTheme.ink,
                  size: widget.size * 0.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Slim progress bar, 0-1: a lime gradient with a lit dot at its end.
class GlowBar extends StatelessWidget {
  final double value;
  final double height;

  const GlowBar({super.key, required this.value, this.height = 5});

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    final dark = context.isDark;
    final end = dark ? AppTheme.lime : AppTheme.limeDeep;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth * v;
        return SizedBox(
          height: height + 4,
          child: Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              Container(
                height: height,
                decoration: BoxDecoration(
                  color: dark
                      ? Colors.white.withValues(alpha: 0.07)
                      : context.tokens.surfaceRaised,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
              Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(height),
                  gradient: LinearGradient(
                    colors: [end.withValues(alpha: 0.35), end],
                  ),
                  boxShadow: dark
                      ? [
                          BoxShadow(
                            color: AppTheme.lime.withValues(alpha: 0.4),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
              ),
              if (v > 0.04)
                PositionedDirectional(
                  start: math.max(0, width - height - 4),
                  child: Container(
                    width: height + 4,
                    height: height + 4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dark ? const Color(0xFFF4FFC2) : end,
                      boxShadow: dark
                          ? [
                              BoxShadow(
                                color: AppTheme.lime.withValues(alpha: 0.8),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// 0-100 score in a glowing ring: a sweep gradient over a fine tick track.
class GlowScoreRing extends StatelessWidget {
  final int score;
  final double size;
  final String semanticsLabel;

  const GlowScoreRing({
    super.key,
    required this.score,
    required this.semanticsLabel,
    this.size = 112,
  });

  @override
  Widget build(BuildContext context) {
    final value = score.clamp(0, 100);
    final dark = context.isDark;
    return Semantics(
      label: '$semanticsLabel $value / 100',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _GlowRingPainter(
            progress: value / 100,
            color: dark ? AppTheme.lime : AppTheme.limeDeep,
            track: dark
                ? Colors.white.withValues(alpha: 0.07)
                : context.tokens.surfaceRaised,
            glow: dark,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$value',
                  style: context.text.displaySmall?.copyWith(
                    fontSize: size * 0.34,
                    height: 1,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '/100',
                  style: context.text.labelSmall?.copyWith(letterSpacing: 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlowRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color track;
  final bool glow;

  const _GlowRingPainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final center = size.center(Offset.zero);
    final rect = (Offset.zero & size).deflate(stroke + 2);
    final r = rect.width / 2;

    // Fine ticks outside the ring, like a watch bezel.
    final tick = Paint()
      ..color = track
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 40; i++) {
      final a = 2 * math.pi * i / 40 - math.pi / 2;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        center + dir * (r + stroke / 2 + 3),
        center + dir * (r + stroke / 2 + (i % 5 == 0 ? 7 : 5)),
        tick,
      );
    }

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = track);
    if (progress <= 0) return;
    final sweep = 2 * math.pi * progress;
    final shader = SweepGradient(
      startAngle: 0,
      endAngle: 2 * math.pi,
      transform: const GradientRotation(-math.pi / 2),
      colors: [color.withValues(alpha: 0.35), color, color],
      stops: [0, progress * 0.85, 1],
    ).createShader(rect);
    if (glow) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + 6
          ..strokeCap = StrokeCap.round
          ..shader = shader
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );
    }
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = shader,
    );
    // Lit dot at the end of the arc.
    final endAngle = -math.pi / 2 + sweep;
    final dot = center + Offset(math.cos(endAngle), math.sin(endAngle)) * r;
    canvas.drawCircle(
      dot,
      stroke / 2 + 1,
      Paint()..color = glow ? const Color(0xFFF4FFC2) : color,
    );
  }

  @override
  bool shouldRepaint(covariant _GlowRingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}
