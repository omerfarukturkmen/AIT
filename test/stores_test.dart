import 'package:flutter_application_1/core/state/auth_store.dart';
import 'package:flutter_application_1/core/state/body_progress_store.dart';
import 'package:flutter_application_1/core/state/favorite_exercises_store.dart';
import 'package:flutter_application_1/core/state/workout_program_store.dart';
import 'package:flutter_application_1/data/exercise_catalog.dart';
import 'package:flutter_application_1/data/workout_program_data.dart';
import 'package:flutter_application_1/features/profile/achievements.dart';
import 'package:flutter_application_1/models/auth_session_model.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/models/body_progress_model.dart';
import 'package:flutter_application_1/models/workout_plan_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    signInForTest();
  });
  tearDown(() => AuthStore.session.value = null);

  test(
    'body data persists per user and is not shared between accounts',
    () async {
      await BodyProgressStore.addWeight(72, date: DateTime(2026, 9, 1));
      await BodyProgressStore.addWeight(70, date: DateTime(2026, 10, 1));
      await BodyProgressStore.setProfile(heightCm: 170, targetWeightKg: 66);

      BodyProgressStore.clear();
      await BodyProgressStore.load();
      expect(BodyProgressStore.progress.value.currentWeight, 70);

      AuthStore.session.value = const AuthSession(
        accessToken: 't2',
        user: AuthUser(id: 99, email: 'b@example.com', fullName: 'Başka Kişi'),
      );
      await BodyProgressStore.load();
      expect(BodyProgressStore.progress.value.hasData, isFalse);
    },
  );

  test('body progress math', () {
    final body = BodyProgress(
      heightCm: 170,
      targetWeightKg: 66,
      weights: [
        WeightEntry(date: DateTime(2026, 9, 1), kg: 72),
        WeightEntry(date: DateTime(2026, 10, 1), kg: 69),
      ],
    );
    expect(body.weightChange, -3);
    expect(body.goalProgress, closeTo(0.5, 0.001));
    expect(body.bmi, closeTo(23.9, 0.05));
    expect(BodyProgress.empty.bmi, isNull);
    expect(BodyProgress.empty.goalProgress, isNull);
  });

  test('body fat is estimated by sex and age; BMI itself is not', () {
    final now = DateTime(2026, 10, 30);
    final base = BodyProgress(
      heightCm: 170,
      birthYear: 1996,
      weights: [WeightEntry(date: DateTime(2026, 10, 1), kg: 69)],
    );
    final female = base.copyWith(sex: Sex.female);
    final male = base.copyWith(sex: Sex.male);

    expect(female.bmi, male.bmi);
    expect(base.bodyFatPercent(now), isNull); // sex unknown
    // Deurenberg: 1.2 * BMI + 0.23 * age - 10.8 * male - 5.4
    expect(female.bodyFatPercent(now), closeTo(30.15, 0.01));
    expect(male.bodyFatPercent(now), closeTo(19.35, 0.01));
    expect(
      BodyProgress(
        heightCm: 170,
        sex: Sex.male,
        birthYear: 2014,
        weights: [WeightEntry(date: now, kg: 50)],
      ).bodyFatPercent(now),
      isNull, // not for under-18s
    );

    // The same percentage falls in different bands for women and men.
    expect(bodyFatBand(20, Sex.female), BodyFatBand.athletic);
    expect(bodyFatBand(20, Sex.male), BodyFatBand.average);
    expect(bodyFatBand(33, Sex.female), BodyFatBand.high);

    final (min, max) = base.healthyWeightRange!;
    expect(min, closeTo(53.5, 0.1));
    expect(max, closeTo(72.0, 0.1));
  });

  test('sex and birth year are saved with the body data', () async {
    await BodyProgressStore.setProfile(sex: Sex.female, birthYear: 1998);
    BodyProgressStore.clear();
    await BodyProgressStore.load();
    expect(BodyProgressStore.progress.value.sex, Sex.female);
    expect(BodyProgressStore.progress.value.birthYear, 1998);
  });

  test('favorites persist', () async {
    await FavoriteExercisesStore.toggle(ExerciseId.squat);
    FavoriteExercisesStore.clear();
    await FavoriteExercisesStore.load();
    expect(FavoriteExercisesStore.favorites.value, {ExerciseId.squat});
  });

  test('BMI is calculated from the latest weigh-in, never the target', () {
    final body = BodyProgress(
      heightCm: 180,
      targetWeightKg: 70,
      weights: [
        WeightEntry(date: DateTime(2026, 9, 1), kg: 90),
        WeightEntry(date: DateTime(2026, 10, 1), kg: 81),
      ],
    );
    expect(body.bmi, closeTo(81 / (1.8 * 1.8), 0.001));
  });

  group('weekly program', () {
    // Wednesday 2026-10-28; its week starts on Monday 2026-10-26.
    var clock = DateTime(2026, 10, 28, 10);
    setUp(() {
      clock = DateTime(2026, 10, 28, 10);
      WorkoutProgramStore.now = () => clock;
      WorkoutProgramStore.clear();
    });
    tearDown(() => WorkoutProgramStore.now = DateTime.now);

    Future<bool> finishWeek() async {
      var earned = false;
      for (final w in programWorkouts) {
        earned = await WorkoutProgramStore.toggle(w.number);
      }
      return earned;
    }

    test('three workouts start on Monday, Wednesday and Friday', () {
      expect(programWorkouts.map((w) => w.number), [1, 2, 3]);
      expect(WorkoutProgramStore.weekdayOf(1), DateTime.monday);
      expect(WorkoutProgramStore.weekdayOf(2), DateTime.wednesday);
      expect(WorkoutProgramStore.weekdayOf(3), DateTime.friday);
      expect(WorkoutProgramStore.workoutOn(DateTime.tuesday), isNull);
      expect(WorkoutProgramStore.workoutOn(DateTime.friday)?.number, 3);
    });

    test('moving a workout onto a taken day swaps the two', () async {
      await WorkoutProgramStore.setWeekday(1, DateTime.wednesday);
      expect(WorkoutProgramStore.weekdayOf(1), DateTime.wednesday);
      expect(WorkoutProgramStore.weekdayOf(2), DateTime.monday);

      await WorkoutProgramStore.setWeekday(3, DateTime.sunday);
      expect(WorkoutProgramStore.workoutOn(DateTime.friday), isNull);

      WorkoutProgramStore.clear();
      await WorkoutProgramStore.load();
      expect(WorkoutProgramStore.weekdayOf(3), DateTime.sunday);
    });

    test('finishing every workout of the week earns one star', () async {
      expect(await WorkoutProgramStore.toggle(1), isFalse);
      expect(await WorkoutProgramStore.toggle(2), isFalse);
      expect(WorkoutProgramStore.stars, 0);
      expect(await WorkoutProgramStore.toggle(3), isTrue);
      expect(WorkoutProgramStore.weekComplete, isTrue);
      expect(WorkoutProgramStore.stars, 1);

      // Unmarking a workout takes the star back.
      await WorkoutProgramStore.toggle(3);
      expect(WorkoutProgramStore.stars, 0);

      // Done marks and stars survive a restart.
      await WorkoutProgramStore.toggle(3);
      WorkoutProgramStore.clear();
      await WorkoutProgramStore.load();
      expect(WorkoutProgramStore.completedThisWeek(), 3);
      expect(WorkoutProgramStore.stars, 1);
    });

    test('every program exercise can be analyzed', () {
      for (final workout in programWorkouts) {
        for (final item in workout.exercises) {
          expect(
            item.exercise.analysisSupported,
            isTrue,
            reason: '${workout.number}: ${item.exercise.name}',
          );
        }
      }
    });

    test('the level scales volumes and every star week adds a little', () {
      const squat = WorkoutExercise(
        exercise: ExerciseId.squat,
        sets: 3,
        reps: 10,
        note: _noNote,
      );
      const plank = WorkoutExercise(
        exercise: ExerciseId.plank,
        sets: 3,
        seconds: 30,
        note: _noNote,
      );
      final beginner = squat.volumeFor(ProgramLevel.beginner);
      expect((beginner.sets, beginner.reps), (3, 10));
      final mid = squat.volumeFor(ProgramLevel.intermediate);
      expect((mid.sets, mid.reps), (3, 13));
      final hard = squat.volumeFor(ProgramLevel.advanced);
      expect((hard.sets, hard.reps), (4, 16));
      // +1 rep per star week, at most five weeks.
      expect(squat.volumeFor(ProgramLevel.beginner, streakWeeks: 2).reps, 12);
      expect(squat.volumeFor(ProgramLevel.beginner, streakWeeks: 9).reps, 15);
      // Holds: +5 s per week, rounded to 5 s.
      expect(
        plank.volumeFor(ProgramLevel.beginner, streakWeeks: 1).seconds,
        35,
      );
      expect(plank.volumeFor(ProgramLevel.advanced).seconds, 50);
    });

    test('the chosen level is kept', () async {
      expect(WorkoutProgramStore.level, ProgramLevel.beginner);
      await WorkoutProgramStore.setLevel(ProgramLevel.advanced);
      WorkoutProgramStore.clear();
      await WorkoutProgramStore.load();
      expect(WorkoutProgramStore.level, ProgramLevel.advanced);
    });

    test(
      'stars count consecutive weeks and reset after a missed week',
      () async {
        expect(await finishWeek(), isTrue);
        clock = clock.add(const Duration(days: 7));
        // A new week starts empty; last week's star still counts.
        expect(WorkoutProgramStore.completedThisWeek(), 0);
        expect(WorkoutProgramStore.stars, 1);
        expect(await finishWeek(), isTrue);
        expect(WorkoutProgramStore.stars, 2);

        // The following week is missed: the streak is gone.
        clock = clock.add(const Duration(days: 14));
        expect(WorkoutProgramStore.stars, 0);
        expect(await finishWeek(), isTrue);
        expect(WorkoutProgramStore.stars, 1);
      },
    );
  });

  test('achievements come from real results', () {
    expect(achievementsFor(trL10n, []).where((a) => a.unlocked), isEmpty);

    final now = DateTime(2026, 10, 26, 12);
    final results = [
      sampleResult(id: 1, score: 93, issues: const [], createdAt: now),
      sampleResult(
        id: 2,
        exercise: ExerciseId.pushUp,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      sampleResult(id: 3, createdAt: now.subtract(const Duration(days: 3))),
    ];
    final unlocked = achievementsFor(
      trL10n,
      results,
      now: now,
    ).where((a) => a.unlocked).map((a) => a.title).toSet();

    expect(unlocked, {
      trL10n.achievementFirstTitle,
      trL10n.achievementNinetyTitle,
      trL10n.achievementCleanTitle,
      trL10n.achievementBothTitle,
      trL10n.achievementStreakTitle,
    });
  });
}

String _noNote(AppLocalizations l10n) => '';
