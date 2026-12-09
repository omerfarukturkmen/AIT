import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as gsi;

/// Google's own sign-in button (Google Identity Services). On web Google
/// signs users in only through this button; the result arrives on
/// `SocialSignIn.googleWebSignIns`.
Widget googleWebButton({
  required bool isSignUp,
  required bool isDark,
  required double width,
  required String locale,
}) => SizedBox(
  height: 44,
  child: Center(
    child: gsi.renderButton(
      configuration: gsi.GSIButtonConfiguration(
        type: gsi.GSIButtonType.standard,
        theme: isDark
            ? gsi.GSIButtonTheme.filledBlack
            : gsi.GSIButtonTheme.outline,
        size: gsi.GSIButtonSize.large,
        text: isSignUp
            ? gsi.GSIButtonText.signupWith
            : gsi.GSIButtonText.continueWith,
        shape: gsi.GSIButtonShape.rectangular,
        logoAlignment: gsi.GSIButtonLogoAlignment.center,
        // Google caps the button at 400 px.
        minimumWidth: width.clamp(200, 400),
        locale: locale,
      ),
    ),
  ),
);
