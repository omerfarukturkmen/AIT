import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/app_exception.dart';
import 'package:flutter_application_1/core/state/auth_store.dart';
import 'package:flutter_application_1/data/exercise_catalog.dart';
import 'package:flutter_application_1/features/analysis/analysis_progress_page.dart';
import 'package:flutter_application_1/features/analysis/set_collector_page.dart';
import 'package:flutter_application_1/models/set_video.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'helpers.dart';

/// Free plan: two videos a day. The sets page says how many are left and
/// does not start an upload that today's videos cannot cover.
void main() {
  tearDown(() => AuthStore.session.value = null);

  SetVideo video(String name) =>
      SetVideo(bytes: Uint8List(1024), fileName: name);

  Future<void> pumpSets(
    WidgetTester tester, {
    required int remaining,
    required int sets,
    ThemeMode themeMode = ThemeMode.light,
    bool premium = false,
  }) async {
    signInForTest();
    setScreenSize(tester, const Size(430, 932));
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          wrapApp(
            SetCollectorPage(
              exercise: ExerciseId.squat,
              initialVideos: [for (var i = 1; i <= sets; i++) video('$i.mp4')],
            ),
            themeMode: themeMode,
          ),
        );
        await tester.pumpAndSettle();
      },
      () => MockClient(
        (request) async => http.Response(
          jsonEncode({
            'premium': premium,
            'daily_limit': 2,
            'used': 2 - remaining,
            'remaining': remaining,
          }),
          200,
        ),
      ),
    );
  }

  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('shows the free videos left today (${theme.name})', (
      tester,
    ) async {
      await pumpSets(tester, remaining: 1, sets: 1, themeMode: theme);
      expect(find.text(trL10n.quotaRemaining(1, 2)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('more sets than videos left: nothing is uploaded', (
    tester,
  ) async {
    await pumpSets(tester, remaining: 1, sets: 2);
    await tester.tap(find.text(trL10n.setsAnalyze(2)));
    await tester.pumpAndSettle();

    expect(find.text(trL10n.quotaNotEnough(1, 2)), findsOneWidget);
    expect(find.byType(AnalysisProgressPage), findsNothing);
  });

  testWidgets('used up today: says when it renews', (tester) async {
    await pumpSets(tester, remaining: 0, sets: 1);
    expect(find.text(trL10n.quotaUsedUp(2)), findsOneWidget);

    await tester.tap(find.text(trL10n.setsAnalyze(1)));
    await tester.pumpAndSettle();
    expect(find.text(trL10n.quotaUsedUp(2)), findsNWidgets(2));
    expect(find.byType(AnalysisProgressPage), findsNothing);
  });

  testWidgets('premium members see no limit', (tester) async {
    await pumpSets(tester, remaining: 0, sets: 1, premium: true);
    expect(find.byKey(const Key('sets_quota')), findsNothing);
  });

  test('the server\'s daily limit has its own message', () {
    final (message, code) = AppException.parseDetail({
      'code': 'daily_limit',
      'message': 'Sunucu mesajı',
    });
    final error = AppException.fromStatus(403, message, code);
    expect(error.kind, ErrorKind.dailyLimit);
    expect(error.message(trL10n), 'Sunucu mesajı');
    expect(error.message(enL10n), enL10n.errorDailyLimit);
  });
}
