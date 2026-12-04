import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:intl/intl.dart';

import '../../app.dart';
import '../../core/app_exception.dart';
import '../../core/state/analysis_history_store.dart';
import '../../core/state/app_settings_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/api_service.dart';
import '../../data/exercise_catalog.dart';
import '../../l10n/form_issues.dart';
import '../../models/analysis_result_model.dart';
import '../../models/session_summary.dart';
import '../../models/set_video.dart';
import '../../widgets/app_card.dart';
import '../../widgets/common.dart';
import '../result/result_page.dart';
import '../result/session_result_page.dart';

/// Uploads one to three sets of an exercise, follows their server-side
/// analyses and opens the result (one set) or the set summary (several).
class AnalysisProgressPage extends StatefulWidget {
  final ExerciseId exercise;
  final List<SetVideo> videos;

  const AnalysisProgressPage({
    super.key,
    required this.exercise,
    required this.videos,
  }) : assert(videos.length >= 1 && videos.length <= maxSetsPerAnalysis);

  @override
  State<AnalysisProgressPage> createState() => _AnalysisProgressPageState();
}

class _AnalysisProgressPageState extends State<AnalysisProgressPage> {
  AnalysisStage _stage = AnalysisStage.uploading;
  AppException? _error;

  /// Sent fraction of the video, shown while uploading.
  final ValueNotifier<double?> _uploadProgress = ValueNotifier(0);

  /// Share of the wait in line that has passed; null (a moving bar) until
  /// the server reports the queue or when nobody is ahead.
  final ValueNotifier<double?> _queueProgress = ValueNotifier(null);

  /// Analyzed share of the videos; null until the server reports it.
  final ValueNotifier<double?> _analysisProgress = ValueNotifier(null);

  /// Analyses ahead when this one was first seen in the queue.
  int? _firstQueueAhead;

  /// Analyzed share per set (1-based); a finished set counts as 1.
  final Map<int, double> _setFractions = {};

  /// 0-based set being uploaded, and how many sets are analyzed so far.
  int _uploadingSet = 0;
  int _doneSets = 0;

  bool get _multi => widget.videos.length > 1;

  @override
  void dispose() {
    _uploadProgress.dispose();
    _queueProgress.dispose();
    _analysisProgress.dispose();
    super.dispose();
  }

  void _onQueue(int ahead) {
    if (!mounted) return;
    final first = _firstQueueAhead ??= ahead;
    _queueProgress.value = first == 0
        ? null
        : ((first - ahead) / (first + 1)).clamp(0.0, 1.0);
  }

