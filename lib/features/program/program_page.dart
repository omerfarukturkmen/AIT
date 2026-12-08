import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app.dart';
import '../../core/state/navigation_store.dart';
import '../../core/state/selected_exercise_store.dart';
import '../../core/state/workout_program_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/exercise_catalog.dart';
import '../../data/workout_program_data.dart';
import '../../models/workout_plan_model.dart';
import '../../widgets/app_card.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/page_scaffold.dart';
import '../analysis/start_analysis.dart';
import '../exercise_detail/exercise_detail_page.dart';

/// Star color for the weekly streak.
const Color _starColor = Color(0xFFFFC23D);

class ProgramPage extends StatelessWidget {
  const ProgramPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<ProgramState>(
      valueListenable: WorkoutProgramStore.state,
      builder: (context, _, _) {
        final workouts = _workoutsByDay();
        // Light mode uses the glass look of the home page; dark mode keeps
        // the standard page.
        if (!context.isDark) return _GlassProgram(workouts: workouts);
        return PageScaffold(
          title: l10n.programTitle,
          subtitle: l10n.programSubtitle,
          children: [
            _WeekSummary(),
            SectionHeader(title: l10n.programWeekCalendar),
            _WeekStrip(),
            const SizedBox(height: Gap.lg),
            for (final workout in workouts) ...[
              _WorkoutCard(workout: workout),
              const SizedBox(height: Gap.md),
            ],
          ],
        );
      },
    );
  }
}

/// Workouts ordered by the weekday they are planned on.
List<ProgramWorkout> _workoutsByDay() => [...programWorkouts]
  ..sort(
    (a, b) => WorkoutProgramStore.weekdayOf(
      a.number,
    ).compareTo(WorkoutProgramStore.weekdayOf(b.number)),
  );

/// Full weekday name (Monday = 1) in the app's language.
String Function(int) _dayNamer(BuildContext context) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final start = WorkoutProgramStore.weekStart(WorkoutProgramStore.now());
  return (weekday) => DateFormat.EEEE(
    locale,
  ).format(DateTime(start.year, start.month, start.day + weekday - 1));
}

/// Marks a workout done or not done; congratulates when the week is full.
Future<void> _toggleWorkout(
  BuildContext context,
  ProgramWorkout workout,
) async {
  final earned = await WorkoutProgramStore.toggle(workout.number);
  if (earned && context.mounted) await _showCongrats(context);
}

/// Sheet to move a workout to another day of the week.
Future<void> _pickWorkoutDay(
  BuildContext context,
  ProgramWorkout workout,
  String Function(int) dayName,
) {
  final l10n = context.l10n;
  final current = WorkoutProgramStore.weekdayOf(workout.number);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.sm),
            child: Text(
              l10n.programDayHint,
              style: sheetContext.text.titleMedium,
            ),
          ),
          for (var day = 1; day <= 7; day++)
            ListTile(
              key: Key('pick_day_$day'),
              title: Text(dayName(day)),
              subtitle: switch (WorkoutProgramStore.workoutOn(day)) {
                final other? when other.number != workout.number => Text(
                  l10n.programWorkoutTitle(other.number),
                ),
                _ => null,
              },
              trailing: day == current
                  ? Icon(
                      Icons.check_rounded,
                      color: sheetContext.colors.primary,
                    )
                  : null,
              onTap: () {
                WorkoutProgramStore.setWeekday(workout.number, day);
                Navigator.of(sheetContext).pop();
              },
            ),
        ],
      ),
    ),
  );
}

/// Starts a recording for an exercise of the program.
void _recordExercise(BuildContext context, ExerciseId exercise) {
  SelectedExerciseStore.select(exercise);
  StartAnalysis.withCamera(context, exercise);
}

void _openExercise(BuildContext context, ExerciseId exercise) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => ExerciseDetailPage(exercise: exercise)),
  );
}

