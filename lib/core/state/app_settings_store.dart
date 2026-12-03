import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  /// Light or dark; the app has no "follow the system" option.
  final ThemeMode themeMode;

  /// 'tr' or 'en'; drives both the interface and the voice language.
  final String languageCode;
  final bool voiceFeedbackEnabled;

  /// 09:00 "workout today" notifications (Android/iOS app only).
  final bool workoutRemindersEnabled;

  const AppSettings({
    required this.themeMode,
    required this.languageCode,
    required this.voiceFeedbackEnabled,
    this.workoutRemindersEnabled = true,
  });

  Locale get locale => Locale(languageCode);

  /// Text-to-speech voice for the current language.
  String get ttsLanguage => languageCode == 'tr' ? 'tr-TR' : 'en-US';

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? languageCode,
    bool? voiceFeedbackEnabled,
    bool? workoutRemindersEnabled,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      languageCode: languageCode ?? this.languageCode,
      voiceFeedbackEnabled: voiceFeedbackEnabled ?? this.voiceFeedbackEnabled,
      workoutRemindersEnabled:
          workoutRemindersEnabled ?? this.workoutRemindersEnabled,
    );
  }
}

/// Device-wide preferences, persisted with shared_preferences.
class AppSettingsStore {
  static const _themeKey = 'settings.theme';
  static const _languageKey = 'settings.language';
  static const _voiceKey = 'settings.voice';
  static const _remindersKey = 'settings.reminders';

  /// Theme choices offered in settings.
  static const themeModes = [ThemeMode.light, ThemeMode.dark];

  static const supportedLanguages = ['tr', 'en'];

  static final ValueNotifier<AppSettings> settings = ValueNotifier(
    AppSettings(
      // The brand is built on black, so new installs start dark.
      themeMode: ThemeMode.dark,
      languageCode: _deviceLanguage(),
      voiceFeedbackEnabled: true,
    ),
  );

  static String _deviceLanguage() {
    final code = PlatformDispatcher.instance.locale.languageCode;
    return supportedLanguages.contains(code) ? code : 'en';
  }

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final theme = prefs.getString(_themeKey);
    final language = prefs.getString(_languageKey);
    settings.value = settings.value.copyWith(
      // A stored "system" (no longer offered) falls back to dark.
      themeMode: themeModes.where((mode) => mode.name == theme).firstOrNull,
      languageCode: supportedLanguages.contains(language) ? language : null,
      voiceFeedbackEnabled: prefs.getBool(_voiceKey),
      workoutRemindersEnabled: prefs.getBool(_remindersKey),
    );
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    settings.value = settings.value.copyWith(themeMode: mode);
    await (await SharedPreferences.getInstance()).setString(
      _themeKey,
      mode.name,
    );
  }

  static Future<void> setLanguage(String languageCode) async {
    settings.value = settings.value.copyWith(languageCode: languageCode);
    await (await SharedPreferences.getInstance()).setString(
      _languageKey,
      languageCode,
    );
  }

  static Future<void> setWorkoutReminders(bool enabled) async {
    settings.value = settings.value.copyWith(workoutRemindersEnabled: enabled);
    await (await SharedPreferences.getInstance()).setBool(
      _remindersKey,
      enabled,
    );
  }

  static Future<void> setVoiceFeedback(bool enabled) async {
    settings.value = settings.value.copyWith(voiceFeedbackEnabled: enabled);
    await (await SharedPreferences.getInstance()).setBool(_voiceKey, enabled);
  }
}
