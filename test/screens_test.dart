import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/features.dart';
import 'package:flutter_application_1/core/state/analysis_history_store.dart';
import 'package:flutter_application_1/core/state/app_settings_store.dart';
import 'package:flutter_application_1/core/state/auth_store.dart';
import 'package:flutter_application_1/core/state/body_progress_store.dart';
import 'package:flutter_application_1/core/state/navigation_store.dart';
import 'package:flutter_application_1/core/state/selected_exercise_store.dart';
import 'package:flutter_application_1/core/state/workout_program_store.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/features/history/history_page.dart';
import 'package:flutter_application_1/features/profile/profile_page.dart';
import 'package:flutter_application_1/features/progress/progress_page.dart';
import 'package:flutter_application_1/features/program/program_page.dart';
import 'package:flutter_application_1/data/exercise_catalog.dart';
import 'package:flutter_application_1/features/analysis/set_collector_page.dart';
import 'package:flutter_application_1/features/analysis/start_analysis.dart';
import 'package:flutter_application_1/features/exercise_detail/exercise_detail_page.dart';
import 'package:flutter_application_1/features/home/home_page.dart';
import 'package:flutter_application_1/features/legal/legal_page.dart';
import 'package:flutter_application_1/features/navigation/main_navigation_page.dart';
import 'package:flutter_application_1/features/onboarding/onboarding_page.dart';
import 'package:flutter_application_1/features/result/result_page.dart';
import 'package:flutter_application_1/features/result/session_result_page.dart';
import 'package:flutter_application_1/core/app_exception.dart';
import 'package:flutter_application_1/models/set_video.dart';
import 'package:flutter_application_1/features/settings/settings_page.dart';
import 'package:flutter_application_1/l10n/form_issues.dart';
import 'package:flutter_application_1/models/analysis_result_model.dart';
import 'package:flutter_application_1/models/auth_session_model.dart';
import 'package:flutter_application_1/widgets/common.dart';
import 'package:flutter_application_1/widgets/glass.dart';
import 'package:flutter_application_1/widgets/page_scaffold.dart';
import 'package:flutter_application_1/models/body_progress_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

