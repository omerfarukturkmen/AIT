part of 'home_page.dart';

/// Light-mode home: a graphite photo band with the athlete at the top, then
/// frosted white panels on a soft grey ground: the exercise picker with a
/// black record button, shortcuts, a summary row, the latest analysis,
/// today's plan and the exercise library.
class _LightHome extends StatelessWidget {
  const _LightHome();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showBrandBar =
        MediaQuery.sizeOf(context).width < PageScaffold.wideBreakpoint;

    return ValueListenableBuilder<AuthSession?>(
      valueListenable: AuthStore.session,
      builder: (context, session, _) {
        final user = session?.user;
        final greeting = user == null
            ? l10n.homeTitle
            : timeOfDayGreeting(l10n, user.firstName, DateTime.now().hour);
        final today = DateFormat.MMMMEEEEd(
          Localizations.localeOf(context).toLanguageTag(),
        ).format(DateTime.now());

        final list = CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverSafeArea(
              bottom: false,
              sliver: SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  Gap.lg,
                  Gap.md,
                  Gap.lg,
                  Gap.xxl,
                ),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _LightTone.maxWidth,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _LightHero(
                            greeting: greeting,
                            date: today,
                            showBrandBar: showBrandBar,
                          ),
                          const SizedBox(height: Gap.sm),
                          const _LightNewAnalysis(),
                          if (user != null && !user.emailVerified) ...[
                            const SizedBox(height: Gap.md),
                            const _LightVerifyBanner(),
                          ],
                          const _LightStreakBanner(),
                          const SizedBox(height: Gap.md),
                          const _LightQuickLinks(),
                          const _LightSummary(),
                          const _LightLatest(),
                          const _LightToday(),
                          const _LightLibrary(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );

        return Scaffold(
          backgroundColor: _LightTone.ground,
          // Brushed-metal backdrop: a satin silver texture under an
          // antracite top, a soft light from the upper right, diagonal
          // reflections and a slight darkening at the edges for depth.
          body: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/home/metal_bg.jpg',
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xF21C1F24),
                        Color(0xD92A2E35),
                        Color(0x80434750),
                        Color(0x14FFFFFF),
                        Color(0x00FFFFFF),
                        Color(0x261A1D22),
                      ],
                      stops: [0, 0.1, 0.2, 0.32, 0.7, 1],
                    ),
                  ),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0.75, -0.3),
                      radius: 0.95,
                      colors: [Color(0x40FFFFFF), Color(0x00FFFFFF)],
                    ),
                  ),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0x00FFFFFF),
                        Color(0x1AFFFFFF),
                        Color(0x00FFFFFF),
                        Color(0x14000000),
                        Color(0x00FFFFFF),
                        Color(0x14FFFFFF),
                        Color(0x00FFFFFF),
                      ],
                      stops: [0.3, 0.4, 0.48, 0.56, 0.64, 0.74, 0.84],
                    ),
                  ),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 1.25,
                      colors: [Color(0x00000000), Color(0x33101215)],
                      stops: [0.6, 1],
                    ),
                  ),
                ),
              ),
              RefreshIndicator(
                onRefresh: AnalysisHistoryStore.refresh,
                child: list,
              ),
            ],
          ),
        );
      },
    );
  }
}

abstract final class _LightTone {
  static const Color ground = Color(0xFFB4B8C0);
  static const Color ink = AppTheme.ink;
  static const Color muted = Color(0xFF6B6B70);
  static const Color limeWash = Color(0xFFEDF8B8);
  static const double radius = 22;

  /// Frosted glass for tiles and buttons: brighter at the top like light
  /// on a curved surface, letting the metal show through below.
  static const LinearGradient softFill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xD9FFFFFF), Color(0x8CF2F4F7), Color(0x73E4E7EC)],
    stops: [0, 0.55, 1],
  );

  /// Black with a metallic sheen for the main action.
  static const LinearGradient blackMetal = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF44464B), Color(0xFF1A1B1D), Color(0xFF0A0A0B)],
    stops: [0, 0.5, 1],
  );

  /// Thin translucent white edge of the glass.
  static const Color glassEdge = Color(0xA6FFFFFF);

  /// The design is a phone screen; wider windows keep that width, centred.
  static const double maxWidth = 480;
}

/// Frosted white panel with a white hairline and a soft, wide shadow.
class _Frost extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;

  const _Frost({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gap.lg),
    this.onTap,
    this.radius = _LightTone.radius,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 28,
            offset: Offset(0, 14),
            spreadRadius: -10,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: r,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xB8FFFFFF),
                  Color(0x80F3F5F8),
                  Color(0x5CE2E5EA),
                ],
                stops: [0, 0.5, 1],
              ),
              border: Border.all(color: _LightTone.glassEdge),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small grey capitals above a group, with an optional olive link.
