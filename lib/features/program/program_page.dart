import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app.dart';
import '../../core/state/selected_exercise_store.dart';
import '../../core/state/workout_program_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/exercise_catalog.dart';
import '../../data/workout_program_data.dart';
import '../../models/workout_plan_model.dart';
import '../../widgets/app_card.dart';
import '../../widgets/common.dart';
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
        final workouts = [...programWorkouts]
          ..sort(
            (a, b) => WorkoutProgramStore.weekdayOf(
              a.number,
            ).compareTo(WorkoutProgramStore.weekdayOf(b.number)),
          );
        return PageScaffold(
          title: l10n.programTitle,
          subtitle: l10n.programSubtitle,
          children: [
            _WeekSummary(),
            const SizedBox(height: Gap.md),
            _LevelCard(),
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

/// Beginner / intermediate / advanced: scales every set and rep.
class _LevelCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final level = WorkoutProgramStore.level;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.programLevelTitle, style: context.text.titleSmall),
          const SizedBox(height: Gap.sm),
          SegmentedButton<ProgramLevel>(
            key: const Key('program_level'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: ProgramLevel.beginner,
                label: Text(l10n.programLevelBeginner),
              ),
              ButtonSegment(
                value: ProgramLevel.intermediate,
                label: Text(l10n.programLevelIntermediate),
              ),
              ButtonSegment(
                value: ProgramLevel.advanced,
                label: Text(l10n.programLevelAdvanced),
              ),
            ],
            selected: {level},
            onSelectionChanged: (value) =>
                WorkoutProgramStore.setLevel(value.first),
          ),
          const SizedBox(height: Gap.sm),
          Text(l10n.programLevelHint, style: context.text.bodySmall),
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

  Future<void> _toggle(BuildContext context) async {
    final earned = await WorkoutProgramStore.toggle(workout.number);
    if (earned && context.mounted) await _showCongrats(context);
  }

  Future<void> _pickDay(BuildContext context, String Function(int) dayName) {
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final start = WorkoutProgramStore.weekStart(WorkoutProgramStore.now());
    String dayName(int weekday) => DateFormat.EEEE(
      locale,
    ).format(DateTime(start.year, start.month, start.day + weekday - 1));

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
                  onChanged: (_) => _toggle(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              key: Key('day_${workout.number}'),
              onPressed: () => _pickDay(context, dayName),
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
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ExerciseDetailPage(exercise: exercise),
        ),
      ),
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
                    '${item.volume(l10n, level: WorkoutProgramStore.level, streakWeeks: WorkoutProgramStore.stars)} · ${item.note(l10n)}',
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
                onPressed: () {
                  SelectedExerciseStore.select(exercise);
                  StartAnalysis.withCamera(context, exercise);
                },
              ),
          ],
        ),
      ),
    );
  }
}
