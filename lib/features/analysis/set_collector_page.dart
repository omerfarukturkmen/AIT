import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app.dart';
import '../../core/theme/app_theme.dart';
import '../../data/exercise_catalog.dart';
import '../../data/video_shrink/video_shrink.dart';
import '../../models/set_video.dart';
import '../../widgets/app_card.dart';
import '../../widgets/glass.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/page_scaffold.dart';
import 'analysis_progress_page.dart';

/// "Your sets": one slot per set (up to three). The user adds a video to
/// each slot, from any angle, and starts the analysis when ready.
class SetCollectorPage extends StatefulWidget {
  final ExerciseId exercise;

  /// Pre-filled sets (tests).
  final List<SetVideo> initialVideos;

  const SetCollectorPage({
    super.key,
    required this.exercise,
    this.initialVideos = const [],
  });

  static const int maxBytes = 200 * 1024 * 1024;

  @override
  State<SetCollectorPage> createState() => _SetCollectorPageState();
}

class _SetCollectorPageState extends State<SetCollectorPage> {
  late final List<SetVideo?> _slots = List.generate(
    maxSetsPerAnalysis,
    (i) => i < widget.initialVideos.length ? widget.initialVideos[i] : null,
  );
  int? _loading;

  /// Done share while the phone shrinks the picked video to 720p.
  double? _preparing;

  /// Set once the analysis starts, so a quick second tap cannot start it
  /// twice before this page is replaced.
  bool _starting = false;

  List<SetVideo> get _videos => _slots.whereType<SetVideo>().toList();