  /// Polls can arrive out of order: a set's share never moves backwards.
  /// With several sets the bar shows their average.
  void _onSetProgress(int index, double fraction) {
    if (!mounted) return;
    final current = _setFractions[index] ?? 0;
    if (fraction <= current) return;
    _setFractions[index] = fraction;
    final total = widget.videos.length;
    final sum = _setFractions.values.fold<double>(0, (a, b) => a + b);
    _analysisProgress.value = (sum / total).clamp(0.0, 1.0);
  }

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _stage = AnalysisStage.uploading;
      _error = null;
      _uploadingSet = 0;
      _doneSets = 0;
    });
    _uploadProgress.value = 0;
    _queueProgress.value = null;
    _analysisProgress.value = null;
    _firstQueueAhead = null;
    _setFractions.clear();
    final videos = widget.videos;
    // Sets uploaded together share a group so they stay together later.
    final group = _multi ? newSetGroupId() : null;
    try {
      final ids = <int>[];
      for (var i = 0; i < videos.length; i++) {
        if (!mounted) return;
        setState(() => _uploadingSet = i);
        _uploadProgress.value = 0;
        ids.add(
          await ApiService.uploadVideo(
            videoBytes: videos[i].bytes,
            fileName: videos[i].fileName,
            exercise: widget.exercise,
            setGroup: group,
            setIndex: group == null ? null : i + 1,
            onProgress: (fraction) {
              if (mounted) _uploadProgress.value = fraction.clamp(0.0, 1.0);
            },
          ),
        );
      }
      if (!mounted) return;
      setState(() => _stage = AnalysisStage.queued);

      final outcomes = await Future.wait([
        for (var i = 0; i < ids.length; i++) _waitForSet(i + 1, ids[i]),
      ]);
      for (final outcome in outcomes) {
        final result = outcome.result;
        if (result != null) AnalysisHistoryStore.addResult(result);
      }
      final succeeded = outcomes.where((o) => o.result != null).toList();
      // Nothing to show: report the first reason.
      if (succeeded.isEmpty) throw outcomes.first.error!;
      if (!mounted) return;

      if (!_multi) {
        final result = succeeded.single.result!;
        _announce(result);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) =>
                ResultPage(result: result, video: widget.videos.single),
          ),
        );
        return;
      }
      _announceSession(succeeded.map((o) => o.result!).toList());
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              SessionResultPage(
                exercise: widget.exercise,
                outcomes: outcomes,
                videos: widget.videos,
              ),
        ),
      );
    } on AppException catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _stage = AnalysisStage.failed;
        });
      }
    }
  }

  /// Follows one set's analysis; a failed set is kept with its reason so
  /// the other sets still show.
  Future<SetOutcome> _waitForSet(int index, int analysisId) async {
    try {
      final result = await ApiService.waitForResult(
        analysisId,
        onStage: (stage) {
          if (!mounted || stage == _stage) return;
          // With several sets, only move forward (queued -> processing).
          if (_multi && stage.index < _stage.index) return;
          setState(() => _stage = stage);
        },
        onQueue: _onQueue,
        onProgress: (fraction) => _onSetProgress(index, fraction),
      );
      _onSetProgress(index, 1);
      return SetOutcome(index: index, result: result);
    } on AppException catch (error) {
      return SetOutcome(index: index, error: error);
    } finally {
      if (mounted) setState(() => _doneSets++);
    }
  }

  /// Average score and total reps of the sets, read aloud.
  Future<void> _announceSession(List<AnalysisResult> results) async {
    final settings = AppSettingsStore.settings.value;
    if (!settings.voiceFeedbackEnabled) return;
    final summary = SessionSummary(results);
    if (!summary.isScored) return;
    final l10n = context.l10n;
    try {
      final tts = FlutterTts();
      await tts.setLanguage(settings.ttsLanguage);
      await tts.speak(
        l10n.voiceSessionSummary(
          results.length,
          summary.averageScore,
          summary.totalReps,
        ),
      );
    } catch (_) {
      // Voice is optional.
    }
  }

  /// Reads the real result aloud when voice feedback is on.
  Future<void> _announce(AnalysisResult result) async {
    final settings = AppSettingsStore.settings.value;
    if (!settings.voiceFeedbackEnabled) return;
    final l10n = context.l10n;
    final topIssue = result.issueCodes.isEmpty
        ? l10n.issueNoneTitle
        : formIssue(l10n, result.issueCodes.first).title;
    try {
      final tts = FlutterTts();
      await tts.setLanguage(settings.ttsLanguage);
      final hold = result.exercise.isTimedHold;
      await tts.speak(
        !result.isScored
            ? (hold ? l10n.resultNotScoredBodyPlank : l10n.resultNotScoredBody)
            : hold
            ? l10n.voicePlankSummary(
                result.score,
                result.holdSecondsRounded,
                topIssue,
              )
            : l10n.voiceResultSummary(
                result.score,
                result.repetitionCount,
                topIssue,
              ),
      );
    } catch (_) {
      // Voice is optional.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final failed = _stage == AnalysisStage.failed;
    final total = widget.videos.length;
    final steps = [
      (
        AnalysisStage.uploading,
        _multi
            ? l10n.progressUploadingSet(_uploadingSet + 1, total)
            : l10n.progressUploading,
      ),
      (AnalysisStage.queued, l10n.progressQueued),
      (
        AnalysisStage.processing,
        _multi
            ? l10n.progressProcessingSets(_doneSets, total)
            : l10n.progressProcessing,
      ),
    ];
    final currentIndex = steps.indexWhere((s) => s.$1 == _stage);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.progressTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Gap.page),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCard(
                    child: Row(
                      children: [
                        IconBadge(icon: widget.exercise.icon, size: 48),
                        const SizedBox(width: Gap.md + 2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.exercise.title(l10n),
                                style: context.text.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  if (_multi) l10n.sessionSetCount(total),
                                  l10n.progressVideoSize(
                                    (widget.videos.fold<int>(
                                              0,
                                              (sum, v) =>
                                                  sum + v.bytes.lengthInBytes,
                                            ) /
                                            (1024 * 1024))
                                        .toStringAsFixed(1),
                                  ),
                                ].join(' · '),
                                style: context.text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: Gap.xl),
                  if (failed)
                    _FailureView(
                      message: _error?.message(l10n) ?? l10n.errorUnknown,
                      onRetry: _run,
                    )
                  else ...[
                    for (var i = 0; i < steps.length; i++)
                      _StepRow(
                        label: steps[i].$2,
                        state: i < currentIndex
                            ? _StepState.done
                            : i == currentIndex
                            ? _StepState.active
                            : _StepState.pending,
                        progress: i == currentIndex
                            ? switch (steps[i].$1) {
                                AnalysisStage.uploading => _uploadProgress,
                                AnalysisStage.queued => _queueProgress,
                                AnalysisStage.processing => _analysisProgress,
                                _ => null,
                              }
                            : null,
                      ),
                    const SizedBox(height: Gap.xl),
                    Text(
                      l10n.progressLeaveHint,
                      textAlign: TextAlign.center,
                      style: context.text.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _StepState { done, active, pending }

class _StepRow extends StatelessWidget {
  final String label;
  final _StepState state;

  /// When set, a bar follows the label of the active step: with a
  /// percentage when the share is known, moving when it is null.
  final ValueListenable<double?>? progress;

  const _StepRow({required this.label, required this.state, this.progress});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final Widget leading = switch (state) {
      _StepState.done => Icon(
        Icons.check_circle_rounded,
        color: tokens.success,
      ),
      _StepState.active => const SizedBox.square(
        dimension: 22,
        child: CircularProgressIndicator(strokeWidth: 2.4),
      ),
      _StepState.pending => Icon(
        Icons.radio_button_unchecked_rounded,
        color: tokens.textTertiary,
      ),
    };

    return Semantics(
      liveRegion: state == _StepState.active,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.sm + 2),
        child: Row(
          children: [
            SizedBox(width: 28, child: Center(child: leading)),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    label,
                    style: context.text.bodyLarge?.copyWith(
                      color: state == _StepState.pending
                          ? tokens.textTertiary
                          : null,
                      fontWeight: state == _StepState.active
                          ? FontWeight.w600
                          : null,
                    ),
                  ),
                  if (progress != null) _StepProgress(progress: progress!),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thin bar with a percentage ("%45" / "45%") under the active step; a
/// moving bar without a percentage while the share is unknown.
class _StepProgress extends StatelessWidget {
  final ValueListenable<double?> progress;

  const _StepProgress({required this.progress});

  @override
  Widget build(BuildContext context) {
    final percent = NumberFormat.percentPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    return ValueListenableBuilder<double?>(
      valueListenable: progress,
      builder: (context, value, _) => Padding(
        padding: const EdgeInsets.only(top: Gap.sm),
        child: Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(value: value, minHeight: 6),
              ),
            ),
            const SizedBox(width: Gap.md),
            SizedBox(
              width: 48,
              child: Text(
                value == null ? '' : percent.format(value),
                key: const Key('step_progress_percent'),
                textAlign: TextAlign.end,
                style: context.text.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FailureView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _FailureView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          Icons.error_outline_rounded,
          size: 48,
          color: context.tokens.danger,
        ),
        const SizedBox(height: Gap.lg),
        Text(
          l10n.progressFailedTitle,
          textAlign: TextAlign.center,
          style: context.text.titleLarge,
        ),
        const SizedBox(height: Gap.sm),
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.text.bodyMedium?.copyWith(
            color: context.tokens.textSecondary,
          ),
        ),
        const SizedBox(height: Gap.xl),
        FilledButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
        const SizedBox(height: Gap.sm),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonBack),
        ),
      ],
    );
  }
}