/// This week's progress and the star streak.
class _WeekSummary extends StatelessWidget {
  const _WeekSummary();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final done = WorkoutProgramStore.completedThisWeek();
    final total = WorkoutProgramStore.workoutsPerWeek;
    final stars = WorkoutProgramStore.stars;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.programThisWeek,
                  style: context.text.titleMedium,
                ),
              ),
              Text(
                l10n.programDaysDone(done, total),
                style: context.text.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: Gap.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : (done / total).clamp(0, 1),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: Gap.lg),
          Row(
            key: const Key('program_stars'),
            children: [
              Icon(
                stars > 0 ? Icons.star_rounded : Icons.star_outline_rounded,
                color: stars > 0 ? _starColor : context.tokens.textTertiary,
                size: 28,
              ),
              const SizedBox(width: Gap.sm),
              Text(l10n.programStars(stars), style: context.text.titleSmall),
            ],
          ),
          const SizedBox(height: Gap.xs),
          Text(l10n.programStarsHint, style: context.text.bodySmall),
        ],
      ),
    );
  }
}

/// Monday-Sunday strip: today outlined, workout days numbered, done days
/// checked.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip();

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final shortDay = DateFormat.E(locale);
    final today = WorkoutProgramStore.now();
    final start = WorkoutProgramStore.weekStart(today);

    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: _DayCell(
              date: DateTime(start.year, start.month, start.day + i),
              label: shortDay.format(
                DateTime(start.year, start.month, start.day + i),
              ),
              isToday: i + 1 == today.weekday,
            ),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime date;
  final String label;
  final bool isToday;

  const _DayCell({
    required this.date,
    required this.label,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final workout = WorkoutProgramStore.workoutOn(date.weekday);
    final done =
        workout != null && WorkoutProgramStore.isCompleted(workout.number);
    final colors = context.colors;

    final Widget marker = workout == null
        ? Icon(
            Icons.remove_rounded,
            size: 16,
            color: context.tokens.textTertiary,
          )
        : done
        ? Icon(
            Icons.check_circle_rounded,
            size: 22,
            color: context.tokens.success,
          )
        : CircleAvatar(
            radius: 11,
            backgroundColor: colors.primary,
            child: Text(
              '${workout.number}',
              style: context.text.labelSmall?.copyWith(
                color: colors.onPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          );

    return Semantics(
      label: workout == null
          ? '$label, ${l10n.focusRest}'
          : '$label, ${l10n.programWorkoutTitle(workout.number)}',
      selected: isToday,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: Gap.sm),
        decoration: BoxDecoration(
          color: isToday ? colors.primary.withValues(alpha: 0.12) : null,
          borderRadius: BorderRadius.circular(Radii.sm),
          border: Border.all(
            color: isToday ? colors.primary : context.tokens.border,
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: context.text.labelSmall,
              maxLines: 1,
              overflow: TextOverflow.clip,
            ),
            Text('${date.day}', style: context.text.titleSmall),
            const SizedBox(height: 4),
            SizedBox(height: 22, child: Center(child: marker)),
          ],
        ),
      ),
    );
  }
}

class _WorkoutCard extends StatelessWidget {
  final ProgramWorkout workout;

  const _WorkoutCard({required this.workout});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dayName = _dayNamer(context);

    final weekday = WorkoutProgramStore.weekdayOf(workout.number);
    final isToday = weekday == WorkoutProgramStore.now().weekday;
    final completed = WorkoutProgramStore.isCompleted(workout.number);

    return AppCard(
      key: Key('workout_${workout.number}'),
      borderColor: isToday ? context.colors.primary : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: Gap.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.programWorkoutTitle(workout.number),
                          style: context.text.titleMedium,
                        ),
                        if (isToday)
                          Pill(
                            label: l10n.programToday,
                            color: context.colors.primary,
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(workout.focus(l10n), style: context.text.bodySmall),
                  ],
                ),
              ),
              Semantics(
                label: l10n.programMarkDone,
                child: Checkbox(
                  key: Key('done_${workout.number}'),
                  value: completed,
                  onChanged: (_) => _toggleWorkout(context, workout),
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: Key('day_${workout.number}'),
              onPressed: () => _pickWorkoutDay(context, workout, dayName),
              icon: const Icon(Icons.event_rounded, size: 18),
              label: Text(dayName(weekday)),
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          const SizedBox(height: Gap.sm),
          for (final item in workout.exercises) _ExerciseRow(item: item),
        ],
      ),
    );
  }
}

