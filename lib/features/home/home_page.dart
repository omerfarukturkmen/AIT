import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app.dart';
import '../../core/state/analysis_history_store.dart';
import '../../core/state/auth_store.dart';
import '../../core/state/navigation_store.dart';
import '../../core/state/selected_exercise_store.dart';
import '../../core/state/workout_program_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/exercise_catalog.dart';
import '../../data/workout_program_data.dart';
import '../../models/workout_plan_model.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/form_issues.dart';
import '../../models/analysis_result_model.dart';
import '../../models/auth_session_model.dart';
import '../../widgets/app_card.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/page_scaffold.dart';
import '../analysis/start_analysis.dart';
import '../auth/verify_email_sheet.dart';
import '../exercise_detail/exercise_detail_page.dart';
import '../navigation/app_menu.dart';
import '../profile/achievements.dart';
import '../result/result_page.dart';

part 'home_light.dart';

/// "Good morning" 05-11, "Hi" 12-17, "Good evening" 18-04.
String timeOfDayGreeting(AppLocalizations l10n, String name, int hour) {
  if (hour >= 5 && hour < 12) return l10n.homeGreetingMorning(name);
  if (hour >= 18 || hour < 5) return l10n.homeGreetingEvening(name);
  return l10n.homeGreeting(name);
}