  Future<void> _pick(int index) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final file = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    setState(() {
      _loading = index;
      _preparing = null;
    });
    try {
      // Long videos would only wait in the upload and be refused.
      final duration = await videoDuration(file.path);
      final limit = widget.exercise.maxVideoDuration;
      if (duration != null && isVideoTooLong(duration, limit)) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              l10n.errorVideoTooLong(
                formatMinutes(duration),
                formatMinutes(limit),
              ),
            ),
          ),
        );
        return;
      }
      // Android/iOS: a 1080p/4K video becomes a small 720p copy, so the
      // upload takes seconds. Elsewhere, or if that fails, the original.
      final shrunk = await shrinkVideo(
        file.path,
        onProgress: (fraction) {
          if (mounted) setState(() => _preparing = fraction);
        },
      );
      final bytes = shrunk ?? await file.readAsBytes();
      if (bytes.lengthInBytes > SetCollectorPage.maxBytes) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.errorTooLarge)));
        return;
      }
      if (!mounted) return;
      final name = file.name.isNotEmpty ? file.name : 'video.mp4';
      setState(
        () => _slots[index] = SetVideo(
          bytes: bytes,
          fileName: shrunk == null ? name : shrunkFileName(name),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = null;
          _preparing = null;
        });
      }
    }
  }

  void _analyze() {
    if (_starting) return;
    _starting = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            AnalysisProgressPage(exercise: widget.exercise, videos: _videos),
      ),
    );
  }

  void _remove(int index) => setState(() => _slots[index] = null);

  /// Light mode: the glass design of the other pages. Same slots, picker,
  /// checks and analysis start as the dark page below.
  Widget _buildGlass(BuildContext context) {
    final l10n = context.l10n;
    final count = _videos.length;
    final busy = _loading != null;
    final route = ModalRoute.of(context);

    return Scaffold(
      backgroundColor: _SetsTone.top,
      body: _SetsBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        _SetsTone.side,
                        Gap.xs,
                        _SetsTone.side,
                        Gap.lg,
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
                                _SetsHeader(
                                  title:
                                      '${l10n.setsTitle} · '
                                      '${widget.exercise.title(l10n)}',
                                  subtitle: l10n.setsHint,
                                  canPop: route != null && !route.isFirst,
                                ),
                                const SizedBox(height: 18),
                                _GlassFilmingTip(exercise: widget.exercise),
                                const SizedBox(height: Gap.lg),
                                for (var i = 0; i < _slots.length; i++) ...[
                                  _GlassSlotCard(
                                    key: Key('slot_${i + 1}'),
                                    number: i + 1,
                                    video: _slots[i],
                                    loading: _loading == i,
                                    preparing: _loading == i
                                        ? _preparing
                                        : null,
                                    onPick: busy ? null : () => _pick(i),
                                    onRemove: () => _remove(i),
                                  ),
                                  if (i < _slots.length - 1)
                                    const SizedBox(height: Gap.md),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Fixed above the home indicator; the list ends above it.
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  _SetsTone.side + 4,
                  Gap.sm,
                  _SetsTone.side + 4,
                  Gap.md,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: GlassTone.maxWidth,
                    ),
                    child: _GlassAnalyzeButton(
                      label: l10n.setsAnalyze(count),
                      busy: busy,
                      onPressed: count == 0 || busy ? null : _analyze,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!context.isDark) return _buildGlass(context);
    final l10n = context.l10n;
    final count = _videos.length;

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.setsTitle} · ${widget.exercise.title(l10n)}'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  Gap.page,
                  0,
                  Gap.page,
                  Gap.xl,
                ),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: PageScaffold.maxContentWidth,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${l10n.setsHint}\n\n'
                            '${widget.exercise.filmingTip(l10n)}',
                            style: context.text.bodyMedium?.copyWith(
                              color: context.tokens.textSecondary,
                            ),
                          ),
                          const SizedBox(height: Gap.lg),
                          for (var i = 0; i < _slots.length; i++) ...[
                            _SlotCard(
                              key: Key('slot_${i + 1}'),
                              number: i + 1,
                              video: _slots[i],
                              loading: _loading == i,
                              preparing: _loading == i ? _preparing : null,
                              onPick: _loading == null ? () => _pick(i) : null,
                              onRemove: () => setState(() => _slots[i] = null),
                            ),
                            const SizedBox(height: Gap.md),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Gap.page,
                Gap.sm,
                Gap.page,
                Gap.lg,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: PageScaffold.maxContentWidth,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('sets_analyze'),
                    onPressed: count == 0 || _loading != null ? null : _analyze,
                    icon: const Icon(Icons.insights_rounded),
                    label: Text(l10n.setsAnalyze(count)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  final int number;
  final SetVideo? video;
  final bool loading;

  /// Done share of shrinking the video; null when not shrinking.
  final double? preparing;
  final VoidCallback? onPick;
  final VoidCallback onRemove;

  const _SlotCard({
    super.key,
    required this.number,
    required this.video,
    required this.loading,
    this.preparing,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final video = this.video;
    final filled = video != null;
    final preparing = loading ? this.preparing : null;

    return AppCard(
      borderColor: filled ? context.tokens.success : null,
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: filled
                ? context.tokens.success
                : context.colors.primary.withValues(alpha: 0.15),
            child: filled
                ? const Icon(Icons.check_rounded, color: Colors.white)
                : Text(
                    '$number',
                    style: context.text.titleMedium?.copyWith(
                      color: context.colors.primary,
                    ),
                  ),
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.sessionSet(number), style: context.text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  preparing != null
                      ? l10n.setsPreparing((preparing * 100).round())
                      : filled
                      ? '${video.fileName} · '
                            '${(video.bytes.lengthInBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
                      : l10n.setsEmptySlot,
                  style: context.text.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: Gap.sm),
          if (loading)
            SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                value: preparing,
              ),
            )
          else if (filled)
            IconButton(
              key: Key('slot_remove_$number'),
              tooltip: l10n.setsRemove,
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded),
            )
          else
            FilledButton.tonalIcon(
              key: Key('slot_pick_$number'),
              onPressed: onPick,
              icon: const Icon(Icons.video_library_outlined, size: 18),
              label: Text(l10n.setsChooseVideo),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Light mode: smoked glass on a cool blue-grey metal backdrop. Everything
// below is used only by this page.
// ---------------------------------------------------------------------------

abstract final class _SetsTone {
  static const Color top = Color(0xFF293340);
  static const Color upper = Color(0xFF414E60);
  static const Color mid = Color(0xFF68768B);
  static const Color bottom = Color(0xFFB4BFD0);

  /// Secondary text on the smoked glass and the backdrop.
  static const Color soft = Color(0xFFD9DFE8);

  /// Space between the screen edge and the cards.
  static const double side = 12;

  static const double radius = 20;
}

/// Dark blue smoke at the top, metallic blue-grey in the middle, cool light
/// grey at the bottom, with fine wave lines in the upper right.
class _SetsBackdrop extends StatelessWidget {
  final Widget child;

  const _SetsBackdrop({required this.child});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final waveWidth = math.min(width * 0.82, 460.0);
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _SetsTone.top,
                  _SetsTone.upper,
                  _SetsTone.mid,
                  _SetsTone.bottom,
                ],
                stops: [0, 0.24, 0.56, 1],
              ),
            ),
          ),
        ),
        // Soft light rising from the bottom, darker edges.
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, 1.15),
                radius: 0.95,
                colors: [Color(0x24FFFFFF), Color(0x00FFFFFF)],
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                radius: 1.25,
                colors: [Color(0x00000000), Color(0x33101622)],
                stops: [0.55, 1],
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          width: waveWidth,
          height: waveWidth * 0.68,
          child: const IgnorePointer(
            child: RepaintBoundary(child: CustomPaint(painter: _WavePainter())),
          ),
        ),
        child,
      ],
    );
  }
}

