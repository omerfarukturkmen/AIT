import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../app.dart';
import '../../core/state/analysis_history_store.dart';
import '../../core/state/body_progress_store.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/analysis_result_model.dart';
import '../../models/body_progress_model.dart';
import '../../widgets/app_card.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/trend_chart.dart';

String measurementName(AppLocalizations l10n, MeasurementType type) =>
    switch (type) {
      MeasurementType.waist => l10n.measureWaist,
      MeasurementType.hip => l10n.measureHip,
      MeasurementType.chest => l10n.measureChest,
      MeasurementType.arm => l10n.measureArm,
      MeasurementType.thigh => l10n.measureThigh,
    };

String _kg(double value) => NumberFormat('0.#').format(value);

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Light mode: the glass design of the other pages. Dark keeps this page.
    if (!context.isDark) return const _GlassProgress();
    final l10n = context.l10n;
    return ValueListenableBuilder<BodyProgress>(
      valueListenable: BodyProgressStore.progress,
      builder: (context, body, _) {
        return PageScaffold(
          title: l10n.progressPageTitle,
          subtitle: l10n.progressPageSubtitle,
          children: [
            // Body first: height and current weight give the BMI; the
            // target and weekly weigh-ins show how close the goal is.
            if (body.heightCm == null || body.currentWeight == null)
              _BodySetupCard(body: body)
            else ...[
              _BmiCard(body: body),
              _WeightSection(body: body),
            ],
            const _ScoreTrend(),
            _MeasurementsSection(body: body),
            const SizedBox(height: Gap.xl),
            Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 16,
                  color: context.tokens.textTertiary,
                ),
                const SizedBox(width: Gap.sm),
                Expanded(
                  child: Text(
                    l10n.progressLocalNote,
                    style: context.text.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _ScoreTrend extends StatelessWidget {
  const _ScoreTrend();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<List<AnalysisResult>>(
      valueListenable: AnalysisHistoryStore.results,
      builder: (context, all, _) {
        final results = all.where((r) => r.isScored).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: l10n.progressScoreTitle),
            if (results.length < 2)
              EmptyState(
                icon: Icons.show_chart_rounded,
                title: l10n.progressScoreEmptyTitle,
                message: l10n.progressScoreEmptyBody,
              )
            else
              AppCard(
                padding: const EdgeInsets.fromLTRB(
                  Gap.sm,
                  Gap.lg,
                  Gap.lg,
                  Gap.sm,
                ),
                child: TrendChart(
                  points: [
                    for (final r in results)
                      TrendPoint(r.createdAt, r.score.toDouble()),
                  ],
                  minY: 0,
                  maxY: 100,
                  format: (v) => '${v.round()}',
                  semanticsLabel: l10n.progressScoreTitle,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _WeightSection extends StatelessWidget {
  final BodyProgress body;

  const _WeightSection({required this.body});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = body.currentWeight;
    final change = body.weightChange;
    final progress = body.goalProgress;
    final dateFormat = DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l10n.progressWeightTitle,
          actionLabel: l10n.progressMyDetails,
          onAction: () => _editDetails(context, body),
        ),
        if (current == null)
          EmptyState(
            icon: Icons.monitor_weight_outlined,
            title: l10n.progressWeightEmptyTitle,
            message: l10n.progressWeightEmptyBody,
            actionLabel: l10n.progressAddWeight,
            onAction: () => _addWeight(context),
          )
        else ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Shrinks rather than overflowing next to the pill.
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.bottomStart,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _kg(current),
                                style: context.text.displaySmall,
                              ),
                              const SizedBox(width: Gap.xs),
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  'kg',
                                  style: context.text.titleMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: Gap.sm),
                    if (change != null && body.weights.length > 1)
                      Pill(
                        label: '${change > 0 ? '+' : ''}${_kg(change)} kg',
                        icon: change <= 0
                            ? Icons.south_east_rounded
                            : Icons.north_east_rounded,
                      ),
                  ],
                ),
                if (progress != null) ...[
                  const SizedBox(height: Gap.lg),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.progressGoal(_kg(body.targetWeightKg!)),
                          style: context.text.bodySmall,
                        ),
                      ),
                      Text(
                        NumberFormat.percentPattern(
                          Localizations.localeOf(context).toLanguageTag(),
                        ).format(progress),
                        style: context.text.labelLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: Gap.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: Gap.sm),
                  Text(
                    (body.targetWeightKg! - current).abs() < 0.05
                        ? l10n.progressGoalReached
                        : l10n.progressToGoal(
                            _kg((body.targetWeightKg! - current).abs()),
                          ),
                    key: const Key('goal_remaining'),
                    style: context.text.titleSmall,
                  ),
                ],
                const SizedBox(height: Gap.lg),
                _WeighInRow(lastDate: body.weights.last.date),
                if (body.weights.length > 1) ...[
                  const SizedBox(height: Gap.xl),
                  TrendChart(
                    points: [
                      for (final w in body.weights) TrendPoint(w.date, w.kg),
                    ],
                    format: (v) => _kg(v),
                    semanticsLabel: l10n.progressWeightTitle,
                    height: 180,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: Gap.md),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final entry in body.weights.reversed.take(5))
                  ListTile(
                    dense: true,
                    title: Text(
                      '${_kg(entry.kg)} kg',
                      style: context.text.bodyMedium,
                    ),
                    subtitle: Text(dateFormat.format(entry.date)),
                    trailing: IconButton(
                      tooltip: l10n.commonDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      onPressed: () => BodyProgressStore.removeWeight(entry),
                    ),
                  ),
                const Divider(),
                TextButton.icon(
                  onPressed: () => _addWeight(context),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.progressAddWeight),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

String sexName(AppLocalizations l10n, Sex sex) => switch (sex) {
  Sex.female => l10n.sexFemale,
  Sex.male => l10n.sexMale,
};

/// When the last weigh-in was, and the button for this week's weight.
/// After a week without one it asks for the weekly weigh-in.
class _WeighInRow extends StatelessWidget {
  final DateTime lastDate;

  const _WeighInRow({required this.lastDate});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day)
        .difference(DateTime(lastDate.year, lastDate.month, lastDate.day))
        .inDays
        .clamp(0, 9999);
    final due = days >= 7;
    if (!context.isDark) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                due ? Icons.notification_important_outlined : Icons.event_note,
                size: 18,
                color: due ? context.tokens.warning : _glassBody,
              ),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: Text(
                  due
                      ? l10n.progressWeighInDue
                      : l10n.progressLastWeighIn(days),
                  key: const Key('last_weigh_in'),
                  style: _glassBodyStyle,
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          _GlassSoftButton(
            key: const Key('weigh_in'),
            onPressed: () => _addWeight(context),
            icon: Icons.monitor_weight_outlined,
            label: l10n.progressAddWeightThisWeek,
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              due ? Icons.notification_important_outlined : Icons.event_note,
              size: 18,
              color: due ? context.tokens.warning : context.tokens.textTertiary,
            ),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Text(
                due ? l10n.progressWeighInDue : l10n.progressLastWeighIn(days),
                key: const Key('last_weigh_in'),
                style: context.text.bodySmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: Gap.sm),
        FilledButton.tonalIcon(
          key: const Key('weigh_in'),
          onPressed: () => _addWeight(context),
          icon: const Icon(Icons.monitor_weight_outlined),
          label: Text(l10n.progressAddWeightThisWeek),
        ),
      ],
    );
  }
}

