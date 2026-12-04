import 'dart:async';

import 'package:flutter_application_1/core/services/state_sync.dart';

/// Runs before every test file: no server sync unless a test turns it on.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  StateSync.enabled = false;
  await testMain();
}