/// Fine white lines fanning into a soft wave, with a faint glow along it.
class _WavePainter extends CustomPainter {
  const _WavePainter();

  static const int _lines = 38;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    Path curve(double t) => Path()
      ..moveTo(w * (0.02 + 0.30 * t), h * 1.02)
      ..cubicTo(
        w * (0.42 + 0.10 * t),
        h * (0.92 - 0.30 * t),
        w * (0.52 + 0.14 * t),
        h * (0.30 - 0.22 * t),
        w * 1.02,
        h * (0.02 + 0.30 * t),
      );

    canvas.drawPath(
      curve(0.5),
      Paint()
        ..color = const Color(0x14FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.22
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
    );

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..isAntiAlias = true;
    for (var i = 0; i < _lines; i++) {
      final t = i / (_lines - 1);
      // Brightest in the middle of the ribbon, fading to its edges.
      final alpha = 0.03 + 0.13 * (1 - (2 * t - 1).abs());
      line.color = Colors.white.withValues(alpha: alpha);
      canvas.drawPath(curve(t), line);
    }
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) => false;
}

/// Compact back button, the lime dash, the title and the description.
class _SetsHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool canPop;

  const _SetsHeader({
    required this.title,
    required this.subtitle,
    required this.canPop,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (canPop) ...[
            const _CompactBackButton(),
            const SizedBox(height: 10),
          ] else
            const SizedBox(height: Gap.sm),
          Container(
            width: 18,
            height: 2.5,
            decoration: BoxDecoration(
              color: AppTheme.lime,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 10),
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 26,
                height: 1.15,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              fontWeight: FontWeight.w400,
              color: _SetsTone.soft,
            ),
          ),
        ],
      ),
    );
  }
}

/// 38 px smoked square with a white arrow, in a 44 px touch area. Still a
/// [BackButton], so it pops the route as before.
class _CompactBackButton extends StatelessWidget {
  const _CompactBackButton();

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0x2EFFFFFF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0x26FFFFFF)),
            ),
          ),
          BackButton(
            color: Colors.white,
            style: IconButton.styleFrom(
              fixedSize: const Size.square(44),
              minimumSize: const Size.square(44),
              padding: EdgeInsets.zero,
              iconSize: 20,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
    );
  }
}

