import 'package:flutter/material.dart';

import 'app.dart';
import 'core/services/workout_reminders.dart';
import 'core/state/app_settings_store.dart';
import 'core/state/workout_program_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Theme and language must be known before the first frame.
  await AppSettingsStore.load();
  // Keep the 09:00 reminders on the days the user picked.
  WorkoutProgramStore.onScheduleChanged = WorkoutReminders.sync;
  runApp(const MyApp());
}
