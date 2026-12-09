import 'package:flutter/widgets.dart';

/// Google's own sign-in button. Only the web build has one (see
/// `google_web_button_web.dart`); elsewhere this is never shown.
Widget googleWebButton({
  required bool isSignUp,
  required bool isDark,
  required double width,
  required String locale,
}) => const SizedBox.shrink();
