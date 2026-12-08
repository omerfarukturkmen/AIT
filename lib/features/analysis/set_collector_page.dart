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

    return GlassTabPage(
      title: '${l10n.setsTitle} · ${widget.exercise.title(l10n)}',
      subtitle: l10n.setsHint,
      bottomBar: _GlassAnalyzeButton(
        label: l10n.setsAnalyze(count),
        busy: busy,
        onPressed: count == 0 || busy ? null : _analyze,
      ),
      children: [
        _GlassFilmingTip(exercise: widget.exercise),
        const SizedBox(height: Gap.lg),
        for (var i = 0; i < _slots.length; i++) ...[
          _GlassSlotCard(
            key: Key('slot_${i + 1}'),
            number: i + 1,
            video: _slots[i],
            loading: _loading == i,
            preparing: _loading == i ? _preparing : null,
            onPick: busy ? null : () => _pick(i),
            onRemove: () => _remove(i),
          ),
          if (i < _slots.length - 1) const SizedBox(height: Gap.md),
        ],
      ],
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
// Light mode: the glass design of the other pages.
// ---------------------------------------------------------------------------

/// The exercise's own filming tip, with a small decorative sketch of the
/// phone, its view and the person.
class _GlassFilmingTip extends StatelessWidget {
  final ExerciseId exercise;

  const _GlassFilmingTip({required this.exercise});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sketch = ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: const Size(124, 76),
          painter: _FilmingSketch(lying: exercise.filmedFromFloor),
        ),
      ),
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.setsFilmingTipTitle,
            style: const TextStyle(
              fontSize: 17,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: GlassTone.ink,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          exercise.filmingTip(l10n),
          style: const TextStyle(
            fontSize: 13,
            height: 1.45,
            color: GlassTone.body,
          ),
        ),
      ],
    );

    return FrostPanel(
      key: const Key('filming_tip'),
      padding: const EdgeInsets.all(Gap.md + 2),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Beside the text only when the text keeps a comfortable width;
          // otherwise under it.
          final beside = constraints.maxWidth >= 380;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const GlassIconTile(icon: Icons.videocam_outlined, size: 48),
                  const SizedBox(width: Gap.md),
                  Expanded(child: text),
                  if (beside) ...[const SizedBox(width: Gap.sm), sketch],
                ],
              ),
              if (!beside)
                Align(alignment: AlignmentDirectional.centerEnd, child: sketch),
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

/// Line sketch: a phone (on a tripod, or on the floor), a lime cone for its
/// view and a figure (squatting, or in a plank). Decorative only.
class _FilmingSketch extends CustomPainter {
  final bool lying;

  const _FilmingSketch({required this.lying});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    Offset at(double x, double y) => Offset(x * w, y * h);

    final line = Paint()
      ..color = GlassTone.ink.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final lime = Paint()..color = AppTheme.lime;
    final limeEdge = Paint()
      ..color = AppTheme.limeDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Floor under the person.
    canvas.drawLine(at(0.42, 0.98), at(1, 0.98), line);

    final Offset lens;
    final Rect phone;
    if (lying) {
      phone = Rect.fromLTWH(0.02 * w, 0.8 * h, 0.14 * w, 0.14 * h);
      lens = at(0.15, 0.86);
    } else {
      phone = Rect.fromLTWH(0.08 * w, 0.24 * h, 0.08 * w, 0.3 * h);
      lens = at(0.15, 0.36);
      // Tripod.
      final top = at(0.12, 0.56);
      canvas
        ..drawLine(top, at(0.03, 0.98), line)
        ..drawLine(top, at(0.21, 0.98), line)
        ..drawLine(top, at(0.12, 0.98), line);
    }

