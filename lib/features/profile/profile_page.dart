import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app.dart';
import '../../core/state/analysis_history_store.dart';
import '../../core/state/auth_store.dart';
import '../../core/state/favorite_exercises_store.dart';
import '../../core/state/profile_photo_store.dart';
import '../../core/state/workout_program_store.dart';
import '../../core/theme/app_theme.dart';
import '../../data/exercise_catalog.dart';
import '../../models/analysis_result_model.dart';
import '../../models/auth_session_model.dart';
import '../../widgets/app_card.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/page_scaffold.dart';
import '../auth/verify_email_sheet.dart';
import '../exercise_detail/exercise_detail_page.dart';
import '../navigation/app_menu.dart';
import 'achievements.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<AuthSession?>(
      valueListenable: AuthStore.session,
      builder: (context, session, _) {
        return ValueListenableBuilder<List<AnalysisResult>>(
          valueListenable: AnalysisHistoryStore.results,
          builder: (context, results, _) {
            final user = session?.user;
            // Light mode uses the glass look of the home page; dark mode
            // keeps the standard page.
            if (!context.isDark) {
              return _GlassProfile(user: user, results: results);
            }
            return PageScaffold(
              title: l10n.profileTitle,
              children: [
                if (user != null) _ProfileHeader(user: user),
                const SizedBox(height: Gap.md),
                Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        label: l10n.profileAnalyses,
                        value: '${results.length}',
                        icon: Icons.insights_rounded,
                      ),
                    ),
                    const SizedBox(width: Gap.md),
                    Expanded(
                      child: StatTile(
                        label: l10n.homeAverageScore,
                        value: '${AnalysisHistoryStore.averageScore}',
                        icon: Icons.speed_rounded,
                      ),
                    ),
                    const SizedBox(width: Gap.md),
                    Expanded(
                      child: StatTile(
                        label: l10n.homeBestScore,
                        value: '${AnalysisHistoryStore.bestScore}',
                        icon: Icons.emoji_events_outlined,
                      ),
                    ),
                  ],
                ),
                SectionHeader(title: l10n.profileAchievements),
                _AchievementGrid(results: results),
                const _Favorites(),
              ],
            );
          },
        );
      },
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final AuthUser user;

  const _ProfileHeader({required this.user});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      child: Row(
        children: [
          _ProfilePhoto(user: user),
          const SizedBox(width: Gap.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user.fullName, style: context.text.titleLarge),
                const SizedBox(height: 2),
                Text(user.email, style: context.text.bodySmall),
                const SizedBox(height: Gap.sm),
                Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.xs,
                  children: [
                    _StarsPill(),
                    if (user.emailVerified)
                      Pill(
                        label: l10n.profileVerified,
                        icon: Icons.verified_rounded,
                        color: context.tokens.success,
                      )
                    else
                      InkWell(
                        onTap: () => VerifyEmailSheet.show(context),
                        borderRadius: BorderRadius.circular(999),
                        child: Pill(
                          label: l10n.profileNotVerified,
                          icon: Icons.error_outline_rounded,
                          color: context.tokens.warning,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Weekly program streak, e.g. "★ 3-week streak".
class _StarsPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ProgramState>(
      valueListenable: WorkoutProgramStore.state,
      builder: (context, _, _) => Pill(
        key: const Key('profile_stars'),
        label: context.l10n.programStars(WorkoutProgramStore.stars),
        icon: Icons.star_rounded,
        color: const Color(0xFFE0A100),
      ),
    );
  }
}

/// Lets the user pick a photo from the gallery; it is kept on this device.
Future<void> _pickProfilePhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 512,
    maxHeight: 512,
    imageQuality: 85,
  );
  if (file == null) return;
  await ProfilePhotoStore.set(await file.readAsBytes());
}

/// Choose a new photo, or remove the current one.
void _showPhotoOptions(BuildContext context, bool hasPhoto) {
  final l10n = context.l10n;
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('photo_choose'),
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(l10n.profilePhotoChoose),
            onTap: () {
              Navigator.of(sheetContext).pop();
              _pickProfilePhoto();
            },
          ),
          if (hasPhoto)
            ListTile(
              key: const Key('photo_remove'),
              leading: Icon(
                Icons.delete_outline_rounded,
                color: sheetContext.tokens.danger,
              ),
              title: Text(l10n.profilePhotoRemove),
              onTap: () {
                Navigator.of(sheetContext).pop();
                ProfilePhotoStore.remove();
              },
            ),
        ],
      ),
    ),
  );
}

