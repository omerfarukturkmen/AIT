import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app.dart';
import '../../core/state/navigation_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/api_service.dart';
import '../../data/exercise_catalog.dart';
import '../../l10n/analysis_messages.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/form_issues.dart';
import '../../models/analysis_result_model.dart';
import '../../models/pose_track.dart';
import '../../models/set_video.dart';
import '../../widgets/app_card.dart';
import '../../widgets/common.dart';
import '../../widgets/page_scaffold.dart';
import 'replay/pose_replay.dart';

String scoreLabel(AppLocalizations l10n, int score) {
  if (score >= 90) return l10n.scoreExcellent;
  if (score >= 75) return l10n.scoreGood;
  if (score >= 50) return l10n.scoreFair;
  return l10n.scoreNeedsWork;
}

class ResultPage extends StatefulWidget {
  final AnalysisResult result;

  /// The analyzed video while it is still in memory (just analyzed): the
  /// replay plays it under the skeleton. Without it (history) the skeleton
  /// is shown on its own.
  final SetVideo? video;

  const ResultPage({super.key, required this.result, this.video});

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  final PoseReplayController _replay = PoseReplayController();
  final GlobalKey _replayKey = GlobalKey();
  PoseTrack? _track;
  bool _trackLoading = false;

  @override
  void initState() {
    super.initState();
    final id = widget.result.id;
    if (widget.result.hasPoseTrack && id != null) {
      _trackLoading = true;
      ApiService.fetchPoseTrack(id).then((track) {
        if (!mounted) return;
        setState(() {
          _track = track;
          _trackLoading = false;
        });
      });
    }
  }

  @override
  void dispose() {
    _replay.dispose();
    super.dispose();
  }

  /// Issue codes the replay can show (a rep or plank moment has them).
  Set<String> get _watchableCodes {
    final track = _track;
    if (track == null) return const {};
    return {
      for (final rep in track.reps) ...rep.errors,
      for (final event in track.events) event.code,
    };
  }

