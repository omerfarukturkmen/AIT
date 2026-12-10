import 'package:flutter/foundation.dart';

import '../app_exception.dart';
import 'auth_store.dart';

/// Ends the session when the server says the account moved to another
/// device (one device per account), and keeps the reason for the sign-in
/// screen to show.
class SessionGuard {
  /// Why the last session ended; the sign-in screen shows it once.
  static final ValueNotifier<AppException?> notice = ValueNotifier(null);

  /// Opens the sign-in screen over everything; set by the app.
  static VoidCallback? openSignIn;

  /// Called with every error from the backend.
  static Future<void> report(AppException error) async {
    if (error.kind != ErrorKind.deviceReplaced) return;
    notice.value = error;
    // Several requests can fail at once; act on the first only. During
    // start-up there is no session yet and the splash screen moves on.
    if (!AuthStore.isSignedIn) return;
    await AuthStore.signOut();
    openSignIn?.call();
  }

  /// The pending reason, cleared so it is shown only once.
  static AppException? takeNotice() {
    final pending = notice.value;
    notice.value = null;
    return pending;
  }
}