/// Initials, or the photo the user chose. Tapping it adds, changes or
/// removes the photo; the photo stays optional.
class _ProfilePhoto extends StatelessWidget {
  final AuthUser user;

  const _ProfilePhoto({required this.user});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: ProfilePhotoStore.photo,
      builder: (context, photo, _) => Semantics(
        button: true,
        label: context.l10n.profilePhotoEdit,
        child: InkWell(
          key: const Key('profile_photo'),
          customBorder: const CircleBorder(),
          onTap: () => _showPhotoOptions(context, photo != null),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: context.colors.primaryContainer,
                backgroundImage: photo == null ? null : MemoryImage(photo),
                child: photo == null
                    ? Text(
                        user.initials,
                        style: context.text.titleLarge?.copyWith(
                          color: context.colors.onPrimaryContainer,
                        ),
                      )
                    : null,
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: CircleAvatar(
                  radius: 11,
                  backgroundColor: context.colors.primary,
                  child: Icon(
                    Icons.photo_camera_rounded,
                    size: 13,
                    color: context.colors.onPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AchievementGrid extends StatelessWidget {
  final List<AnalysisResult> results;

  const _AchievementGrid({required this.results});

  @override
  Widget build(BuildContext context) {
    final items = achievementsFor(context.l10n, results);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 560 ? 3 : 2;
        final width = (constraints.maxWidth - Gap.md * (columns - 1)) / columns;
        return Wrap(
          spacing: Gap.md,
          runSpacing: Gap.md,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: _AchievementTile(item: item),
              ),
          ],
        );
      },
    );
  }
}

class _AchievementTile extends StatelessWidget {
  final Achievement item;

