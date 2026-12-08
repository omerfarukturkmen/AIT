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
                        maxWidth: GlassTone.maxWidth,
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
          backgroundColor: GlassTone.ground,
          body: MetalBackdrop(
            child: RefreshIndicator(
              onRefresh: AnalysisHistoryStore.refresh,
              child: list,
            ),
          ),
        );
      },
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
      builder: (context, selected, _) => FrostPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.homeNewAnalysis,
              style: context.text.titleLarge?.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: GlassTone.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.homeNewAnalysisBody,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: GlassTone.muted,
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
                gradient: GlassTone.blackMetal,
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
                gradient: GlassTone.softFill,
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
                    foregroundColor: GlassTone.ink,
                    backgroundColor: Colors.transparent,
                    side: const BorderSide(color: GlassTone.glassEdge),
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
              ? GlassTone.selectedFill
              : GlassTone.softFill,
          border: Border.all(
            color: selected ? AppTheme.lime : GlassTone.glassEdge,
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
                      color: selected ? AppTheme.lime : GlassTone.ink,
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
                        color: selected ? Colors.white : GlassTone.ink,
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
            color: GlassTone.limeWash,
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
                      color: GlassTone.ink,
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
                          color: GlassTone.ink,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: GlassTone.ink,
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
            child: FrostPanel(
              key: key,
              onTap: onTap,
              radius: 18,
              padding: const EdgeInsets.symmetric(vertical: Gap.md + 2),
              child: Column(
                children: [
                  Icon(icon, size: 22, color: GlassTone.ink),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: GlassTone.ink,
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
            GlassSectionLabel(l10n.homeSummary),
            FrostPanel(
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
                            Icon(icon, size: 18, color: GlassTone.ink),
                            const SizedBox(height: 4),
                            Text(
                              value,
                              style: context.text.displaySmall?.copyWith(
                                fontSize: 26,
                                height: 1.1,
                                color: GlassTone.ink,
                              ),
                            ),
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: GlassTone.muted,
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
              GlassSectionLabel(l10n.homeLatest),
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
            GlassSectionLabel(
              l10n.homeLatest,
              action: l10n.commonSeeAll,
              onAction: () => AppMenu.open(context, MenuPage.history),
            ),
            FrostPanel(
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
                      color: GlassTone.limeWash,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: AppTheme.lime.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Icon(
                      result.exercise.icon,
                      size: 20,
                      color: GlassTone.ink,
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
                            color: GlassTone.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$date · $amount',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: GlassTone.muted,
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
                      color: GlassTone.limeWash,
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
    final r = BorderRadius.circular(GlassTone.radius);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassSectionLabel(l10n.homeToday),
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
        GlassSectionLabel(l10n.homeLibrary),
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
                child: FrostPanel(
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
                          color: GlassTone.limeWash,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(e.icon, size: 16, color: GlassTone.ink),
                      ),
                      const Spacer(),
                      Text(
                        e.title(l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: GlassTone.ink,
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
                              : GlassTone.muted,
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
    return FrostPanel(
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
                color: GlassTone.muted,
              ),
            ),
          ),
          TextButton(
            onPressed: () => VerifyEmailSheet.show(context),
            style: TextButton.styleFrom(foregroundColor: GlassTone.ink),
            child: Text(l10n.verifyAction),
          ),
        ],
      ),
    );
  }
}
