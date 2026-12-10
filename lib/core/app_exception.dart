import '../l10n/analysis_messages.dart';
import '../l10n/app_localizations.dart';

enum ErrorKind {
  network,
  timeout,
  unauthorized,
  invalidCredentials,
  emailTaken,
  invalidInput,
  invalidCode,
  tooLarge,
  unsupportedMedia,
  rateLimited,
  notConfigured,
  unavailable,
  analysisFailed,
  server,
  unknown,

  /// The account is registered to another device; a code was e-mailed.
  deviceChangeRequired,

  /// The account changed devices too often recently.
  deviceLimit,

  /// The account moved to another device; this session ended.
  deviceReplaced,

  /// Free plan: today's videos are used up.
  dailyLimit,
}

/// Error with a user-safe message in the current language.
///
/// The backend answers in Turkish; its `detail` is shown only for Turkish
/// and never for 5xx responses (those may describe internals). A failed
/// analysis also carries a [code], which is shown in either language.
class AppException implements Exception {
  final ErrorKind kind;
  final String? serverDetail;
  final String? code;

  const AppException(this.kind, [this.serverDetail, this.code]);

  /// The backend's `detail`: a message, or `{code, message}` for errors the
  /// app handles (the one-device rules).
  static (String?, String?) parseDetail(Object? detail) {
    if (detail is String) return (detail, null);
    if (detail is Map) {
      final message = detail['message'];
      final code = detail['code'];
      return (message is String ? message : null, code is String ? code : null);
    }
    return (null, null);
  }

  /// [serverCode] (from [parseDetail]) picks the kind where it is known.
  factory AppException.fromStatus(
    int status, [
    String? detail,
    String? serverCode,
  ]) {
    final known = kindForServerCode(serverCode);
    if (known != null) return AppException(known, detail);
    final kind = switch (status) {
      400 => ErrorKind.invalidInput,
      401 => ErrorKind.unauthorized,
      409 => ErrorKind.emailTaken,
      413 => ErrorKind.tooLarge,
      415 => ErrorKind.unsupportedMedia,
      422 => ErrorKind.invalidInput,
      429 => ErrorKind.rateLimited,
      503 => ErrorKind.unavailable,
      >= 500 => ErrorKind.server,
      _ => ErrorKind.unknown,
    };
    return AppException(kind, status < 500 ? detail : null);
  }

  static ErrorKind? kindForServerCode(String? code) => switch (code) {
    'device_change_required' => ErrorKind.deviceChangeRequired,
    'device_limit' => ErrorKind.deviceLimit,
    'device_replaced' => ErrorKind.deviceReplaced,
    'invalid_code' => ErrorKind.invalidCode,
    'daily_limit' => ErrorKind.dailyLimit,
    _ => null,
  };

  String message(AppLocalizations l10n) {
    final known = analysisFailureText(l10n, code);
    if (known != null) return known;
    final detail = serverDetail;
    if (detail != null &&
        detail.isNotEmpty &&
        l10n.localeName.startsWith('tr')) {
      return detail;
    }
    return switch (kind) {
      ErrorKind.network => l10n.errorNetwork,
      ErrorKind.timeout => l10n.errorTimeout,
      ErrorKind.unauthorized => l10n.errorSessionExpired,
      ErrorKind.invalidCredentials => l10n.errorInvalidCredentials,
      ErrorKind.emailTaken => l10n.errorEmailTaken,
      ErrorKind.invalidInput => l10n.errorInvalidInput,
      ErrorKind.invalidCode => l10n.errorInvalidCode,
      ErrorKind.tooLarge => l10n.errorTooLarge,
      ErrorKind.unsupportedMedia => l10n.errorUnsupportedMedia,
      ErrorKind.rateLimited => l10n.errorRateLimited,
      ErrorKind.notConfigured => l10n.errorNotConfigured,
      ErrorKind.unavailable => l10n.errorUnavailable,
      ErrorKind.analysisFailed => l10n.errorAnalysisFailed,
      ErrorKind.server => l10n.errorServer,
      ErrorKind.unknown => l10n.errorUnknown,
      ErrorKind.deviceChangeRequired => l10n.errorDeviceChangeRequired,
      ErrorKind.deviceLimit => l10n.errorDeviceLimit,
      ErrorKind.deviceReplaced => l10n.errorDeviceReplaced,
      ErrorKind.dailyLimit => l10n.errorDailyLimit,
    };
  }

  @override
  String toString() => 'AppException($kind)';
}