/// Smoked glass: a thin wash of white over the backdrop, lighter at the top
/// edge, with a faint white hairline and a soft shadow. [blur] adds a real
/// blur behind it; only the top card uses it.
class _SmokeGlass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool blur;
  final Color borderColor;
  final double borderWidth;

  const _SmokeGlass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.blur = false,
    this.borderColor = const Color(0x47FFFFFF),
    this.borderWidth = 1,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(_SetsTone.radius);
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x2BFFFFFF), Color(0x1AFFFFFF), Color(0x14FFFFFF)],
          stops: [0, 0.5, 1],
        ),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      // A soft light along the top inside edge.
      position: DecorationPosition.background,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: r,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x1AFFFFFF), Color(0x00FFFFFF)],
            stops: [0, 0.35],
          ),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [
          BoxShadow(
            color: Color(0x2E0E1420),
            blurRadius: 24,
            offset: Offset(0, 10),
            spreadRadius: -8,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: blur
            ? BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: surface,
              )
            : surface,
      ),
    );
  }
}

/// Lime tile with a dark icon.
class _LimeIcon extends StatelessWidget {
  final IconData icon;
  final double size;

  const _LimeIcon({required this.icon, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: _GlassPickButton.fill,
      ),
      child: Icon(icon, size: size * 0.55, color: GlassTone.ink),
    );
  }
}

/// The exercise's own filming tip, with a sketch of the phone, its view and
/// the person on the right. Decorative only.
class _GlassFilmingTip extends StatelessWidget {
  final ExerciseId exercise;

