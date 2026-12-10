import 'package:flutter/material.dart';

import 'app.dart';
import 'core/app_navigator.dart';
import 'core/services/auth_service.dart';
import 'core/services/workout_reminders.dart';
import 'core/state/app_settings_store.dart';
import 'core/state/navigation_store.dart';
import 'core/state/session_guard.dart';
import 'core/state/workout_program_store.dart';
import 'features/auth/auth_page.dart';
import 'features/auth/device_change_sheet.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Theme and language must be known before the first frame.
  await AppSettingsStore.load();
  // Keep the 09:00 reminders on the days the user picked.
  WorkoutProgramStore.onScheduleChanged = WorkoutReminders.sync;
  // One device per account: a sign-in on a new device asks for the
  // e-mailed code, and a device the account moved away from goes back to
  // the sign-in screen, which says why.
  AuthService.deviceChangePrompt = DeviceChangeSheet.prompt;
  SessionGuard.openSignIn = () {
    NavigationStore.go(AppTab.home);
    AppNavigator.key.currentState?.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const AuthPage()),
      (_) => false,
    );
  };
  runApp(const MyApp());
}