Future<void> _showCongrats(BuildContext context) {
  final l10n = context.l10n;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      key: const Key('program_congrats'),
      icon: const Icon(Icons.star_rounded, color: _starColor, size: 64),
      title: Text(l10n.programCongratsTitle, textAlign: TextAlign.center),
      content: Text(
        l10n.programCongratsBody(WorkoutProgramStore.stars),
        textAlign: TextAlign.center,
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(l10n.programCongratsAction),
        ),
      ],
    ),
  );
}

class _ExerciseRow extends StatelessWidget {
  final WorkoutExercise item;

  const _ExerciseRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final exercise = item.exercise;

    return InkWell(
      borderRadius: BorderRadius.circular(Radii.sm),
      onTap: () => _openExercise(context, exercise),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.sm),
        child: Row(
          children: [
            IconBadge(icon: exercise.icon, size: 36),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(exercise.title(l10n), style: context.text.titleSmall),
                  Text(
                    '${item.volume(l10n)} · ${item.note(l10n)}',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            if (exercise.analysisSupported)
              IconButton(
                tooltip: l10n.programAnalyze,
                icon: Icon(
                  Icons.videocam_outlined,
                  color: context.colors.primary,
                ),
                onPressed: () => _recordExercise(context, exercise),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Light mode: the home page's glass look (metal backdrop, frosted panels).
// ---------------------------------------------------------------------------

/// Light text on the dark top of the metal backdrop.
const Color _onMetal = Color(0xE6FFFFFF);

class _GlassProgram extends StatelessWidget {
  final List<ProgramWorkout> workouts;

  const _GlassProgram({required this.workouts});

  @override
  Widget build(BuildContext context) {
    // Not ModalRoute.canPop: an open drawer also makes that true.
    final route = ModalRoute.of(context);
    final canPop = route != null && !route.isFirst;
    final showBrandBar =
        !canPop &&
        MediaQuery.sizeOf(context).width < PageScaffold.wideBreakpoint;

    return Scaffold(
      backgroundColor: GlassTone.ground,
      body: MetalBackdrop(
        child: CustomScrollView(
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
                        maxWidth: GlassTone.maxWidth,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _GlassHeader(
                            showBrandBar: showBrandBar,
                            canPop: canPop,
                          ),
                          const SizedBox(height: Gap.lg),
                          // Not const: these read the program store and
                          // must rebuild with it.
                          _GlassWeekSummary(),
                          GlassSectionLabel(
                            context.l10n.programWeekCalendar,
                            color: _onMetal,
                          ),
                          _GlassWeekStrip(),
                          const SizedBox(height: Gap.lg),
                          for (final workout in workouts) ...[
                            _GlassWorkoutCard(workout: workout),
                            const SizedBox(height: Gap.md),
                          ],
                        ],
                      ),
                    ),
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

/// Logo and menu on the dark top of the backdrop, the lime dash, the title
/// and the subtitle, as on the home page.
class _GlassHeader extends StatelessWidget {
  final bool showBrandBar;
  final bool canPop;

  const _GlassHeader({required this.showBrandBar, required this.canPop});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Dark theme on the antracite top: white AIT, lime COACH, white icons.
    return Theme(
      data: AppTheme.dark(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showBrandBar) ...[
            Row(
              children: [
                const BrandMark(size: 30),
                const SizedBox(width: Gap.sm),
                const Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wordmark(size: 20),
                  ),
                ),
                if (NavigationStore.hasMenu) const MenuButton(),
              ],
            ),
            const SizedBox(height: Gap.lg),
          ],
          if (canPop)
            const Padding(
              padding: EdgeInsets.only(bottom: Gap.sm),
              child: BackButton(),
            ),
          Container(
            width: 22,
            height: 3,
            decoration: BoxDecoration(
              color: AppTheme.lime,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: Gap.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.programTitle,
                        style: context.text.headlineMedium?.copyWith(
                          fontSize: 30,
                          height: 1.08,
                          color: Colors.white,
                          shadows: const [
                            Shadow(color: Color(0x40000000), blurRadius: 12),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.programSubtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: Color(0xDDFFFFFF),
                      ),
                    ),
                  ],
                ),
              ),
              // Wide screens have no brand bar: the menu sits by the title.
              if (!canPop && !showBrandBar && NavigationStore.hasMenu)
                const MenuButton(),
            ],
          ),
        ],
      ),
    );
  }
}