class _LightLabel extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const _LightLabel(this.title, {this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Gap.xl, bottom: Gap.sm),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                displayUpper(title, Localizations.localeOf(context)),
                style: const TextStyle(
                  fontSize: 11.5,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: _LightTone.muted,
                ),
              ),
            ),
          ),
          if (action != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  '$action ›',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.limeDeep,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LightHero extends StatelessWidget {
  final String greeting;
  final String date;
  final bool showBrandBar;

  const _LightHero({
    required this.greeting,
    required this.date,
    required this.showBrandBar,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: showBrandBar ? 236 : 180),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Athlete photo on the right, fading into the band on the left
          // and at the bottom.
          PositionedDirectional(
            end: -Gap.lg,
            top: showBrandBar ? 34 : -8,
            bottom: -18,
            width: 250,
            child: IgnorePointer(
              child: ExcludeSemantics(
                // The fades are part of the picture's alpha, so they look
                // the same on every renderer.
                child: Image.asset(
                  'assets/home/hero_light.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showBrandBar) ...[
                // Dark theme on the photo band: white AIT, lime COACH and a
                // white menu icon.
                Theme(
                  data: AppTheme.dark(),
                  child: Row(
                    children: [
                      const BrandMark(size: 30),
                      const SizedBox(width: Gap.sm),
                      const Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Wordmark(size: 20),
                        ),
                      ),
                      if (NavigationStore.hasMenu) const MenuButton(),
                    ],
                  ),
                ),
                const SizedBox(height: Gap.lg),
              ],
              Container(
                width: 22,
                height: 3,
                decoration: BoxDecoration(
                  color: AppTheme.lime,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: Gap.sm),
              SizedBox(
                width: 190,
                child: Semantics(
                  header: true,
                  child: Text(
                    greeting,
                    style: context.text.headlineMedium?.copyWith(
                      fontSize: 30,
                      height: 1.08,
                      color: Colors.white,
                      shadows: const [
                        Shadow(color: Color(0x40000000), blurRadius: 12),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                date,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xDDFFFFFF),
                ),
              ),
              const SizedBox(height: Gap.sm),
              SizedBox(
                width: 150,
                child: Text(
                  l10n.homeTagline,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: Color(0xCCFFFFFF),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Exercise grid, black "record" button and outlined "upload" button.
class _LightNewAnalysis extends StatelessWidget {
  const _LightNewAnalysis();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final exercises = ExerciseId.values
        .where((e) => e.analysisSupported)
        .toList();
    return ValueListenableBuilder<ExerciseId>(
      valueListenable: SelectedExerciseStore.selectedExercise,
      builder: (context, selected, _) => _Frost(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.homeNewAnalysis,
              style: context.text.titleLarge?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _LightTone.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.homeNewAnalysisBody,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: _LightTone.muted,
              ),
            ),
            const SizedBox(height: Gap.lg),
            LayoutBuilder(
              builder: (context, constraints) {
                const spacing = Gap.sm;
                final width = (constraints.maxWidth - 2 * spacing) / 3;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final e in exercises)
                      SizedBox(
                        width: width,
                        child: _LightExerciseTile(
                          key: Key('pick_${e.name}'),
                          label: e.title(l10n),
                          icon: e.icon,
                          selected: e == selected,
                          onTap: () => SelectedExerciseStore.select(e),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: Gap.lg),
            DecoratedBox(
              decoration: const ShapeDecoration(
                shape: StadiumBorder(
                  side: BorderSide(color: Color(0x33FFFFFF)),
                ),
                gradient: _LightTone.blackMetal,
                shadows: [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 16,
                    offset: Offset(0, 8),
                    spreadRadius: -6,
                  ),
                ],
              ),
              child: SizedBox(
                height: 50,
                child: FilledButton.icon(
                  key: const Key('home_record'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    elevation: 0,
                    shadowColor: Colors.transparent,
                  ),
                  onPressed: () => StartAnalysis.withCamera(context, selected),
                  icon: const Icon(
                    Icons.videocam_rounded,
                    color: AppTheme.lime,
                  ),
                  label: Text(
                    l10n.homeRecordVideo,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: Gap.sm),
            DecoratedBox(
              decoration: const ShapeDecoration(
                shape: StadiumBorder(),
                gradient: _LightTone.softFill,
                shadows: [
                  BoxShadow(
                    color: Color(0x1A000000),
                    blurRadius: 12,
                    offset: Offset(0, 6),
                    spreadRadius: -6,
                  ),
                ],
              ),
              child: SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  key: const Key('home_upload'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _LightTone.ink,
                    backgroundColor: Colors.transparent,
                    side: const BorderSide(color: _LightTone.glassEdge),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => StartAnalysis.fromGallery(context, selected),
                  icon: const Icon(Icons.upload_rounded, size: 20),
                  label: Text(
                    l10n.homeUploadVideo,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LightExerciseTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _LightExerciseTile({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(14);
    return Semantics(
      button: true,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: r,
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF34363A),
                    Color(0xFF151618),
                    Color(0xFF0C0C0D),
                  ],
                  stops: [0, 0.55, 1],
                )
              : _LightTone.softFill,
          border: Border.all(
            color: selected ? AppTheme.lime : _LightTone.glassEdge,
            width: selected ? 1.6 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppTheme.lime.withValues(alpha: 0.35),
                    blurRadius: 12,
                    spreadRadius: -3,
                  ),
                ]
              : const [
                  BoxShadow(
                    color: Color(0x1A000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                    spreadRadius: -4,
                  ),
                ],
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: RoundedRectangleBorder(borderRadius: r),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 58),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: Gap.sm,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 20,
                      color: selected ? AppTheme.lime : _LightTone.ink,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : _LightTone.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lime wash banner when the user has trained this week; opens the history.
class _LightStreakBanner extends StatelessWidget {
  const _LightStreakBanner();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<AnalysisResult>>(
      valueListenable: AnalysisHistoryStore.results,
      builder: (context, results, _) {
        final weekAgo = DateTime.now().subtract(const Duration(days: 7));
        final count = results.where((r) => r.createdAt.isAfter(weekAgo)).length;
        if (count == 0) return const SizedBox.shrink();
        final r = BorderRadius.circular(999);
        return Padding(
          padding: const EdgeInsets.only(top: Gap.md),
          child: Material(
            color: _LightTone.limeWash,
            shape: RoundedRectangleBorder(
              borderRadius: r,
              side: BorderSide(color: AppTheme.lime.withValues(alpha: 0.6)),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => AppMenu.open(context, MenuPage.history),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Gap.lg,
                  vertical: Gap.md,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 18,
                      color: _LightTone.ink,
                    ),
                    const SizedBox(width: Gap.sm),
                    Expanded(
                      child: Text(
                        context.l10n.homeHeroStreak(count),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _LightTone.ink,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: _LightTone.ink,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LightQuickLinks extends StatelessWidget {
  const _LightQuickLinks();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final links = [
      (
        const Key('quick_history'),
        Icons.history_rounded,
        l10n.navHistory,
        () => AppMenu.open(context, MenuPage.history),
      ),
      (
        const Key('quick_progress'),
        Icons.trending_up_rounded,
        l10n.navProgress,
        () => AppMenu.open(context, MenuPage.progress),
      ),
      (
        const Key('quick_program'),
        Icons.calendar_month_outlined,
        l10n.navProgram,
        () => NavigationStore.go(AppTab.program),
      ),
    ];
    return Row(
      children: [
        for (final (i, (key, icon, label, onTap)) in links.indexed) ...[
          if (i > 0) const SizedBox(width: Gap.sm + 2),
          Expanded(
            child: _Frost(
              key: key,
              onTap: onTap,
              radius: 18,
              padding: const EdgeInsets.symmetric(vertical: Gap.md + 2),
              child: Column(
                children: [
                  Icon(icon, size: 22, color: _LightTone.ink),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _LightTone.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// This week / average / best, divided by hairlines in one panel.
class _LightSummary extends StatelessWidget {
  const _LightSummary();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<List<AnalysisResult>>(
      valueListenable: AnalysisHistoryStore.results,
      builder: (context, results, _) {
        if (results.isEmpty) return const SizedBox.shrink();
        final weekAgo = DateTime.now().subtract(const Duration(days: 7));
        final thisWeek = results
            .where((r) => r.createdAt.isAfter(weekAgo))
            .length;
        final stats = [
          (Icons.event_available_outlined, '$thisWeek', l10n.homeThisWeek),
          (
            Icons.speed_rounded,
            '${AnalysisHistoryStore.averageScore}',
            l10n.homeAverageScore,
          ),
          (
            Icons.emoji_events_outlined,
            '${AnalysisHistoryStore.bestScore}',
            l10n.homeBestScore,
          ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _LightLabel(l10n.homeSummary),
            _Frost(
              padding: const EdgeInsets.symmetric(vertical: Gap.md + 2),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    for (final (i, (icon, value, label)) in stats.indexed) ...[
                      if (i > 0)
                        const VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: Color(0xFFE4E4E0),
                        ),
                      Expanded(
                        child: Column(
                          children: [
                            Icon(icon, size: 18, color: _LightTone.ink),
                            const SizedBox(height: 4),
                            Text(
                              value,
                              style: context.text.displaySmall?.copyWith(
                                fontSize: 26,
                                height: 1.1,
                                color: _LightTone.ink,
                              ),
                            ),
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: _LightTone.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LightLatest extends StatelessWidget {
  const _LightLatest();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<List<AnalysisResult>>(
      valueListenable: AnalysisHistoryStore.results,
      builder: (context, results, _) {
        if (results.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LightLabel(l10n.homeLatest),
              EmptyState(
                icon: Icons.insights_rounded,
                title: l10n.homeEmptyTitle,
                message: l10n.homeEmptyBody,
              ),
            ],
          );
        }
        final result = results.first;
        final date = DateFormat.yMMMd(
          Localizations.localeOf(context).toLanguageTag(),
        ).add_Hm().format(result.createdAt);
        final amount = result.exercise.isTimedHold
            ? l10n.unitSeconds(result.holdSecondsRounded)
            : l10n.historyReps(result.repetitionCount);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _LightLabel(
              l10n.homeLatest,
              action: l10n.commonSeeAll,
              onAction: () => AppMenu.open(context, MenuPage.history),
            ),
            _Frost(
              padding: const EdgeInsets.all(Gap.md),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => ResultPage(result: result)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _LightTone.limeWash,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: AppTheme.lime.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Icon(
                      result.exercise.icon,
                      size: 20,
                      color: _LightTone.ink,
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result.exercise.title(l10n),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: _LightTone.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$date · $amount',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: _LightTone.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _LightTone.limeWash,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      result.isScored ? '${result.score}' : '–',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.limeDeep,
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

/// Today's workout or rest day on a graphite panel with a stone texture.
class _LightToday extends StatelessWidget {
  const _LightToday();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ProgramState>(
      valueListenable: WorkoutProgramStore.state,
      builder: (context, _, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final l10n = context.l10n;
    final workout = WorkoutProgramStore.workoutOn(
      WorkoutProgramStore.now().weekday,
    );
    final isRest = workout == null;
    final done = !isRest && WorkoutProgramStore.isCompleted(workout.number);
    final r = BorderRadius.circular(_LightTone.radius);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LightLabel(l10n.homeToday),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: r,
            gradient: const LinearGradient(
              colors: [Color(0xFF4A4C50), Color(0xFF6A6C70)],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.6),
              width: 1.2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 24,
                offset: Offset(0, 10),
                spreadRadius: -6,
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: RoundedRectangleBorder(borderRadius: r),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => NavigationStore.go(AppTab.program),
              child: Stack(
                children: [
                  // Stone texture from the design on the right.
                  PositionedDirectional(
                    top: 0,
                    bottom: 0,
                    end: 0,
                    width: 190,
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        child: Image.asset(
                          'assets/home/rest_texture.png',
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(Gap.md + 2),
                    child: Row(
                      children: [
                        Icon(
                          isRest
                              ? Icons.eco_rounded
                              : done
                              ? Icons.check_circle_rounded
                              : workout.exercises.first.exercise.icon,
                          size: 28,
                          color: AppTheme.lime,
                        ),
                        const SizedBox(width: Gap.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isRest
                                    ? l10n.focusRest
                                    : '${workout.focus(l10n)} · ${l10n.programWorkoutTitle(workout.number)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                isRest
                                    ? l10n.programRestDayBody
                                    : workout.exercises
                                          .map((e) => e.exercise.title(l10n))
                                          .join(' · '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  height: 1.35,
                                  color: Color(0xDDFFFFFF),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: Gap.sm),
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.2),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.5),
                            ),
                          ),
                          child: const Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LightLibrary extends StatelessWidget {
  const _LightLibrary();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LightLabel(l10n.homeLibrary),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: ExerciseId.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: Gap.sm + 2),
            itemBuilder: (context, i) {
              final e = ExerciseId.values[i];
              return SizedBox(
                width: 112,
                child: _Frost(
                  radius: 18,
                  padding: const EdgeInsets.all(Gap.md),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ExerciseDetailPage(exercise: e),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: _LightTone.limeWash,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(e.icon, size: 16, color: _LightTone.ink),
                      ),
                      const Spacer(),
                      Text(
                        e.title(l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _LightTone.ink,
                        ),
                      ),
                      Text(
                        e.analysisSupported
                            ? '${l10n.homeAiAnalysis} ›'
                            : l10n.commonComingSoon,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: e.analysisSupported
                              ? AppTheme.limeDeep
                              : _LightTone.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The e-mail reminder as a frosted panel, matching the cards around it.
class _LightVerifyBanner extends StatelessWidget {
  const _LightVerifyBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _Frost(
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.sm, Gap.sm),
      child: Row(
        children: [
          Icon(
            Icons.mark_email_unread_outlined,
            size: 20,
            color: context.tokens.warning,
          ),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Text(
              l10n.homeVerifyEmail,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: _LightTone.muted,
              ),
            ),
          ),
          TextButton(
            onPressed: () => VerifyEmailSheet.show(context),
            style: TextButton.styleFrom(foregroundColor: _LightTone.ink),
            child: Text(l10n.verifyAction),
          ),
        ],
      ),
    );
  }
}