  void _watchIssue(String code) {
    _replay.playIssue(code);
    final target = _replayKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = DateFormat.yMMMd(locale).add_Hm().format(result.createdAt);
    final issues = [
      for (final code in result.issueCodes)
        (
          code: code,
          issue: formIssue(l10n, code),
          reps: result.issueReps[code] ?? const <int>[],
        ),
    ];
    final watchable = _watchableCodes;
    final track = _track;
    final warnings = [
      for (final code in result.warningCodes) ?analysisWarningText(l10n, code),
    ];
    final showDepth =
        result.exercise == ExerciseId.squat &&
        (result.averageMinKneeAngle != null ||
            result.kneeRangeOfMotion != null);

    return Scaffold(
      appBar: AppBar(title: Text(result.exercise.title(l10n))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Gap.page,
            Gap.sm,
            Gap.page,
            Gap.xxl,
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
                    Text(date, style: context.text.bodySmall),
                    const SizedBox(height: Gap.md),
                    _ScoreCard(result: result),
                    const SizedBox(height: Gap.md),
                    Row(
                      children: [
                        Expanded(
                          child: result.exercise.isTimedHold
                              ? StatTile(
                                  label: l10n.resultHoldTime,
                                  value: l10n.unitSeconds(
                                    result.holdSecondsRounded,
                                  ),
                                  icon: Icons.hourglass_bottom_rounded,
                                )
                              : StatTile(
                                  label: l10n.resultReps,
                                  value: result.invalidReps > 0
                                      ? '${result.validReps}/${result.repetitionCount}'
                                      : '${result.repetitionCount}',
                                  icon: Icons.repeat_rounded,
                                ),
                        ),
                        const SizedBox(width: Gap.md),
                        Expanded(
                          child: StatTile(
                            label: l10n.resultDuration,
                            value: l10n.unitSeconds(
                              result.durationSeconds.round(),
                            ),
                            icon: Icons.timer_outlined,
                          ),
                        ),
                        const SizedBox(width: Gap.md),
                        Expanded(
                          child: StatTile(
                            label: l10n.resultConfidence,
                            value: NumberFormat.percentPattern(
                              locale,
                            ).format(result.confidencePercent / 100),
                            icon: Icons.visibility_outlined,
                          ),
                        ),
                      ],
                    ),
                    if ((result.invalidReps > 0 ||
                            result.validRepsWithIssues > 0) &&
                        !result.exercise.isTimedHold) ...[
                      const SizedBox(height: Gap.sm),
                      Text(
                        [
                          l10n.resultValidRepsNote(
                            result.validReps,
                            result.repetitionCount,
                          ),
                          // A counted rep can still show an issue card below
                          // (e.g. too fast); say so, or "counted" and the
                          // card read as a contradiction.
                          if (result.validRepsWithIssues > 0)
                            l10n.resultFormNoteReps(result.validRepsWithIssues),
                        ].join(' '),
                        key: const Key('valid_reps_note'),
                        style: context.text.bodySmall,
                      ),
                    ],
                    if (_trackLoading || track != null) ...[
                      SectionHeader(title: l10n.replayTitle),
                      if (track != null)
                        PoseReplay(
                          key: _replayKey,
                          track: track,
                          video: widget.video,
                          controller: _replay,
                        )
                      else
                        const AppCard(
                          child: SizedBox(
                            height: 120,
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        ),
                      if (track != null) ...[
                        const SizedBox(height: Gap.xs),
                        Text(
                          widget.video == null
                              ? l10n.replayHintSkeletonOnly
                              : l10n.replayHint,
                          style: context.text.bodySmall,
                        ),
                      ],
                    ],
                    if (warnings.isNotEmpty) ...[
                      SectionHeader(title: l10n.warningTitle),
                      _WarningsCard(warnings: warnings),
                    ],
                    if (showDepth) ...[
                      SectionHeader(title: l10n.resultDepthTitle),
                      AppCard(
                        child: Column(
                          children: [
                            if (result.averageMinKneeAngle != null)
                              _MetricRow(
                                label: l10n.resultAvgKneeAngle,
                                value:
                                    '${result.averageMinKneeAngle!.round()}°',
                                help: l10n.resultAvgKneeAngleHelp,
                              ),
                            if (result.averageMinKneeAngle != null &&
                                result.kneeRangeOfMotion != null)
                              const Divider(height: Gap.xl),
                            if (result.kneeRangeOfMotion != null)
                              _MetricRow(
                                label: l10n.resultRangeOfMotion,
                                value: '${result.kneeRangeOfMotion!.round()}°',
                                help: l10n.resultRangeOfMotionHelp,
                              ),
                          ],
                        ),
                      ),
                    ],
                    SectionHeader(title: l10n.resultIssuesTitle),
                    if (issues.isEmpty)
                      AppCard(
                        child: Row(
                          children: [
                            IconBadge(
                              icon: Icons.check_rounded,
                              color: context.tokens.success,
                            ),
                            const SizedBox(width: Gap.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.issueNoneTitle,
                                    style: context.text.titleSmall,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.issueNoneMessage,
                                    style: context.text.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final item in issues) ...[
                        _IssueCard(
                          issue: item.issue,
                          reps: item.reps,
                          // Only on reps that still counted: a form note.
                          formNote:
                              item.reps.isNotEmpty &&
                              !item.reps.any(result.invalidRepNumbers.contains),
                          onWatch: watchable.contains(item.code)
                              ? () => _watchIssue(item.code)
                              : null,
                        ),
                        const SizedBox(height: Gap.sm),
                      ],
                    SectionHeader(title: l10n.resultTipsTitle),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final tip in result.exercise.tips(l10n))
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: Gap.xs,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                    color: context.colors.primary,
                                  ),
                                  const SizedBox(width: Gap.sm),
                                  Expanded(
                                    child: Text(
                                      tip,
                                      style: context.text.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Gap.xl),
                    FilledButton.icon(
                      onPressed: () {
                        NavigationStore.go(AppTab.home);
                        Navigator.of(
                          context,
                        ).popUntil((route) => route.isFirst);
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: Text(l10n.resultNewAnalysis),
                    ),
                    const SizedBox(height: Gap.lg),
                    Text(
                      l10n.resultDisclaimer,
                      textAlign: TextAlign.center,
                      style: context.text.bodySmall?.copyWith(
                        color: context.tokens.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  final AnalysisResult result;

  const _ScoreCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!result.isScored) {
      return AppCard(
        key: const Key('result_not_scored'),
        padding: const EdgeInsets.all(Gap.xl),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(
              icon: Icons.do_not_disturb_on_outlined,
              color: context.tokens.textSecondary,
              size: 52,
            ),
            const SizedBox(width: Gap.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.resultNotScored, style: context.text.titleLarge),
                  const SizedBox(height: Gap.sm),
                  Text(
                    result.exercise.isTimedHold
                        ? l10n.resultNotScoredBodyPlank
                        : l10n.resultNotScoredBody,
                    style: context.text.bodyMedium?.copyWith(
                      color: context.tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final color = context.tokens.scoreColor(result.score);
    return AppCard(
      padding: const EdgeInsets.all(Gap.xl),
      child: Row(
        children: [
          ScoreRing(
            score: result.score,
            size: 112,
            caption: l10n.resultScoreCaption,
          ),
          const SizedBox(width: Gap.xl),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Pill(label: scoreLabel(l10n, result.score), color: color),
                const SizedBox(height: Gap.md),
                Text(
                  result.issueCodes.isEmpty
                      ? l10n.resultSummaryClean
                      : l10n.resultSummaryIssues(result.issueCodes.length),
                  style: context.text.bodyMedium?.copyWith(
                    color: context.tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Notes on recording quality; the result is still shown.
class _WarningsCard extends StatelessWidget {
  final List<String> warnings;

  const _WarningsCard({required this.warnings});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const Key('result_warnings'),
      child: Column(
        children: [
          for (final (i, warning) in warnings.indexed) ...[
            if (i > 0) const Divider(height: Gap.xl),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconBadge(
                  icon: Icons.videocam_outlined,
                  color: context.tokens.info,
                  size: 36,
                ),
                const SizedBox(width: Gap.md),
                Expanded(child: Text(warning, style: context.text.bodyMedium)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _IssueCard extends StatelessWidget {
  final FormIssue issue;

  /// Reps (1-based) where the issue was seen; empty when unknown.
  final List<int> reps;

  /// The reps still counted; the card says the rep is valid but the form
  /// was off.
  final bool formNote;

  /// Plays the moment in the replay; null when it cannot be shown.
  final VoidCallback? onWatch;

  const _IssueCard({
    required this.issue,
    this.reps = const [],
    this.formNote = false,
    this.onWatch,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onWatch,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(
            icon: Icons.priority_high_rounded,
            color: context.tokens.warning,
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(issue.title, style: context.text.titleSmall),
                if (reps.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${context.l10n.resultReps}: ${reps.join(', ')}',
                    key: const Key('issue_reps'),
                    style: context.text.bodySmall?.copyWith(
                      color: context.tokens.warning,
                    ),
                  ),
                ],
                if (formNote) ...[
                  const SizedBox(height: 2),
                  Text(
                    context.l10n.issueFormNote,
                    key: const Key('issue_form_note'),
                    style: context.text.bodySmall?.copyWith(
                      color: context.tokens.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: Gap.xs),
                Text(
                  issue.fix,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (onWatch != null) ...[
            const SizedBox(width: Gap.sm),
            Icon(
              Icons.play_circle_outline_rounded,
              key: const Key('issue_watch'),
              color: context.colors.primary,
              semanticLabel: context.l10n.replayWatch,
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final String help;

  const _MetricRow({
    required this.label,
    required this.value,
    required this.help,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: context.text.titleSmall),
              const SizedBox(height: 2),
              Text(help, style: context.text.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: Gap.md),
        Text(value, style: context.text.headlineSmall),
      ],
    );
  }
}
