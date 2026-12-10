import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../models/auth_session_model.dart';
import '../api_config.dart';
import '../app_exception.dart';
import 'auth_service.dart';

enum SocialProvider { google, apple }

/// Build-time configuration (see docs/SOSYAL_GIRIS_KURULUMU.md):
/// - `GOOGLE_SERVER_CLIENT_ID`: Google "Web application" OAuth client id.
///   Android/iOS use it as the server client id, the web app as its client id.
/// - `GOOGLE_IOS_CLIENT_ID`: Google "iOS" OAuth client id.
/// - `APPLE_SIGN_IN_ENABLED=true`: Sign in with Apple on iOS/macOS.
/// - `APPLE_SERVICE_ID`: Apple Services ID; turns Apple on for web/Android.
/// - `APPLE_REDIRECT_URI` (optional): the Services ID's return URL. Defaults
///   to the web page's own address on web and to the backend's
///   `/auth/apple/callback` on Android.
abstract final class SocialSignInConfig {
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );
  static const appleEnabled = bool.fromEnvironment('APPLE_SIGN_IN_ENABLED');
  static const appleServiceId = String.fromEnvironment('APPLE_SERVICE_ID');
  static const appleRedirectUri = String.fromEnvironment('APPLE_REDIRECT_URI');
}

class SocialSignIn {
  static Future<void>? _googleInit;

  static bool get _isApplePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static bool get _isMobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// True when the provider is configured and works on this platform.
  static bool isAvailable(SocialProvider provider) => switch (provider) {
    SocialProvider.google =>
      (kIsWeb || _isMobile) &&
          SocialSignInConfig.googleServerClientId.isNotEmpty,
    SocialProvider.apple =>
      (_isApplePlatform && SocialSignInConfig.appleEnabled) ||
          ((kIsWeb || _isAndroid) &&
              SocialSignInConfig.appleServiceId.isNotEmpty),
  };

  /// On web Google allows sign-in only through its own rendered button
  /// (see `google_web_button.dart`); the result arrives on
  /// [googleWebSignIns] instead of from [signIn].
  static bool get usesGoogleWebButton =>
      kIsWeb && isAvailable(SocialProvider.google);

  static Future<void> initGoogle() => _googleInit ??= GoogleSignIn.instance
      .initialize(
        clientId: kIsWeb
            ? SocialSignInConfig.googleServerClientId
            : (SocialSignInConfig.googleIosClientId.isEmpty
                  ? null
                  : SocialSignInConfig.googleIosClientId),
        // Not supported on web: there the client id is the web client.
        serverClientId: kIsWeb ? null : SocialSignInConfig.googleServerClientId,
      )
      .catchError((Object error) {
        _googleInit = null;
        throw error;
      });

  /// Web only: one pending AIT session per sign-in made with Google's
  /// button. Each future fails with [AppException] if the exchange fails.
  static Stream<Future<AuthSession>> googleWebSignIns() async* {
    await initGoogle();
    yield* GoogleSignIn.instance.authenticationEvents
        .handleError(
          (Object _) {},
          // Closing Google's pop-up is not an error worth showing.
          test: (error) =>
              error is GoogleSignInException &&
              error.code == GoogleSignInExceptionCode.canceled,
        )
        .where((event) => event is GoogleSignInAuthenticationEventSignIn)
        .map(
          (event) => _exchangeGoogle(
            (event as GoogleSignInAuthenticationEventSignIn).user,
          ),
        );
  }

  static Future<AuthSession> _exchangeGoogle(GoogleSignInAccount account) {
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      return Future.error(const AppException(ErrorKind.unknown));
    }
    return AuthService.socialSignIn(provider: 'google', idToken: idToken);
  }

  /// Forgets the Google account chosen in this app, so the next sign-in asks
  /// again. Safe to call when Google sign-in is not configured.
  static Future<void> signOutGoogle() async {
    if (_googleInit == null) return;
    try {
      await _googleInit;
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Signing out of AIT must not fail because of Google.
    }
  }

  /// Signs in with the provider and exchanges its ID token for an AIT
  /// session. Returns null if the user cancelled.
  static Future<AuthSession?> signIn(SocialProvider provider) async {
    if (!isAvailable(provider)) {
      throw const AppException(ErrorKind.notConfigured);
    }
    return switch (provider) {
      SocialProvider.google => _google(),
      SocialProvider.apple => _apple(),
    };
  }

  static Future<AuthSession?> _google() async {
    if (kIsWeb) throw const AppException(ErrorKind.notConfigured);
    try {
      await initGoogle();
      final account = await GoogleSignIn.instance.authenticate();
      return await _exchangeGoogle(account);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      throw const AppException(ErrorKind.unknown);
    }
  }

  static Future<AuthSession?> _apple() async {
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        // Web and Android sign in through Apple's web flow with the
        // Services ID; iOS/macOS use the native sheet and ignore this.
        webAuthenticationOptions: _isApplePlatform
            ? null
            : WebAuthenticationOptions(
                clientId: SocialSignInConfig.appleServiceId,
                redirectUri: _appleRedirectUri(),
              ),
      );
      final token = credential.identityToken;
      if (token == null) throw const AppException(ErrorKind.unknown);
      final name = [
        credential.givenName,
        credential.familyName,
      ].whereType<String>().where((part) => part.trim().isNotEmpty).join(' ');
      return await AuthService.socialSignIn(
        provider: 'apple',
        idToken: token,
        fullName: name.isEmpty ? null : name,
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) return null;
      throw const AppException(ErrorKind.unknown);
    } on SignInWithAppleCredentialsException catch (error) {
      // Web: closing Apple's pop-up is reported as "popup_closed_by_user".
      if (error.message.contains('popup_closed_by_user')) return null;
      throw const AppException(ErrorKind.unknown);
    }
  }

  static Uri _appleRedirectUri() {
    const configured = SocialSignInConfig.appleRedirectUri;
    if (configured.isNotEmpty) return Uri.parse(configured);
    if (kIsWeb) return Uri.parse('${Uri.base.origin}/');
    final base = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base/auth/apple/callback');
  }
}