    // The camera's view.
    final cone = Path()
      ..moveTo(lens.dx, lens.dy)
      ..lineTo(0.62 * w, lying ? 0.5 * h : 0.08 * h)
      ..lineTo(0.62 * w, 0.98 * h)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          colors: [
            AppTheme.lime.withValues(alpha: 0.55),
            AppTheme.lime.withValues(alpha: 0.04),
          ],
        ).createShader(Rect.fromLTWH(lens.dx, 0, 0.5 * w, h)),
    );

    final phoneShape = RRect.fromRectAndRadius(phone, const Radius.circular(3));
    canvas
      ..drawRRect(phoneShape, lime)
      ..drawRRect(phoneShape, limeEdge);

    final joints = <Offset>[];
    if (lying) {
      // Plank / push-up: head, a straight body, arms down to the floor.
      canvas.drawCircle(at(0.62, 0.6), 0.07 * h, line);
      final shoulder = at(0.67, 0.7);
      final hip = at(0.82, 0.8);
      final ankle = at(0.98, 0.9);
      canvas
        ..drawLine(shoulder, hip, line)
        ..drawLine(hip, ankle, line)
        ..drawLine(shoulder, at(0.67, 0.98), line);
      joints.addAll([shoulder, hip, ankle]);
    } else {
      // Squat: head, a leaning torso, thighs level, shins down.
      canvas.drawCircle(at(0.8, 0.13), 0.08 * h, line);
      final neck = at(0.79, 0.24), hip = at(0.72, 0.58);
      final knee = at(0.9, 0.62), ankle = at(0.86, 0.96);
      canvas
        ..drawLine(neck, hip, line)
        ..drawLine(hip, knee, line)
        ..drawLine(knee, ankle, line)
        ..drawLine(at(0.78, 0.3), at(0.62, 0.36), line);
      joints.addAll([hip, knee, ankle]);
    }
    for (final joint in joints) {
      canvas
        ..drawCircle(joint, 2.6, lime)
        ..drawCircle(joint, 2.6, limeEdge);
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

    return FrostPanel(
      blur: false,
      borderColor: filled ? AppTheme.lime : GlassTone.glassEdge,
      borderWidth: filled ? 1.6 : 1,
      padding: const EdgeInsets.symmetric(
        horizontal: Gap.md + 2,
        vertical: Gap.md,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 300;
          return Row(
            children: [
              _SetNumber(number: number, done: filled, size: compact ? 38 : 44),
              if (!compact) ...[
                const SizedBox(width: Gap.md),
                Container(
                  width: 1,
                  height: 34,
                  color: GlassTone.ink.withValues(alpha: 0.12),
                ),
              ],
              SizedBox(width: compact ? Gap.sm + 2 : Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.sessionSet(number),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: GlassTone.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: GlassTone.body,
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
                    color: GlassTone.ink,
                    backgroundColor: GlassTone.ink.withValues(alpha: 0.1),
                  ),
                )
              else if (filled)
                IconButton(
                  key: Key('slot_remove_$number'),
                  tooltip: l10n.setsRemove,
                  onPressed: onRemove,
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0x8CFFFFFF),
                    foregroundColor: GlassTone.ink,
                    side: const BorderSide(color: GlassTone.glassEdge),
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

/// Set number in a frosted circle; a lime check once a video is chosen.
class _SetNumber extends StatelessWidget {
  final int number;
  final bool done;
  final double size;

  const _SetNumber({
    required this.number,
    required this.done,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppTheme.lime : const Color(0x73FFFFFF),
        border: Border.all(
          color: done
              ? AppTheme.limeDeep.withValues(alpha: 0.5)
              : GlassTone.glassEdge,
          width: 1.4,
        ),
      ),
      child: done
          ? Icon(Icons.check_rounded, color: GlassTone.ink, size: size * 0.55)
          : Text(
              '$number',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: GlassTone.ink,
              ),
            ),
    );
  }
}

/// Light lime pill for choosing a set's video.
class _GlassPickButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _GlassPickButton({super.key, required this.label, this.onPressed});

  static const _fill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF3FFB8), Color(0xFFDDF75A)],
  );

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: StadiumBorder(
            side: BorderSide(color: AppTheme.lime.withValues(alpha: 0.9)),
          ),
          gradient: _fill,
          shadows: [
            BoxShadow(
              color: AppTheme.lime.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 5),
              spreadRadius: -6,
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
            padding: const EdgeInsets.symmetric(horizontal: Gap.md + 2),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14.5,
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

/// Fixed main action: grey and inactive until a set has a video, then black
/// metal with a lime label, like the home page's record button. Shows a
/// spinner while a video is being prepared.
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
    const muted = Color(0xFF55585E);
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      decoration: ShapeDecoration(
        shape: StadiumBorder(
          side: BorderSide(
            color: enabled ? const Color(0x33FFFFFF) : GlassTone.glassEdge,
          ),
        ),
        gradient: enabled
            ? GlassTone.blackMetal
            : const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x8CDDE0E5), Color(0x73BFC3CA)],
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
            disabledForegroundColor: muted,
            shadowColor: Colors.transparent,
            elevation: 0,
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          onPressed: onPressed,
          icon: busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: muted,
                  ),
                )
              : const Icon(Icons.insights_rounded),
          label: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
