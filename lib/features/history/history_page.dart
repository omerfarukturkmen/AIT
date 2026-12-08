import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app.dart';
import '../../core/state/analysis_history_store.dart';
import '../../core/state/navigation_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/exercise_catalog.dart';
import '../../models/analysis_result_model.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/page_scaffold.dart';
import '../home/home_page.dart' show AnalysisListTile;
import '../result/result_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  ExerciseId? _filter;

  void _select(ExerciseId? exercise) => setState(() => _filter = exercise);

  void _startFirstAnalysis() {
    NavigationStore.go(AppTab.home);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  /// Light mode: the glass design of the other pages. The data, filter and
  /// states are the same as the dark page's below; the list is built lazily.
  Widget _buildGlass(BuildContext context) {
    final l10n = context.l10n;
    final supported = ExerciseId.values
        .where((e) => e.analysisSupported)
        .toList();

    return ValueListenableBuilder<HistoryStatus>(
      valueListenable: AnalysisHistoryStore.status,
      builder: (context, status, _) {
        return ValueListenableBuilder<List<AnalysisResult>>(
          valueListenable: AnalysisHistoryStore.results,
          builder: (context, results, _) {
            final filtered = _filter == null
                ? results
                : results.where((r) => r.exercise == _filter).toList();

            return GlassTabPage(
              title: l10n.historyTitle,
              subtitle: l10n.historySubtitle,
              onRefresh: AnalysisHistoryStore.refresh,
              children: [
                if (results.isNotEmpty) ...[
                  // Listens to the analyses itself: a filter change does not
                  // rebuild it. Always the totals of all analyses.
                  const _GlassHistoryStats(),
                  const SizedBox(height: Gap.lg),
                  _GlassFilters(
                    options: supported,
                    selected: _filter,
                    onSelected: _select,
                  ),
                  const SizedBox(height: Gap.lg),
                ],
                if (status == HistoryStatus.loading && results.isEmpty)
                  const _GlassLoading()
                else if (status == HistoryStatus.error && results.isEmpty)
                  GlassEmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: l10n.historyErrorTitle,
                    message:
                        AnalysisHistoryStore.lastError?.message(l10n) ??
                        l10n.errorUnknown,
                    actionLabel: l10n.commonRetry,
                    actionIcon: Icons.refresh_rounded,
                    onAction: AnalysisHistoryStore.refresh,
                  )
                else if (results.isEmpty)
                  GlassEmptyState(
                    icon: Icons.history_rounded,
                    title: l10n.homeEmptyTitle,
                    message: l10n.homeEmptyBody,
                    actionLabel: l10n.homeNewAnalysis,
                    actionIcon: Icons.videocam_rounded,
                    onAction: _startFirstAnalysis,
                  )
                else if (filtered.isEmpty)
                  GlassEmptyState(
                    key: const Key('history_no_match'),
                    icon: Icons.filter_alt_off_rounded,
                    title: l10n.historyNoMatch,
                    message: l10n.historyNoMatchBody,
                  ),
              ],
              slivers: [
                if (filtered.isNotEmpty)
                  SliverList.separated(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) =>
                        _GlassAnalysisCard(result: filtered[index]),
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: Gap.sm + 2),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!context.isDark) return _buildGlass(context);
    final l10n = context.l10n;
    final supported = ExerciseId.values.where((e) => e.analysisSupported);

    return ValueListenableBuilder<HistoryStatus>(
      valueListenable: AnalysisHistoryStore.status,
      builder: (context, status, _) {
        return ValueListenableBuilder<List<AnalysisResult>>(
          valueListenable: AnalysisHistoryStore.results,
          builder: (context, results, _) {
            final filtered = _filter == null
                ? results
                : results.where((r) => r.exercise == _filter).toList();

            return PageScaffold(
              title: l10n.historyTitle,
              subtitle: results.isEmpty
                  ? null
                  : l10n.historyCount(results.length),
              onRefresh: AnalysisHistoryStore.refresh,
              children: [
                if (results.isNotEmpty) ...[
                  Wrap(
                    spacing: Gap.sm,
                    children: [
                      ChoiceChip(
                        label: Text(l10n.historyAll),
                        selected: _filter == null,
                        onSelected: (_) => setState(() => _filter = null),
                      ),
                      for (final exercise in supported)
                        ChoiceChip(
                          label: Text(exercise.title(l10n)),
                          selected: _filter == exercise,
                          onSelected: (_) => setState(() => _filter = exercise),
                        ),
                    ],
                  ),
                  const SizedBox(height: Gap.lg),
                ],
                if (status == HistoryStatus.loading && results.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(Gap.xxl),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (status == HistoryStatus.error && results.isEmpty)
                  EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: l10n.historyErrorTitle,
                    message:
                        AnalysisHistoryStore.lastError?.message(l10n) ??
                        l10n.errorUnknown,
                    actionLabel: l10n.commonRetry,
                    onAction: AnalysisHistoryStore.refresh,
                  )
                else if (results.isEmpty)
                  EmptyState(
                    icon: Icons.history_rounded,
                    title: l10n.homeEmptyTitle,
                    message: l10n.homeEmptyBody,
                    actionLabel: l10n.homeNewAnalysis,
                    onAction: () {
                      NavigationStore.go(AppTab.home);
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                  )
                else if (filtered.isEmpty)
                  EmptyState(
                    icon: Icons.filter_alt_off_rounded,
                    title: l10n.historyNoMatch,
                    message: l10n.historyNoMatchBody,
                  )
                else
                  for (final result in filtered) ...[
                    AnalysisListTile(result: result),
                    const SizedBox(height: Gap.sm),
                  ],
              ],
            );
          },
        );
      },
    );
  }
}

/// Total, best and average score of all analyses on one smoked-glass card,
/// from the same store getters as the home and profile pages.
class _GlassHistoryStats extends StatelessWidget {
  const _GlassHistoryStats();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final r = BorderRadius.circular(GlassTone.radius);
    const divider = VerticalDivider(
      width: 1,
      thickness: 1,
      color: Color(0x33FFFFFF),
    );

    return ValueListenableBuilder<List<AnalysisResult>>(
      valueListenable: AnalysisHistoryStore.results,
      builder: (context, results, _) {
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: r,
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 28,
                offset: Offset(0, 14),
                spreadRadius: -10,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: r,
            // The only blur on the page; the list cards have none.
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: r,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0x8C3A3E46),
                      Color(0x73484C55),
                      Color(0x66585C65),
                    ],
                  ),
                  border: Border.all(color: const Color(0x59FFFFFF)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: Gap.lg),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _GlassStat(
                            valueKey: const Key('history_total'),
                            icon: Icons.trending_up_rounded,
                            value: '${results.length}',
                            label: l10n.historyStatTotal,
                          ),
                        ),
                        divider,
                        Expanded(
                          child: _GlassStat(
                            valueKey: const Key('history_best'),
                            icon: Icons.emoji_events_outlined,
                            value: '${AnalysisHistoryStore.bestScore}',
                            label: l10n.historyStatBest,
                          ),
                        ),
                        divider,
                        Expanded(
                          child: _GlassStat(
                            valueKey: const Key('history_average'),
                            icon: Icons.speed_rounded,
                            value: '${AnalysisHistoryStore.averageScore}',
                            label: l10n.historyStatAverage,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GlassStat extends StatelessWidget {
  final Key valueKey;
  final IconData icon;
  final String value;
  final String label;

  const _GlassStat({
    required this.valueKey,
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: AppTheme.lime),
          const SizedBox(height: Gap.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              key: valueKey,
              style: const TextStyle(
                fontSize: 30,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.3,
              color: Color(0xE6FFFFFF),
            ),
          ),
        ],
      ),
    );
  }
}

/// "All" and one capsule per exercise; they wrap onto a new line instead of
/// scrolling sideways.
class _GlassFilters extends StatelessWidget {
  final List<ExerciseId> options;
  final ExerciseId? selected;
  final ValueChanged<ExerciseId?> onSelected;

  const _GlassFilters({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      spacing: Gap.sm,
      runSpacing: Gap.sm,
      children: [
        _GlassFilterChip(
          key: const Key('filter_all'),
          label: l10n.historyAll,
          icon: Icons.grid_view_rounded,
          selected: selected == null,
          onTap: () => onSelected(null),
        ),
        for (final exercise in options)
          _GlassFilterChip(
            key: Key('filter_${exercise.name}'),
            label: exercise.title(l10n),
            icon: exercise.icon,
            selected: selected == exercise,
            onTap: () => onSelected(exercise),
          ),
      ],
    );
  }
}

class _GlassFilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _GlassFilterChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  static const _selectedFill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF3FFB8), Color(0xFFDDF75A)],
  );

  @override
  Widget build(BuildContext context) {
    const shape = StadiumBorder();
    return Semantics(
      button: true,
      selected: selected,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: StadiumBorder(
            side: BorderSide(
              color: selected
                  ? AppTheme.lime.withValues(alpha: 0.9)
                  : GlassTone.glassEdge,
            ),
          ),
          gradient: selected ? _selectedFill : GlassTone.softFill,
          shadows: [
            BoxShadow(
              color: selected
                  ? AppTheme.lime.withValues(alpha: 0.35)
                  : const Color(0x14000000),
              blurRadius: 14,
              offset: const Offset(0, 5),
              spreadRadius: -6,
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            customBorder: shape,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 42),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Gap.md + 2,
                  vertical: Gap.sm,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      selected ? Icons.check_rounded : icon,
                      size: 18,
                      color: GlassTone.ink,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: selected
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
    );
  }
}

