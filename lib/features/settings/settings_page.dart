import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/app_exception.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/workout_reminders.dart';
import '../../core/state/app_settings_store.dart';
import '../../core/state/auth_store.dart';
import '../../core/state/navigation_store.dart';
import '../../core/state/user_data.dart';
import '../../core/state/workout_program_store.dart';
import '../../core/theme/app_theme.dart';
import '../../models/auth_session_model.dart';
import '../../widgets/app_card.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/page_scaffold.dart';
import '../auth/auth_page.dart';
import '../auth/password_reset_page.dart';
import '../auth/verify_email_sheet.dart';
import '../legal/legal_page.dart';

const String appVersion = '1.0.0';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  /// Turning reminders on asks for the notification permission (a user
  /// action, as Android 13+ and iOS expect) and schedules them.
  static Future<void> _setReminders(bool enabled) async {
    if (enabled) await WorkoutReminders.requestPermission();
    await AppSettingsStore.setWorkoutReminders(enabled);
    await WorkoutReminders.sync(WorkoutProgramStore.state.value.schedule);
  }

  static Future<void> _setLanguage(String languageCode) async {
    await AppSettingsStore.setLanguage(languageCode);
    // Reminder texts follow the app language.
    await WorkoutReminders.sync();
  }

  @override
  Widget build(BuildContext context) {
    // Light mode: the glass design of the other pages. Dark keeps this page.
    if (!context.isDark) return const _GlassSettings();
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ValueListenableBuilder<AppSettings>(
        valueListenable: AppSettingsStore.settings,
        builder: (context, settings, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xxl),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: PageScaffold.maxContentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionHeader(title: l10n.settingsAppearance),
                      SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text(l10n.settingsThemeLight),
                            icon: const Icon(Icons.light_mode_outlined),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text(l10n.settingsThemeDark),
                            icon: const Icon(Icons.dark_mode_outlined),
                          ),
                        ],
                        selected: {settings.themeMode},
                        onSelectionChanged: (value) =>
                            AppSettingsStore.setThemeMode(value.first),
                      ),
                      SectionHeader(title: l10n.settingsLanguage),
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: 'tr', label: Text('Türkçe')),
                          ButtonSegment(value: 'en', label: Text('English')),
                        ],
                        selected: {settings.languageCode},
                        onSelectionChanged: (value) =>
                            SettingsPage._setLanguage(value.first),
                      ),
                      SectionHeader(title: l10n.settingsVoice),
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: SwitchListTile(
                          value: settings.voiceFeedbackEnabled,
                          onChanged: AppSettingsStore.setVoiceFeedback,
                          title: Text(l10n.settingsVoiceTitle),
                          subtitle: Text(l10n.settingsVoiceBody),
                        ),
                      ),
                      SectionHeader(title: l10n.settingsReminders),
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: WorkoutReminders.supported
                            ? SwitchListTile(
                                key: const Key('reminders_switch'),
                                value: settings.workoutRemindersEnabled,
                                onChanged: _setReminders,
                                title: Text(l10n.settingsRemindersTitle),
                                subtitle: Text(l10n.settingsRemindersBody),
                              )
                            : ListTile(
                                leading: const Icon(
                                  Icons.notifications_off_outlined,
                                ),
                                title: Text(l10n.settingsRemindersTitle),
                                subtitle: Text(l10n.settingsRemindersWebBody),
                              ),
                      ),
                      const _AccountSection(),
                      SectionHeader(title: l10n.settingsLegal),
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (final document in LegalDocument.values)
                              ListTile(
                                leading: const Icon(Icons.description_outlined),
                                title: Text(document.title(l10n)),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                ),
                                onTap: () => LegalPage.open(context, document),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: Gap.xl),
                      Center(
                        child: Text(
                          l10n.settingsVersion(appVersion),
                          style: context.text.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Account actions shared by the light and dark settings pages. The
/// confirmation, sign-out and deletion steps are the same for both; only
/// the dialog's look follows the theme.
Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      if (!context.isDark) {
        return _GlassConfirmDialog(
          title: title,
          body: body,
          action: action,
          destructive: destructive,
        );
      }
      return AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.commonCancel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: context.colors.error,
                    foregroundColor: context.colors.onError,
                  )
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      );
    },
  );
  return result == true;
}

void _toSignIn(BuildContext context, [String? message]) {
  final messenger = ScaffoldMessenger.of(context);
  NavigationStore.go(AppTab.home);
  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const AuthPage()),
    (_) => false,
  );
  if (message != null) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

