import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/services/workout_reminders.dart';
import 'package:flutter_application_1/core/state/app_settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('next reminder time', () {
    late tz.Location istanbul;
    setUpAll(() {
      tz_data.initializeTimeZones();
      istanbul = tz.getLocation('Europe/Istanbul');
    });

    test('is 09:00 on the next matching weekday', () {
      // Wednesday 2026-10-28, 10:00.
      final now = tz.TZDateTime(istanbul, 2026, 10, 28, 10);
      final next = WorkoutReminders.nextOccurrence(DateTime.friday, now);
      expect(next, tz.TZDateTime(istanbul, 2026, 10, 30, 9));
    });

    test('today before 09:00 is today, after 09:00 is next week', () {
      final early = tz.TZDateTime(istanbul, 2026, 10, 26, 7, 30); // Monday
      expect(
        WorkoutReminders.nextOccurrence(DateTime.monday, early),
        tz.TZDateTime(istanbul, 2026, 10, 26, 9),
      );
      final late = tz.TZDateTime(istanbul, 2026, 10, 26, 9, 1);
      expect(
        WorkoutReminders.nextOccurrence(DateTime.monday, late),
        tz.TZDateTime(istanbul, 2026, 11, 2, 9),
      );
    });
  });

  test('reminders are on by default and the choice is stored', () async {
    SharedPreferences.setMockInitialValues({});
    await AppSettingsStore.load();
    expect(AppSettingsStore.settings.value.workoutRemindersEnabled, isTrue);
    await AppSettingsStore.setWorkoutReminders(false);
    await AppSettingsStore.load();
    expect(AppSettingsStore.settings.value.workoutRemindersEnabled, isFalse);
  });

  test('a stored "system" theme falls back to dark; only light and dark '
      'are offered', () async {
    SharedPreferences.setMockInitialValues({'settings.theme': 'system'});
    AppSettingsStore.settings.value = AppSettingsStore.settings.value.copyWith(
      themeMode: ThemeMode.dark,
    );
    await AppSettingsStore.load();
    expect(AppSettingsStore.settings.value.themeMode, ThemeMode.dark);
    expect(AppSettingsStore.themeModes, [ThemeMode.light, ThemeMode.dark]);
  });
}
