import 'package:flutter/foundation.dart';

import '../../data/workout_program_data.dart';
import '../../models/workout_plan_model.dart';
import 'user_storage.dart';

/// Snapshot of the user's program: which weekday each workout is on, which
/// workouts are done (per week) and which weeks were fully completed.
@immutable
class ProgramState {
  /// Workout number -> ISO weekday (1 = Monday ... 7 = Sunday).
  final Map<int, int> schedule;

  /// Entries like "2026-10-26:2": week start date and workout number.
  final Set<String> completed;

  /// Week start dates ("2026-10-26") of weeks where every workout was done.
  final Set<String> starWeeks;

  /// Chosen difficulty; volumes scale with it.
  final ProgramLevel level;

  const ProgramState({
    required this.schedule,
    required this.completed,
    required this.starWeeks,
    this.level = ProgramLevel.beginner,
  });

  static ProgramState initial() => ProgramState(
    schedule: {for (final w in programWorkouts) w.number: w.defaultWeekday},
    completed: const {},
    starWeeks: const {},
  );

  ProgramState copyWith({
    Map<int, int>? schedule,
    Set<String>? completed,
    Set<String>? starWeeks,
    ProgramLevel? level,
  }) => ProgramState(
    schedule: schedule ?? this.schedule,
    completed: completed ?? this.completed,
    starWeeks: starWeeks ?? this.starWeeks,
    level: level ?? this.level,
  );

  Map<String, Object> toJson() => {
    'schedule': {for (final e in schedule.entries) '${e.key}': e.value},
    'completed': completed.toList(),
    'stars': starWeeks.toList(),
    'level': level.name,
  };

  /// Unknown or old-format data falls back to the default program.
  static ProgramState fromJson(Object? json) {
    final initial = ProgramState.initial();
    if (json is! Map) return initial;
    final schedule = Map<int, int>.from(initial.schedule);
    final rawSchedule = json['schedule'];
    if (rawSchedule is Map) {
      for (final e in rawSchedule.entries) {
        final number = int.tryParse('${e.key}');
        final day = e.value;
        if (schedule.containsKey(number) &&
            day is int &&
            day >= 1 &&
            day <= 7) {
          schedule[number!] = day;
        }
      }
    }
    Set<String> strings(Object? v) =>
        v is List ? v.whereType<String>().toSet() : <String>{};
    return ProgramState(
      schedule: schedule,
      completed: strings(json['completed']),
      starWeeks: strings(json['stars']),
      level:
          ProgramLevel.values
              .where((l) => l.name == json['level'])
              .firstOrNull ??
          ProgramLevel.beginner,
    );
  }
}

/// The weekly program: workouts on chosen weekdays, done-marks that reset
/// every week, and a star for every week in which all workouts were done.
/// Stars count consecutive weeks; missing a week starts over from zero.
class WorkoutProgramStore {
  static const _storageName = 'program.v2';

  static final ValueNotifier<ProgramState> _state = ValueNotifier(
    ProgramState.initial(),
  );

  static ValueListenable<ProgramState> get state => _state;

  /// Called after the schedule changes (e.g. to move the reminders).
  static void Function(Map<int, int> schedule)? onScheduleChanged;

  /// The clock for "this week" and "today"; tests replace it.
  static DateTime Function() now = DateTime.now;

  static DateTime weekStart(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    return DateTime(date.year, date.month, date.day - (date.weekday - 1));
  }

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String get _thisWeek => _dateKey(weekStart(now()));

  static int get workoutsPerWeek => programWorkouts.length;

  static int weekdayOf(int number) =>
      _state.value.schedule[number] ?? workoutNumber(number).defaultWeekday;

  /// The workout planned on [weekday], or null for a rest day.
  static ProgramWorkout? workoutOn(int weekday) {
    for (final w in programWorkouts) {
      if (weekdayOf(w.number) == weekday) return w;
    }
    return null;
  }

  static bool isCompleted(int number) =>
      _state.value.completed.contains('$_thisWeek:$number');

  static int completedThisWeek() => programWorkouts
      .where((w) => _state.value.completed.contains('$_thisWeek:${w.number}'))
      .length;

  static bool get weekComplete => completedThisWeek() == workoutsPerWeek;

  /// Consecutive fully completed weeks, ending this week (if already
  /// complete) or last week. A missed week brings it back to zero.
  static int get stars {
    final weeks = _state.value.starWeeks;
    var cursor = weekStart(now());
    if (!weeks.contains(_dateKey(cursor))) {
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 7);
    }
    var count = 0;
    while (weeks.contains(_dateKey(cursor))) {
      count++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 7);
    }
    return count;
  }

  /// Marks or unmarks a workout for this week. Returns true when this tap
  /// completed the week (every workout done), so the UI can celebrate.
  static Future<bool> toggle(int number) async {
    final s = _state.value;
    final entry = '$_thisWeek:$number';
    final completed = Set<String>.from(s.completed);
    if (!completed.remove(entry)) completed.add(entry);

    final week = _thisWeek;
    final allDone = programWorkouts.every(
      (w) => completed.contains('$week:${w.number}'),
    );
    final starWeeks = Set<String>.from(s.starWeeks);
    final earnedNow = allDone && !starWeeks.contains(week);
    if (allDone) {
      starWeeks.add(week);
    } else {
      starWeeks.remove(week);
    }

    _state.value = s.copyWith(completed: completed, starWeeks: starWeeks);
    await _save();
    return earnedNow;
  }

  static ProgramLevel get level => _state.value.level;

  static Future<void> setLevel(ProgramLevel level) async {
    if (level == _state.value.level) return;
    _state.value = _state.value.copyWith(level: level);
    await _save();
  }

  /// Puts a workout on [weekday]. A workout already on that day swaps to the
  /// moved workout's old day, so two workouts never share a day.
  static Future<void> setWeekday(int number, int weekday) async {
    final schedule = Map<int, int>.from(_state.value.schedule);
    final oldDay = schedule[number];
    if (oldDay == weekday) return;
    for (final e in schedule.entries.toList()) {
      if (e.key != number && e.value == weekday && oldDay != null) {
        schedule[e.key] = oldDay;
      }
    }
    schedule[number] = weekday;
    _state.value = _state.value.copyWith(schedule: schedule);
    await _save();
    onScheduleChanged?.call(schedule);
  }

  static Future<void> _save() =>
      UserStorage.writeJson(_storageName, _state.value.toJson());

  static Future<void> load() async {
    _state.value = ProgramState.fromJson(
      await UserStorage.readJson(_storageName),
    );
    onScheduleChanged?.call(_state.value.schedule);
  }

  static void clear() => _state.value = ProgramState.initial();
}