Future<void> _signOut(BuildContext context, {bool allDevices = false}) async {
  final l10n = context.l10n;
  final ok = await _confirm(
    context,
    title: allDevices ? l10n.settingsSignOutAll : l10n.settingsSignOut,
    body: allDevices ? l10n.settingsSignOutAllBody : l10n.settingsSignOutBody,
    action: l10n.settingsSignOut,
  );
  if (!ok || !context.mounted) return;
  await AuthStore.signOut(allDevices: allDevices);
  if (context.mounted) _toSignIn(context);
}

Future<void> _deleteAccount(BuildContext context) async {
  final l10n = context.l10n;
  final session = AuthStore.session.value;
  if (session == null) return;
  final ok = await _confirm(
    context,
    title: l10n.settingsDeleteTitle,
    body: l10n.settingsDeleteBody,
    action: l10n.settingsDeleteAction,
    destructive: true,
  );
  if (!ok || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  try {
    await AuthService.deleteAccount(session.accessToken);
    await UserData.deleteForCurrentUser();
    await AuthStore.signOut();
    if (context.mounted) _toSignIn(context, l10n.settingsDeleted);
  } on AppException catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(error.message(l10n))));
  }
}

class _AccountSection extends StatelessWidget {
  const _AccountSection();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<AuthSession?>(
      valueListenable: AuthStore.session,
      builder: (context, session, _) {
        final user = session?.user;
        if (user == null) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: l10n.settingsAccount),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.mail_outline_rounded),
                    title: Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      user.emailVerified
                          ? l10n.profileVerified
                          : l10n.profileNotVerified,
                    ),
                    trailing: user.emailVerified
                        ? Icon(
                            Icons.verified_rounded,
                            color: context.tokens.success,
                          )
                        : TextButton(
                            onPressed: () => VerifyEmailSheet.show(context),
                            child: Text(l10n.verifyAction),
                          ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.password_rounded),
                    title: Text(l10n.resetSetPassword),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PasswordResetPage(
                          initialEmail: user.email,
                          lockEmail: true,
                        ),
                      ),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.devices_rounded),
                    title: Text(l10n.settingsSignOutAll),
                    onTap: () => _signOut(context, allDevices: true),
                  ),
                  ListTile(
                    key: const Key('settings_sign_out'),
                    leading: const Icon(Icons.logout_rounded),
                    title: Text(l10n.settingsSignOut),
                    onTap: () => _signOut(context),
                  ),
                  ListTile(
                    key: const Key('settings_delete_account'),
                    leading: Icon(
                      Icons.delete_forever_outlined,
                      color: context.colors.error,
                    ),
                    title: Text(
                      l10n.settingsDeleteTitle,
                      style: TextStyle(color: context.colors.error),
                    ),
                    onTap: () => _deleteAccount(context),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Light mode: the glass design of the other pages. The stores, services and
// account actions are the dark page's; only the look differs.
// ---------------------------------------------------------------------------

class _GlassSettings extends StatelessWidget {
  const _GlassSettings();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const gap = SizedBox(height: Gap.md);
    return ValueListenableBuilder<AppSettings>(
      valueListenable: AppSettingsStore.settings,
      builder: (context, settings, _) {
        return GlassTabPage(
          title: l10n.settingsTitle,
          subtitle: l10n.settingsSubtitle,
          children: [
            _GlassSettingCard(
              icon: Icons.light_mode_outlined,
              title: l10n.settingsAppearance,
              body: l10n.settingsAppearanceBody,
              // The only blur on the page: the top card, over the waves.
              blur: true,
              below: GlassSegmented<ThemeMode>(
                key: const Key('settings_theme'),
                selected: settings.themeMode,
                onChanged: AppSettingsStore.setThemeMode,
                segments: [
                  GlassSegment(
                    value: ThemeMode.light,
                    label: l10n.settingsThemeLight,
                    icon: Icons.light_mode_outlined,
                  ),
                  GlassSegment(
                    value: ThemeMode.dark,
                    label: l10n.settingsThemeDark,
                    icon: Icons.dark_mode_outlined,
                  ),
                ],
              ),
            ),
            gap,
            _GlassSettingCard(
              icon: Icons.language_rounded,
              title: l10n.settingsLanguage,
              body: l10n.settingsLanguageBody,
              below: GlassSegmented<String>(
                key: const Key('settings_language'),
                selected: settings.languageCode,
                onChanged: SettingsPage._setLanguage,
                segments: const [
                  GlassSegment(value: 'tr', label: 'Türkçe'),
                  GlassSegment(value: 'en', label: 'English'),
                ],
              ),
            ),
            gap,
            _GlassSettingCard(
              icon: Icons.volume_up_outlined,
              title: l10n.settingsVoice,
              body: l10n.settingsVoiceBody,
              trailing: Semantics(
                label: l10n.settingsVoiceTitle,
                child: GlassSwitch(
                  key: const Key('voice_switch'),
                  value: settings.voiceFeedbackEnabled,
                  onChanged: AppSettingsStore.setVoiceFeedback,
                ),
              ),
            ),
            gap,
            // Only the Android and iOS apps can schedule reminders: the web
            // shows why, with no switch or arrow that would do nothing.
            if (WorkoutReminders.supported)
              _GlassSettingCard(
                icon: Icons.notifications_none_rounded,
                title: l10n.settingsReminders,
                subtitle: l10n.settingsRemindersTitle,
                body: l10n.settingsRemindersBody,
                trailing: Semantics(
                  label: l10n.settingsRemindersTitle,
                  child: GlassSwitch(
                    key: const Key('reminders_switch'),
                    value: settings.workoutRemindersEnabled,
                    onChanged: SettingsPage._setReminders,
                  ),
                ),
              )
            else
              _GlassSettingCard(
                key: const Key('reminders_unsupported'),
                icon: Icons.notifications_off_outlined,
                title: l10n.settingsReminders,
                subtitle: l10n.settingsRemindersTitle,
                body: l10n.settingsRemindersWebBody,
              ),
            const _GlassAccountCard(),
            gap,
            const _GlassLegalCard(),
            const SizedBox(height: Gap.xl),
            const _GlassBrandFooter(),
          ],
        );
      },
    );
  }
}

