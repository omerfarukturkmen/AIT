import 'dart:async';

import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/app_exception.dart';
import '../../core/services/auth_service.dart';
import '../../core/state/auth_store.dart';
import '../../core/state/user_data.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/glass.dart';
import '../../widgets/glow_card.dart';
import '../auth/auth_validators.dart';
import '../auth/widgets/auth_feedback.dart';
import '../auth/widgets/auth_text_field.dart';

/// Confirms "delete my account" with proof that the owner asks, not just
/// someone holding the unlocked phone: the password, or a code e-mailed to
/// the account address (Google/Apple accounts have no password, and anyone
/// can forget theirs). The server enforces the same rule.
///
/// Resolves to true once the account is deleted and the user signed out.
class DeleteAccountSheet extends StatefulWidget {
  const DeleteAccountSheet({super.key});

  static Future<bool> show(BuildContext context) async {
    // Light theme: the frosted sheet of the glass pages.
    final glass = !context.isDark;
    final deleted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: glass ? Colors.transparent : null,
      elevation: glass ? 0 : null,
      builder: (context) => glass
          ? Theme(
              data: glassFormTheme(Theme.of(context)),
              child: const GlassSheet(
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                child: Padding(
                  padding: EdgeInsets.only(top: Gap.xl),
                  child: DeleteAccountSheet(),
                ),
              ),
            )
          : const DeleteAccountSheet(),
    );
    return deleted == true;
  }

  @override
  State<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<DeleteAccountSheet> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _codeController = TextEditingController();
  late bool _usePassword =
      AuthStore.session.value?.user.hasPassword ?? true;
  bool _codeSent = false;
  bool _isLoading = false;
  String? _error;
  String? _info;
  int _resendSeconds = 0;
  Timer? _timer;

  @override
  void dispose() {
    _passwordController.dispose();
    _codeController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _switchToCode() {
    setState(() {
      _usePassword = false;
      _error = null;
    });
    if (!_codeSent) _sendCode();
  }

  Future<void> _sendCode() async {
    final session = AuthStore.session.value;
    if (session == null) return;
    final l10n = context.l10n;
    setState(() {
      _error = null;
      _info = null;
      _isLoading = true;
    });
    try {
      await AuthService.requestAccountDeletionCode(session.accessToken);
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _info = l10n.settingsDeleteCodeSent;
        _resendSeconds = 60;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted || _resendSeconds <= 1) {
          timer.cancel();
          if (mounted) setState(() => _resendSeconds = 0);
          return;
        }
        setState(() => _resendSeconds--);
      });
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.message(l10n));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _delete() async {
    final session = AuthStore.session.value;
    if (session == null || !_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    setState(() {
      _error = null;
      _isLoading = true;
    });
    try {
      await AuthService.deleteAccount(
        session.accessToken,
        password: _usePassword ? _passwordController.text : null,
        code: _usePassword ? null : _codeController.text,
      );
      await UserData.deleteForCurrentUser();
      await AuthStore.signOut();
      if (mounted) Navigator.of(context).pop(true);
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
    final validators = AuthValidators(l10n);
    final email = AuthStore.session.value?.user.email ?? '';
    final error = context.colors.error;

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
              Text(
                l10n.settingsDeleteTitle,
                style: context.text.titleLarge?.copyWith(color: error),
              ),
              const SizedBox(height: Gap.sm),
              Text(l10n.settingsDeleteBody, style: context.text.bodyMedium),
              const SizedBox(height: Gap.md),
              Text(
                _usePassword
                    ? l10n.settingsDeletePasswordPrompt
                    : l10n.settingsDeleteCodePrompt(email),
                style: context.text.bodyMedium?.copyWith(
                  color: context.tokens.textSecondary,
                ),
              ),
              const SizedBox(height: Gap.xl),
              if (_usePassword)
                AuthTextField(
                  key: const Key('delete_password'),
                  controller: _passwordController,
                  label: l10n.authPassword,
                  icon: Icons.lock_outline_rounded,
                  isPassword: true,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  validator: validators.loginPassword,
                  enabled: !_isLoading,
                  onFieldSubmitted: (_) => _delete(),
                )
              else if (_codeSent)
                AuthTextField(
                  key: const Key('delete_code'),
                  controller: _codeController,
                  label: l10n.resetCode,
                  hint: l10n.validationCode,
                  icon: Icons.pin_outlined,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  maxLength: 6,
                  textInputAction: TextInputAction.done,
                  validator: validators.code,
                  enabled: !_isLoading,
                  onFieldSubmitted: (_) => _delete(),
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
              if (_usePassword || _codeSent)
                FilledButton(
                  key: const Key('delete_submit'),
                  style: FilledButton.styleFrom(
                    backgroundColor: error,
                    foregroundColor: context.colors.onError,
                    // Plain red, without any themed gradient.
                    backgroundBuilder: (_, _, child) =>
                        child ?? const SizedBox.shrink(),
                  ),
                  onPressed: _isLoading ? null : _delete,
                  child: Text(
                    _isLoading
                        ? l10n.commonPleaseWait
                        : l10n.settingsDeleteAction,
                  ),
                )
              else
                FilledButton(
                  key: const Key('delete_send_code'),
                  onPressed: _isLoading ? null : _sendCode,
                  child: Text(
                    _isLoading ? l10n.commonPleaseWait : l10n.resetSendCode,
                  ),
                ),
              const SizedBox(height: Gap.sm),
              if (_usePassword)
                TextButton(
                  key: const Key('delete_use_code'),
                  onPressed: _isLoading ? null : _switchToCode,
                  child: Text(l10n.settingsDeleteUseCode),
                )
              else ...[
                if (_codeSent)
                  TextButton(
                    onPressed: _isLoading || _resendSeconds > 0
                        ? null
                        : _sendCode,
                    child: Text(
                      _resendSeconds > 0
                          ? l10n.resetResendIn(_resendSeconds)
                          : l10n.verifyResend,
                    ),
                  ),
                if (AuthStore.session.value?.user.hasPassword ?? false)
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => setState(() {
                            _usePassword = true;
                            _error = null;
                            _info = null;
                          }),
                    child: Text(l10n.settingsDeleteUsePassword),
                  ),
              ],
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: Text(l10n.commonCancel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