/// One analysis: exercise, date and time, reps or hold time, and the form
/// score in its level's color. Opens the result page like the dark list.
class _GlassAnalysisCard extends StatelessWidget {
  final AnalysisResult result;

  const _GlassAnalysisCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final date = DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).add_Hm().format(result.createdAt);
    final detail = result.exercise.isTimedHold
        ? l10n.unitSeconds(result.holdSecondsRounded)
        : l10n.historyReps(result.repetitionCount);
    final scored = result.isScored;
    // Same thresholds and colors as the score everywhere else.
    final color = scored
        ? context.tokens.scoreColor(result.score)
        : GlassTone.muted;

    return FrostPanel(
      blur: false,
      padding: const EdgeInsets.all(Gap.md),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ResultPage(result: result))),
      child: Row(
        children: [
          GlassIconTile(
            icon: result.exercise.icon,
            color: AppTheme.limeDeep,
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        result.exercise.title(l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: GlassTone.ink,
                        ),
                      ),
                    ),
                    if (result.setIndex != null) ...[
                      const SizedBox(width: Gap.sm),
                      Pill(label: l10n.sessionSet(result.setIndex!)),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '$date · $detail',
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.35,
                    color: GlassTone.body,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Gap.sm),
          Semantics(
            label: scored
                ? '${l10n.resultScoreCaption} ${result.score}'
                : l10n.resultNotScored,
            excludeSemantics: true,
            child: Container(
              width: 56,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: color.withValues(alpha: 0.22)),
              ),
              child: Text(
                scored ? '${result.score}' : '–',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// While the first load runs: a frosted card with a spinner, about the
/// height of the content that replaces it.
class _GlassLoading extends StatelessWidget {
  const _GlassLoading();

  @override
  Widget build(BuildContext context) {
    return const FrostPanel(
      blur: false,
      padding: EdgeInsets.symmetric(vertical: Gap.xxl),
      child: Center(
        child: SizedBox(
          width: 30,
          height: 30,
          child: CircularProgressIndicator(
            key: Key('history_loading'),
            strokeWidth: 3,
            color: GlassTone.ink,
          ),
        ),
      ),
    );
  }
}
