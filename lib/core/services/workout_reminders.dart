import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../data/workout_program_data.dart';
import '../../l10n/app_localizations.dart';
import '../state/app_settings_store.dart';

/// "You have a workout today" at 09:00 on every weekday that has a workout.
///
/// Uses local notifications scheduled on the phone, so it works offline and
/// without a push server. Browsers cannot schedule notifications, so the
/// web build has no reminders.
class WorkoutReminders {
  static const int reminderHour = 9;
  static const _channelId = 'workout_reminders';

  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static Map<int, int> _lastSchedule = const {};

  /// Reminders exist only in the Android and iOS apps.
  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Reminders are best effort: if the platform plugin is missing or fails,
  /// the app keeps working without them.
  static Future<bool> _init() async {
    if (!supported) return false;
    if (_initialized) return true;
    try {
      return await _initPlugin();
    } catch (error) {
      debugPrint('WorkoutReminders: not available ($error)');
      return false;
    }
  }

  static Future<bool> _initPlugin() async {
    try {
      tz_data.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      // Unknown zone name: fall back to UTC rather than skip reminders.
      tz.setLocalLocation(tz.UTC);
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is asked from settings, not at app start.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _initialized = true;
    return true;
  }

  /// Shows the system permission dialog. Returns whether reminders may show.
  static Future<bool> requestPermission() async {
    if (!await _init()) return false;
    try {
      return await _requestPermission();
    } catch (error) {
      debugPrint('WorkoutReminders: permission request failed ($error)');
      return false;
    }
  }

  static Future<bool> _requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  /// Replaces all reminders with one per scheduled workout, or removes them
  /// when reminders are turned off.
  static Future<void> sync([Map<int, int>? schedule]) async {
    if (schedule != null) _lastSchedule = schedule;
    if (!await _init()) return;
    try {
      await _schedule();
    } catch (error) {
      debugPrint('WorkoutReminders: scheduling failed ($error)');
    }
  }

  static Future<void> _schedule() async {
    await _plugin.cancelAll();
    final settings = AppSettingsStore.settings.value;
    if (!settings.workoutRemindersEnabled) return;

    final l10n = lookupAppLocalizations(Locale(settings.languageCode));
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        l10n.reminderChannelName,
        channelDescription: l10n.reminderChannelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    for (final workout in programWorkouts) {
      final weekday = _lastSchedule[workout.number] ?? workout.defaultWeekday;
      await _plugin.zonedSchedule(
        id: workout.number,
        scheduledDate: nextOccurrence(weekday, tz.TZDateTime.now(tz.local)),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        title: l10n.reminderTitle,
        body: l10n.reminderBody(workout.number, workout.focus(l10n)),
      );
    }
  }

  /// Cancels every reminder (sign-out).
  static Future<void> cancelAll() async {
    if (!await _init()) return;
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('WorkoutReminders: cancel failed ($error)');
    }
  }

  /// Next [weekday] at 09:00 strictly after [now].
  @visibleForTesting
  static tz.TZDateTime nextOccurrence(int weekday, tz.TZDateTime now) {
    var date = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      reminderHour,
    );
    while (date.weekday != weekday || !date.isAfter(now)) {
      date = tz.TZDateTime(
        now.location,
        date.year,
        date.month,
        date.day + 1,
        reminderHour,
      );
    }
    return date;
  }
}
