import '../data/exercise_catalog.dart';
import '../l10n/app_localizations.dart';

typedef LocalizedText = String Function(AppLocalizations l10n);

/// How hard the program is. The data holds beginner volumes; the other
/// levels scale them.
enum ProgramLevel { beginner, intermediate, advanced }

/// Sets and reps (or seconds) one exercise asks for right now.
class Volume {
  final int sets;
  final int? reps;
  final int? seconds;

  const Volume({required this.sets, this.reps, this.seconds});
}

class WorkoutExercise {
  final ExerciseId exercise;
  final int sets;

  /// Either [reps] or [seconds] is set.
  final int? reps;
  final int? seconds;
  final LocalizedText note;

  const WorkoutExercise({
    required this.exercise,
    required this.sets,
    this.reps,
    this.seconds,
    required this.note,
  });

  /// Most weeks of streak that still add volume.
  static const int maxProgressWeeks = 5;

  /// Volume for [level], made a little harder for every week of the
  /// current star streak (+1 rep or +5 s per week, up to five weeks).
  Volume volumeFor(ProgramLevel level, {int streakWeeks = 0}) {
    final weeks = streakWeeks.clamp(0, maxProgressWeeks);
    final (setBonus, factor) = switch (level) {
      ProgramLevel.beginner => (0, 1.0),
      ProgramLevel.intermediate => (0, 1.3),
      ProgramLevel.advanced => (1, 1.6),
    };
    return Volume(
      sets: sets + setBonus,
      reps: reps == null ? null : (reps! * factor).round() + weeks,
      seconds: seconds == null
          ? null
          : ((seconds! * factor) / 5).round() * 5 + 5 * weeks,
    );
  }

  String volume(
    AppLocalizations l10n, {
    ProgramLevel level = ProgramLevel.beginner,
    int streakWeeks = 0,
  }) {
    final v = volumeFor(level, streakWeeks: streakWeeks);
    return v.seconds != null
        ? l10n.programSetsSeconds(v.sets, v.seconds!)
        : l10n.programSetsReps(v.sets, v.reps ?? 0);
  }
}

/// One workout of the program ("Workout 1", "Workout 2" ...). The user puts
/// each workout on a weekday; [defaultWeekday] is where it starts.
class ProgramWorkout {
  /// 1-based number shown as "Workout 1".
  final int number;
  final LocalizedText focus;
  final List<WorkoutExercise> exercises;

  /// ISO weekday: 1 = Monday ... 7 = Sunday.
  final int defaultWeekday;

  const ProgramWorkout({
    required this.number,
    required this.focus,
    required this.exercises,
    required this.defaultWeekday,
  });
}
