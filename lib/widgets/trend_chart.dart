import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_theme.dart';

/// Look of a [TrendChart] on a surface other than the default card, such
/// as the light glass panels. Only the paint changes; the data, scale and
/// order stay the same.
class TrendChartStyle {
  final Color lineColor;
  final double lineWidth;

  /// Wash under the line, top to bottom.
  final List<Color> areaColors;
  final Color dotColor;
  final Color dotStrokeColor;
  final double dotRadius;
  final Color gridColor;
  final bool verticalGrid;

  /// Labels the top of the score axis too (100), as well as the steps.
  final bool showMaxLabel;
  final TextStyle labelStyle;
  final Color tooltipColor;
  final Color tooltipTextColor;

  /// Soft shadow under the line, so a light line stays visible on a light
  /// panel.
  final Shadow? lineShadow;

  const TrendChartStyle({
    required this.lineColor,
    required this.lineWidth,
    required this.areaColors,
    required this.dotColor,
    required this.dotStrokeColor,
    required this.dotRadius,
    required this.gridColor,
    required this.verticalGrid,
    required this.showMaxLabel,
    required this.labelStyle,
    required this.tooltipColor,
    required this.tooltipTextColor,
    this.lineShadow,
  });

  /// Neon lime line with a lime wash and black dots, on frosted glass.
  static const glass = TrendChartStyle(
    lineColor: AppTheme.lime,
    lineWidth: 3,
    areaColors: [Color(0x73D4FF00), Color(0x08D4FF00)],
    dotColor: AppTheme.ink,
    dotStrokeColor: Colors.white,
    dotRadius: 4.5,
    gridColor: Color(0x1F0F0F10),
    verticalGrid: true,
    showMaxLabel: true,
    labelStyle: TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: Color(0xFF4F4F55),
    ),
    tooltipColor: AppTheme.ink,
    tooltipTextColor: AppTheme.lime,
    lineShadow: Shadow(color: Color(0x40556B00), blurRadius: 4),
  );
}

class TrendPoint {
  final DateTime date;
  final double value;

  const TrendPoint(this.date, this.value);
}

/// Single-series line over time: 2px line, ringed markers, faint area wash,
/// hairline grid and a touch tooltip. One series, so no legend; the section
/// title names it. Screen readers get a text summary.
class TrendChart extends StatelessWidget {
  final List<TrendPoint> points;
  final String Function(double value) format;
  final String semanticsLabel;
  final double? minY;
  final double? maxY;
  final double height;

  /// Paint for a non-default surface; null keeps the default look.
  final TrendChartStyle? style;

  const TrendChart({
    super.key,
    required this.points,
    required this.format,
    required this.semanticsLabel,
    this.minY,
    this.maxY,
    this.height = 200,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final s = style;
    final color = s?.lineColor ?? context.colors.primary;
    final tokens = context.tokens;
    final gridLine = FlLine(
      color: s?.gridColor ?? tokens.border,
      strokeWidth: 1,
    );
    final labelStyle = s?.labelStyle ?? context.text.labelSmall;
    final tooltipText = s?.tooltipTextColor ?? context.colors.onInverseSurface;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateFormat = DateFormat.MMMd(locale);

    final sorted = [...points]..sort((a, b) => a.date.compareTo(b.date));
    final origin = sorted.first.date;
    double x(DateTime date) => date.difference(origin).inHours / 24;

    final values = sorted.map((p) => p.value);
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final padding = math.max((high - low) * 0.15, 1.0);
    final yMin = minY ?? (low - padding);
    final yMax = maxY ?? (high + padding);
    final spanX = math.max(x(sorted.last.date), 1.0);

    final summary =
        '$semanticsLabel: ${format(sorted.first.value)} → ${format(sorted.last.value)}, '
        'min ${format(low)}, max ${format(high)}';

    return Semantics(
      label: summary,
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: spanX,
            minY: yMin,
            maxY: yMax,
            gridData: FlGridData(
              drawVerticalLine: s?.verticalGrid ?? false,
              horizontalInterval: (yMax - yMin) / 4,
              verticalInterval: spanX / 4,
              getDrawingHorizontalLine: (_) => gridLine,
              getDrawingVerticalLine: (_) => gridLine,
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  interval: (yMax - yMin) / 4,
                  getTitlesWidget: (value, meta) {
                    if (value == meta.min ||
                        (value == meta.max && !(s?.showMaxLabel ?? false))) {
                      return const SizedBox.shrink();
                    }
                    return Text(format(value), style: labelStyle);
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 26,
                  interval: spanX,
                  getTitlesWidget: (value, meta) {
                    final date = origin.add(
                      Duration(hours: (value * 24).round()),
                    );
                    return Padding(
                      padding: const EdgeInsets.only(top: Gap.xs),
                      child: Text(dateFormat.format(date), style: labelStyle),
                    );
                  },
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) =>
                    s?.tooltipColor ?? context.colors.inverseSurface,
                tooltipRoundedRadius: Radii.sm,
                getTooltipItems: (spots) => [
                  for (final spot in spots)
                    LineTooltipItem(
                      '${format(spot.y)}\n',
                      context.text.labelLarge!.copyWith(color: tooltipText),
                      children: [
                        TextSpan(
                          text: dateFormat.format(sorted[spot.spotIndex].date),
                          style: context.text.labelSmall?.copyWith(
                            color: tooltipText.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [for (final p in sorted) FlSpot(x(p.date), p.value)],
                barWidth: s?.lineWidth ?? 2,
                isCurved: false,
                isStrokeCapRound: true,
                isStrokeJoinRound: true,
                color: color,
                shadow:
                    s?.lineShadow ?? const Shadow(color: Colors.transparent),
                belowBarData: s == null
                    ? BarAreaData(
                        show: true,
                        color: color.withValues(alpha: 0.1),
                      )
                    : BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: s.areaColors,
                        ),
                      ),
                dotData: FlDotData(
                  getDotPainter: (spot, percent, bar, index) =>
                      FlDotCirclePainter(
                        radius: s?.dotRadius ?? 4,
                        color: s?.dotColor ?? color,
                        strokeWidth: 2,
                        strokeColor:
                            s?.dotStrokeColor ?? context.colors.surface,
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