/// Days in a row, ending today (or yesterday if nothing yet today), with at
/// least one analysis.
int analysisDayStreak(List<AnalysisResult> results, DateTime now) {
  final days = {
    for (final r in results)
      DateTime(r.createdAt.year, r.createdAt.month, r.createdAt.day),
  };
  var cursor = DateTime(now.year, now.month, now.day);
  if (!days.contains(cursor)) {
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  var count = 0;
  while (days.contains(cursor)) {
    count++;
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  return count;
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.isDark) return const _LightHome();
    final l10n = context.l10n;
    final showBrandBar =
        MediaQuery.sizeOf(context).width < PageScaffold.wideBreakpoint;

    return ValueListenableBuilder<AuthSession?>(
      valueListenable: AuthStore.session,
      builder: (context, session, _) {
        final user = session?.user;
        final greeting = user == null
            ? l10n.homeTitle
            : timeOfDayGreeting(l10n, user.firstName, DateTime.now().hour);

        final list = CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverSafeArea(
              bottom: false,
              sliver: SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.lg,
                  Gap.md,
                  Gap.lg,
                  Gap.xxl,
                ),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: PageScaffold.maxContentWidth,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              if (context.isDark)
                                const PositionedDirectional(
                                  top: -12,
                                  end: -Gap.lg,
                                  child: _HeroPicture(),
                                ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (showBrandBar) ...[
                                    const _HomeBrandBar(),
                                    const SizedBox(height: Gap.xl),
                                  ],
                                  _Greeting(title: greeting),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: Gap.lg),
                          const _NewAnalysisCard(),
                          const SizedBox(height: 14),
                          const _ExercisePicker(),
                          if (user != null && !user.emailVerified) ...[
                            const SizedBox(height: Gap.md),
                            const _VerifyEmailBanner(),
                          ],
                          const _Insights(),
                          const SizedBox(height: 14),
                          const _TodayPlan(),
                          const _LatestAnalysis(),
                          const SizedBox(height: 14),
                          const _WeekActivity(),
                          const SizedBox(height: 14),
                          const _Achievements(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );

        return Scaffold(
          body: Stack(
            children: [
              // Soft lime light in the top corner, behind the header.
              if (context.isDark)
                Positioned(
                  top: -160,
                  right: -140,
                  child: IgnorePointer(
                    child: Container(
                      width: 420,
                      height: 420,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppTheme.lime.withValues(alpha: 0.16),
                            AppTheme.lime.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              RefreshIndicator(
                onRefresh: AnalysisHistoryStore.refresh,
                child: list,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HomeBrandBar extends StatelessWidget {
  const _HomeBrandBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BrandMark(size: 40),
        const SizedBox(width: Gap.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FittedBox(fit: BoxFit.scaleDown, child: Wordmark(size: 22)),
              const SizedBox(height: 3),
              Text(
                context.l10n.brandTagline,
                style: context.text.labelSmall?.copyWith(letterSpacing: 0.2),
              ),
            ],
          ),
        ),
        if (NavigationStore.hasMenu)
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: context.tokens.border),
              color: context.colors.surface.withValues(alpha: 0.7),
            ),
            child: Stack(
              children: [
                IconButton(
                  key: const Key('open_menu'),
                  tooltip: context.l10n.menuOpen,
                  onPressed: NavigationStore.openMenu,
                  icon: const Icon(Icons.notifications_none_rounded),
                ),
                const PositionedDirectional(
                  top: 10,
                  end: 11,
                  child: SizedBox.square(
                    dimension: 7,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppTheme.lime,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Greeting extends StatelessWidget {
  final String title;

  const _Greeting({required this.title});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: context.text.headlineMedium?.copyWith(
                    fontSize: 30,
                    height: 1.1,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ),
            const SizedBox(width: Gap.sm),
            const ExcludeSemantics(
              child: Text('👋', style: TextStyle(fontSize: 24)),
            ),
          ],
        ),
        const SizedBox(height: Gap.xs),
        Text(
          l10n.homeTagline,
          style: context.text.bodyMedium?.copyWith(
            color: context.tokens.textSecondary,
          ),
        ),
        const SizedBox(height: Gap.md),
        ValueListenableBuilder<List<AnalysisResult>>(
          valueListenable: AnalysisHistoryStore.results,
          builder: (context, results, _) => ValueListenableBuilder(
            valueListenable: WorkoutProgramStore.state,
            builder: (context, _, _) {
              final streak = analysisDayStreak(results, DateTime.now());
              final goal =
                  WorkoutProgramStore.completedThisWeek() *
                  100 ~/
                  math.max(WorkoutProgramStore.workoutsPerWeek, 1);
              return Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.sm,
                children: [
                  if (streak > 0)
                    _OutlinePill(
                      icon: Icons.local_fire_department_rounded,
                      label: l10n.homeDayStreak(streak),
                    ),
                  _OutlinePill(
                    icon: Icons.track_changes_rounded,
                    label: l10n.homeWeeklyGoal(goal),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Athlete picture in the top corner, fading into the background on its
/// left and bottom edges (dark mode only).
class _HeroPicture extends StatelessWidget {
  const _HeroPicture();

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: SizedBox(
          width: 280,
          height: 200,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/home/athlete.png',
                fit: BoxFit.cover,
                alignment: Alignment.topLeft,
                filterQuality: FilterQuality.medium,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [bg, bg.withValues(alpha: 0)],
                    stops: const [0, 0.3],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [bg, bg.withValues(alpha: 0)],
                    stops: const [0, 0.3],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutlinePill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _OutlinePill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: context.isDark
            ? LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.08),
                  Colors.white.withValues(alpha: 0.03),
                ],
              )
            : null,
        color: context.isDark ? null : context.colors.surface,
        border: Border.all(color: context.accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: context.accent),
          const SizedBox(width: 6),
          Text(
            label,
            style: context.text.labelMedium?.copyWith(
              color: context.colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifyEmailBanner extends StatelessWidget {
  const _VerifyEmailBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.sm, Gap.sm),
      child: Row(
        children: [
          Icon(
            Icons.mark_email_unread_outlined,
            size: 20,
            color: context.tokens.warning,
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Text(l10n.homeVerifyEmail, style: context.text.bodySmall),
          ),
          TextButton(
            onPressed: () => VerifyEmailSheet.show(context),
            child: Text(l10n.verifyAction),
          ),
        ],
      ),
    );
  }
}

/// The main action: record (play button) or upload a video of the exercise
/// selected below.
class _NewAnalysisCard extends StatelessWidget {
  const _NewAnalysisCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    void record() => StartAnalysis.withCamera(
      context,
      SelectedExerciseStore.selectedExercise.value,
    );
    return GlowCard(
      highlight: true,
      onTap: record,
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.md, Gap.lg),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: context.accent, width: 1.4),
              color: context.accent.withValues(alpha: 0.08),
            ),
            child: Icon(Icons.videocam_outlined, color: context.accent),
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.homeNewAnalysis,
                  style: context.text.titleLarge?.copyWith(fontSize: 20),
                ),
                const SizedBox(height: 2),
                Text(l10n.homeNewAnalysisShort, style: context.text.bodySmall),
              ],
            ),
          ),
          IconButton(
            key: const Key('home_upload'),
            tooltip: l10n.homeUploadVideo,
            onPressed: () => StartAnalysis.fromGallery(
              context,
              SelectedExerciseStore.selectedExercise.value,
            ),
            icon: Icon(
              Icons.upload_rounded,
              color: context.tokens.textSecondary,
            ),
          ),
          const SizedBox(width: Gap.xs),
          GlowCircleButton(
            key: const Key('home_record'),
            icon: Icons.play_arrow_rounded,
            tooltip: l10n.homeRecordVideo,
            onPressed: record,
            size: 52,
            pulse: true,
          ),
        ],
      ),
    );
  }
}

/// Exercise choice for a new analysis, plus "More" for the full library.
/// All tiles share one row when there is room, otherwise three per row.
class _ExercisePicker extends StatelessWidget {
  const _ExercisePicker();

  static const double _spacing = 6;
  static const double _minTileWidth = 48;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final exercises = ExerciseId.values
        .where((e) => e.analysisSupported)
        .toList();
    return ValueListenableBuilder<ExerciseId>(
      valueListenable: SelectedExerciseStore.selectedExercise,
      builder: (context, selected, _) => LayoutBuilder(
        builder: (context, constraints) {
          final count = exercises.length + 1;
          final fitAll =
              count * _minTileWidth + (count - 1) * _spacing <=
              constraints.maxWidth;
          final columns = fitAll ? count : 3;
          final width =
              (constraints.maxWidth - (columns - 1) * _spacing) / columns;
          return Wrap(
            spacing: _spacing,
            runSpacing: _spacing,
            children: [
              for (final exercise in exercises)
                SizedBox(
                  width: width,
                  child: _ExerciseTile(
                    key: Key('pick_${exercise.name}'),
                    label: exercise.title(l10n),
                    icon: exercise.icon,
                    selected: exercise == selected,
                    onTap: () => SelectedExerciseStore.select(exercise),
                  ),
                ),
              SizedBox(
                width: width,
                child: _ExerciseTile(
                  key: const Key('pick_more'),
                  label: l10n.homeMoreExercises,
                  icon: Icons.add_rounded,
                  selected: false,
                  onTap: () => _showLibrary(context),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showLibrary(BuildContext context) {
    final l10n = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.lg),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.sm),
              child: Text(l10n.homeLibrary, style: context.text.titleLarge),
            ),
            for (final exercise in ExerciseId.values)
              ListTile(
                leading: IconBadge(icon: exercise.icon),
                title: Text(exercise.title(l10n)),
                subtitle: Text(
                  exercise.analysisSupported
                      ? l10n.homeAiAnalysis
                      : l10n.commonComingSoon,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ExerciseDetailPage(exercise: exercise),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ExerciseTile({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final foreground = selected
        ? AppTheme.ink
        : context.colors.onSurface.withValues(alpha: 0.9);
    final radius = BorderRadius.circular(16);
    return Semantics(
      button: true,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: selected
              ? Glow.limeFill
              : dark
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.07),
                    Colors.white.withValues(alpha: 0.02),
                  ],
                )
              : null,
          color: selected || dark ? null : context.colors.surface,
          border: Border.all(
            color: selected
                ? const Color(0xFFEFFF8A)
                : dark
                ? Colors.white.withValues(alpha: 0.08)
                : context.tokens.border,
          ),
          boxShadow: selected && dark
              ? [
                  BoxShadow(
                    color: AppTheme.lime.withValues(alpha: 0.45),
                    blurRadius: 20,
                    spreadRadius: -4,
                  ),
                ]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: RoundedRectangleBorder(borderRadius: radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 66),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 2,
                  vertical: Gap.sm,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 22, color: foreground),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelMedium?.copyWith(
                        fontSize: 11.5,
                        height: 1.15,
                        color: foreground,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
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

/// Icon and title at the top of a card, with an optional trailing widget.
class _CardTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;

  const _CardTitle({required this.icon, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: context.accent.withValues(alpha: 0.1),
            border: Border.all(color: context.accent.withValues(alpha: 0.22)),
          ),
          child: Icon(icon, size: 15, color: context.accent),
        ),
        const SizedBox(width: Gap.sm + 2),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: trailing == null ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.titleSmall?.copyWith(
                height: 1.2,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: Gap.sm),
          Flexible(child: trailing!),
        ],
      ],
    );
  }
}

class _LinkLabel extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _LinkLabel({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelMedium?.copyWith(
                  color: context.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.arrow_forward_rounded, size: 14, color: context.accent),
          ],
        ),
      ),
    );
  }
}

/// Score, metric bars, trend and the coach note, from the real history.
/// Without any analysis an empty state invites the first one.
class _Insights extends StatelessWidget {
  const _Insights();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<List<AnalysisResult>>(
      valueListenable: AnalysisHistoryStore.results,
      builder: (context, results, _) {
        final scored = results.where((r) => r.isScored).toList();
        if (scored.isEmpty) {
          return Padding(
            padding: const EdgeInsets.only(top: Gap.md),
            child: EmptyState(
              icon: Icons.insights_rounded,
              title: l10n.homeEmptyTitle,
              message: l10n.homeEmptyBody,
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: Gap.md),
            _PerformanceCard(scored: scored),
            const SizedBox(height: Gap.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final trend = _TrendCard(scored: scored);
                final coach = _CoachCard(scored: scored);
                if (constraints.maxWidth < 340) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      trend,
                      const SizedBox(height: Gap.md),
                      coach,
                    ],
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: trend),
                      const SizedBox(width: Gap.md),
                      Expanded(child: coach),
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _PerformanceCard extends StatelessWidget {
  final List<AnalysisResult> scored;

  const _PerformanceCard({required this.scored});

  /// A one-minute plank counts as full endurance.
  static const double _enduranceTargetSeconds = 60;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final average = AnalysisHistoryStore.averageScore;

    // Technique: sets without any form issue. Strength: reps that counted.
    // Endurance: the longest plank hold against one minute.
    final clean = scored.where((r) => r.issueCodes.isEmpty).length;
    final reps = scored.where((r) => !r.exercise.isTimedHold);
    final valid = reps.fold<int>(0, (s, r) => s + r.validReps);
    final total = reps.fold<int>(0, (s, r) => s + r.validReps + r.invalidReps);
    final holds = scored
        .where((r) => r.exercise.isTimedHold)
        .map((r) => r.holdSeconds ?? 0);
    final bestHold = holds.isEmpty ? null : holds.reduce(math.max);

    final metrics = [
      (Icons.bolt_rounded, l10n.homeMetricTechnique, clean / scored.length),
      if (total > 0)
        (Icons.fitness_center_rounded, l10n.homeMetricStrength, valid / total),
      if (bestHold != null)
        (
          Icons.favorite_border_rounded,
          l10n.homeMetricEndurance,
          bestHold / _enduranceTargetSeconds,
        ),
    ];

    return GlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  l10n.homePerformanceScore,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleSmall,
                ),
              ),
              const SizedBox(width: 4),
              Tooltip(
                message: l10n.homePerformanceInfo,
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: context.tokens.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.md),
          Row(
            children: [
              GlowScoreRing(
                score: average,
                size: 100,
                semanticsLabel: l10n.homeAverageScore,
              ),
              const SizedBox(width: Gap.md),
              Container(width: 1, height: 110, color: context.tokens.border),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  children: [
                    for (final (i, (icon, label, value))
                        in metrics.indexed) ...[
                      if (i > 0) const SizedBox(height: Gap.lg),
                      _MetricRow(icon: icon, label: label, value: value),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final double value;

  const _MetricRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final percent = (value.clamp(0.0, 1.0) * 100).round();
    return Semantics(
      label: '$label %$percent',
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(icon, size: 16, color: context.colors.onSurface),
          const SizedBox(width: 6),
          Expanded(
            flex: 5,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelMedium?.copyWith(
                fontSize: 11,
                color: context.colors.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(flex: 5, child: GlowBar(value: value)),
          const SizedBox(width: Gap.sm),
          SizedBox(
            width: 32,
            child: Text(
              '%$percent',
              textAlign: TextAlign.end,
              style: context.text.labelMedium?.copyWith(
                fontSize: 11,
                color: context.colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Weekly average score for the last five weeks with analyses (W1 oldest),
/// the latest week marked with a bubble; tap for the full progress page.
class _TrendCard extends StatelessWidget {
  final List<AnalysisResult> scored;

  const _TrendCard({required this.scored});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final byWeek = <DateTime, List<int>>{};
    for (final r in scored) {
      final d = r.createdAt;
      final monday = DateTime(d.year, d.month, d.day - (d.weekday - 1));
      (byWeek[monday] ??= []).add(r.score);
    }
    final weeks = byWeek.keys.toList()..sort();
    final recent = weeks.skip(math.max(0, weeks.length - 5)).toList();
    final values = [
      for (final w in recent)
        byWeek[w]!.reduce((a, b) => a + b) / byWeek[w]!.length,
    ];

    final color = context.accent;
    final low = math.max(
      0.0,
      ((values.reduce(math.min) - 5) / 10).floorToDouble() * 10,
    );
    final high = math.min(
      100.0,
      ((values.reduce(math.max) + 12) / 10).ceilToDouble() * 10,
    );
    final bar = LineChartBarData(
      spots: [for (final (i, v) in values.indexed) FlSpot(i.toDouble(), v)],
      isCurved: true,
      preventCurveOverShooting: true,
      barWidth: 2.4,
      color: color,
      shadow: context.isDark
          ? Shadow(color: AppTheme.lime.withValues(alpha: 0.6), blurRadius: 8)
          : const Shadow(color: Colors.transparent),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0)],
        ),
      ),
      dotData: FlDotData(
        getDotPainter: (spot, _, _, _) =>
            FlDotCirclePainter(radius: 3, color: color, strokeWidth: 0),
      ),
    );

    return GlowCard(
      key: const Key('quick_progress'),
      onTap: () => AppMenu.open(context, MenuPage.progress),
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, Gap.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(icon: Icons.bar_chart_rounded, title: l10n.homeTrend),
          const SizedBox(height: Gap.lg),
          SizedBox(
            height: 96,
            child: Semantics(
              label:
                  '${l10n.homeTrend}: ${values.map((v) => v.round()).join(', ')}',
              excludeSemantics: true,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: math.max(values.length - 1, 1).toDouble(),
                  minY: low,
                  maxY: high,
                  showingTooltipIndicators: [
                    ShowingTooltipIndicators([
                      LineBarSpot(bar, 0, bar.spots.last),
                    ]),
                  ],
                  lineTouchData: LineTouchData(
                    enabled: false,
                    getTouchedSpotIndicator: (_, indexes) => [
                      for (final _ in indexes)
                        const TouchedSpotIndicatorData(
                          FlLine(color: Colors.transparent),
                          FlDotData(show: false),
                        ),
                    ],
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => AppTheme.lime,
                      tooltipRoundedRadius: 6,
                      tooltipPadding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      tooltipMargin: 6,
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItems: (spots) => [
                        for (final s in spots)
                          LineTooltipItem(
                            '${s.y.round()}',
                            const TextStyle(
                              color: AppTheme.ink,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: 10,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: context.tokens.border, strokeWidth: 0.8),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        interval: 10,
                        getTitlesWidget: (v, meta) => Text(
                          v.round().toString(),
                          style: context.text.labelSmall?.copyWith(fontSize: 9),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 18,
                        interval: 1,
                        getTitlesWidget: (v, meta) => Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            l10n.homeWeekShort(v.round() + 1),
                            style: context.text.labelSmall?.copyWith(
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  lineBarsData: [bar],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A short note from the history: the latest score against the earlier
/// average for that exercise, and what to work on next.
class _CoachCard extends StatelessWidget {
  final List<AnalysisResult> scored;

  const _CoachCard({required this.scored});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final latest = scored.reduce(
      (a, b) => a.createdAt.isAfter(b.createdAt) ? a : b,
    );
    final name = latest.exercise.title(l10n);
    final previous = scored
        .where((r) => r != latest && r.exercise == latest.exercise)
        .toList();

    final String trend;
    if (previous.isEmpty) {
      trend = l10n.homeCoachFirst(name);
    } else {
      final avg =
          previous.fold<int>(0, (s, r) => s + r.score) / previous.length;
      final diff = (latest.score - avg).round();
      trend = diff > 0
          ? l10n.homeCoachUp(name, diff)
          : diff < 0
          ? l10n.homeCoachDown(name, -diff)
          : l10n.homeCoachSame(name);
    }

    final codes = latest.issueCodes.map(canonicalIssueCode).toList();
    String focus;
    if (codes.isEmpty) {
      focus = l10n.homeCoachClean;
    } else {
      final counts = <String, int>{};
      for (final c in codes) {
        counts[c] = (counts[c] ?? 0) + 1;
      }
      final top = counts.entries
          .reduce((a, b) => b.value > a.value ? b : a)
          .key;
      focus = l10n.homeCoachFocus(formIssue(l10n, top).fix);
    }

    return GlowCard(
      padding: const EdgeInsets.all(Gap.md),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ResultPage(result: latest))),
      child: Stack(
        children: [
          if (context.isDark)
            PositionedDirectional(
              end: -6,
              top: 34,
              child: ExcludeSemantics(
                child: Opacity(
                  opacity: 0.9,
                  child: Image.asset(
                    'assets/home/coach.png',
                    width: 64,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CardTitle(
                icon: Icons.auto_awesome_rounded,
                title: l10n.homeCoachTitle,
              ),
              const SizedBox(height: Gap.sm),
              Padding(
                padding: EdgeInsetsDirectional.only(
                  end: context.isDark ? 58 : 0,
                ),
                child: Text(
                  '$trend $focus',
                  maxLines: 10,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(
                    fontSize: 11.5,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Today's workout from the program, or a rest day.
class _TodayPlan extends StatelessWidget {
  const _TodayPlan();

  /// Rough length: about 3 s per rep (or the hold) and a minute of rest
  /// after each set.
  static int _minutes(ProgramWorkout workout) {
    var seconds = 0;
    for (final e in workout.exercises) {
      final work = e.seconds ?? (e.reps ?? 10) * 3;
      seconds += e.sets * (work + 60);
    }
    return math.max(5, (seconds / 60 / 5).round() * 5);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ProgramState>(
      valueListenable: WorkoutProgramStore.state,
      builder: (context, _, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final l10n = context.l10n;
    final workout = WorkoutProgramStore.workoutOn(
      WorkoutProgramStore.now().weekday,
    );
    final isRest = workout == null;
    final done = !isRest && WorkoutProgramStore.isCompleted(workout.number);
    void openProgram() => NavigationStore.go(AppTab.program);

    Widget meta(IconData icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: context.tokens.textSecondary),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelSmall?.copyWith(
              color: context.tokens.textSecondary,
            ),
          ),
        ),
      ],
    );

    return GlowCard(
      onTap: openProgram,
      padding: const EdgeInsets.all(Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            icon: Icons.calendar_today_rounded,
            title: l10n.homeToday,
            trailing: _LinkLabel(
              label: l10n.homeProgramAll,
              onTap: openProgram,
            ),
          ),
          const SizedBox(height: Gap.md),
          Row(
            children: [
              _Thumb(
                asset: isRest ? null : 'assets/home/workout.png',
                icon: Icons.spa_outlined,
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRest
                          ? l10n.focusRest
                          : '${workout.focus(l10n)} · ${l10n.programWorkoutTitle(workout.number)}',
                      style: context.text.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    if (isRest)
                      Text(
                        l10n.programRestDayBody,
                        style: context.text.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      )
                    else
                      Wrap(
                        spacing: Gap.md,
                        runSpacing: 4,
                        children: [
                          meta(
                            Icons.schedule_rounded,
                            l10n.homeMinutes(_minutes(workout)),
                          ),
                          meta(
                            Icons.signal_cellular_alt_rounded,
                            l10n.homeLevelBeginner,
                          ),
                          meta(
                            Icons.fitness_center_rounded,
                            l10n.homeExerciseCount(workout.exercises.length),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              if (!isRest) ...[
                const SizedBox(width: Gap.sm),
                done
                    ? Icon(
                        Icons.check_circle_rounded,
                        size: 40,
                        color: context.accent,
                      )
                    : GlowCircleButton(
                        icon: Icons.play_arrow_rounded,
                        tooltip: l10n.homeProgramAll,
                        size: 44,
                        onPressed: openProgram,
                      ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Video-style thumbnail: a picture from the design, or a tinted tile with
/// an icon.
class _Thumb extends StatelessWidget {
  final String? asset;
  final IconData icon;

  const _Thumb({this.asset, required this.icon});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(Radii.md);
    if (asset != null) {
      return ExcludeSemantics(
        child: Container(
          width: 96,
          height: 60,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: context.tokens.border),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Image.asset(
              asset!,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      );
    }
    return Container(
      width: 96,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            context.accent.withValues(alpha: 0.22),
            context.isDark ? const Color(0xFF0E0F0D) : context.colors.surface,
          ],
        ),
        border: Border.all(color: context.tokens.border),
      ),
      child: Icon(icon, size: 30, color: context.accent),
    );
  }
}

class _LatestAnalysis extends StatelessWidget {
  const _LatestAnalysis();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<List<AnalysisResult>>(
      valueListenable: AnalysisHistoryStore.results,
      builder: (context, results, _) {
        if (results.isEmpty) return const SizedBox.shrink();
        final result = results.first;
        final date = DateFormat.yMMMd(
          Localizations.localeOf(context).toLanguageTag(),
        ).format(result.createdAt);
        final amount = result.exercise.isTimedHold
            ? l10n.unitSeconds(result.holdSecondsRounded)
            : l10n.historyReps(result.repetitionCount);
        return Padding(
          padding: const EdgeInsets.only(top: Gap.md),
          child: GlowCard(
            padding: const EdgeInsets.all(Gap.md),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ResultPage(result: result)),
            ),
            child: Row(
              children: [
                _Thumb(
                  asset: 'assets/home/analysis.png',
                  icon: result.exercise.icon,
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.homeLatestTitle(result.exercise.title(l10n)),
                        style: context.text.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text('$date · $amount', style: context.text.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: Gap.sm),
                _ScoreBadge(result: result),
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.tokens.textTertiary,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  final AnalysisResult result;

  const _ScoreBadge({required this.result});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scored = result.isScored;
    return Semantics(
      label: scored
          ? '${l10n.resultScoreCaption} ${result.score}'
          : l10n.resultNotScored,
      excludeSemantics: true,
      child: Container(
        width: 52,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.accent.withValues(alpha: 0.6)),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              context.accent.withValues(alpha: 0.18),
              context.accent.withValues(alpha: 0.04),
            ],
          ),
          boxShadow: context.isDark
              ? [
                  BoxShadow(
                    color: AppTheme.lime.withValues(alpha: 0.18),
                    blurRadius: 14,
                  ),
                ]
              : null,
        ),
        child: Text(
          scored ? '${result.score}' : '–',
          style: context.text.headlineSmall?.copyWith(
            color: context.accent,
            fontSize: 22,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// Monday-Sunday of the current week: a check on days with an analysis or a
/// finished program workout, today outlined.
class _WeekActivity extends StatelessWidget {
  const _WeekActivity();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<AnalysisResult>>(
      valueListenable: AnalysisHistoryStore.results,
      builder: (context, results, _) => ValueListenableBuilder<ProgramState>(
        valueListenable: WorkoutProgramStore.state,
        builder: (context, _, _) => _build(context, results),
      ),
    );
  }

  Widget _build(BuildContext context, List<AnalysisResult> results) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final days = [for (var i = 0; i < 7; i++) monday.add(Duration(days: i))];

    DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);
    final analysisDays = {
      for (final r in results)
        if (!r.createdAt.isBefore(monday)) dayOf(r.createdAt),
    };
    final workoutDays = {
      for (final w in programWorkouts)
        if (WorkoutProgramStore.isCompleted(w.number))
          WorkoutProgramStore.weekdayOf(w.number),
    };
    final analysesThisWeek = results
        .where((r) => !r.createdAt.isBefore(monday))
        .length;

    return GlowCard(
      padding: const EdgeInsets.all(Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            icon: Icons.event_available_rounded,
            title: l10n.homeWeekActivity,
            trailing: Text(
              l10n.homeWeekActivityCount(
                analysesThisWeek,
                WorkoutProgramStore.completedThisWeek(),
                WorkoutProgramStore.workoutsPerWeek,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: context.text.labelSmall,
            ),
          ),
          const SizedBox(height: Gap.md),
          Row(
            children: [
              for (final day in days)
                Expanded(
                  child: _DayCell(
                    label: DateFormat.E(locale).format(day),
                    active:
                        analysisDays.contains(day) ||
                        workoutDays.contains(day.weekday),
                    isToday: day == today,
                    future: day.isAfter(today),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final String label;
  final bool active;
  final bool isToday;
  final bool future;

  const _DayCell({
    required this.label,
    required this.active,
    required this.isToday,
    required this.future,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.symmetric(vertical: Gap.sm),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isToday
              ? context.accent
              : context.isDark
              ? Colors.white.withValues(alpha: 0.07)
              : context.tokens.border,
          width: isToday ? 1.3 : 1,
        ),
        gradient: isToday
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  context.accent.withValues(alpha: 0.16),
                  context.accent.withValues(alpha: 0.02),
                ],
              )
            : null,
        boxShadow: isToday && context.isDark
            ? [
                BoxShadow(
                  color: AppTheme.lime.withValues(alpha: 0.2),
                  blurRadius: 12,
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: context.text.labelSmall?.copyWith(
              color: isToday ? context.accent : null,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: active ? Glow.limeFill : null,
              border: active
                  ? null
                  : Border.all(
                      color: context.tokens.textTertiary.withValues(
                        alpha: future ? 0.35 : 0.7,
                      ),
                    ),
              boxShadow: active && context.isDark
                  ? [
                      BoxShadow(
                        color: AppTheme.lime.withValues(alpha: 0.5),
                        blurRadius: 8,
                      ),
                    ]
                  : null,
            ),
            child: active
                ? const Icon(Icons.check_rounded, size: 14, color: AppTheme.ink)
                : null,
          ),
        ],
      ),
    );
  }
}

/// Four badges, earned ones first; "see all" opens the profile.
class _Achievements extends StatelessWidget {
  const _Achievements();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<List<AnalysisResult>>(
      valueListenable: AnalysisHistoryStore.results,
      builder: (context, results, _) {
        final items = achievementsFor(l10n, results)
          ..sort((a, b) => (b.unlocked ? 1 : 0) - (a.unlocked ? 1 : 0));
        return GlowCard(
          padding: const EdgeInsets.all(Gap.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CardTitle(
                icon: Icons.emoji_events_outlined,
                title: l10n.homeAchievementsTitle,
                trailing: _LinkLabel(
                  label: l10n.commonSeeAll,
                  onTap: () => NavigationStore.go(AppTab.profile),
                ),
              ),
              const SizedBox(height: Gap.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, a) in items.take(4).indexed) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: _AchievementTile(
                        icon: a.icon,
                        title: a.title,
                        description: a.description,
                        unlocked: a.unlocked,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AchievementTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool unlocked;

  const _AchievementTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.unlocked,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tint = unlocked ? context.accent : context.tokens.textTertiary;
    return Tooltip(
      message: description,
      child: Semantics(
        label:
            '$title, ${unlocked ? l10n.achievementUnlocked : l10n.achievementLocked}',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.md),
            border: Border.all(
              color: unlocked
                  ? context.accent.withValues(alpha: 0.45)
                  : context.tokens.border,
            ),
            color: unlocked ? context.accent.withValues(alpha: 0.05) : null,
          ),
          child: Column(
            children: [
              _HexBadge(
                icon: unlocked ? icon : Icons.lock_outline_rounded,
                color: tint,
                glow: unlocked && context.isDark,
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 26,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelMedium?.copyWith(
                    fontSize: 10.5,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: unlocked ? context.colors.onSurface : null,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                unlocked ? l10n.achievementUnlocked : l10n.achievementLocked,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelSmall?.copyWith(
                  fontSize: 9.5,
                  color: tint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hexagonal badge outline with an icon, as in the design.
class _HexBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool glow;

  const _HexBadge({required this.icon, required this.color, this.glow = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 44,
      child: CustomPaint(
        painter: _HexPainter(color: color, glow: glow),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}

class _HexPainter extends CustomPainter {
  final Color color;
  final bool glow;

  const _HexPainter({required this.color, required this.glow});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 2;
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final a = math.pi / 3 * i - math.pi / 2;
      final p = c + Offset(math.cos(a) * r, math.sin(a) * r);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.1));
    if (glow) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = color.withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _HexPainter old) =>
      old.color != color || old.glow != glow;
}

/// One analysis in a list: exercise, date, reps and score.
class AnalysisListTile extends StatelessWidget {
  final AnalysisResult result;

  const AnalysisListTile({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final date = DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).add_Hm().format(result.createdAt);
    final scored = result.isScored;
    final color = scored
        ? context.tokens.scoreColor(result.score)
        : context.tokens.textTertiary;

    return AppCard(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ResultPage(result: result))),
      child: Row(
        children: [
          IconBadge(icon: result.exercise.icon),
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
                        style: context.text.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (result.setIndex != null) ...[
                      const SizedBox(width: Gap.sm),
                      Pill(label: l10n.sessionSet(result.setIndex!)),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '$date · ${result.exercise.isTimedHold ? l10n.unitSeconds(result.holdSecondsRounded) : l10n.historyReps(result.repetitionCount)}',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
          Semantics(
            label: scored
                ? '${l10n.resultScoreCaption} ${result.score}'
                : l10n.resultNotScored,
            excludeSemantics: true,
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(Radii.md),
              ),
              child: Text(
                scored ? '${result.score}' : '–',
                style: context.text.titleMedium?.copyWith(color: color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