/// First visit: height, current weight and (optional) target in one card.
/// Saving computes the BMI from the current weight.
class _BodySetupCard extends StatefulWidget {
  final BodyProgress body;

  const _BodySetupCard({required this.body});

  @override
  State<_BodySetupCard> createState() => _BodySetupCardState();
}

class _BodySetupCardState extends State<_BodySetupCard> {
  final _formKey = GlobalKey<FormState>();
  late final _height = TextEditingController(
    text: widget.body.heightCm == null ? '' : _kg(widget.body.heightCm!),
  );
  late final _current = TextEditingController(
    text: widget.body.currentWeight == null
        ? ''
        : _kg(widget.body.currentWeight!),
  );
  late final _target = TextEditingController(
    text: widget.body.targetWeightKg == null
        ? ''
        : _kg(widget.body.targetWeightKg!),
  );

  @override
  void dispose() {
    _height.dispose();
    _current.dispose();
    _target.dispose();
    super.dispose();
  }

  static double? _parse(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  String? Function(String?) _validator(
    double min,
    double max,
    String unit, {
    required bool required,
  }) {
    return (value) {
      final l10n = context.l10n;
      if (value == null || value.trim().isEmpty) {
        return required ? l10n.progressRequired : null;
      }
      final number = _parse(value);
      if (number == null || number < min || number > max) {
        return l10n.progressRangeError(_kg(min), _kg(max), unit);
      }
      return null;
    };
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await BodyProgressStore.setProfile(
      heightCm: _parse(_height.text),
      targetWeightKg: _parse(_target.text),
    );
    final current = _parse(_current.text)!;
    final previous = widget.body.currentWeight;
    if (previous == null || (current - previous).abs() >= 0.05) {
      await BodyProgressStore.addWeight(current);
    }
  }

  Widget _field(
    String key,
    TextEditingController controller,
    String label,
    String unit,
    String? Function(String?) validator,
  ) {
    return TextFormField(
      key: Key(key),
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      decoration: InputDecoration(labelText: label, suffixText: unit),
      validator: validator,
    );
  }

  /// Light mode: one frosted card with the fields and the save button.
  Widget _buildGlass(BuildContext context) {
    final l10n = context.l10n;
    return Theme(
      data: glassFormTheme(Theme.of(context)),
      child: FrostPanel(
        key: const Key('body_setup'),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _GlassCardTitle(
                icon: Icons.speed_rounded,
                title: l10n.bmiTitle,
                body: l10n.bodySetupBody,
              ),
              const SizedBox(height: Gap.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _field(
                      'setup_height',
                      _height,
                      l10n.progressHeight,
                      'cm',
                      _validator(80, 250, 'cm', required: true),
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: _field(
                      'setup_current',
                      _current,
                      l10n.progressCurrentWeight,
                      'kg',
                      _validator(20, 400, 'kg', required: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Gap.md),
              _field(
                'setup_target',
                _target,
                l10n.progressTargetWeightOptional,
                'kg',
                _validator(20, 400, 'kg', required: false),
              ),
              const SizedBox(height: Gap.lg),
              GlassPrimaryButton(
                key: const Key('setup_save'),
                onPressed: _save,
                icon: Icons.calculate_outlined,
                label: l10n.bodySetupSave,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!context.isDark) return _buildGlass(context);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.bmiTitle),
        AppCard(
          key: const Key('body_setup'),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.bodySetupTitle, style: context.text.titleMedium),
                const SizedBox(height: Gap.xs),
                Text(l10n.bodySetupBody, style: context.text.bodySmall),
                const SizedBox(height: Gap.lg),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _field(
                        'setup_height',
                        _height,
                        l10n.progressHeight,
                        'cm',
                        _validator(80, 250, 'cm', required: true),
                      ),
                    ),
                    const SizedBox(width: Gap.md),
                    Expanded(
                      child: _field(
                        'setup_current',
                        _current,
                        l10n.progressCurrentWeight,
                        'kg',
                        _validator(20, 400, 'kg', required: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Gap.md),
                _field(
                  'setup_target',
                  _target,
                  l10n.progressTargetWeightOptional,
                  'kg',
                  _validator(20, 400, 'kg', required: false),
                ),
                const SizedBox(height: Gap.lg),
                FilledButton.icon(
                  key: const Key('setup_save'),
                  onPressed: _save,
                  icon: const Icon(Icons.calculate_outlined),
                  label: Text(l10n.bodySetupSave),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// BMI with WHO category and scale, plus a sex- and age-specific body-fat
/// estimate when the user has entered those details.
class _BmiCard extends StatelessWidget {
  final BodyProgress body;

  const _BmiCard({required this.body});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bmi = body.bmi;
    final now = DateTime.now();
    final age = body.ageAt(now);
    final sex = body.sex;
    final fat = body.bodyFatPercent(now);
    final range = body.healthyWeightRange;

    Widget personalize(String message) => Row(
      children: [
        IconBadge(
          icon: Icons.person_search_rounded,
          color: context.colors.secondary,
          size: 36,
        ),
        const SizedBox(width: Gap.md),
        Expanded(child: Text(message, style: context.text.bodySmall)),
        TextButton(
          key: const Key('bmi_personalize'),
          onPressed: () => _editDetails(context, body),
          child: Text(l10n.progressMyDetails),
        ),
      ],
    );

    if (bmi == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title: l10n.bmiTitle),
          AppCard(
            child: personalize(
              body.heightCm == null ? l10n.bmiNeedHeight : l10n.bmiNeedWeight,
            ),
          ),
        ],
      );
    }

    final (label, color) = _bmiCategory(context, bmi);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.bmiTitle),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    bmi.toStringAsFixed(1),
                    style: context.text.headlineMedium,
                  ),
                  const SizedBox(width: Gap.md),
                  Pill(label: label, color: color),
                  const Spacer(),
                  if (sex != null)
                    Pill(
                      label: sexName(l10n, sex),
                      icon: sex == Sex.female
                          ? Icons.female_rounded
                          : Icons.male_rounded,
                      color: context.colors.secondary,
                    ),
                ],
              ),
              const SizedBox(height: Gap.xs),
              // BMI always uses the latest weigh-in, never the target.
              Text(
                l10n.bmiBasedOn(_kg(body.currentWeight!), _kg(body.heightCm!)),
                key: const Key('bmi_based_on'),
                style: context.text.bodySmall,
              ),
              const SizedBox(height: Gap.md),
              _BmiScale(bmi: bmi),
              if (range != null) ...[
                const SizedBox(height: Gap.md),
                Text(
                  l10n.bmiHealthyRange(_kg(range.$1), _kg(range.$2)),
                  style: context.text.bodyMedium,
                ),
              ],
              const SizedBox(height: Gap.lg),
              const Divider(),
              const SizedBox(height: Gap.lg),
              if (fat != null && sex != null)
                _BodyFatRow(percent: fat, sex: sex)
              else if (sex != null && age != null && age < 18)
                Text(l10n.bmiAdultsOnly, style: context.text.bodySmall)
              else
                personalize(l10n.bmiPersonalizeBody),
              const SizedBox(height: Gap.md),
              Text(l10n.bmiMethodNote, style: context.text.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

/// WHO category of a BMI, with its color.
(String, Color) _bmiCategory(BuildContext context, double bmi) {
  final l10n = context.l10n;
  final tokens = context.tokens;
  return bmi < 18.5
      ? (l10n.bmiUnder, tokens.warning)
      : bmi < 25
      ? (l10n.bmiNormal, tokens.success)
      : bmi < 30
      ? (l10n.bmiOver, tokens.warning)
      : (l10n.bmiObese, tokens.danger);
}

/// Horizontal BMI scale (15-35) with the four WHO bands and a marker.
class _BmiScale extends StatelessWidget {
  final double bmi;

  const _BmiScale({required this.bmi});

  static const double _min = 15, _max = 35;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bands = [
      (18.5 - _min, tokens.warning),
      (25 - 18.5, tokens.success),
      (30 - 25.0, tokens.warning),
      (_max - 30, tokens.danger),
    ];
    final position = ((bmi - _min) / (_max - _min)).clamp(0.0, 1.0);

    return ExcludeSemantics(
      child: SizedBox(
        height: 18,
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              Positioned.fill(
                top: 6,
                bottom: 6,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, (width, color)) in bands.indexed) ...[
                      if (i > 0) const SizedBox(width: 2),
                      Expanded(
                        flex: (width * 10).round(),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Positioned(
                left: position * (constraints.maxWidth - 6),
                top: 0,
                bottom: 0,
                child: Container(
                  width: 6,
                  decoration: BoxDecoration(
                    color: context.colors.onSurface,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: context.colors.surface),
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

class _BodyFatRow extends StatelessWidget {
  final double percent;
  final Sex sex;

  const _BodyFatRow({required this.percent, required this.sex});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.tokens;
    final (label, color) = switch (bodyFatBand(percent, sex)) {
      BodyFatBand.essential => (l10n.bodyFatEssential, tokens.warning),
      BodyFatBand.athletic => (l10n.bodyFatAthletic, tokens.success),
      BodyFatBand.fitness => (l10n.bodyFatFitness, tokens.success),
      BodyFatBand.average => (l10n.bodyFatAverage, tokens.info),
      BodyFatBand.high => (l10n.bodyFatHigh, tokens.danger),
    };
    final percentText = NumberFormat.decimalPercentPattern(
      locale: Localizations.localeOf(context).toLanguageTag(),
      decimalDigits: 1,
    ).format(percent / 100);

    return Row(
      children: [
        IconBadge(icon: Icons.water_drop_outlined, color: color),
        const SizedBox(width: Gap.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.bmiBodyFat, style: context.text.labelMedium),
              Text(percentText, style: context.text.titleLarge),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Pill(label: label, color: color),
            const SizedBox(height: 4),
            Text(
              l10n.bmiBodyFatFor(sexName(l10n, sex)),
              style: context.text.bodySmall,
            ),
          ],
        ),
      ],
    );
  }
}

class _MeasurementsSection extends StatelessWidget {
  final BodyProgress body;

  const _MeasurementsSection({required this.body});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final summary = body.measurementSummary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l10n.progressMeasurementsTitle,
          actionLabel: summary.isEmpty ? null : l10n.commonAdd,
          onAction: () => _addMeasurement(context),
        ),
        if (summary.isEmpty)
          EmptyState(
            icon: Icons.straighten_rounded,
            title: l10n.progressMeasurementsEmptyTitle,
            message: l10n.progressMeasurementsEmptyBody,
            actionLabel: l10n.progressAddMeasurement,
            onAction: () => _addMeasurement(context),
          )
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final entry in summary.entries)
                  ListTile(
                    title: Text(measurementName(l10n, entry.key)),
                    subtitle: entry.value.$1 == entry.value.$2
                        ? null
                        : Text(
                            l10n.progressMeasurementFrom(_kg(entry.value.$1)),
                          ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_kg(entry.value.$2)} cm',
                          style: context.text.titleSmall,
                        ),
                        if (entry.value.$1 != entry.value.$2) ...[
                          const SizedBox(width: Gap.sm),
                          Pill(
                            label:
                                '${entry.value.$2 > entry.value.$1 ? '+' : ''}${_kg(entry.value.$2 - entry.value.$1)}',
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

Future<double?> _askNumber(
  BuildContext context, {
  required String title,
  required String label,
  required String unit,
  required double min,
  required double max,
  double? initial,
}) {
  final controller = TextEditingController(
    text: initial == null ? '' : _kg(initial),
  );
  final formKey = GlobalKey<FormState>();
  final l10n = context.l10n;

  return showDialog<double>(
    context: context,
    builder: (context) {
      void submit() {
        if (formKey.currentState!.validate()) {
          Navigator.of(
            context,
          ).pop(double.parse(controller.text.replaceAll(',', '.')));
        }
      }

      final form = Form(
        key: formKey,
        child: TextFormField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          decoration: InputDecoration(labelText: label, suffixText: unit),
          validator: (value) {
            final number = double.tryParse(
              (value ?? '').replaceAll(',', '.'),
            );
            if (number == null || number < min || number > max) {
              return l10n.progressRangeError(_kg(min), _kg(max), unit);
            }
            return null;
          },
          onFieldSubmitted: (_) => submit(),
        ),
      );
      final cancel = TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(l10n.commonCancel),
      );
      final save = FilledButton(
        onPressed: submit,
        child: Text(l10n.commonSave),
      );

      if (context.isDark) {
        return AlertDialog(
          title: Text(title),
          content: form,
          actions: [cancel, save],
        );
      }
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
                    Text(title, style: _glassTitleStyle),
                    const SizedBox(height: Gap.lg),
                    form,
                    const SizedBox(height: Gap.xl),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: Gap.sm,
                      runSpacing: Gap.sm,
                      children: [cancel, save],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

Future<void> _addWeight(BuildContext context) async {
  final l10n = context.l10n;
  final kg = await _askNumber(
    context,
    title: l10n.progressAddWeight,
    label: l10n.progressWeightTitle,
    unit: 'kg',
    min: 20,
    max: 400,
    initial: BodyProgressStore.progress.value.currentWeight,
  );
  if (kg != null) await BodyProgressStore.addWeight(kg);
}

Future<void> _addMeasurement(BuildContext context) async {
  final l10n = context.l10n;
  final glass = !context.isDark;
  final type = await showModalBottomSheet<MeasurementType>(
    context: context,
    backgroundColor: glass ? Colors.transparent : null,
    elevation: glass ? 0 : null,
    builder: (context) => glass
        ? const _GlassMeasurementPicker()
        : SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.sm),
                  child: Text(
                    l10n.progressAddMeasurement,
                    style: context.text.titleMedium,
                  ),
                ),
                for (final type in MeasurementType.values)
                  ListTile(
                    title: Text(measurementName(l10n, type)),
                    onTap: () => Navigator.of(context).pop(type),
                  ),
              ],
            ),
          ),
  );
  if (type == null || !context.mounted) return;
  final cm = await _askNumber(
    context,
    title: measurementName(l10n, type),
    label: measurementName(l10n, type),
    unit: 'cm',
    min: 10,
    max: 300,
  );
  if (cm != null) await BodyProgressStore.addMeasurement(type, cm);
}

Future<void> _editDetails(BuildContext context, BodyProgress body) async {
  final glass = !context.isDark;
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: glass ? Colors.transparent : null,
    elevation: glass ? 0 : null,
    builder: (_) => glass
        ? _GlassSheetFrame(child: _DetailsSheet(body: body))
        : _DetailsSheet(body: body),
  );
  if (saved == true && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.detailsSaved)));
  }
}

