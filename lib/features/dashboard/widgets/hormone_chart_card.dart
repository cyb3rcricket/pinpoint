// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pinpoint/core/pk/pk_projection.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';

/// Interactive `fl_chart` card rendering the solid historical estradiol curve,
/// dashed future projection, optional blood lab scatter overlay, vertical `Now`
/// reference line, range selector chips (`7D`, `14D`, `30D`, `90D`), and
/// seam-deduplicated touch tooltips.
class HormoneChartCard extends StatelessWidget {
  /// Creates a [HormoneChartCard].
  const HormoneChartCard({
    super.key,
    required this.projection,
    required this.selectedRange,
    required this.onRangeSelected,
    required this.displayUnit,
    required this.copy,
    this.labResults = const [],
  });

  /// Historical and projected curve payload.
  final PkProjectionResult projection;

  /// Active window preset.
  final ChartRange selectedRange;

  /// Callback invoked when the user taps a range chip.
  final ValueChanged<ChartRange> onRangeSelected;

  /// Concentration unit (`pg/mL` or `pmol/L`) for Y-axis and scrub tooltips.
  final ConcentrationUnit displayUnit;

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  /// Optional in-window blood lab results overlaid as scatter dots (`barIndex == 2`).
  final List<LabResult> labResults;

  /// Builds `LineTooltipItem?` entries matching [touchedSpots] length while
  /// returning `null` for duplicate X coordinates at the shared `(now, current)`
  /// seam between solid history (`barIndex == 0`) and dashed projection
  /// (`barIndex == 1`). Lab overlay points (`barIndex == 2`) are never dropped
  /// by curve seam deduplication.
  static List<LineTooltipItem?> buildDeduplicatedTooltipItems({
    required List<LineBarSpot> touchedSpots,
    required PkProjectionResult projection,
    required ConcentrationUnit displayUnit,
    required StealthCopy copy,
    required TextStyle primaryStyle,
    required TextStyle secondaryStyle,
    List<LabResult> labResults = const [],
  }) {
    final seenCurveXBuckets = <int>{};
    final unitLabel = copy.concentrationUnitSymbol(displayUnit);

    return touchedSpots
        .map((spot) {
          if (spot.barIndex == 2) {
            final lab =
                (spot.spotIndex >= 0 && spot.spotIndex < labResults.length)
                ? labResults[spot.spotIndex]
                : null;
            final sampleTime = lab != null
                ? DateTime.fromMillisecondsSinceEpoch(
                    lab.drawnAtUtcMs,
                    isUtc: true,
                  ).toLocal()
                : projection.windowStart
                      .toUtc()
                      .add(
                        Duration(
                          microseconds: (spot.x * Duration.microsecondsPerDay)
                              .round(),
                        ),
                      )
                      .toLocal();
            final drawTag = lab == null
                ? copy.chartLabLegendNonTrough
                : (lab.isTroughDraw
                      ? copy.troughBadgeLabel
                      : copy.nonTroughBadgeLabel);
            final formattedTime = DateFormat(
              'MMM d, h:mm a',
            ).format(sampleTime);
            final formattedVal = NumberFormat('#,##0').format(spot.y.round());
            return LineTooltipItem(
              '$formattedVal $unitLabel\n',
              primaryStyle,
              children: [
                TextSpan(
                  text: '$formattedTime · $drawTag',
                  style: secondaryStyle,
                ),
              ],
            );
          }

          // Bucket X to ~0.86 seconds (1e-5 days) so the shared seam spot at `now`
          // never produces two identical tooltip lines.
          final bucket = (spot.x * 100000).round();
          if (!seenCurveXBuckets.add(bucket)) {
            return null;
          }

          final sampleTime = projection.windowStart
              .toUtc()
              .add(
                Duration(
                  microseconds: (spot.x * Duration.microsecondsPerDay).round(),
                ),
              )
              .toLocal();

          final isProjected =
              spot.barIndex == 1 && spot.x > projection.nowOffsetDays + 1e-5;
          final tag = projection.isSteadyStatePreview
              ? 'Preview'
              : (isProjected ? 'Projected' : 'History');

          final formattedTime = DateFormat('MMM d, h:mm a').format(sampleTime);
          final formattedVal = NumberFormat('#,##0').format(spot.y.round());

          return LineTooltipItem(
            '$formattedVal $unitLabel\n',
            primaryStyle,
            children: [
              TextSpan(text: '$formattedTime · $tag', style: secondaryStyle),
            ],
          );
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    double toDisplay(double pgMl) => UnitConverters.convertConcentration(
      pgMl,
      from: ConcentrationUnit.pgMl,
      to: displayUnit,
    );

    final historicalSpots = projection.historicalPoints
        .map((p) => FlSpot(p.daysFromStart, toDisplay(p.concentrationPgMl)))
        .toList(growable: false);

    final projectedSpots = projection.projectedPoints
        .map((p) => FlSpot(p.daysFromStart, toDisplay(p.concentrationPgMl)))
        .toList(growable: false);

    final labSpots = labResults
        .map(
          (lab) => FlSpot(
            _daysFromWindowStart(
              DateTime.fromMillisecondsSinceEpoch(
                lab.drawnAtUtcMs,
                isUtc: true,
              ),
            ),
            toDisplay(lab.estradiolPgMl),
          ),
        )
        .toList(growable: false);

    var peakY = 0.0;
    for (final s in historicalSpots) {
      if (s.y > peakY) peakY = s.y;
    }
    for (final s in projectedSpots) {
      if (s.y > peakY) peakY = s.y;
    }
    for (final s in labSpots) {
      if (s.y > peakY) peakY = s.y;
    }

    final yAxis = _computeNiceYAxis(peakY, displayUnit);
    final xInterval = _xTickIntervalDays(selectedRange);

    final shotMarkerLines = <VerticalLine>[
      VerticalLine(
        x: projection.nowOffsetDays,
        color: scheme.onSurface.withValues(alpha: 0.55),
        strokeWidth: 1.5,
        dashArray: const [4, 4],
        label: VerticalLineLabel(
          show: true,
          alignment: Alignment.topRight,
          padding: const EdgeInsets.only(left: 6, top: 2),
          style: TextStyle(
            inherit: true,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          labelResolver: (_) => 'Now',
        ),
      ),
      for (final shot in projection.loggedInWindow)
        VerticalLine(
          x: _daysFromWindowStart(shot.timestamp),
          color: scheme.primary.withValues(alpha: 0.20),
          strokeWidth: 1.0,
        ),
      for (final vShot in projection.virtualFutureInjections)
        if ((_daysFromWindowStart(vShot.timestamp) - projection.nowOffsetDays)
                .abs() >
            1e-4)
          VerticalLine(
            x: _daysFromWindowStart(vShot.timestamp),
            color: scheme.secondary.withValues(alpha: 0.22),
            strokeWidth: 1.0,
            dashArray: const [2, 4],
          ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  copy.chartCardTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                _RangeChipsRow(
                  selectedRange: selectedRange,
                  onSelected: onRangeSelected,
                ),
              ],
            ),
            if (projection.isSteadyStatePreview) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.insights_rounded,
                      size: 16,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        copy.steadyStatePreviewBadge,
                        key: const Key('steady_state_preview_banner'),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              height: 235,
              child: LineChart(
                LineChartData(
                  minX: 0.0,
                  maxX: projection.totalWindowDays,
                  minY: 0.0,
                  maxY: yAxis.maxY,
                  clipData: const FlClipData.all(),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: yAxis.interval,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: scheme.outlineVariant.withValues(alpha: 0.65),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border(
                      bottom: BorderSide(color: scheme.outlineVariant),
                    ),
                  ),
                  extraLinesData: ExtraLinesData(
                    verticalLines: shotMarkerLines,
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 44,
                        interval: yAxis.interval,
                        getTitlesWidget: (value, meta) {
                          if (value > yAxis.maxY - 1e-6 &&
                              value != yAxis.maxY) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(
                              value.round().toString(),
                              textAlign: TextAlign.right,
                              style: AppTheme.tabular(
                                theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval: xInterval,
                        getTitlesWidget: (value, meta) {
                          if (value < 0.05 ||
                              value > projection.totalWindowDays - 0.05) {
                            return const SizedBox.shrink();
                          }
                          final dt = projection.windowStart
                              .toUtc()
                              .add(
                                Duration(
                                  microseconds:
                                      (value * Duration.microsecondsPerDay)
                                          .round(),
                                ),
                              )
                              .toLocal();
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              DateFormat('MMM d').format(dt),
                              style: AppTheme.tabular(
                                theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    handleBuiltInTouches: true,
                    touchSpotThreshold: 24,
                    getTouchedSpotIndicator: (barData, spotIndexes) {
                      return spotIndexes
                          .map(
                            (_) => TouchedSpotIndicatorData(
                              FlLine(
                                color: scheme.primary.withValues(alpha: 0.4),
                                strokeWidth: 1.4,
                              ),
                              FlDotData(
                                show: true,
                                getDotPainter: (spot, percent, bar, idx) =>
                                    FlDotCirclePainter(
                                      radius: 4.5,
                                      color: bar.color ?? scheme.primary,
                                      strokeWidth: 2,
                                      strokeColor: scheme.surfaceContainerLow,
                                    ),
                              ),
                            ),
                          )
                          .toList(growable: false);
                    },
                    touchTooltipData: LineTouchTooltipData(
                      tooltipBorderRadius: BorderRadius.circular(14),
                      tooltipPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      maxContentWidth: 210,
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      tooltipBorder: BorderSide(color: scheme.outlineVariant),
                      getTooltipColor: (_) => scheme.surfaceContainerHigh,
                      getTooltipItems: (spots) => buildDeduplicatedTooltipItems(
                        touchedSpots: spots,
                        projection: projection,
                        displayUnit: displayUnit,
                        copy: copy,
                        labResults: labResults,
                        primaryStyle: AppTheme.tabular(
                          theme.textTheme.labelLarge?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        secondaryStyle: AppTheme.tabular(
                          theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: historicalSpots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: scheme.primary,
                      barWidth: 3.0,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            scheme.primary.withValues(alpha: 0.24),
                            scheme.primary.withValues(alpha: 0.01),
                          ],
                        ),
                      ),
                    ),
                    LineChartBarData(
                      spots: projectedSpots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: scheme.secondary,
                      barWidth: 2.5,
                      dashArray: const [6, 5],
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            scheme.secondary.withValues(alpha: 0.11),
                            scheme.secondary.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                    if (labSpots.isNotEmpty)
                      LineChartBarData(
                        spots: labSpots,
                        isCurved: false,
                        barWidth: 0,
                        color: Colors.transparent,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (spot, percent, barData, index) {
                            final isTrough =
                                index < labResults.length &&
                                labResults[index].isTroughDraw;
                            return FlDotCirclePainter(
                              radius: 5.5,
                              color: isTrough
                                  ? scheme.tertiary
                                  : scheme.surfaceContainerLow,
                              strokeWidth: 2.4,
                              strokeColor: scheme.tertiary,
                            );
                          },
                        ),
                      ),
                  ],
                ),
                duration: const Duration(milliseconds: 180),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _LegendSwatch(
                  color: scheme.primary,
                  dashed: false,
                  label: projection.isSteadyStatePreview
                      ? 'Past cycle'
                      : 'History',
                ),
                _LegendSwatch(
                  color: scheme.secondary,
                  dashed: true,
                  label: 'Projected',
                ),
                if (labResults.any((l) => l.isTroughDraw))
                  _LegendDot(
                    color: scheme.tertiary,
                    filled: true,
                    label: copy.chartLabLegendTrough,
                  ),
                if (labResults.any((l) => !l.isTroughDraw))
                  _LegendDot(
                    color: scheme.tertiary,
                    filled: false,
                    label: copy.chartLabLegendNonTrough,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              copy.chartDisclaimer,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _daysFromWindowStart(DateTime ts) {
    final diffMicros =
        ts.toUtc().microsecondsSinceEpoch -
        projection.windowStart.toUtc().microsecondsSinceEpoch;
    return diffMicros / Duration.microsecondsPerDay;
  }

  static double _xTickIntervalDays(ChartRange range) {
    return switch (range) {
      ChartRange.days7 => 2.0,
      ChartRange.days14 => 3.0,
      ChartRange.days30 => 7.0,
      ChartRange.days90 => 21.0,
    };
  }

  static ({double maxY, double interval}) _computeNiceYAxis(
    double peakY,
    ConcentrationUnit unit,
  ) {
    final floorMax = unit == ConcentrationUnit.pgMl ? 200.0 : 800.0;
    final padded = math.max(floorMax, peakY * 1.18);

    final rawStep = padded / 4.0;
    final magnitude = math
        .pow(10.0, (math.log(rawStep) / math.ln10).floor())
        .toDouble();
    final normalized = rawStep / magnitude;

    final double stepMultiplier;
    if (normalized <= 1.0) {
      stepMultiplier = 1.0;
    } else if (normalized <= 2.0) {
      stepMultiplier = 2.0;
    } else if (normalized <= 2.5) {
      stepMultiplier = 2.5;
    } else if (normalized <= 5.0) {
      stepMultiplier = 5.0;
    } else {
      stepMultiplier = 10.0;
    }

    final interval = stepMultiplier * magnitude;
    final maxY = (padded / interval).ceil() * interval;
    return (maxY: maxY, interval: interval);
  }
}

class _RangeChipsRow extends StatelessWidget {
  const _RangeChipsRow({required this.selectedRange, required this.onSelected});

  final ChartRange selectedRange;
  final ValueChanged<ChartRange> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final range in ChartRange.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: InkWell(
                key: Key('range_chip_${range.label}'),
                borderRadius: BorderRadius.circular(9),
                onTap: () => onSelected(range),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: selectedRange == range
                        ? scheme.primaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    range.label,
                    style: AppTheme.tabular(
                      Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: selectedRange == range
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selectedRange == range
                            ? scheme.onPrimaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LegendSwatch extends StatelessWidget {
  const _LegendSwatch({
    required this.color,
    required this.dashed,
    required this.label,
  });

  final Color color;
  final bool dashed;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 18,
          height: 4,
          child: CustomPaint(
            painter: _SwatchLinePainter(color: color, dashed: dashed),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SwatchLinePainter extends CustomPainter {
  const _SwatchLinePainter({required this.color, required this.dashed});

  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      return;
    }
    canvas.drawLine(Offset(0, y), Offset(size.width * 0.4, y), paint);
    canvas.drawLine(Offset(size.width * 0.62, y), Offset(size.width, y), paint);
  }

  @override
  bool shouldRepaint(covariant _SwatchLinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.dashed != dashed;
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.filled,
    required this.label,
  });

  final Color color;
  final bool filled;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? color : Colors.transparent,
            border: Border.all(color: color, width: 2.0),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