const _sizes = {
  'phone': Size(360, 780),
  'tablet': Size(820, 1180),
  'desktop': Size(1440, 900),
};

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    NavigationStore.go(AppTab.home);
    signInForTest();
    AnalysisHistoryStore.results.value = [
      sampleResult(
        id: 3,
        score: 92,
        issues: const [],
        createdAt: DateTime.now(),
      ),
      sampleResult(
        id: 2,
        score: 74,
        exercise: ExerciseId.pushUp,
        issues: const ['elbows_flared'],
      ),
      sampleResult(id: 1, score: 61, createdAt: DateTime(2026, 10, 1)),
    ];
    AnalysisHistoryStore.status.value = HistoryStatus.ready;
    BodyProgressStore.progress.value = BodyProgress(
      heightCm: 168,
      targetWeightKg: 62,
      weights: [
        WeightEntry(date: DateTime(2026, 9, 1), kg: 72),
        WeightEntry(date: DateTime(2026, 10, 1), kg: 69.5),
      ],
      measurements: [
        MeasurementEntry(
          date: DateTime(2026, 9, 1),
          type: MeasurementType.waist,
          cm: 82,
        ),
        MeasurementEntry(
          date: DateTime(2026, 10, 1),
          type: MeasurementType.waist,
          cm: 78,
        ),
      ],
    );
  });

  tearDown(() {
    AuthStore.session.value = null;
    AnalysisHistoryStore.clearHistory();
    BodyProgressStore.clear();
  });

  for (final MapEntry(key: name, value: size) in _sizes.entries) {
    for (final (locale, theme) in [
      (const Locale('tr'), ThemeMode.light),
      (const Locale('en'), ThemeMode.dark),
    ]) {
      testWidgets(
        'all tabs render on $name (${locale.languageCode}, ${theme.name})',
        (tester) async {
          setScreenSize(tester, size);
          final l10n = locale.languageCode == 'tr' ? trL10n : enL10n;
          await tester.pumpWidget(
            wrapApp(
              const MainNavigationPage(),
              locale: locale,
              themeMode: theme,
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(timeOfDayGreeting(l10n, 'Ayşe', DateTime.now().hour)),
            findsOneWidget,
          );
          expect(find.text(l10n.homeNewAnalysis), findsOneWidget);
          expect(tester.takeException(), isNull);

          for (final tab in AppTab.values.skip(1)) {
            NavigationStore.go(tab);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: '$tab');
            if (tab == AppTab.program && !Features.program) {
              // Not released yet: the tab says it opens in a later version.
              expect(find.text(l10n.programComingSoonBody), findsOneWidget);
            }
          }

          // Progress, history and settings open from the right-hand menu.
          for (final page in ['progress', 'history', 'settings']) {
            await tester.tap(find.byKey(const Key('open_menu')).hitTestable());
            await tester.pumpAndSettle();
            expect(find.byKey(const Key('app_menu')), findsOneWidget);
            await tester.tap(find.byKey(Key('menu_$page')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: page);
            if (page == 'history') {
              // Light mode shows the count on the glass summary card.
              if (theme == ThemeMode.light) {
                // The key sits on the number's Text itself.
                expect(
                  tester
                      .widget<Text>(find.byKey(const Key('history_total')))
                      .data,
                  '3',
                );
              } else {
                expect(find.text(l10n.historyCount(3)), findsOneWidget);
              }
            }
            if (page == 'progress') {
              // Light mode titles the BMI card on the glass; dark mode has
              // the capitalised section header.
              expect(
                find.text(
                  theme == ThemeMode.light
                      ? l10n.bmiTitle
                      : displayUpper(l10n.bmiTitle, locale),
                ),
                findsOneWidget,
              );
            }
            await tester.tap(find.byType(BackButton));
            await tester.pumpAndSettle();
          }

          NavigationStore.go(AppTab.profile);
          await tester.pumpAndSettle();
          expect(find.text('Ayşe Yılmaz'), findsOneWidget);
        },
      );
    }
  }

  test('the home greeting follows the time of day', () {
    expect(
      timeOfDayGreeting(trL10n, 'Ayşe', 8),
      trL10n.homeGreetingMorning('Ayşe'),
    );
    expect(timeOfDayGreeting(trL10n, 'Ayşe', 14), trL10n.homeGreeting('Ayşe'));
    expect(
      timeOfDayGreeting(trL10n, 'Ayşe', 21),
      trL10n.homeGreetingEvening('Ayşe'),
    );
    expect(
      timeOfDayGreeting(enL10n, 'Ayşe', 2),
      enL10n.homeGreetingEvening('Ayşe'),
    );
  });

  testWidgets('wide screens use a navigation rail, phones a bottom bar', (
    tester,
  ) async {
    setScreenSize(tester, _sizes['desktop']!);
    await tester.pumpWidget(wrapApp(const MainNavigationPage()));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);

    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('phone_nav')), findsOneWidget);
  });

  testWidgets('home shortcuts open history and progress', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const MainNavigationPage()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('quick_history')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quick_history')));
    await tester.pumpAndSettle();
    // The glass history page (light mode) shows the count on its summary.
    expect(find.text(trL10n.historyTitle), findsOneWidget);
    expect(find.text(trL10n.historyStatTotal), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('quick_progress')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quick_progress')));
    await tester.pumpAndSettle();
    // The glass page (light mode) titles the BMI card itself.
    expect(find.text(trL10n.bmiTitle), findsOneWidget);
    expect(find.byType(GlassBackButton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unverified users see the verification banner', (tester) async {
    signInForTest(emailVerified: false);
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const MainNavigationPage()));
    await tester.pumpAndSettle();
    expect(find.text(trL10n.homeVerifyEmail), findsOneWidget);
  });

  testWidgets('empty history shows a helpful empty state', (tester) async {
    AnalysisHistoryStore.results.value = [];
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const MainNavigationPage()));
    await tester.pumpAndSettle();
    expect(find.text(trL10n.homeEmptyTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('result page shows the real date, issues and how to fix them', (
    tester,
  ) async {
    setScreenSize(tester, _sizes['phone']!);
    final result = sampleResult(
      issues: const ['insufficient_depth', 'too_fast'],
    );
    await tester.pumpWidget(wrapApp(ResultPage(result: result)));
    await tester.pumpAndSettle();

    final depth = formIssue(trL10n, 'insufficient_depth');
    expect(find.text(depth.title), findsOneWidget);
    expect(find.text(depth.fix), findsOneWidget);
    expect(find.textContaining('20 Eki 2026'), findsOneWidget);
    expect(find.text(trL10n.resultSummaryIssues(2)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('result page marks issues on counted reps as form notes', (
    tester,
  ) async {
    setScreenSize(tester, _sizes['phone']!);
    final base = sampleResult(issues: const ['insufficient_depth', 'too_fast']);
    final result = AnalysisResult(
      id: base.id,
      createdAt: base.createdAt,
      exercise: base.exercise,
      score: base.score,
      repetitionCount: 5,
      validReps: 4,
      invalidReps: 1,
      confidencePercent: base.confidencePercent,
      durationSeconds: base.durationSeconds,
      minKneeAngle: base.minKneeAngle,
      averageMinKneeAngle: base.averageMinKneeAngle,
      kneeRangeOfMotion: base.kneeRangeOfMotion,
      issueCodes: const ['insufficient_depth', 'too_fast'],
      issueReps: const {
        'insufficient_depth': [1],
        'too_fast': [4],
      },
      invalidRepNumbers: const [1],
      validRepsWithIssues: 1,
    );
    await tester.pumpWidget(wrapApp(ResultPage(result: result)));
    await tester.pumpAndSettle();

    expect(
      find.text(
        '${trL10n.resultValidRepsNote(4, 5)} ${trL10n.resultFormNoteReps(1)}',
      ),
      findsOneWidget,
    );
    // Only the too-fast card (rep 4 still counted) carries the note.
    expect(find.byKey(const Key('issue_form_note')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('result page names the reps an issue happened on', (
    tester,
  ) async {
    setScreenSize(tester, _sizes['phone']!);
    final base = sampleResult(issues: const ['too_fast']);
    final result = AnalysisResult(
      id: base.id,
      createdAt: base.createdAt,
      exercise: base.exercise,
      score: base.score,
      repetitionCount: 5,
      validReps: 5,
      invalidReps: 0,
      confidencePercent: base.confidencePercent,
      durationSeconds: base.durationSeconds,
      minKneeAngle: base.minKneeAngle,
      averageMinKneeAngle: base.averageMinKneeAngle,
      kneeRangeOfMotion: base.kneeRangeOfMotion,
      issueCodes: const ['too_fast'],
      issueReps: const {
        'too_fast': [4],
      },
    );
    await tester.pumpWidget(wrapApp(ResultPage(result: result)));
    await tester.pumpAndSettle();
    expect(find.text('${trL10n.resultReps}: 4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a clean result says there were no issues', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(
      wrapApp(
        ResultPage(result: sampleResult(issues: const [])),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(enL10n.issueNoneTitle), findsOneWidget);
  });

  testWidgets('a video without a finished rep says it was not scored', (
    tester,
  ) async {
    setScreenSize(tester, _sizes['phone']!);
    final result = AnalysisResult.fromPayload(
      resultPayload(score: 0, reps: 0, errors: ['no_completed_reps']),
    );
    await tester.pumpWidget(
      wrapApp(ResultPage(result: result), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('result_not_scored')), findsOneWidget);
    expect(find.byType(ScoreRing), findsNothing);
    expect(find.text(enL10n.issueNoReps), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("recording warnings are shown in the user's language", (
    tester,
  ) async {
    setScreenSize(tester, _sizes['phone']!);
    final result = AnalysisResult.fromPayload(
      resultPayload(warningCodes: ['low_frame_rate', 'unknown_code']),
    );
    await tester.pumpWidget(
      wrapApp(ResultPage(result: result), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(displayUpper(enL10n.warningTitle, const Locale('en'))),
      findsOneWidget,
    );
    expect(find.text(enL10n.warningLowFrameRate), findsOneWidget);
    expect(find.text('unknown_code'), findsNothing);
  });

  testWidgets('unsupported exercises say "coming soon" and offer no analysis', (
    tester,
  ) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(
      wrapApp(const ExerciseDetailPage(exercise: ExerciseId.deadlift)),
    );
    await tester.pumpAndSettle();
    expect(find.text(trL10n.detailComingSoonBody), findsOneWidget);
    expect(find.text(trL10n.homeRecordVideo), findsNothing);
  });

  testWidgets('a plank result shows the hold time instead of reps', (
    tester,
  ) async {
    setScreenSize(tester, _sizes['phone']!);
    final result = AnalysisResult.fromPayload(
      resultPayload(exerciseType: 'plank', reps: 1, holdSeconds: 32.4),
    );
    await tester.pumpWidget(wrapApp(ResultPage(result: result)));
    await tester.pumpAndSettle();
    expect(find.text(trL10n.resultHoldTime), findsOneWidget);
    expect(find.text(trL10n.unitSeconds(32)), findsOneWidget);
    expect(find.text(trL10n.resultReps), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 360.0, 430.0]) {
    testWidgets('the exercise picker fits and selects at ${width}px', (
      tester,
    ) async {
      setScreenSize(tester, Size(width, 900));
      await tester.pumpWidget(wrapApp(const MainNavigationPage()));
      await tester.pumpAndSettle();
      for (final exercise in ExerciseId.values) {
        expect(
          find.byKey(Key('pick_${exercise.name}')),
          exercise.analysisSupported ? findsOneWidget : findsNothing,
        );
      }
      await tester.tap(find.byKey(const Key('pick_lunge')));
      await tester.pumpAndSettle();
      expect(SelectedExerciseStore.selectedExercise.value, ExerciseId.lunge);
      expect(tester.takeException(), isNull);
      SelectedExerciseStore.select(ExerciseId.squat);
    });
  }

  group('program page', () {
    setUp(() {
      // Wednesday: workout 2 is today with the default days.
      WorkoutProgramStore.now = () => DateTime(2026, 10, 28, 10);
      WorkoutProgramStore.clear();
    });
    tearDown(() => WorkoutProgramStore.now = DateTime.now);

    testWidgets('shows workouts 1-3, a week strip and no stars yet', (
      tester,
    ) async {
      setScreenSize(tester, _sizes['phone']!);
      await tester.pumpWidget(wrapApp(const ProgramPage()));
      await tester.pumpAndSettle();
      for (final n in [1, 2, 3]) {
        expect(find.byKey(Key('workout_$n')), findsOneWidget);
      }
      expect(find.text(trL10n.programWorkoutTitle(1)), findsWidgets);
      expect(find.text(trL10n.programStars(0)), findsOneWidget);
      expect(find.text(trL10n.programDaysDone(0, 3)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('finishing the week congratulates and shows a star', (
      tester,
    ) async {
      setScreenSize(tester, _sizes['phone']!);
      await tester.pumpWidget(wrapApp(const ProgramPage()));
      await tester.pumpAndSettle();
      for (final n in [1, 2, 3]) {
        final box = find.byKey(Key('done_$n'));
        await tester.ensureVisible(box);
        await tester.pumpAndSettle();
        await tester.tap(box);
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const Key('program_congrats')), findsOneWidget);
      expect(find.text(trL10n.programCongratsBody(1)), findsOneWidget);
      await tester.tap(find.text(trL10n.programCongratsAction));
      await tester.pumpAndSettle();
      expect(find.text(trL10n.programStars(1)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('light mode shows the glass program on a small phone', (
      tester,
    ) async {
      setScreenSize(tester, const Size(320, 640));
      await tester.pumpWidget(wrapApp(const ProgramPage()));
      await tester.pumpAndSettle();
      expect(find.byType(MetalBackdrop), findsOneWidget);
      // Week summary and the three workouts are frosted panels.
      expect(find.byType(FrostPanel), findsNWidgets(4));
      expect(find.byKey(const Key('program_stars')), findsOneWidget);
      // Wednesday is today and holds workout 2.
      expect(find.text(trL10n.programToday), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark mode keeps the standard program page', (tester) async {
      setScreenSize(tester, _sizes['phone']!);
      await tester.pumpWidget(
        wrapApp(const ProgramPage(), themeMode: ThemeMode.dark),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PageScaffold), findsOneWidget);
      expect(find.byType(MetalBackdrop), findsNothing);
      for (final n in [1, 2, 3]) {
        expect(find.byKey(Key('workout_$n')), findsOneWidget);
      }
      final box = find.byKey(const Key('done_1'));
      await tester.ensureVisible(box);
      await tester.pumpAndSettle();
      await tester.tap(box);
      await tester.pumpAndSettle();
      expect(find.text(trL10n.programDaysDone(1, 3)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a workout can be moved to another day', (tester) async {
      setScreenSize(tester, _sizes['phone']!);
      await tester.pumpWidget(wrapApp(const ProgramPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('day_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pick_day_2')));
      await tester.pumpAndSettle();
      expect(WorkoutProgramStore.weekdayOf(1), DateTime.tuesday);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('profile shows the star streak and an optional photo button', (
    tester,
  ) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const ProfilePage()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile_stars')), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile_photo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('photo_choose')), findsOneWidget);
    // No photo yet, so there is nothing to remove.
    expect(find.byKey(const Key('photo_remove')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('light profile is glass and fits long names on a small phone', (
    tester,
  ) async {
    setScreenSize(tester, const Size(320, 640));
    AuthStore.session.value = const AuthSession(
      accessToken: 'test-token',
      user: AuthUser(
        id: 7,
        email: 'cok.uzun.bir.eposta.adresi.ornegi@uzun-alan-adi.example.com',
        fullName: 'Ayşe Gülşen Yılmazoğlu Karadenizli Uzunsoyadlıoğulları',
        emailVerified: false,
      ),
    );
    await tester.pumpWidget(wrapApp(const ProfilePage()));
    await tester.pumpAndSettle();
    expect(find.byType(MetalBackdrop), findsOneWidget);
    expect(find.byKey(const Key('profile_stars')), findsOneWidget);
    expect(find.text(trL10n.profileNotVerified), findsOneWidget);
    for (final title in [
      trL10n.achievementFirstTitle,
      trL10n.achievementTenTitle,
      trL10n.achievementNinetyTitle,
      trL10n.achievementCleanTitle,
      trL10n.achievementBothTitle,
      trL10n.achievementStreakTitle,
    ]) {
      expect(find.text(title), findsOneWidget);
    }
    expect(tester.takeException(), isNull);

    // The shortcut opens the existing settings page.
    final settings = find.byKey(const Key('profile_settings'));
    await tester.ensureVisible(settings);
    await tester.pumpAndSettle();
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark profile keeps the standard page', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(
      wrapApp(const ProfilePage(), themeMode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PageScaffold), findsOneWidget);
    expect(find.byType(MetalBackdrop), findsNothing);
    expect(find.byKey(const Key('profile_stars')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('light menu: glass panel, photo button and closing', (
    tester,
  ) async {
    // Short phone: the menu content scrolls, the footer stays below it.
    setScreenSize(tester, const Size(320, 568));
    await tester.pumpWidget(wrapApp(const MainNavigationPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_menu')).hitTestable());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('app_menu')), findsOneWidget);
    expect(find.text(trL10n.homeGreeting('Ayşe')), findsWidgets);
    expect(find.text('v$appVersion'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The photo button reuses the profile page's options.
    await tester.tap(find.byKey(const Key('menu_photo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('photo_choose')), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('menu_close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('app_menu')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('"Upload video" opens three set slots', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const MainNavigationPage()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('home_upload')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home_upload')));
    await tester.pumpAndSettle();
    expect(find.byType(SetCollectorPage), findsOneWidget);
    for (final n in [1, 2, 3]) {
      expect(find.byKey(Key('slot_pick_$n')), findsOneWidget);
    }
    // Nothing to analyze yet.
    final button = tester.widget<ButtonStyleButton>(
      find.byKey(const Key('sets_analyze')),
    );
    expect(button.onPressed, isNull);
    expect(find.text(trL10n.setsAnalyze(0)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('light sets page: title, filming tip and three empty sets for '
      'every exercise on a small phone', (tester) async {
    setScreenSize(tester, const Size(320, 568));
    for (final exercise in ExerciseId.values.where(
      (e) => e.analysisSupported,
    )) {
      await tester.pumpWidget(
        wrapApp(SetCollectorPage(key: ValueKey(exercise), exercise: exercise)),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('${trL10n.setsTitle} · ${exercise.title(trL10n)}'),
        findsOneWidget,
      );
      expect(find.text(trL10n.setsHint), findsOneWidget);
      // Each exercise keeps its own tip.
      expect(find.text(exercise.filmingTip(trL10n)), findsOneWidget);
      for (final n in [1, 2, 3]) {
        expect(find.byKey(Key('slot_pick_$n')), findsOneWidget);
      }
      final button = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('sets_analyze')),
      );
      expect(button.onPressed, isNull);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: exercise.name);
    }
  });

  testWidgets('light sets page: chosen sets are marked, removing one keeps '
      'the others in place', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    SetVideo video(String name) =>
        SetVideo(bytes: Uint8List(2 * 1024 * 1024), fileName: name);
    await tester.pumpWidget(
      wrapApp(
        SetCollectorPage(
          exercise: ExerciseId.squat,
          initialVideos: [
            video('set1.mp4'),
            video('a-very-long-file-name-from-the-gallery-${'x' * 60}.mp4'),
            video('set3.mp4'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(trL10n.setsAnalyze(3)), findsOneWidget);
    expect(
      tester
          .widget<ButtonStyleButton>(find.byKey(const Key('sets_analyze')))
          .onPressed,
      isNotNull,
    );
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(3));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('slot_remove_2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('slot_pick_2')), findsOneWidget);
    expect(find.textContaining('set1.mp4'), findsOneWidget);
    expect(find.textContaining('set3.mp4'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNWidgets(2));
    expect(find.text(trL10n.setsAnalyze(2)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(400, 728), Size(390, 844)]) {
    testWidgets('light sets page fits ${size.width.toInt()}x'
        '${size.height.toInt()}; the compact back button pops', (tester) async {
      setScreenSize(tester, size);
      await tester.pumpWidget(
        wrapApp(
          Builder(
            builder: (context) => Center(
              child: TextButton(
                key: const Key('open_sets'),
                onPressed: () =>
                    StartAnalysis.fromGallery(context, ExerciseId.squat),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('open_sets')));
      await tester.pumpAndSettle();
      expect(find.byType(SetCollectorPage), findsOneWidget);
      expect(find.byKey(const Key('filming_tip')), findsOneWidget);
      // The three sets and the fixed button are all on screen.
      for (final n in [1, 2, 3]) {
        expect(find.byKey(Key('slot_pick_$n')).hitTestable(), findsOneWidget);
      }
      expect(
        find.byKey(const Key('sets_analyze')).hitTestable(),
        findsOneWidget,
      );
      // 44 px touch area for the 38 px back button.
      expect(tester.getSize(find.byType(BackButton)).width, 44);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(SetCollectorPage), findsNothing);
    });
  }

  testWidgets('dark mode keeps the standard sets page', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(
      wrapApp(
        const SetCollectorPage(exercise: ExerciseId.lunge),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byKey(const Key('filming_tip')), findsNothing);
    expect(find.byKey(const Key('sets_analyze')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('added set videos can be removed before analyzing', (
    tester,
  ) async {
    setScreenSize(tester, _sizes['phone']!);
    SetVideo video(String name) =>
        SetVideo(bytes: Uint8List(2 * 1024 * 1024), fileName: name);
    await tester.pumpWidget(
      wrapApp(
        SetCollectorPage(
          exercise: ExerciseId.pushUp,
          initialVideos: [video('set1.mp4'), video('set2.mp4')],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(trL10n.setsAnalyze(2)), findsOneWidget);
    expect(
      find.textContaining(ExerciseId.pushUp.filmingTip(trL10n)),
      findsOneWidget,
    );
    expect(find.byKey(const Key('slot_pick_3')), findsOneWidget);

    await tester.tap(find.byKey(const Key('slot_remove_1')));
    await tester.pumpAndSettle();
    expect(find.text(trL10n.setsAnalyze(1)), findsOneWidget);
    expect(find.byKey(const Key('slot_pick_1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('three sets show an average, each set and a form drop', (
    tester,
  ) async {
    AnalysisResult set(int index, int score, int reps) =>
        AnalysisResult.fromPayload(
          resultPayload(
            score: score,
            reps: reps,
            errors: index == 3 ? ['insufficient_depth'] : const [],
            setGroup: 'g-123456',
            setIndex: index,
          ),
        );
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(
      wrapApp(
        SessionResultPage(
          exercise: ExerciseId.squat,
          outcomes: [
            SetOutcome(index: 1, result: set(1, 90, 10)),
            SetOutcome(index: 2, result: set(2, 80, 10)),
            SetOutcome(index: 3, result: set(3, 70, 8)),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('80'), findsWidgets); // average of 90, 80, 70
    expect(find.text('28'), findsOneWidget); // total reps
    expect(find.byKey(const Key('session_fatigue')), findsOneWidget);
    for (final n in [1, 2, 3]) {
      expect(find.byKey(Key('set_$n')), findsOneWidget);
    }
    expect(
      find.text(formIssue(trL10n, 'insufficient_depth').title),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.byKey(const Key('set_3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('set_3')));
    await tester.pumpAndSettle();
    expect(find.byType(ResultPage), findsOneWidget);
  });

  testWidgets('a set that failed is listed with its reason', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(
      wrapApp(
        SessionResultPage(
          exercise: ExerciseId.pushUp,
          outcomes: [
            SetOutcome(
              index: 1,
              result: AnalysisResult.fromPayload(
                resultPayload(
                  exerciseType: 'push-up',
                  setIndex: 1,
                  setGroup: 'g-123456',
                ),
              ),
            ),
            const SetOutcome(
              index: 2,
              error: AppException(ErrorKind.analysisFailed),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('set_2')), findsOneWidget);
    expect(find.byKey(const Key('session_fatigue')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('light history: totals, filters, score colors and the detail '
      'page on a small phone', (tester) async {
    setScreenSize(tester, const Size(320, 568));
    await tester.pumpWidget(wrapApp(const HistoryPage()));
    await tester.pumpAndSettle();
    expect(find.byType(PageScaffold), findsNothing);
    expect(find.text(trL10n.historySubtitle), findsOneWidget);

    // All analyses: 3, best 92, average (92 + 74 + 61) / 3 = 76.
    String stat(String key) => tester.widget<Text>(find.byKey(Key(key))).data!;
    expect(stat('history_total'), '3');
    expect(stat('history_best'), '92');
    expect(stat('history_average'), '76');

    // Newest first, as stored; 92 is green, 74 orange, 61 orange.
    final cards = find.byType(FrostPanel);
    expect(find.text('92'), findsWidgets);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('61'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 2000));
    await tester.pumpAndSettle();

    // Push-ups only: one card; the totals stay those of all analyses.
    await tester.tap(find.byKey(const Key('filter_pushUp')));
    await tester.pumpAndSettle();
    expect(find.text('74'), findsOneWidget);
    expect(find.text('61'), findsNothing);
    expect(stat('history_total'), '3');

    // Plank has none: the message, the filters still there.
    await tester.tap(find.byKey(const Key('filter_plank')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('history_no_match')), findsOneWidget);
    expect(find.byKey(const Key('filter_all')), findsOneWidget);

    await tester.tap(find.byKey(const Key('filter_all')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('history_no_match')), findsNothing);
    expect(cards, findsWidgets);

    // The list builds lazily: scroll until the card exists.
    await tester.scrollUntilVisible(
      find.text('74'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('74'));
    await tester.pumpAndSettle();
    expect(find.byType(ResultPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('light history: loading, error and empty states', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    AnalysisHistoryStore.results.value = [];
    AnalysisHistoryStore.status.value = HistoryStatus.loading;
    await tester.pumpWidget(wrapApp(const HistoryPage()));
    await tester.pump();
    expect(find.byKey(const Key('history_loading')), findsOneWidget);
    expect(find.byKey(const Key('history_total')), findsNothing);

    AnalysisHistoryStore.status.value = HistoryStatus.ready;
    await tester.pumpAndSettle();
    expect(find.text(trL10n.homeEmptyTitle), findsOneWidget);
    expect(find.text(trL10n.homeNewAnalysis), findsOneWidget);

    AnalysisHistoryStore.status.value = HistoryStatus.error;
    await tester.pumpAndSettle();
    expect(find.text(trL10n.historyErrorTitle), findsOneWidget);
    expect(find.text(trL10n.commonRetry), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark mode keeps the standard history page', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(
      wrapApp(const HistoryPage(), themeMode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PageScaffold), findsOneWidget);
    expect(find.text(trL10n.historyCount(3)), findsOneWidget);
    expect(find.byType(ChoiceChip), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('light progress: glass cards, real score chart and the note '
      'fit a small phone', (tester) async {
    setScreenSize(tester, const Size(320, 568));
    await tester.pumpWidget(wrapApp(const ProgressPage()));
    await tester.pumpAndSettle();
    expect(find.byType(PageScaffold), findsNothing);
    expect(find.text(trL10n.bmiTitle), findsOneWidget);
    // 69.5 / 1.68^2 = 24.6, from the latest weigh-in.
    expect(find.text('24.6'), findsOneWidget);
    expect(find.byKey(const Key('goal_remaining')), findsOneWidget);
    // Three scored analyses: the chart, not the empty state.
    expect(find.byKey(const Key('score_chart')), findsOneWidget);
    expect(find.text(trL10n.progressScoreEmptyTitle), findsNothing);
    expect(find.byKey(const Key('measurements_list')), findsOneWidget);
    expect(find.text('78 cm'), findsOneWidget);
    expect(find.text(trL10n.progressLocalNote), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('light progress, first visit in English: empty states, range '
      'errors and a comma decimal', (tester) async {
    BodyProgressStore.progress.value = BodyProgress.empty;
    AnalysisHistoryStore.results.value = [];
    setScreenSize(tester, const Size(320, 568));
    await tester.pumpWidget(
      wrapApp(const ProgressPage(), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('body_setup')), findsOneWidget);
    expect(find.text(enL10n.progressScoreEmptyTitle), findsOneWidget);
    expect(find.byKey(const Key('measurements_empty')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('setup_height')), '30');
    await tester.enterText(find.byKey(const Key('setup_current')), '70,5');
    await tester.ensureVisible(find.byKey(const Key('setup_save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('setup_save')));
    await tester.pumpAndSettle();
    expect(
      find.text(enL10n.progressRangeError('80', '250', 'cm')),
      findsOneWidget,
    );
    expect(BodyProgressStore.progress.value.heightCm, isNull);

    await tester.enterText(find.byKey(const Key('setup_height')), '170');
    await tester.ensureVisible(find.byKey(const Key('setup_save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('setup_save')));
    await tester.pumpAndSettle();
    expect(BodyProgressStore.progress.value.heightCm, 170);
    expect(BodyProgressStore.progress.value.currentWeight, 70.5);
    expect(BodyProgressStore.progress.value.targetWeightKg, isNull);
    expect(find.byKey(const Key('body_setup')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('light progress: weigh-in and a new measurement go through '
      'the glass dialogs', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const ProgressPage()));
    await tester.pumpAndSettle();
    final dialogField = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextFormField),
    );

    await tester.ensureVisible(find.byKey(const Key('weigh_in')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('weigh_in')));
    await tester.pumpAndSettle();
    expect(find.byType(GlassSheet), findsOneWidget);
    await tester.enterText(dialogField, '68');
    await tester.tap(find.text(trL10n.commonSave));
    await tester.pumpAndSettle();
    expect(BodyProgressStore.progress.value.currentWeight, 68);
    expect(BodyProgressStore.progress.value.weights.length, 3);

    await tester.ensureVisible(find.text('${trL10n.commonAdd} ›'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${trL10n.commonAdd} ›'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('measure_hip')));
    await tester.pumpAndSettle();
    await tester.enterText(dialogField, '96');
    await tester.tap(find.text(trL10n.commonSave));
    await tester.pumpAndSettle();
    expect(
      BodyProgressStore.progress.value.measurements.last.type,
      MeasurementType.hip,
    );
    expect(find.text('96 cm'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark mode keeps the standard progress page', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(
      wrapApp(const ProgressPage(), themeMode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PageScaffold), findsOneWidget);
    expect(find.byType(FrostPanel), findsNothing);
    expect(
      find.text(displayUpper(trL10n.bmiTitle, const Locale('tr'))),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('first visit: height, current and target weight give the BMI '
      'and the distance to the goal', (tester) async {
    BodyProgressStore.progress.value = BodyProgress.empty;
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const ProgressPage()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('body_setup')), findsOneWidget);

    // Height and current weight are required; the target is optional.
    await tester.tap(find.byKey(const Key('setup_save')));
    await tester.pumpAndSettle();
    expect(find.text(trL10n.progressRequired), findsNWidgets(2));

    await tester.enterText(find.byKey(const Key('setup_height')), '170');
    await tester.enterText(find.byKey(const Key('setup_current')), '80');
    await tester.enterText(find.byKey(const Key('setup_target')), '70');
    await tester.tap(find.byKey(const Key('setup_save')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('body_setup')), findsNothing);
    final body = BodyProgressStore.progress.value;
    expect(body.currentWeight, 80);
    expect(body.targetWeightKg, 70);
    // 80 / 1.70^2 = 27.7; the target (70 kg) would give 24.2.
    expect(find.text('27.7'), findsOneWidget);
    expect(find.text('24.2'), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('goal_remaining')));
    expect(find.text(trL10n.progressToGoal('10')), findsOneWidget);
    expect(find.text(trL10n.progressLastWeighIn(0)), findsOneWidget);

    // This week's weigh-in moves the BMI and the distance to the goal.
    await BodyProgressStore.addWeight(75);
    await tester.pumpAndSettle();
    expect(find.text('26.0'), findsOneWidget);
    expect(find.text(trL10n.progressToGoal('5')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('BMI uses the current weight, not the target', (tester) async {
    BodyProgressStore.progress.value = BodyProgress(
      heightCm: 170,
      targetWeightKg: 60,
      weights: [WeightEntry(date: DateTime(2026, 10, 1), kg: 80)],
    );
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const ProgressPage()));
    await tester.pumpAndSettle();
    // 80 / 1.70^2 = 27.7 (the target 60 kg would give 20.8).
    await tester.ensureVisible(find.byKey(const Key('bmi_based_on')));
    expect(find.text('27.7'), findsOneWidget);
    expect(find.text(trL10n.bmiBasedOn('80', '170')), findsOneWidget);

    // A new current weight entered in "My details" updates the BMI.
    await tester.ensureVisible(find.byKey(const Key('bmi_personalize')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bmi_personalize')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('details_current')), '75');
    await tester.tap(find.byKey(const Key('details_save')));
    await tester.pumpAndSettle();
    expect(BodyProgressStore.progress.value.currentWeight, 75);
    expect(BodyProgressStore.progress.value.targetWeightKg, 60);
    expect(find.text('26.0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('light settings: glass cards, account, legal and version on '
      'a small phone', (tester) async {
    setScreenSize(tester, const Size(320, 568));
    await tester.pumpWidget(wrapApp(const SettingsPage()));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    expect(find.text(trL10n.settingsSubtitle), findsOneWidget);
    expect(find.byKey(const Key('settings_theme')), findsOneWidget);
    expect(find.byKey(const Key('settings_language')), findsOneWidget);
    expect(find.text('ayse@example.com'), findsOneWidget);
    expect(find.text(trL10n.profileVerified), findsOneWidget);
    expect(find.byIcon(Icons.verified_rounded), findsOneWidget);
    for (final document in LegalDocument.values) {
      expect(find.byKey(Key('legal_${document.name}')), findsOneWidget);
    }
    expect(find.text('v$appVersion'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('light settings: voice switch, and sign-out and deletion '
      'still ask first', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const SettingsPage()));
    await tester.pumpAndSettle();

    final voice = AppSettingsStore.settings.value.voiceFeedbackEnabled;
    await tester.tap(find.byKey(const Key('voice_switch')));
    await tester.pumpAndSettle();
    expect(AppSettingsStore.settings.value.voiceFeedbackEnabled, !voice);

    await tester.ensureVisible(find.byKey(const Key('settings_sign_out')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_sign_out')));
    await tester.pumpAndSettle();
    expect(find.byType(GlassSheet), findsOneWidget);
    expect(find.text(trL10n.settingsSignOutBody), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm_cancel')));
    await tester.pumpAndSettle();
    expect(AuthStore.session.value, isNotNull);

    // Deletion: a frosted sheet that asks for the password before the red
    // action; cancelling keeps the account and the session.
    await tester.ensureVisible(
      find.byKey(const Key('settings_delete_account')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_delete_account')));
    await tester.pumpAndSettle();
    expect(find.byType(GlassSheet), findsOneWidget);
    expect(find.text(trL10n.settingsDeleteBody), findsOneWidget);
    expect(find.byKey(const Key('delete_password')), findsOneWidget);
    final action = tester.widget<FilledButton>(
      find.byKey(const Key('delete_submit')),
    );
    expect(
      action.style?.backgroundColor?.resolve({}),
      AppTheme.light().colorScheme.error,
    );
    await tester.tap(find.text(trL10n.commonCancel));
    await tester.pumpAndSettle();
    expect(AuthStore.session.value, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('light settings: unverified e-mail offers verification', (
    tester,
  ) async {
    signInForTest(emailVerified: false);
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const SettingsPage()));
    await tester.pumpAndSettle();
    expect(find.text(trL10n.profileNotVerified), findsOneWidget);
    expect(find.byKey(const Key('settings_verify')), findsOneWidget);
    expect(find.byIcon(Icons.verified_rounded), findsNothing);
  });

  testWidgets('light settings: no reminder switch where reminders cannot '
      'run', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const SettingsPage()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reminders_unsupported')), findsOneWidget);
    expect(find.byKey(const Key('reminders_switch')), findsNothing);
    expect(find.text(trL10n.settingsRemindersWebBody), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('dark mode keeps the standard settings page', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(
      wrapApp(const SettingsPage(), themeMode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(SegmentedButton<ThemeMode>), findsOneWidget);
    expect(find.byKey(const Key('settings_theme')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings offer only light and dark themes', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const SettingsPage()));
    await tester.pumpAndSettle();
    expect(find.text(trL10n.settingsThemeSystem), findsNothing);
    expect(find.text(trL10n.settingsThemeLight), findsOneWidget);
    expect(find.text(trL10n.settingsThemeDark), findsOneWidget);
    // Widget tests run as Android, so the reminder switch is offered.
    expect(find.byKey(const Key('reminders_switch')), findsOneWidget);
  });

  testWidgets('settings change language and theme', (tester) async {
    setScreenSize(tester, _sizes['phone']!);
    await tester.pumpWidget(wrapApp(const SettingsPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(AppSettingsStore.settings.value.languageCode, 'en');

    await tester.tap(find.text(trL10n.settingsThemeDark));
    await tester.pumpAndSettle();
    expect(AppSettingsStore.settings.value.themeMode, ThemeMode.dark);
    expect(tester.takeException(), isNull);
  });

  for (final document in LegalDocument.values) {
    testWidgets('legal page ${document.name} has text in both languages', (
      tester,
    ) async {
      for (final locale in const [Locale('tr'), Locale('en')]) {
        await tester.pumpWidget(
          wrapApp(LegalPage(document: document), locale: locale),
        );
        await tester.pumpAndSettle();
        // The consent text is short by design (consent + how to withdraw).
        expect(
          document.sections(locale.languageCode).length,
          greaterThan(document == LegalDocument.consent ? 1 : 3),
        );
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('onboarding pages render on a small phone', (tester) async {
    setScreenSize(tester, const Size(320, 640));
    await tester.pumpWidget(wrapApp(const OnboardingPage()));
    await tester.pumpAndSettle();
    expect(find.text(trL10n.onboardingCaptureTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding language toggle switches back and forth', (
    tester,
  ) async {
    setScreenSize(tester, _sizes['phone']!);
    AppSettingsStore.settings.value = AppSettingsStore.settings.value.copyWith(
      languageCode: 'tr',
    );
    await tester.pumpWidget(wrapApp(const OnboardingPage()));
    await tester.pumpAndSettle();
    final toggle = find.byKey(const Key('language_toggle'));

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(AppSettingsStore.settings.value.languageCode, 'en');
    expect(
      find.descendant(of: toggle, matching: find.text('TR')),
      findsOneWidget,
    );

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(AppSettingsStore.settings.value.languageCode, 'tr');
  });
}