/// Frosted card: lime icon tile, title, optional subtitle and a line of
/// text, with a control beside it ([trailing]) or under it ([below]).
class _GlassSettingCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String body;
  final Widget? trailing;
  final Widget? below;
  final bool blur;

  const _GlassSettingCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.subtitle,
    this.trailing,
    this.below,
    this.blur = false,
  });

  @override
  Widget build(BuildContext context) {
    return FrostPanel(
      blur: blur,
      padding: const EdgeInsets.all(Gap.md + 2),
      child: Row(
        crossAxisAlignment: below == null
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          GlassIconTile(icon: icon, size: 48),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _GlassCardHeading(title),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: GlassTone.ink,
                      ),
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: GlassTone.body,
                  ),
                ),
                if (below != null) ...[
                  const SizedBox(height: Gap.md),
                  below!,
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: Gap.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _GlassCardHeading extends StatelessWidget {
  final String title;

  const _GlassCardHeading(this.title);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          height: 1.25,
          fontWeight: FontWeight.w800,
          color: GlassTone.ink,
        ),
      ),
    );
  }
}

/// Card with a heading and a group of rows on a lighter inset panel
/// (account, legal).
class _GlassGroupCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> rows;

  const _GlassGroupCard({
    super.key,
    required this.icon,
    required this.title,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final divider = Divider(
      height: 1,
      thickness: 1,
      indent: 48,
      color: GlassTone.ink.withValues(alpha: 0.1),
    );
    final r = BorderRadius.circular(18);
    return FrostPanel(
      blur: false,
      padding: const EdgeInsets.all(Gap.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GlassIconTile(icon: icon, size: 48),
              const SizedBox(width: Gap.md),
              Expanded(child: _GlassCardHeading(title)),
            ],
          ),
          const SizedBox(height: Gap.md),
          DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x52FFFFFF),
              borderRadius: r,
              border: Border.all(color: GlassTone.glassEdge),
            ),
            child: ClipRRect(
              borderRadius: r,
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, row) in rows.indexed) ...[
                      if (i > 0) divider,
                      row,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One row in a group: icon, title (and a line under it), and an arrow or
/// another control. The whole row is the touch target when it has an
/// action.
class _GlassRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color color;
  final int titleMaxLines;
  final bool emphasis;

  const _GlassRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.trailing,
    this.onTap,
    this.color = GlassTone.ink,
    this.titleMaxLines = 2,
    this.emphasis = false,
  });

  static Widget chevron([Color color = GlassTone.ink]) => Icon(
    Icons.chevron_right_rounded,
    color: color.withValues(alpha: 0.7),
  );

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.md + 2,
            vertical: Gap.sm + 2,
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: titleMaxLines,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: emphasis
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: color,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: subtitleColor ?? GlassTone.body,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: Gap.sm),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// E-mail and its verification, password, sign-out and deletion, all through
/// the same actions as the dark page. Hidden when signed out, as before.
class _GlassAccountCard extends StatelessWidget {
  const _GlassAccountCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final danger = context.colors.error;
    return ValueListenableBuilder<AuthSession?>(
      valueListenable: AuthStore.session,
      builder: (context, session, _) {
        final user = session?.user;
        if (user == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: Gap.md),
          child: _GlassGroupCard(
            key: const Key('settings_account'),
            icon: Icons.person_outline_rounded,
            title: l10n.settingsAccount,
            rows: [
              _GlassRow(
                key: const Key('settings_email'),
                icon: Icons.mail_outline_rounded,
                title: user.email,
                titleMaxLines: 1,
                emphasis: true,
                subtitle: user.emailVerified
                    ? l10n.profileVerified
                    : l10n.profileNotVerified,
                subtitleColor: user.emailVerified
                    ? null
                    : context.tokens.warning,
                trailing: user.emailVerified
                    ? Icon(
                        Icons.verified_rounded,
                        color: context.tokens.success,
                      )
                    : TextButton(
                        key: const Key('settings_verify'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppTheme.limeDeep,
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () => VerifyEmailSheet.show(context),
                        child: Text(l10n.verifyAction),
                      ),
              ),
              _GlassRow(
                key: const Key('settings_password'),
                icon: Icons.password_rounded,
                title: l10n.resetSetPassword,
                trailing: _GlassRow.chevron(),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PasswordResetPage(
                      initialEmail: user.email,
                      lockEmail: true,
                    ),
                  ),
                ),
              ),
              _GlassRow(
                key: const Key('settings_sign_out_all'),
                icon: Icons.devices_rounded,
                title: l10n.settingsSignOutAll,
                trailing: _GlassRow.chevron(),
                onTap: () => _signOut(context, allDevices: true),
              ),
              _GlassRow(
                key: const Key('settings_sign_out'),
                icon: Icons.logout_rounded,
                title: l10n.settingsSignOut,
                trailing: _GlassRow.chevron(),
                onTap: () => _signOut(context),
              ),
              // Red, on a faint red wash; still asks for confirmation.
              Material(
                color: danger.withValues(alpha: 0.06),
                child: _GlassRow(
                  key: const Key('settings_delete_account'),
                  icon: Icons.delete_forever_outlined,
                  title: l10n.settingsDeleteTitle,
                  color: danger,
                  trailing: _GlassRow.chevron(danger),
                  onTap: () => _deleteAccount(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GlassLegalCard extends StatelessWidget {
  const _GlassLegalCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _GlassGroupCard(
      icon: Icons.description_outlined,
      title: l10n.settingsLegal,
      rows: [
        for (final document in LegalDocument.values)
          _GlassRow(
            key: Key('legal_${document.name}'),
            icon: Icons.description_outlined,
            title: document.title(l10n),
            trailing: _GlassRow.chevron(),
            onTap: () => LegalPage.open(context, document),
          ),
      ],
    );
  }
}

/// Logo, wordmark and the app version from [appVersion].
class _GlassBrandFooter extends StatelessWidget {
  const _GlassBrandFooter();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.settingsVersion(appVersion),
      excludeSemantics: true,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandMark(size: 30),
              const SizedBox(width: Gap.sm),
              const Wordmark(size: 18),
              Container(
                width: 1,
                height: 22,
                margin: const EdgeInsets.symmetric(horizontal: Gap.md),
                color: GlassTone.ink.withValues(alpha: 0.25),
              ),
              const Text(
                'v$appVersion',
                key: Key('settings_version'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: GlassTone.body,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Confirmation on frosted glass: cancel, and the action in lime, or in red
/// when it cannot be undone.
class _GlassConfirmDialog extends StatelessWidget {
  final String title;
  final String body;
  final String action;
  final bool destructive;

  const _GlassConfirmDialog({
    required this.title,
    required this.body,
    required this.action,
    required this.destructive,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final danger = context.colors.error;
    return Theme(
      data: glassFormTheme(Theme.of(context)),
      child: Dialog(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(Gap.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: GlassSheet(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Gap.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 20,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: GlassTone.ink,
                    ),
                  ),
                  const SizedBox(height: Gap.sm),
                  Text(
                    body,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.45,
                      color: GlassTone.body,
                    ),
                  ),
                  const SizedBox(height: Gap.xl),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: Gap.sm,
                    runSpacing: Gap.sm,
                    children: [
                      TextButton(
                        key: const Key('confirm_cancel'),
                        onPressed: () => Navigator.of(context).pop(false),
                        child: Text(l10n.commonCancel),
                      ),
                      FilledButton(
                        key: const Key('confirm_action'),
                        style: FilledButton.styleFrom(
                          backgroundColor: destructive
                              ? danger
                              : AppTheme.lime,
                          foregroundColor: destructive
                              ? context.colors.onError
                              : GlassTone.ink,
                        ),
                        onPressed: () => Navigator.of(context).pop(true),
                        child: Text(action),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