/// This week's progress and the star streak on a frosted panel.
class _GlassWeekSummary extends StatelessWidget {
  const _GlassWeekSummary();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final done = WorkoutProgramStore.completedThisWeek();
    final total = WorkoutProgramStore.workoutsPerWeek;
    final stars = WorkoutProgramStore.stars;
    final progress = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);

    return FrostPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.programThisWeek,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: GlassTone.ink,
                  ),
                ),
              ),
              const SizedBox(width: Gap.sm),
              Text(
                l10n.programDaysDone(done, total),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: GlassTone.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.md),
          _GlassProgressBar(value: progress),
          const SizedBox(height: Gap.lg),
          Row(
            key: const Key('program_stars'),
            children: [
              Icon(
                stars > 0 ? Icons.star_rounded : Icons.star_outline_rounded,
                color: stars > 0 ? _starColor : GlassTone.ink,
                size: 28,
              ),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: Text(
                  l10n.programStars(stars),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: GlassTone.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.xs),
          Text(
            l10n.programStarsHint,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: GlassTone.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Glass track with a black-metal fill and a lime edge.
class _GlassProgressBar extends StatelessWidget {
  final double value;

  const _GlassProgressBar({required this.value});

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(5);
    return Semantics(
      value: '${(value * 100).round()}%',
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          borderRadius: r,
          color: const Color(0xB3FFFFFF),
          border: Border.all(color: GlassTone.glassEdge),
        ),
        child: value <= 0
            ? null
            : Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor: value,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: r,
                      gradient: GlassTone.blackMetal,
                      border: Border.all(color: AppTheme.lime),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Monday-Sunday strip of glass tiles; today is a dark tile with a lime
/// edge. Workout days show their number, done days a check.
class _GlassWeekStrip extends StatelessWidget {
  const _GlassWeekStrip();

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final shortDay = DateFormat.E(locale);
    final today = WorkoutProgramStore.now();
    final start = WorkoutProgramStore.weekStart(today);

    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.5),
              child: _GlassDayCell(
                date: DateTime(start.year, start.month, start.day + i),
                label: shortDay.format(
                  DateTime(start.year, start.month, start.day + i),
                ),
                isToday: i + 1 == today.weekday,
              ),
            ),
          ),
      ],
    );
  }
}

class _GlassDayCell extends StatelessWidget {
  final DateTime date;
  final String label;
  final bool isToday;