  const _GlassFilmingTip({required this.exercise});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _SmokeGlass(
      key: const Key('filming_tip'),
      blur: true,
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Narrow phones: a smaller icon and sketch keep the text readable.
          final small = constraints.maxWidth < 300;
          final sketchWidth = (constraints.maxWidth * 0.34).clamp(
            small ? 80.0 : 96.0,
            132.0,
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LimeIcon(icon: Icons.videocam_outlined, size: small ? 34 : 40),
              SizedBox(width: small ? 10 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.setsFilmingTipTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.25,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      exercise.filmingTip(l10n),
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: _SetsTone.soft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              ExcludeSemantics(
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: Size(sketchWidth, sketchWidth * 0.68),
                    painter: _FilmingSketch(lying: exercise.filmedFromFloor),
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

extension on ExerciseId {
  /// Push-ups and planks are filmed with the phone on the floor.
  bool get filmedFromFloor =>
      this == ExerciseId.pushUp || this == ExerciseId.plank;
}

/// Line drawing: a phone on a tripod (or on the floor), a lime cone for its
/// view and an outlined athlete, squatting (or in a plank), with lime hips
/// and knees.
class _FilmingSketch extends CustomPainter {
  final bool lying;

  const _FilmingSketch({required this.lying});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    Offset at(double x, double y) => Offset(x * w, y * h);

    final outline = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final body = Paint()..color = const Color(0x33202A38);
    final lime = Paint()..color = AppTheme.lime;
    final limeLine = Paint()
      ..color = AppTheme.lime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;

    // A limb as a rounded outline from a to b.
    void limb(Offset a, Offset b, double width) {
      final d = b - a;
      canvas
        ..save()
        ..translate(a.dx, a.dy)
        ..rotate(d.direction);
      final shape = RRect.fromLTRBR(
        -width / 2,
        -width / 2,
        d.distance + width / 2,
        width / 2,
        Radius.circular(width / 2),
      );
      canvas
        ..drawRRect(shape, body)
        ..drawRRect(shape, outline)
        ..restore();
    }

    // Floor under the person.
    canvas.drawLine(
      at(0.5, 0.97),
      at(1, 0.97),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..strokeWidth = 1.2,
    );

    final Rect phone;
    final Offset lens;
    if (lying) {
      phone = Rect.fromLTWH(0.02 * w, 0.82 * h, 0.15 * w, 0.12 * h);
      lens = at(0.16, 0.86);
    } else {
      phone = Rect.fromLTWH(0.07 * w, 0.26 * h, 0.09 * w, 0.3 * h);
      lens = at(0.15, 0.4);
      final top = at(0.115, 0.58);
      final legs = Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas
        ..drawLine(at(0.115, 0.56), top, legs)
        ..drawLine(top, at(0.03, 0.97), legs)
        ..drawLine(top, at(0.2, 0.97), legs)
        ..drawLine(top, at(0.115, 0.97), legs);
    }

    // The camera's view.
    final cone = Path()
      ..moveTo(lens.dx, lens.dy)
      ..lineTo(0.6 * w, lying ? 0.48 * h : 0.1 * h)
      ..lineTo(0.6 * w, 0.95 * h)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          colors: [
            AppTheme.lime.withValues(alpha: 0.6),
            AppTheme.lime.withValues(alpha: 0.05),
          ],
        ).createShader(Rect.fromLTRB(lens.dx, 0, 0.62 * w, h)),
    );

    final phoneShape = RRect.fromRectAndRadius(phone, const Radius.circular(3));
    canvas
      ..drawRRect(phoneShape, Paint()..color = const Color(0x4DD4FF00))
      ..drawRRect(phoneShape, limeLine);

    final List<Offset> joints;
    if (lying) {
      // Plank: forearms on the floor, a straight body, toes down.
      final shoulder = at(0.68, 0.66);
      final elbow = at(0.68, 0.93);
      final hip = at(0.84, 0.72);
      final knee = at(0.92, 0.78);
      final ankle = at(0.99, 0.86);
      limb(shoulder, elbow, 0.08 * h);
      limb(elbow, at(0.6, 0.93), 0.07 * h);
      limb(knee, ankle, 0.08 * h);
      limb(hip, knee, 0.1 * h);
      limb(shoulder, hip, 0.14 * h);
      canvas
        ..drawCircle(at(0.62, 0.6), 0.075 * h, body)
        ..drawCircle(at(0.62, 0.6), 0.075 * h, outline);
      joints = [hip, knee];
    } else {
      // Squat, side view facing the phone: hips back, thighs level, chest
      // up, arms reaching forward.
      final shoulder = at(0.78, 0.33);
      final hip = at(0.9, 0.6);
      final knee = at(0.72, 0.63);
      final ankle = at(0.77, 0.93);
      limb(ankle, at(0.66, 0.95), 0.05 * h);
      limb(knee, ankle, 0.08 * h);
      limb(hip, knee, 0.11 * h);
      limb(shoulder, hip, 0.15 * h);
      limb(shoulder, at(0.6, 0.4), 0.06 * h);
      canvas
        ..drawCircle(at(0.8, 0.14), 0.085 * h, body)
        ..drawCircle(at(0.8, 0.14), 0.085 * h, outline);
      joints = [hip, knee, ankle];
    }
    for (final joint in joints) {
      canvas.drawCircle(joint, math.max(2.2, 0.035 * h), lime);
    }
  }

  @override
  bool shouldRepaint(_FilmingSketch oldDelegate) => oldDelegate.lying != lying;
}

/// One set: its number, what it holds, and the button to choose a video or
/// to remove the one chosen. A chosen video gets a lime edge and a check:
/// it is ready to send, not yet uploaded or analyzed.
class _GlassSlotCard extends StatelessWidget {
  final int number;
  final SetVideo? video;
  final bool loading;

  /// Done share of shrinking the video; null when not shrinking.
  final double? preparing;
  final VoidCallback? onPick;
  final VoidCallback onRemove;

  const _GlassSlotCard({
    super.key,
    required this.number,
    required this.video,
    required this.loading,
    this.preparing,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final video = this.video;
    final filled = video != null;
    final preparing = loading ? this.preparing : null;
    final status = preparing != null
        ? l10n.setsPreparing((preparing * 100).round())
        : filled
        ? '${video.fileName} · '
              '${(video.bytes.lengthInBytes / (1024 * 1024)).toStringAsFixed(1)} MB'
        : l10n.setsEmptySlot;

    return _SmokeGlass(
      borderColor: filled
          ? AppTheme.lime.withValues(alpha: 0.85)
          : const Color(0x47FFFFFF),
      borderWidth: filled ? 1.4 : 1,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 280;
          return Row(
            children: [
              _SetNumber(number: number, done: filled),
              if (!compact)
                Container(
                  width: 1,
                  height: 32,
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  color: const Color(0x40FFFFFF),
                )
              else
                const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.sessionSet(number),
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: _SetsTone.soft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Gap.sm),
              if (loading)
                SizedBox.square(
                  dimension: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    value: preparing,
                    color: AppTheme.lime,
                    backgroundColor: const Color(0x33FFFFFF),
                  ),
                )
              else if (filled)
                IconButton(
                  key: Key('slot_remove_$number'),
                  tooltip: l10n.setsRemove,
                  onPressed: onRemove,
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0x26FFFFFF),
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0x40FFFFFF)),
                    minimumSize: const Size.square(44),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 20),
                )
              else
                _GlassPickButton(
                  key: Key('slot_pick_$number'),
                  label: l10n.setsChooseVideo,
                  onPressed: onPick,
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Set number in a smoked circle; a lime check once a video is chosen.
class _SetNumber extends StatelessWidget {
  final int number;
  final bool done;

  const _SetNumber({required this.number, required this.done});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppTheme.lime : const Color(0x33202A38),
        border: Border.all(
          color: done ? AppTheme.lime : const Color(0x8CE4E8EE),
          width: 1.2,
        ),
      ),
      child: done
          ? const Icon(Icons.check_rounded, color: GlassTone.ink, size: 22)
          : Text(
              '$number',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
    );
  }
}

/// Soft lime gradient capsule for choosing a set's video.
class _GlassPickButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _GlassPickButton({super.key, required this.label, this.onPressed});

