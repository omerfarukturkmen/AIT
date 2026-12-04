import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../api_config.dart';
import '../state/auth_store.dart';
import '../state/user_storage.dart';

/// Keeps the user's app data (weights, program and stars, favorites,
/// profile photo) on the server, so a new phone or the web app shows the
/// same data. Each document is stored locally first; the newest copy, by
/// write time, wins.
///
/// Sync is best effort: without a connection the app keeps working on the
/// local copy and catches up at the next sign-in.
class StateSync {
  /// Documents the server keeps (must match the backend's SYNCED_NAMES).
  static const synced = {'body', 'program.v2', 'favorites', 'profile.photo'};

  /// Off in widget tests (see test/flutter_test_config.dart).
  static bool enabled = true;

  static const Duration _timeout = Duration(seconds: 8);

  static Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  static Map<String, String>? _headers() {
    final token = AuthStore.session.value?.accessToken;
    if (token == null) return null;
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  /// Sends the local copy of [name] (after a local change).
  static Future<void> push(String name) async {
    if (!enabled || !synced.contains(name)) return;
    final headers = _headers();
    if (headers == null) return;
    try {
      final body = jsonEncode({
        'data': await UserStorage.readJson(name),
        'updated_at': await UserStorage.updatedAt(name) ?? 0,
      });
      await http
          .put(_uri('/me/state/$name'), headers: headers, body: body)
          .timeout(_timeout);
    } catch (error) {
      debugPrint('StateSync: push $name failed ($error)');
    }
  }

  /// On sign-in: takes newer server copies, sends newer local ones.
  static Future<void> pull() async {
    if (!enabled) return;
    final headers = _headers();
    if (headers == null) return;
    Map<String, dynamic> remote;
    try {
      final response = await http
          .get(_uri('/me/state'), headers: headers)
          .timeout(_timeout);
      if (response.statusCode != 200) return;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return;
      remote = decoded;
    } catch (error) {
      debugPrint('StateSync: pull failed ($error)');
      return;
    }
    for (final name in synced) {
      final entry = remote[name];
      final remoteTime = entry is Map ? (entry['updated_at'] as num?) : null;
      final localTime = await UserStorage.updatedAt(name);
      if (entry is Map &&
          remoteTime != null &&
          remoteTime > (localTime ?? -1)) {
        await UserStorage.writeJson(
          name,
          entry['data'],
          updatedAt: remoteTime.toInt(),
        );
      } else if (localTime != null && localTime > (remoteTime ?? -1)) {
        unawaited(push(name));
      }
    }
  }
}
