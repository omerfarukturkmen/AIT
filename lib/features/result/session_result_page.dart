import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/theme/app_theme.dart';
import '../../data/exercise_catalog.dart';
import '../../l10n/form_issues.dart';
import '../../models/analysis_result_model.dart';
import '../../models/session_summary.dart';
import '../../models/set_video.dart';
import '../../widgets/app_card.dart';
import '../../widgets/common.dart';
import '../../widgets/page_scaffold.dart';
import 'result_page.dart';

/// Several sets of one exercise: average score and totals on top, then one
/// card per set that opens that set's full result.
class SessionResultPage extends StatelessWidget {
  final ExerciseId exercise;
  final List<SetOutcome> outcomes;

  /// The uploaded videos in set order (set 1 first), for the skeleton
  /// replay; empty when they are not in memory.
  final List<SetVideo> videos;

  const SessionResultPage({
    super.key,
    required this.exercise,
    required this.outcomes,
    this.videos = const [],
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final summary = SessionSummary(
      outcomes.map((o) => o.result).whereType<AnalysisResult>(),
    );
    final sorted = [...outcomes]..sort((a, b) => a.index.compareTo(b.index));

    return Scaffold(
      appBar: AppBar(title: Text(exercise.title(l10n))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xxl),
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
                    l10n.sessionSetCount(outcomes.length),
                    style: context.text.bodySmall,
                  ),
                  const SizedBox(height: Gap.md),
                  _SummaryCard(exercise: exercise, summary: summary),
                  if (summary.formDropped) ...[
                    const SizedBox(height: Gap.md),
                    AppCard(
                      key: const Key('session_fatigue'),
                      child: Row(
                        children: [
                          IconBadge(
                            icon: Icons.trending_down_rounded,
                            color: context.tokens.warning,
                            size: 36,
                          ),
                          const SizedBox(width: Gap.md),
                          Expanded(
                            child: Text(
                              l10n.sessionFatigue,
                              style: context.text.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  SectionHeader(title: l10n.sessionSetsTitle),
                  for (final outcome in sorted) ...[
                    _SetCard(
                      outcome: outcome,
                      video:
                          outcome.index >= 1 && outcome.index <= videos.length
                          ? videos[outcome.index - 1]
                          : null,
                    ),
                    const SizedBox(height: Gap.md),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final ExerciseId exercise;
  final SessionSummary summary;

  const _SummaryCard({required this.exercise, required this.summary});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scored = summary.isScored;
    return AppCard(
      key: const Key('session_summary'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.sessionAverageScore, style: context.text.labelLarge),
          const SizedBox(height: Gap.xs),
          Text(
            scored ? '${summary.averageScore}' : l10n.resultNotScored,
            style: context.text.displaySmall?.copyWith(
              color: scored
                  ? context.tokens.scoreColor(summary.averageScore)
                  : context.tokens.textTertiary,
            ),
          ),
          const SizedBox(height: Gap.lg),
          Row(
            children: [
              Expanded(
                child: exercise.isTimedHold
                    ? StatTile(
                        label: l10n.sessionTotalHold,
                        value: l10n.unitSeconds(summary.totalHoldSeconds),
                        icon: Icons.hourglass_bottom_rounded,
                      )
                    : StatTile(
                        label: l10n.sessionTotalReps,
                        value: '${summary.totalReps}',
                        icon: Icons.repeat_rounded,
                      ),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: StatTile(
                  label: l10n.sessionSetsTitle,
                  value: '${summary.results.length}',
                  icon: Icons.layers_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SetCard extends StatelessWidget {
  final SetOutcome outcome;
  final SetVideo? video;

  const _SetCard({required this.outcome, this.video});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final result = outcome.result;
    final title = l10n.sessionSet(outcome.index);

    if (result == null) {
      return AppCard(
        key: Key('set_${outcome.index}'),
        child: Row(
          children: [
            IconBadge(
              icon: Icons.error_outline_rounded,
              color: context.tokens.danger,
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.text.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    outcome.error?.message(l10n) ?? l10n.sessionSetFailed,
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final volume = result.exercise.isTimedHold
        ? l10n.unitSeconds(result.holdSecondsRounded)
        : l10n.historyReps(result.repetitionCount);
    final topIssue = result.issueCodes.isEmpty
        ? l10n.issueNoneTitle
        : formIssue(l10n, result.issueCodes.first).title;
    final scored = result.isScored;

    return AppCard(
      key: Key('set_${outcome.index}'),
      onTap: () => Navigator.of(
        context,
      ).push(
        MaterialPageRoute(
          builder: (_) => ResultPage(result: result, video: video),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor:
                (scored
                        ? context.tokens.scoreColor(result.score)
                        : context.tokens.textTertiary)
                    .withValues(alpha: 0.15),
            child: Text(
              scored ? '${result.score}' : '–',
              style: context.text.titleMedium?.copyWith(
                color: scored
                    ? context.tokens.scoreColor(result.score)
                    : context.tokens.textTertiary,
              ),
            ),
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$title · $volume', style: context.text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  topIssue,
                  style: context.text.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: context.tokens.textTertiary),
        ],
      ),
    );
  }
}
