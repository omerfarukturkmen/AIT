import 'dart:async';

import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/app_exception.dart';
import '../../core/app_navigator.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/glass.dart';
import '../../widgets/glow_card.dart';
import 'auth_validators.dart';
import 'widgets/auth_feedback.dart';
import 'widgets/auth_text_field.dart';

/// Shown when the account is registered to another device: one membership
/// works on one device. The server has e-mailed a code; entering it moves
/// the account here and signs the other device out.
class DeviceChangeSheet extends StatefulWidget {
  final Future<Map<String, dynamic>> Function(String code) submit;
  final Future<void> Function() resend;

  const DeviceChangeSheet({
    super.key,
    required this.submit,
    required this.resend,
  });

  /// [AuthService.deviceChangePrompt]: resolves to the sign-in response,
  /// or null when the user cancels.
  static Future<Map<String, dynamic>?> prompt({
    required Future<Map<String, dynamic>> Function(String code) submit,
    required Future<void> Function() resend,
  }) async {
    final context = AppNavigator.key.currentContext;
    if (context == null) return null;
    final glass = !context.isDark;
    final sheet = DeviceChangeSheet(submit: submit, resend: resend);
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: glass ? Colors.transparent : null,
      elevation: glass ? 0 : null,
      builder: (context) => glass
          ? Theme(
              data: glassFormTheme(Theme.of(context)),
              child: GlassSheet(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(top: Gap.xl),
                  child: sheet,
                ),
              ),
            )
          : sheet,
    );
  }

  @override
  State<DeviceChangeSheet> createState() => _DeviceChangeSheetState();
}

class _DeviceChangeSheetState extends State<DeviceChangeSheet> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  bool _isLoading = false;
  String? _error;
  String? _info;
  int _resendSeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // The first code went out with the refused sign-in.
    _startResendTimer();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _startResendTimer() {
    _resendSeconds = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _resendSeconds <= 1) {
        timer.cancel();
        if (mounted) setState(() => _resendSeconds = 0);
        return;
      }
      setState(() => _resendSeconds--);
    });
  }

  Future<void> _resend() async {
    final l10n = context.l10n;
    setState(() {
      _error = null;
      _info = null;
      _isLoading = true;
    });
    try {
      await widget.resend();
      if (!mounted) return;
      setState(() => _info = l10n.verifyCodeSent);
      _startResendTimer();
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message(l10n));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    setState(() {
      _error = null;
      _info = null;
      _isLoading = true;
    });
    try {
      final result = await widget.submit(_codeController.text);
      if (mounted) Navigator.of(context).pop(result);
    } on AppException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message(l10n);
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final secondary = context.text.bodyMedium?.copyWith(
      color: context.tokens.textSecondary,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        Gap.page,
        0,
        Gap.page,
        Gap.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.deviceChangeTitle, style: context.text.titleLarge),
              const SizedBox(height: Gap.sm),
              Text(l10n.deviceChangeBody, style: context.text.bodyMedium),
              const SizedBox(height: Gap.md),
              Text(l10n.deviceChangeCodePrompt, style: secondary),
              const SizedBox(height: Gap.xl),
              AuthTextField(
                key: const Key('device_code'),
                controller: _codeController,
                label: l10n.resetCode,
                hint: l10n.validationCode,
                icon: Icons.pin_outlined,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: 6,
                textInputAction: TextInputAction.done,
                validator: AuthValidators(l10n).code,
                enabled: !_isLoading,
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_error != null || _info != null) ...[
                const SizedBox(height: Gap.md),
                AuthMessageBanner(
                  message: _error ?? _info!,
                  type: _error != null
                      ? AuthMessageType.error
                      : AuthMessageType.info,
                ),
              ],
              const SizedBox(height: Gap.lg),
              AuthSubmitButton(
                key: const Key('device_submit'),
                label: l10n.deviceChangeAction,
                loadingLabel: l10n.commonPleaseWait,
                isLoading: _isLoading,
                onPressed: _submit,
              ),
              const SizedBox(height: Gap.sm),
              TextButton(
                onPressed: _isLoading || _resendSeconds > 0 ? null : _resend,
                child: Text(
                  _resendSeconds > 0
                      ? l10n.resetResendIn(_resendSeconds)
                      : l10n.verifyResend,
                ),
              ),
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () => Navigator.of(context).pop(),
                child: Text(l10n.commonCancel),
              ),
              const SizedBox(height: Gap.sm),
              Text(
                l10n.deviceChangeLimitNote,
                textAlign: TextAlign.center,
                style: context.text.bodySmall?.copyWith(
                  color: context.tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
