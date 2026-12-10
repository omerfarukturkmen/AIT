import 'package:flutter/foundation.dart';

class ApiConfig {
  // Override per device, e.g. Android emulator:
  // flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
  //
  // Release builds (App Store, Google Play, web) default to the live API, so
  // a store build made without --dart-define cannot ship pointing at
  // localhost. Debug and profile runs keep the local backend.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: kReleaseMode
        ? 'https://api.aitcoach.com'
        : 'http://127.0.0.1:8000',
  );
}
