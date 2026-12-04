import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../services/state_sync.dart';
import 'auth_store.dart';

/// Per-user local storage, so two accounts on one device never share data.
///
/// Every write also records when it happened. Documents the server keeps
/// (see [StateSync]) are sent there too, so they follow the account to
/// other devices.
class UserStorage {
  static String _key(String name) {
    final userId = AuthStore.session.value?.user.id;
    return 'user.${userId ?? 'anonymous'}.$name';
  }

  static String _timeKey(String name) => '${_key(name)}.__updatedAt';

  static Future<Object?> readJson(String name) async {
    final raw = (await SharedPreferences.getInstance()).getString(_key(name));
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  /// Saves [value]. [updatedAt] (ms since epoch) is set when the value came
  /// from the server; local changes use the current time and are sent on.
  static Future<void> writeJson(
    String name,
    Object? value, {
    int? updatedAt,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(name), jsonEncode(value));
    await prefs.setInt(
      _timeKey(name),
      updatedAt ?? DateTime.now().millisecondsSinceEpoch,
    );
    if (updatedAt == null) StateSync.push(name);
  }

  /// Clears a document; for synced ones the server learns it too.
  static Future<void> remove(String name) => writeJson(name, null);

  /// When [name] was last written on this device, or null if never.
  static Future<int?> updatedAt(String name) async =>
      (await SharedPreferences.getInstance()).getInt(_timeKey(name));

  /// Removes everything stored for the current user (account deletion).
  static Future<void> clearCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final prefix = _key('');
    for (final key in prefs.getKeys().where((k) => k.startsWith(prefix))) {
      await prefs.remove(key);
    }
  }
}
