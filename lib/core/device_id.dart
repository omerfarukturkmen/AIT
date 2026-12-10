import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Random id of this installation (of the browser profile on the web).
///
/// An account is registered to one device (backend devices.py), and this
/// id is how the server recognises it. It is created once, kept in secure
/// storage across sign-outs, and says nothing about the device itself.
/// Reinstalling the app or clearing the browser's site data makes a new
/// one, which counts as a new device.
class DeviceId {
  static const String _key = 'device_id';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static String? _cached;

  static Future<String> get() async {
    final cached = _cached;
    if (cached != null) return cached;
    String? stored;
    try {
      stored = await _storage.read(key: _key);
    } catch (error) {
      debugPrint('DeviceId: okunamadı ($error)');
    }
    if (stored != null && stored.length >= 16) return _cached = stored;

    final random = Random.secure();
    final bytes = List<int>.generate(24, (_) => random.nextInt(256));
    final created = base64Url.encode(bytes).replaceAll('=', '');
    try {
      await _storage.write(key: _key, value: created);
    } catch (error) {
      // Still usable for this run; the next start makes a new id.
      debugPrint('DeviceId: kaydedilemedi ($error)');
    }
    return _cached = created;
  }

  @visibleForTesting
  static void resetForTest() => _cached = null;
}