  static const fill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE7F7A5), Color(0xFFC8F33D)],
  );

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onPressed != null ? 1 : 0.5,
      child: DecoratedBox(
        decoration: const ShapeDecoration(
          shape: StadiumBorder(),
          gradient: fill,
          shadows: [
            BoxShadow(
              color: Color(0x261A2230),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            foregroundColor: GlassTone.ink,
            disabledForegroundColor: GlassTone.ink,
            shadowColor: Colors.transparent,
            elevation: 0,
            shape: const StadiumBorder(),
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          onPressed: onPressed,
          icon: const Icon(Icons.smart_display_outlined, size: 20),
          label: Text(label),
        ),
      ),
    );
  }
}

/// Fixed main action. Inactive: smoked glass with off-white text. Active:
/// black metal with a lime label, like the home page's record button. A
/// spinner shows while a video is being prepared.
class _GlassAnalyzeButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  const _GlassAnalyzeButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    const inactive = Color(0xF2FFFFFF);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: BorderSide(
        color: enabled ? const Color(0x33FFFFFF) : const Color(0x8CFFFFFF),
      ),
    );
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      decoration: ShapeDecoration(
        shape: shape,
        gradient: enabled
            ? GlassTone.blackMetal
            : const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x598A96A8), Color(0x66748296)],
              ),
        shadows: enabled
            ? const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 16,
                  offset: Offset(0, 8),
                  spreadRadius: -6,
                ),
              ]
            : const [],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: FilledButton.icon(
          key: const Key('sets_analyze'),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            foregroundColor: AppTheme.lime,
            disabledForegroundColor: inactive,
            shadowColor: Colors.transparent,
            elevation: 0,
            shape: shape,
            textStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          onPressed: onPressed,
          icon: busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: inactive,
                  ),
                )
              : const Icon(Icons.insights_rounded),
          label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}
