import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'user_storage.dart';

/// Optional profile photo, kept on this device for the signed-in user.
/// Without one, the app shows the user's initials.
class ProfilePhotoStore {
  static const _storageName = 'profile.photo';

  static final ValueNotifier<Uint8List?> _photo = ValueNotifier(null);

  static ValueListenable<Uint8List?> get photo => _photo;

  static Future<void> set(Uint8List bytes) async {
    _photo.value = bytes;
    await UserStorage.writeJson(_storageName, base64Encode(bytes));
  }

  static Future<void> remove() async {
    _photo.value = null;
    await UserStorage.remove(_storageName);
  }

  static Future<void> load() async {
    final stored = await UserStorage.readJson(_storageName);
    try {
      _photo.value = stored is String ? base64Decode(stored) : null;
    } on FormatException {
      _photo.value = null;
    }
  }

  static void clear() => _photo.value = null;
}
