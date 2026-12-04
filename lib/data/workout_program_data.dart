import '../models/workout_plan_model.dart';
import 'exercise_catalog.dart';

/// Default program at beginner volume: three workouts a week, made only of
/// exercises the app can analyze. The user picks the weekday of each one
/// (Monday, Wednesday and Friday by default) and the level scales it.
final List<ProgramWorkout> programWorkouts = [
  ProgramWorkout(
    number: 1,
    defaultWeekday: DateTime.monday,
    focus: (l10n) => l10n.focusLowerBody,
    exercises: [
      WorkoutExercise(
        exercise: ExerciseId.squat,
        sets: 3,
        reps: 12,
        note: (l10n) => l10n.noteKneesOverToes,
      ),
      WorkoutExercise(
        exercise: ExerciseId.lunge,
        sets: 3,
        reps: 10,
        note: (l10n) => l10n.noteTorsoUpright,
      ),
      WorkoutExercise(
        exercise: ExerciseId.plank,
        sets: 3,
        seconds: 40,
        note: (l10n) => l10n.noteCoreBraced,
      ),
    ],
  ),
  ProgramWorkout(
    number: 2,
    defaultWeekday: DateTime.wednesday,
    focus: (l10n) => l10n.focusUpperBody,
    exercises: [
      WorkoutExercise(
        exercise: ExerciseId.pushUp,
        sets: 3,
        reps: 10,
        note: (l10n) => l10n.noteHipsShouldersLine,
      ),
      WorkoutExercise(
        exercise: ExerciseId.bicepsCurl,
        sets: 3,
        reps: 12,
        note: (l10n) => l10n.noteElbowsStill,
      ),
      WorkoutExercise(
        exercise: ExerciseId.plank,
        sets: 3,
        seconds: 30,
        note: (l10n) => l10n.noteCoreBraced,
      ),
    ],
  ),
  ProgramWorkout(
    number: 3,
    defaultWeekday: DateTime.friday,
    focus: (l10n) => l10n.focusFullBody,
    exercises: [
      WorkoutExercise(
        exercise: ExerciseId.squat,
        sets: 3,
        reps: 12,
        note: (l10n) => l10n.noteControlledDescent,
      ),
      WorkoutExercise(
        exercise: ExerciseId.pushUp,
        sets: 3,
        reps: 8,
        note: (l10n) => l10n.noteCoreStability,
      ),
      WorkoutExercise(
        exercise: ExerciseId.lunge,
        sets: 3,
        reps: 10,
        note: (l10n) => l10n.noteBalance,
      ),
      WorkoutExercise(
        exercise: ExerciseId.plank,
        sets: 3,
        seconds: 45,
        note: (l10n) => l10n.noteNoSag,
      ),
    ],
  ),
];

ProgramWorkout workoutNumber(int number) =>
    programWorkouts.firstWhere((w) => w.number == number);