/// Sex, birth year, height, current weight and target weight in one form.
/// A changed current weight is saved as today's weigh-in.
class _DetailsSheet extends StatefulWidget {
  final BodyProgress body;

  const _DetailsSheet({required this.body});

  @override
  State<_DetailsSheet> createState() => _DetailsSheetState();
}

class _DetailsSheetState extends State<_DetailsSheet> {
  final _formKey = GlobalKey<FormState>();
  late Sex? _sex = widget.body.sex;
  late final _birthYear = TextEditingController(
    text: widget.body.birthYear?.toString() ?? '',
  );
  late final _height = TextEditingController(
    text: widget.body.heightCm == null ? '' : _kg(widget.body.heightCm!),
  );
  late final _current = TextEditingController(
    text: widget.body.currentWeight == null
        ? ''
        : _kg(widget.body.currentWeight!),
  );
  late final _target = TextEditingController(
    text: widget.body.targetWeightKg == null
        ? ''
        : _kg(widget.body.targetWeightKg!),
  );

  @override
  void dispose() {
    _birthYear.dispose();
    _height.dispose();
    _current.dispose();
    _target.dispose();
    super.dispose();
  }

  static double? _parse(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  String? Function(String?) _range(double min, double max, String unit) {
    return (value) {
      if (value == null || value.trim().isEmpty) return null;
      final number = _parse(value);
      if (number == null || number < min || number > max) {
        return context.l10n.progressRangeError(_kg(min), _kg(max), unit);
      }
      return null;
    };
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await BodyProgressStore.setProfile(
      sex: _sex,
      birthYear: int.tryParse(_birthYear.text.trim()),
      heightCm: _parse(_height.text),
      targetWeightKg: _parse(_target.text),
    );
    final current = _parse(_current.text);
    final previous = widget.body.currentWeight;
    if (current != null &&
        (previous == null || (current - previous).abs() >= 0.05)) {
      await BodyProgressStore.addWeight(current);
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final thisYear = DateTime.now().year;
    final decimal = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];

    return Padding(
      padding: EdgeInsets.only(
        left: Gap.page,
        right: Gap.page,
        bottom: MediaQuery.viewInsetsOf(context).bottom + Gap.xl,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.detailsTitle, style: context.text.titleLarge),
              const SizedBox(height: Gap.xs),
              Text(l10n.detailsBody, style: context.text.bodySmall),
              const SizedBox(height: Gap.xl),
              Text(l10n.sexLabel, style: context.text.labelLarge),
              const SizedBox(height: Gap.sm),
              SegmentedButton<Sex>(
                key: const Key('details_sex'),
                showSelectedIcon: false,
                emptySelectionAllowed: true,
                segments: [
                  ButtonSegment(
                    value: Sex.female,
                    label: Text(l10n.sexFemale),
                    icon: const Icon(Icons.female_rounded),
                  ),
                  ButtonSegment(
                    value: Sex.male,
                    label: Text(l10n.sexMale),
                    icon: const Icon(Icons.male_rounded),
                  ),
                ],
                selected: {?_sex},
                onSelectionChanged: (value) =>
                    setState(() => _sex = value.firstOrNull),
              ),
              const SizedBox(height: Gap.lg),
              TextFormField(
                key: const Key('details_birth_year'),
                controller: _birthYear,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: l10n.birthYearLabel),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final year = int.tryParse(value.trim());
                  final (min, max) = (thisYear - 100, thisYear - 10);
                  if (year == null || year < min || year > max) {
                    return l10n.progressRangeError('$min', '$max', '');
                  }
                  return null;
                },
              ),
              const SizedBox(height: Gap.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('details_height'),
                      controller: _height,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: decimal,
                      decoration: InputDecoration(
                        labelText: l10n.progressHeight,
                        suffixText: 'cm',
                      ),
                      validator: _range(80, 250, 'cm'),
                    ),
                  ),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: TextFormField(
                      key: const Key('details_current'),
                      controller: _current,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: decimal,
                      decoration: InputDecoration(
                        labelText: l10n.progressCurrentWeight,
                        suffixText: 'kg',
                      ),
                      validator: _range(20, 400, 'kg'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Gap.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('details_target'),
                      controller: _target,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: decimal,
                      decoration: InputDecoration(
                        labelText: l10n.progressTargetWeight,
                        suffixText: 'kg',
                      ),
                      validator: _range(20, 400, 'kg'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Gap.xl),
              FilledButton(
                key: const Key('details_save'),
                onPressed: _save,
                child: Text(l10n.commonSave),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Light mode: the glass design of the home, program and profile pages.
// Only the look differs; data, saving and validation are shared with the
// dark page above.
// ---------------------------------------------------------------------------

/// Secondary text on the frosted panels, dark enough for the grey glass at
/// the top of the backdrop.
const Color _glassBody = Color(0xFF46464C);

const TextStyle _glassBodyStyle = TextStyle(
  fontSize: 13,
  height: 1.4,
  color: _glassBody,
);

const TextStyle _glassTitleStyle = TextStyle(
  fontSize: 20,
  height: 1.2,
  fontWeight: FontWeight.w800,
  color: GlassTone.ink,
);

const TextStyle _glassBigNumber = TextStyle(
  fontSize: 40,
  height: 1,
  fontWeight: FontWeight.w800,
  letterSpacing: -0.5,
  color: GlassTone.ink,
);

class _GlassProgress extends StatelessWidget {
  const _GlassProgress();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<BodyProgress>(
      valueListenable: BodyProgressStore.progress,
      builder: (context, body, _) {
        return GlassTabPage(
          title: l10n.progressPageTitle,
          subtitle: l10n.progressPageSubtitle,
          children: [
            if (body.heightCm == null || body.currentWeight == null)
              _BodySetupCard(body: body)
            else ...[
              _GlassBmiCard(body: body),
              _GlassWeightSection(body: body),
            ],
            // Listens to the analyses itself; const, so a weigh-in does not
            // rebuild the chart.
            const _GlassScoreTrend(),
            _GlassMeasurementsSection(body: body),
            const SizedBox(height: Gap.xl),
            const _GlassLocalNote(),
          ],
        );
      },
    );
  }
}

/// Lime tile with an icon, the card title and an optional line under it.
class _GlassCardTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? body;

  const _GlassCardTitle({required this.icon, required this.title, this.body});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GlassIconTile(icon: icon),
        const SizedBox(width: Gap.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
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
              ),
              if (body != null) ...[
                const SizedBox(height: 4),
                Text(body!, style: _glassBodyStyle),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Light lime square behind an icon, as on the home page.
class _GlassIconTile extends StatelessWidget {
  final IconData icon;
  final double size;

  const _GlassIconTile({required this.icon, this.size = 52});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: GlassTone.limeWash,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: AppTheme.lime.withValues(alpha: 0.6)),
      ),
      child: Icon(icon, size: size * 0.5, color: GlassTone.ink),
    );
  }
}

