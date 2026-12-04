import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app.dart';
import '../../core/theme/app_theme.dart';
import '../../data/exercise_catalog.dart';
import '../../data/video_shrink/video_shrink.dart';
import '../../models/set_video.dart';
import '../../widgets/app_card.dart';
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
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            AnalysisProgressPage(exercise: widget.exercise, videos: _videos),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