  const _AchievementTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = !item.unlocked;
    return Semantics(
      label:
          '${item.title}, ${item.unlocked ? l10n.achievementUnlocked : l10n.achievementLocked}. ${item.description}',
      excludeSemantics: true,
      child: AppCard(
        padding: const EdgeInsets.all(Gap.md + 2),
        child: Opacity(
          opacity: muted ? 0.55 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(
                icon: muted ? Icons.lock_outline_rounded : item.icon,
                color: muted
                    ? context.tokens.textTertiary
                    : context.tokens.warning,
                size: 36,
              ),
              const SizedBox(height: Gap.sm),
              Text(item.title, style: context.text.titleSmall),
              const SizedBox(height: 2),
              Text(
                item.description,
                style: context.text.bodySmall,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Favorites extends StatelessWidget {
  const _Favorites();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<Set<ExerciseId>>(
      valueListenable: FavoriteExercisesStore.favorites,
      builder: (context, favorites, _) {
        if (favorites.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: l10n.profileFavorites),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final exercise in favorites)
                    ListTile(
                      leading: IconBadge(icon: exercise.icon, size: 36),
                      title: Text(exercise.title(l10n)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ExerciseDetailPage(exercise: exercise),
                        ),
                      ),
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
// Light mode: the home page's glass look (metal backdrop, frosted panels).
// ---------------------------------------------------------------------------

/// Bronze for earned achievements, on a pale peach tile.
const Color _bronze = Color(0xFFC2410C);
const Color _bronzeWash = Color(0xFFFBE2D4);

/// Secondary text and icons of locked achievements.
const Color _lockedInk = Color(0xFF56565C);

class _GlassProfile extends StatelessWidget {
  final AuthUser? user;
  final List<AnalysisResult> results;

  const _GlassProfile({required this.user, required this.results});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = this.user;
    return GlassTabPage(
      title: l10n.profileTitle,
      subtitle: l10n.profileSubtitle,
      children: [
        if (user != null) ...[
          _GlassProfileCard(user: user),
          const SizedBox(height: Gap.md),
        ],
        Row(
          children: [
            Expanded(
              child: _GlassStat(
                icon: Icons.insights_rounded,
                value: '${results.length}',
                label: l10n.profileAnalyses,
              ),
            ),
            const SizedBox(width: Gap.sm + 2),
            Expanded(
              child: _GlassStat(
                icon: Icons.speed_rounded,
                value: '${AnalysisHistoryStore.averageScore}',
                label: l10n.homeAverageScore,
              ),
            ),
            const SizedBox(width: Gap.sm + 2),
            Expanded(
              child: _GlassStat(
                icon: Icons.emoji_events_outlined,
                value: '${AnalysisHistoryStore.bestScore}',
                label: l10n.homeBestScore,
              ),
            ),
          ],
        ),
        _GlassHeading(l10n.profileAchievements),
        _GlassAchievementGrid(results: results),
        const _GlassFavorites(),
        const SizedBox(height: Gap.xl),
        FrostPanel(
          key: const Key('profile_settings'),
          radius: 20,
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.lg,
            vertical: Gap.md,
          ),
          onTap: () => AppMenu.open(context, MenuPage.settings),
          child: Row(
            children: [
              const _GlassIconTile(icon: Icons.settings_outlined),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Text(
                  l10n.profileAccountSettings,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: GlassTone.ink,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: GlassTone.ink,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Dark section title on the light part of the backdrop ("Achievements").
class _GlassHeading extends StatelessWidget {
  final String title;

  const _GlassHeading(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Gap.xl, bottom: Gap.md),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: GlassTone.ink,
          ),
        ),
      ),
    );
  }
}

/// Small frosted square behind an icon.
class _GlassIconTile extends StatelessWidget {
  final IconData icon;

  const _GlassIconTile({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: GlassTone.softFill,
        border: Border.all(color: GlassTone.glassEdge),
      ),
      child: Icon(icon, size: 22, color: GlassTone.ink),
    );
  }
}

/// Photo or initials, name, e-mail, star streak and e-mail status.
class _GlassProfileCard extends StatelessWidget {
  final AuthUser user;

  const _GlassProfileCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FrostPanel(
      padding: const EdgeInsets.all(Gap.lg),
      child: Row(
        children: [
          _GlassProfilePhoto(user: user),
          const SizedBox(width: Gap.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.fullName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                    color: GlassTone.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: GlassTone.muted,
                  ),
                ),
                const SizedBox(height: Gap.sm + 2),
                Wrap(
                  spacing: Gap.sm,
                  runSpacing: Gap.xs + 2,
                  children: [
                    const _GlassStarsPill(),
                    if (user.emailVerified)
                      _GlassPill(
                        icon: Icons.verified_rounded,
                        label: l10n.profileVerified,
                        background: const Color(0xFFD7F2E1),
                        foreground: const Color(0xFF166534),
                      )
                    else
                      _GlassPill(
                        icon: Icons.error_outline_rounded,
                        label: l10n.profileNotVerified,
                        background: const Color(0xFFFFE7CC),
                        foreground: const Color(0xFF9A4A00),
                        onTap: () => VerifyEmailSheet.show(context),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded status chip with an icon, in a pale tint of its color.
class _GlassPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  const _GlassPill({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(999);
    return Material(
      color: background,
      borderRadius: r,
      child: InkWell(
        onTap: onTap,
        borderRadius: r,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Weekly program streak, e.g. "★ 3-week streak".
class _GlassStarsPill extends StatelessWidget {
  const _GlassStarsPill();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ProgramState>(
      valueListenable: WorkoutProgramStore.state,
      builder: (context, _, _) => _GlassPill(
        key: const Key('profile_stars'),
        icon: Icons.star_rounded,
        label: context.l10n.programStars(WorkoutProgramStore.stars),
        background: const Color(0xFFFFF1C7),
        foreground: const Color(0xFF7A4E00),
      ),
    );
  }
}

/// Initials on pale lime, or the chosen photo, with a black camera button
/// at the bottom right. Tapping adds, changes or removes the photo.
class _GlassProfilePhoto extends StatelessWidget {
  final AuthUser user;

  const _GlassProfilePhoto({required this.user});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: ProfilePhotoStore.photo,
      builder: (context, photo, _) => Semantics(
        button: true,
        label: context.l10n.profilePhotoEdit,
        child: InkWell(
          key: const Key('profile_photo'),
          customBorder: const CircleBorder(),
          onTap: () => _showPhotoOptions(context, photo != null),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: GlassTone.limeWash,
                  border: Border.all(
                    color: AppTheme.lime.withValues(alpha: 0.7),
                    width: 1.5,
                  ),
                  image: photo == null
                      ? null
                      : DecorationImage(
                          image: MemoryImage(photo),
                          fit: BoxFit.cover,
                        ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1F000000),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                      spreadRadius: -4,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: photo == null
                    ? Text(
                        user.initials,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.limeDeep,
                        ),
                      )
                    : null,
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: GlassTone.blackMetal,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.photo_camera_rounded,
                    size: 15,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the three figures under the profile card.
class _GlassStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _GlassStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return FrostPanel(
      radius: 20,
      blur: false,
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.sm, Gap.md),
      child: Semantics(
        label: '$label: $value',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: AppTheme.limeDeep),
            const SizedBox(height: Gap.sm),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 30,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  color: GlassTone.ink,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: GlassTone.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Achievements two to a row; both tiles of a row are the same height.
class _GlassAchievementGrid extends StatelessWidget {
  final List<AnalysisResult> results;

  const _GlassAchievementGrid({required this.results});

  @override
  Widget build(BuildContext context) {
    final items = achievementsFor(context.l10n, results);
    return Column(
      children: [
        for (var i = 0; i < items.length; i += 2) ...[
          if (i > 0) const SizedBox(height: Gap.md),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _GlassAchievementTile(item: items[i])),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: i + 1 < items.length
                      ? _GlassAchievementTile(item: items[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _GlassAchievementTile extends StatelessWidget {
  final Achievement item;

  const _GlassAchievementTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final unlocked = item.unlocked;
    return Semantics(
      label:
          '${item.title}, ${unlocked ? l10n.achievementUnlocked : l10n.achievementLocked}. ${item.description}',
      excludeSemantics: true,
      child: FrostPanel(
        radius: 20,
        blur: false,
        padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.sm, Gap.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: unlocked ? _bronzeWash : const Color(0x80FFFFFF),
                border: Border.all(
                  color: unlocked
                      ? _bronze.withValues(alpha: 0.18)
                      : GlassTone.glassEdge,
                ),
              ),
              child: Icon(
                unlocked ? item.icon : Icons.lock_outline_rounded,
                size: 21,
                color: unlocked ? _bronze : const Color(0xFF8E8E93),
              ),
            ),
            const SizedBox(width: Gap.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: unlocked ? GlassTone.ink : _lockedInk,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.description,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: unlocked ? GlassTone.muted : _lockedInk,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Gap.xs),
            if (unlocked)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: GlassTone.limeWash,
                  border: Border.all(
                    color: AppTheme.lime.withValues(alpha: 0.8),
                  ),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: AppTheme.limeDeep,
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.all(3),
                child: Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: Color(0xFF8E8E93),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Favorite exercises, if any, as a frosted list.
class _GlassFavorites extends StatelessWidget {
  const _GlassFavorites();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<Set<ExerciseId>>(
      valueListenable: FavoriteExercisesStore.favorites,
      builder: (context, favorites, _) {
        if (favorites.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _GlassHeading(l10n.profileFavorites),
            FrostPanel(
              padding: const EdgeInsets.symmetric(vertical: Gap.xs),
              child: Column(
                children: [
                  for (final exercise in favorites)
                    ListTile(
                      leading: _GlassIconTile(icon: exercise.icon),
                      title: Text(
                        exercise.title(l10n),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: GlassTone.ink,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: GlassTone.ink,
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ExerciseDetailPage(exercise: exercise),
                        ),
                      ),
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