  const _GlassDayCell({
    required this.date,
    required this.label,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final workout = WorkoutProgramStore.workoutOn(date.weekday);
    final done =
        workout != null && WorkoutProgramStore.isCompleted(workout.number);
    final ink = isToday ? Colors.white : GlassTone.ink;
    final soft = isToday ? const Color(0xB3FFFFFF) : GlassTone.muted;

    final Widget marker = workout == null
        ? Icon(Icons.remove_rounded, size: 16, color: soft)
        : done
        ? Icon(
            Icons.check_circle_rounded,
            size: 22,
            color: isToday ? AppTheme.lime : AppTheme.limeDeep,
          )
        : Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isToday ? AppTheme.lime : GlassTone.ink,
            ),
            child: Text(
              '${workout.number}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: isToday ? GlassTone.ink : AppTheme.lime,
              ),
            ),
          );

    return Semantics(
      label: workout == null
          ? '$label, ${l10n.focusRest}'
          : '$label, ${l10n.programWorkoutTitle(workout.number)}',
      selected: isToday,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: isToday ? GlassTone.selectedFill : GlassTone.softFill,
          border: Border.all(
            color: isToday ? AppTheme.lime : GlassTone.glassEdge,
            width: isToday ? 1.6 : 1,
          ),
          boxShadow: isToday
              ? [
                  BoxShadow(
                    color: AppTheme.lime.withValues(alpha: 0.35),
                    blurRadius: 12,
                    spreadRadius: -3,
                  ),
                ]
              : const [
                  BoxShadow(
                    color: Color(0x1A000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                    spreadRadius: -4,
                  ),
                ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Gap.sm),
          child: ExcludeSemantics(
            child: Column(
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  softWrap: false,
                  style: TextStyle(fontSize: 11.5, color: soft),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${date.day}',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(height: 22, child: Center(child: marker)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassWorkoutCard extends StatelessWidget {
  final ProgramWorkout workout;

  const _GlassWorkoutCard({required this.workout});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dayName = _dayNamer(context);
    final weekday = WorkoutProgramStore.weekdayOf(workout.number);
    final isToday = weekday == WorkoutProgramStore.now().weekday;
    final completed = WorkoutProgramStore.isCompleted(workout.number);

    return FrostPanel(
      key: Key('workout_${workout.number}'),
      borderColor: isToday ? AppTheme.lime : GlassTone.glassEdge,
      borderWidth: isToday ? 1.6 : 1,
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.sm, Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: Gap.sm,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.programWorkoutTitle(workout.number),
                          style: const TextStyle(
                            fontSize: 22,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            color: GlassTone.ink,
                          ),
                        ),
                        if (isToday) const _GlassTodayPill(),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      workout.focus(l10n),
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: GlassTone.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: l10n.programMarkDone,
                child: Checkbox(
                  key: Key('done_${workout.number}'),
                  value: completed,
                  onChanged: (_) => _toggleWorkout(context, workout),
                  activeColor: GlassTone.ink,
                  checkColor: AppTheme.lime,
                  side: const BorderSide(color: GlassTone.ink, width: 1.6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _GlassDayButton(
              key: Key('day_${workout.number}'),
              label: dayName(weekday),
              onPressed: () => _pickWorkoutDay(context, workout, dayName),
            ),
          ),
          const SizedBox(height: Gap.sm),
          for (final item in workout.exercises) _GlassExerciseRow(item: item),
        ],
      ),
    );
  }
}

class _GlassTodayPill extends StatelessWidget {
  const _GlassTodayPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: GlassTone.limeWash,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.lime.withValues(alpha: 0.7)),
      ),
      child: Text(
        context.l10n.programToday,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppTheme.limeDeep,
        ),
      ),
    );
  }
}

/// Frosted button with the workout's day; opens the day picker.
class _GlassDayButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _GlassDayButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        gradient: GlassTone.softFill,
        shadows: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 12,
            offset: Offset(0, 6),
            spreadRadius: -6,
          ),
        ],
      ),
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.event_rounded, size: 18),
        label: Text(
          label,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: GlassTone.ink,
          backgroundColor: Colors.transparent,
          side: const BorderSide(color: GlassTone.glassEdge),
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}

/// Exercise with a glass icon tile, its sets and cue, and a camera button.
class _GlassExerciseRow extends StatelessWidget {
  final WorkoutExercise item;

  const _GlassExerciseRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final exercise = item.exercise;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _openExercise(context, exercise),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: GlassTone.softFill,
                border: Border.all(color: GlassTone.glassEdge),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1A000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                    spreadRadius: -4,
                  ),
                ],
              ),
              child: Icon(exercise.icon, size: 22, color: AppTheme.limeDeep),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.title(l10n),
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: GlassTone.ink,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    '${item.volume(l10n)} · ${item.note(l10n)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.3,
                      color: GlassTone.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (exercise.analysisSupported)
              IconButton(
                tooltip: l10n.programAnalyze,
                icon: const Icon(
                  Icons.videocam_outlined,
                  color: GlassTone.ink,
                  size: 26,
                ),
                onPressed: () => _recordExercise(context, exercise),
              ),
          ],
        ),
      ),
    );
  }
}