/// Bold section title on the backdrop, with an optional olive link. A soft
/// white halo keeps it readable where it scrolls over the darker top.
class _GlassHeading extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const _GlassHeading(this.title, {this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Gap.xl, bottom: Gap.md),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: GlassTone.ink,
                  shadows: [Shadow(color: Color(0x80FFFFFF), blurRadius: 12)],
                ),
              ),
            ),
          ),
          if (action != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Gap.xs,
                  vertical: Gap.xs,
                ),
                child: Text(
                  '$action ›',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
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

/// Frosted card with a lime icon, a title, a line of text and an optional
/// lime action, centred.
class _GlassEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  const _GlassEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return FrostPanel(
      blur: false,
      padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.xl, Gap.lg, Gap.xl),
      child: Column(
        children: [
          _GlassIconTile(icon: icon, size: 56),
          const SizedBox(height: Gap.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: GlassTone.ink,
            ),
          ),
          const SizedBox(height: Gap.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: _glassBodyStyle.copyWith(fontSize: 14, height: 1.45),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: Gap.lg),
            GlassLimeButton(
              label: actionLabel!,
              icon: actionIcon,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

/// Frosted outlined pill for a secondary action, like "Upload video" on the
/// home page.
class _GlassSoftButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _GlassSoftButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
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
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: GlassTone.ink,
          backgroundColor: Colors.transparent,
          side: const BorderSide(color: GlassTone.glassEdge),
          shape: const StadiumBorder(),
          minimumSize: const Size(0, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        label: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

/// BMI with its WHO category, the scale, the healthy range and the body-fat
/// estimate, on one frosted card.
class _GlassBmiCard extends StatelessWidget {
  final BodyProgress body;

  const _GlassBmiCard({required this.body});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bmi = body.bmi;
    final now = DateTime.now();
    final age = body.ageAt(now);
    final sex = body.sex;
    final fat = body.bodyFatPercent(now);
    final range = body.healthyWeightRange;

    Widget personalize(String message) => Row(
      children: [
        const IconBadge(
          icon: Icons.person_search_rounded,
          color: AppTheme.limeDeep,
          size: 36,
        ),
        const SizedBox(width: Gap.md),
        Expanded(child: Text(message, style: _glassBodyStyle)),
        TextButton(
          key: const Key('bmi_personalize'),
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.limeDeep,
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
          onPressed: () => _editDetails(context, body),
          child: Text(l10n.progressMyDetails),
        ),
      ],
    );

    final title = _GlassCardTitle(
      icon: Icons.speed_rounded,
      title: l10n.bmiTitle,
    );

    if (bmi == null) {
      return FrostPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            title,
            const SizedBox(height: Gap.lg),
            personalize(
              body.heightCm == null ? l10n.bmiNeedHeight : l10n.bmiNeedWeight,
            ),
          ],
        ),
      );
    }

    final (label, color) = _bmiCategory(context, bmi);
    final divider = Divider(
      height: 1,
      color: GlassTone.ink.withValues(alpha: 0.12),
    );

    return FrostPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          const SizedBox(height: Gap.lg),
          Row(
            children: [
              Text(bmi.toStringAsFixed(1), style: _glassBigNumber),
              const SizedBox(width: Gap.md),
              // Wraps under each other rather than overflowing.
              Expanded(
                child: Wrap(
                  spacing: Gap.xs,
                  runSpacing: Gap.xs,
                  children: [
                    Pill(label: label, color: color),
                    if (sex != null)
                      Pill(
                        label: sexName(l10n, sex),
                        icon: sex == Sex.female
                            ? Icons.female_rounded
                            : Icons.male_rounded,
                        color: AppTheme.limeDeep,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Gap.sm),
          // BMI always uses the latest weigh-in, never the target.
          Text(
            l10n.bmiBasedOn(_kg(body.currentWeight!), _kg(body.heightCm!)),
            key: const Key('bmi_based_on'),
            style: _glassBodyStyle,
          ),
          const SizedBox(height: Gap.md),
          _BmiScale(bmi: bmi),
          if (range != null) ...[
            const SizedBox(height: Gap.md),
            Text(
              l10n.bmiHealthyRange(_kg(range.$1), _kg(range.$2)),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: GlassTone.ink,
              ),
            ),
          ],
          const SizedBox(height: Gap.lg),
          divider,
          const SizedBox(height: Gap.lg),
          if (fat != null && sex != null)
            _BodyFatRow(percent: fat, sex: sex)
          else if (sex != null && age != null && age < 18)
            Text(l10n.bmiAdultsOnly, style: _glassBodyStyle)
          else
            personalize(l10n.bmiPersonalizeBody),
          const SizedBox(height: Gap.md),
          Text(
            l10n.bmiMethodNote,
            style: _glassBodyStyle.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Distance to the target weight: black metal fill with a lime tip.
class _GlassGoalBar extends StatelessWidget {
  final double value;
  final String semanticsValue;

  const _GlassGoalBar({required this.value, required this.semanticsValue});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      value: semanticsValue,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          height: 10,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: GlassTone.ink.withValues(alpha: 0.12)),
              FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: value.clamp(0.0, 1.0),
                child: const DecoratedBox(
                  decoration: BoxDecoration(gradient: GlassTone.blackMetal),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: SizedBox(
                      width: 3,
                      height: double.infinity,
                      child: ColoredBox(color: AppTheme.lime),
                    ),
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

/// Current weight, the target and the weekly weigh-ins.
class _GlassWeightSection extends StatelessWidget {
  final BodyProgress body;

  const _GlassWeightSection({required this.body});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final current = body.currentWeight;
    final change = body.weightChange;
    final progress = body.goalProgress;
    final dateFormat = DateFormat.yMMMd(locale);
    final divider = Divider(
      height: 1,
      color: GlassTone.ink.withValues(alpha: 0.12),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GlassHeading(
          l10n.progressWeightTitle,
          action: l10n.progressMyDetails,
          onAction: () => _editDetails(context, body),
        ),
        if (current == null)
          _GlassEmptyState(
            icon: Icons.monitor_weight_outlined,
            title: l10n.progressWeightEmptyTitle,
            message: l10n.progressWeightEmptyBody,
            actionLabel: l10n.progressAddWeight,
            actionIcon: Icons.add_rounded,
            onAction: () => _addWeight(context),
          )
        else ...[
          FrostPanel(
            blur: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // Shrinks rather than overflowing next to the pill.
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.bottomStart,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(_kg(current), style: _glassBigNumber),
                              const SizedBox(width: Gap.xs),
                              const Padding(
                                padding: EdgeInsets.only(bottom: 4),
                                child: Text(
                                  'kg',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: GlassTone.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: Gap.sm),
                    if (change != null && body.weights.length > 1)
                      Pill(
                        label: '${change > 0 ? '+' : ''}${_kg(change)} kg',
                        icon: change <= 0
                            ? Icons.south_east_rounded
                            : Icons.north_east_rounded,
                      ),
                  ],
                ),
                if (progress != null) ...[
                  const SizedBox(height: Gap.lg),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.progressGoal(_kg(body.targetWeightKg!)),
                          style: _glassBodyStyle,
                        ),
                      ),
                      Text(
                        NumberFormat.percentPattern(locale).format(progress),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: GlassTone.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Gap.sm),
                  _GlassGoalBar(
                    value: progress,
                    semanticsValue: NumberFormat.percentPattern(
                      locale,
                    ).format(progress),
                  ),
                  const SizedBox(height: Gap.sm),
                  Text(
                    (body.targetWeightKg! - current).abs() < 0.05
                        ? l10n.progressGoalReached
                        : l10n.progressToGoal(
                            _kg((body.targetWeightKg! - current).abs()),
                          ),
                    key: const Key('goal_remaining'),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: GlassTone.ink,
                    ),
                  ),
                ],
                const SizedBox(height: Gap.lg),
                _WeighInRow(lastDate: body.weights.last.date),
                if (body.weights.length > 1) ...[
                  const SizedBox(height: Gap.xl),
                  RepaintBoundary(
                    child: TrendChart(
                      points: [
                        for (final w in body.weights) TrendPoint(w.date, w.kg),
                      ],
                      format: (v) => _kg(v),
                      semanticsLabel: l10n.progressWeightTitle,
                      height: 180,
                      style: TrendChartStyle.glass,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: Gap.md),
          FrostPanel(
            blur: false,
            padding: const EdgeInsets.symmetric(vertical: Gap.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final entry in body.weights.reversed.take(5))
                  ListTile(
                    dense: true,
                    title: Text(
                      '${_kg(entry.kg)} kg',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: GlassTone.ink,
                      ),
                    ),
                    subtitle: Text(
                      dateFormat.format(entry.date),
                      style: _glassBodyStyle,
                    ),
                    trailing: IconButton(
                      tooltip: l10n.commonDelete,
                      color: GlassTone.ink,
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      onPressed: () => BodyProgressStore.removeWeight(entry),
                    ),
                  ),
                divider,
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: GlassTone.ink,
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onPressed: () => _addWeight(context),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.progressAddWeight),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Form score of every scored analysis, by its real date and in order. The
/// data handling is the dark page's; only the chart's paint differs.
class _GlassScoreTrend extends StatelessWidget {
  const _GlassScoreTrend();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder<List<AnalysisResult>>(
      valueListenable: AnalysisHistoryStore.results,
      builder: (context, all, _) {
        final results = all.where((r) => r.isScored).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _GlassHeading(l10n.progressScoreTitle),
            if (results.length < 2)
              _GlassEmptyState(
                icon: Icons.show_chart_rounded,
                title: l10n.progressScoreEmptyTitle,
                message: l10n.progressScoreEmptyBody,
              )
            else
              FrostPanel(
                key: const Key('score_chart'),
                blur: false,
                padding: const EdgeInsets.fromLTRB(
                  Gap.sm,
                  Gap.lg,
                  Gap.lg,
                  Gap.md,
                ),
                child: RepaintBoundary(
                  child: TrendChart(
                    points: [
                      for (final r in results)
                        TrendPoint(r.createdAt, r.score.toDouble()),
                    ],
                    minY: 0,
                    maxY: 100,
                    format: (v) => '${v.round()}',
                    semanticsLabel: l10n.progressScoreTitle,
                    style: TrendChartStyle.glass,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _GlassMeasurementsSection extends StatelessWidget {
  final BodyProgress body;

  const _GlassMeasurementsSection({required this.body});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final summary = body.measurementSummary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GlassHeading(
          l10n.progressMeasurementsTitle,
          action: summary.isEmpty ? null : l10n.commonAdd,
          onAction: () => _addMeasurement(context),
        ),
        if (summary.isEmpty)
          _GlassEmptyState(
            key: const Key('measurements_empty'),
            icon: Icons.straighten_rounded,
            title: l10n.progressMeasurementsEmptyTitle,
            message: l10n.progressMeasurementsEmptyBody,
            actionLabel: l10n.progressAddMeasurement,
            actionIcon: Icons.add_rounded,
            onAction: () => _addMeasurement(context),
          )
        else
          FrostPanel(
            key: const Key('measurements_list'),
            blur: false,
            padding: const EdgeInsets.symmetric(vertical: Gap.xs),
            child: Column(
              children: [
                for (final entry in summary.entries)
                  ListTile(
                    title: Text(
                      measurementName(l10n, entry.key),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: GlassTone.ink,
                      ),
                    ),
                    subtitle: entry.value.$1 == entry.value.$2
                        ? null
                        : Text(
                            l10n.progressMeasurementFrom(_kg(entry.value.$1)),
                            style: _glassBodyStyle,
                          ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_kg(entry.value.$2)} cm',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: GlassTone.ink,
                          ),
                        ),
                        if (entry.value.$1 != entry.value.$2) ...[
                          const SizedBox(width: Gap.sm),
                          Pill(
                            label:
                                '${entry.value.$2 > entry.value.$1 ? '+' : ''}${_kg(entry.value.$2 - entry.value.$1)}',
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The note on where weight and measurements are kept, under the page.
class _GlassLocalNote extends StatelessWidget {
  const _GlassLocalNote();

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF3F3F45);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.lock_outline_rounded, size: 16, color: color),
        const SizedBox(width: Gap.sm),
        Flexible(
          child: Text(
            context.l10n.progressLocalNote,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, height: 1.4, color: color),
          ),
        ),
      ],
    );
  }
}

/// Small grey bar at the top of a glass bottom sheet.
class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsets.only(top: Gap.sm, bottom: Gap.md),
        decoration: BoxDecoration(
          color: GlassTone.ink.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

const BorderRadius _sheetRadius = BorderRadius.vertical(
  top: Radius.circular(28),
);

/// Glass surface and form theme around a bottom sheet's content ("My
/// details"). The content keeps its own padding, scrolling and keyboard
/// inset.
class _GlassSheetFrame extends StatelessWidget {
  final Widget child;

  const _GlassSheetFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height -
        MediaQuery.paddingOf(context).top -
        Gap.md;
    return Theme(
      data: glassFormTheme(Theme.of(context)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: GlassSheet(
          borderRadius: _sheetRadius,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SheetHandle(),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// Which measurement to add: frosted rows; the touched one flashes lime.
class _GlassMeasurementPicker extends StatelessWidget {
  const _GlassMeasurementPicker();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = glassFormTheme(Theme.of(context)).copyWith(
      splashColor: AppTheme.lime.withValues(alpha: 0.3),
      highlightColor: AppTheme.lime.withValues(alpha: 0.35),
    );
    return Theme(
      data: theme,
      child: GlassSheet(
        borderRadius: _sheetRadius,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _SheetHandle(),
                Text(l10n.progressAddMeasurement, style: _glassTitleStyle),
                const SizedBox(height: Gap.md),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final type in MeasurementType.values)
                          Padding(
                            padding: const EdgeInsets.only(bottom: Gap.sm),
                            child: FrostPanel(
                              key: Key('measure_${type.name}'),
                              blur: false,
                              radius: 18,
                              padding: const EdgeInsets.symmetric(
                                horizontal: Gap.md,
                                vertical: Gap.sm,
                              ),
                              onTap: () => Navigator.of(context).pop(type),
                              child: Row(
                                children: [
                                  const _GlassIconTile(
                                    icon: Icons.straighten_rounded,
                                    size: 40,
                                  ),
                                  const SizedBox(width: Gap.md),
                                  Expanded(
                                    child: Text(
                                      measurementName(l10n, type),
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
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
