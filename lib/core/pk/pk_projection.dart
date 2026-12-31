// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'pk_model.dart';

/// Time-window presets for the dashboard hormone curve, split around `now` so
/// both recent history and upcoming projection remain visible.
enum ChartRange {
  /// 7-day window (`4 days` past + `3 days` projected).
  days7(
    label: '7D',
    pastDuration: Duration(days: 4),
    futureDuration: Duration(days: 3),
    sampleStep: Duration(hours: 1),
  ),

  /// Default 14-day window (`7 days` past + `7 days` projected).
  days14(
    label: '14D',
    pastDuration: Duration(days: 7),
    futureDuration: Duration(days: 7),
    sampleStep: Duration(hours: 2),
  ),

  /// 30-day window (`21 days` past + `9 days` projected).
  days30(
    label: '30D',
    pastDuration: Duration(days: 21),
    futureDuration: Duration(days: 9),
    sampleStep: Duration(hours: 3),
  ),

  /// 90-day window (`63 days` past + `27 days` projected).
  days90(
    label: '90D',
    pastDuration: Duration(days: 63),
    futureDuration: Duration(days: 27),
    sampleStep: Duration(hours: 6),
  );

  const ChartRange({
    required this.label,
    required this.pastDuration,
    required this.futureDuration,
    required this.sampleStep,
  });

  /// Short chip label (`'7D'`, `'14D'`, `'30D'`, `'90D'`).
  final String label;

  /// Historical span shown to the left of `now`.
  final Duration pastDuration;

  /// Projected span shown to the right of `now`.
  final Duration futureDuration;

  /// Sampling resolution used across the window.
  final Duration sampleStep;

  /// Total span (`pastDuration + futureDuration`).
  Duration get totalDuration => pastDuration + futureDuration;
}

/// Qualitative trajectory of serum estradiol at `now`.
enum PkTrend {
  /// Concentration is climbing toward the cycle peak.
  rising,

  /// Concentration is near a local maximum / cycle crest.
  peaking,

  /// Concentration is declining toward trough.
  tapering,

  /// Concentration sits flat at baseline with no active depot contribution.
  baseline,
}

/// Recurring regimen parameters used to project virtual future doses after
/// `now` (or a steady-state preview when no shots have been logged yet).
class RegimenProjectionConfig {
  /// Creates an immutable [RegimenProjectionConfig].
  ///
  /// Throws an [ArgumentError] if [defaultDoseMg] or [intervalDays] is not
  /// strictly positive, or if [baselinePgMl] is negative.
  RegimenProjectionConfig({
    required this.defaultEster,
    required this.defaultDoseMg,
    required this.intervalDays,
    this.baselinePgMl = 0.0,
  }) {
    if (!defaultDoseMg.isFinite || defaultDoseMg <= 0.0) {
      throw ArgumentError.value(
        defaultDoseMg,
        'defaultDoseMg',
        'Default dose must be a finite strictly positive number.',
      );
    }
    if (!intervalDays.isFinite || intervalDays <= 0.0) {
      throw ArgumentError.value(
        intervalDays,
        'intervalDays',
        'Interval days must be a finite strictly positive number.',
      );
    }
    if (!baselinePgMl.isFinite || baselinePgMl < 0.0) {
      throw ArgumentError.value(
        baselinePgMl,
        'baselinePgMl',
        'Baseline must be a finite non-negative number.',
      );
    }
  }

  /// Ester formulation used for projected future doses.
  final EstradiolEster defaultEster;

  /// Dose (`mg`) used for projected future doses.
  final double defaultDoseMg;

  /// Recurring dosing interval in days.
  final double intervalDays;

  /// Endogenous baseline serum estradiol (`pg/mL`).
  final double baselinePgMl;
}

/// Computed historical + projected curve data and schedule metrics split at
/// [now].
class PkProjectionResult {
  /// Creates an immutable [PkProjectionResult].
  const PkProjectionResult({
    required this.now,
    required this.windowStart,
    required this.windowEnd,
    required this.nowOffsetDays,
    required this.totalWindowDays,
    required this.currentPgMl,
    required this.slopePgMlPerDay,
    required this.trend,
    required this.historicalPoints,
    required this.projectedPoints,
    required this.loggedInWindow,
    required this.virtualFutureInjections,
    required this.lastInjectionAt,
    required this.rawNextScheduledAt,
    required this.nextProjectedDoseAt,
    required this.timeUntilNextShot,
    required this.isOverdue,
    required this.isSteadyStatePreview,
  });

  /// Reference "now" timestamp dividing solid history from dashed projection.
  final DateTime now;

  /// Left boundary of the chart window.
  final DateTime windowStart;

  /// Right boundary of the chart window.
  final DateTime windowEnd;

  /// X-axis coordinate (days from [windowStart]) corresponding to [now].
  final double nowOffsetDays;

  /// Total X-axis width in days (`windowEnd - windowStart`).
  final double totalWindowDays;

  /// Estimated serum E2 concentration (`pg/mL`) at [now].
  final double currentPgMl;

  /// Instantaneous rate of change (`pg/mL/day`) at [now].
  final double slopePgMlPerDay;

  /// Qualitative trajectory badge at [now].
  final PkTrend trend;

  /// Sampled curve points across `[windowStart, now]` inclusive, with
  /// [PkPoint.daysFromStart] measured relative to [windowStart].
  final List<PkPoint> historicalPoints;

  /// Sampled curve points across `[now, windowEnd]` inclusive, with
  /// [PkPoint.daysFromStart] measured relative to [windowStart] so
  /// `historicalPoints.last` and `projectedPoints.first` meet seamlessly at
  /// `(nowOffsetDays, currentPgMl)`.
  final List<PkPoint> projectedPoints;

  /// Logged [InjectionEvent]s whose timestamps fall within
  /// `[windowStart, windowEnd]`.
  final List<InjectionEvent> loggedInWindow;

  /// Generated virtual future [InjectionEvent]s across `[now, windowEnd]`.
  final List<InjectionEvent> virtualFutureInjections;

  /// Timestamp of the most recent logged injection at or before [now], or
  /// `null` when history is empty.
  final DateTime? lastInjectionAt;

  /// Unclamped scheduled due time (`lastInjectionAt + interval`), or `null`
  /// when history is empty.
  final DateTime? rawNextScheduledAt;

  /// First projected future injection timestamp (`max(lastShot + interval, now)`
  /// when history exists, or [now] in steady-state preview mode).
  final DateTime nextProjectedDoseAt;

  /// Remaining time until [rawNextScheduledAt] (negative when [isOverdue] is
  /// `true`), or `null` when history is empty.
  final Duration? timeUntilNextShot;

  /// Whether `lastInjectionAt + interval <= now`.
  final bool isOverdue;

  /// Whether no past injections exist and the curve is displaying a repeating
  /// steady-state regimen preview.
  final bool isSteadyStatePreview;
}

/// Pure-Dart projection engine combining logged [InjectionEvent] history with
/// scheduled virtual future doses.
final class PkProjection {
  const PkProjection._();

  /// Generates virtual future [InjectionEvent]s from [now] through [windowEnd]
  /// based on [loggedInjections] and [config].
  ///
  /// When at least one injection exists at or before [now], virtual doses begin
  /// at `max(lastShot + interval, now)` and repeat every
  /// [RegimenProjectionConfig.intervalDays]. When no past injections exist,
  /// virtual doses begin at [now].
  static List<InjectionEvent> generateVirtualFutureInjections({
    required Iterable<InjectionEvent> loggedInjections,
    required DateTime now,
    required DateTime windowEnd,
    required RegimenProjectionConfig config,
  }) {
    final nowUtc = now.toUtc();
    final endUtc = windowEnd.toUtc();
    if (endUtc.isBefore(nowUtc)) {
      return const [];
    }

    final intervalMicros = (config.intervalDays * Duration.microsecondsPerDay)
        .round();
    if (intervalMicros <= 0) {
      return const [];
    }

    DateTime? latestPastUtc;
    DateTime? latestFutureLoggedUtc;
    for (final event in loggedInjections) {
      if (event.doseMg <= 0.0) continue;
      final tUtc = event.timestamp.toUtc();
      if (!tUtc.isAfter(nowUtc)) {
        if (latestPastUtc == null || tUtc.isAfter(latestPastUtc)) {
          latestPastUtc = tUtc;
        }
      } else {
        if (latestFutureLoggedUtc == null ||
            tUtc.isAfter(latestFutureLoggedUtc)) {
          latestFutureLoggedUtc = tUtc;
        }
      }
    }

    final anchorBase = latestFutureLoggedUtc ?? latestPastUtc;
    final DateTime firstVirtualUtc;
    if (anchorBase == null) {
      firstVirtualUtc = nowUtc;
    } else {
      final candidate = anchorBase.add(Duration(microseconds: intervalMicros));
      firstVirtualUtc = candidate.isBefore(nowUtc) ? nowUtc : candidate;
    }

    final virtualDoses = <InjectionEvent>[];
    var cursor = firstVirtualUtc;
    while (!cursor.isAfter(endUtc)) {
      virtualDoses.add(
        InjectionEvent(
          timestamp: now.isUtc ? cursor : cursor.toLocal(),
          ester: config.defaultEster,
          doseMg: config.defaultDoseMg,
        ),
      );
      cursor = cursor.add(Duration(microseconds: intervalMicros));
    }
    return virtualDoses;
  }

  /// Builds a complete [PkProjectionResult] across `[windowStart, windowEnd]`
  /// split at [now].
  ///
  /// Throws an [ArgumentError] if `windowEnd < now`, `now < windowStart`, or
  /// [step] is not strictly positive.
  static PkProjectionResult build({
    required Iterable<InjectionEvent> loggedInjections,
    required DateTime now,
    required DateTime windowStart,
    required DateTime windowEnd,
    required RegimenProjectionConfig config,
    Duration step = const Duration(hours: 2),
  }) {
    if (step <= Duration.zero) {
      throw ArgumentError.value(
        step,
        'step',
        'Step must be strictly positive.',
      );
    }

    final startUtc = windowStart.toUtc();
    final nowUtc = now.toUtc();
    final endUtc = windowEnd.toUtc();

    if (nowUtc.isBefore(startUtc) || endUtc.isBefore(nowUtc)) {
      throw ArgumentError(
        'Expected windowStart <= now <= windowEnd, got '
        '$windowStart .. $now .. $windowEnd.',
      );
    }

    final allLogged = loggedInjections
        .where((e) => e.doseMg > 0.0)
        .toList(growable: false);

    DateTime? latestPastShot;
    DateTime? earliestFutureShot;
    for (final event in allLogged) {
      final tUtc = event.timestamp.toUtc();
      if (!tUtc.isAfter(nowUtc)) {
        if (latestPastShot == null || tUtc.isAfter(latestPastShot.toUtc())) {
          latestPastShot = event.timestamp;
        }
      } else {
        if (earliestFutureShot == null ||
            tUtc.isBefore(earliestFutureShot.toUtc())) {
          earliestFutureShot = event.timestamp;
        }
      }
    }

    final nowOffsetDays =
        (nowUtc.microsecondsSinceEpoch - startUtc.microsecondsSinceEpoch) /
        Duration.microsecondsPerDay;
    final totalWindowDays =
        (endUtc.microsecondsSinceEpoch - startUtc.microsecondsSinceEpoch) /
        Duration.microsecondsPerDay;

    final virtualFuture = generateVirtualFutureInjections(
      loggedInjections: allLogged,
      now: now,
      windowEnd: windowEnd,
      config: config,
    );

    // Steady-state preview fallback when no injections have been logged yet.
    if (allLogged.isEmpty) {
      double evalSteadyAt(DateTime tUtc) {
        final offsetFromNowDays =
            (tUtc.microsecondsSinceEpoch - nowUtc.microsecondsSinceEpoch) /
            Duration.microsecondsPerDay;
        return PkModel.steadyStateConcentration(
          ester: config.defaultEster,
          doseMg: config.defaultDoseMg,
          intervalDays: config.intervalDays,
          timeInCycleDays: offsetFromNowDays,
          baselinePgMl: config.baselinePgMl,
        );
      }

      final historical = _sampleWithEvaluator(
        originUtc: startUtc,
        segmentStartUtc: startUtc,
        segmentEndUtc: nowUtc,
        step: step,
        preserveUtcFlag: windowStart.isUtc,
        evaluatePgMl: evalSteadyAt,
      );
      final projected = _sampleWithEvaluator(
        originUtc: startUtc,
        segmentStartUtc: nowUtc,
        segmentEndUtc: endUtc,
        step: step,
        preserveUtcFlag: windowStart.isUtc,
        evaluatePgMl: evalSteadyAt,
      );

      final currentPgMl = evalSteadyAt(nowUtc);
      final trendInfo = _computeTrend(
        evalAtUtc: evalSteadyAt,
        nowUtc: nowUtc,
        currentPgMl: currentPgMl,
        baselinePgMl: config.baselinePgMl,
      );

      return PkProjectionResult(
        now: now,
        windowStart: windowStart,
        windowEnd: windowEnd,
        nowOffsetDays: nowOffsetDays,
        totalWindowDays: totalWindowDays,
        currentPgMl: currentPgMl,
        slopePgMlPerDay: trendInfo.slopePgMlPerDay,
        trend: trendInfo.trend,
        historicalPoints: historical,
        projectedPoints: projected,
        loggedInWindow: const [],
        virtualFutureInjections: virtualFuture,
        lastInjectionAt: null,
        rawNextScheduledAt: null,
        nextProjectedDoseAt: now,
        timeUntilNextShot: null,
        isOverdue: false,
        isSteadyStatePreview: true,
      );
    }

    // Actual logged history + virtual future doses.
    final combinedForProjection = <InjectionEvent>[
      ...allLogged,
      ...virtualFuture,
    ];

    final historical = _sampleWithEvaluator(
      originUtc: startUtc,
      segmentStartUtc: startUtc,
      segmentEndUtc: nowUtc,
      step: step,
      preserveUtcFlag: windowStart.isUtc,
      evaluatePgMl: (tUtc) => PkModel.concentrationAt(
        injections: allLogged,
        at: tUtc,
        baselinePgMl: config.baselinePgMl,
      ),
    );

    final projected = _sampleWithEvaluator(
      originUtc: startUtc,
      segmentStartUtc: nowUtc,
      segmentEndUtc: endUtc,
      step: step,
      preserveUtcFlag: windowStart.isUtc,
      evaluatePgMl: (tUtc) => PkModel.concentrationAt(
        injections: combinedForProjection,
        at: tUtc,
        baselinePgMl: config.baselinePgMl,
      ),
    );

    final currentPgMl = historical.last.concentrationPgMl;
    // Measure current physiological trend from actual logged doses around `now`
    // so an un-administered virtual overdue dose at `now` doesn't fake a rising
    // arrow before the user actually injects.
    final trendInfo = _computeTrend(
      evalAtUtc: (tUtc) => PkModel.concentrationAt(
        injections: allLogged,
        at: tUtc,
        baselinePgMl: config.baselinePgMl,
      ),
      nowUtc: nowUtc,
      currentPgMl: currentPgMl,
      baselinePgMl: config.baselinePgMl,
    );

    final intervalMicros = (config.intervalDays * Duration.microsecondsPerDay)
        .round();
    DateTime? rawNextScheduledAt;
    Duration? timeUntilNextShot;
    var isOverdue = false;
    DateTime nextProjectedDoseAt = now;

    if (latestPastShot != null) {
      final rawDueUtc = latestPastShot.toUtc().add(
        Duration(microseconds: intervalMicros),
      );
      rawNextScheduledAt = latestPastShot.isUtc
          ? rawDueUtc
          : rawDueUtc.toLocal();
      final remainingMicros =
          rawDueUtc.microsecondsSinceEpoch - nowUtc.microsecondsSinceEpoch;
      timeUntilNextShot = Duration(microseconds: remainingMicros);
      isOverdue = remainingMicros <= 0;
      nextProjectedDoseAt = isOverdue ? now : rawNextScheduledAt;
    } else if (earliestFutureShot != null) {
      final futureUtc = earliestFutureShot.toUtc();
      rawNextScheduledAt = earliestFutureShot;
      timeUntilNextShot = Duration(
        microseconds:
            futureUtc.microsecondsSinceEpoch - nowUtc.microsecondsSinceEpoch,
      );
      isOverdue = false;
      nextProjectedDoseAt = earliestFutureShot;
    } else if (virtualFuture.isNotEmpty) {
      nextProjectedDoseAt = virtualFuture.first.timestamp;
    }

    final loggedInWindow = allLogged
        .where((e) {
          final ms = e.timestamp.toUtc().microsecondsSinceEpoch;
          return ms >= startUtc.microsecondsSinceEpoch &&
              ms <= endUtc.microsecondsSinceEpoch;
        })
        .toList(growable: false);

    return PkProjectionResult(
      now: now,
      windowStart: windowStart,
      windowEnd: windowEnd,
      nowOffsetDays: nowOffsetDays,
      totalWindowDays: totalWindowDays,
      currentPgMl: currentPgMl,
      slopePgMlPerDay: trendInfo.slopePgMlPerDay,
      trend: trendInfo.trend,
      historicalPoints: historical,
      projectedPoints: projected,
      loggedInWindow: loggedInWindow,
      virtualFutureInjections: virtualFuture,
      lastInjectionAt: latestPastShot,
      rawNextScheduledAt: rawNextScheduledAt,
      nextProjectedDoseAt: nextProjectedDoseAt,
      timeUntilNextShot: timeUntilNextShot,
      isOverdue: isOverdue,
      isSteadyStatePreview: false,
    );
  }

  /// Convenience builder computing `[now - range.pastDuration, now + range.futureDuration]`
  /// directly from a [ChartRange].
  static PkProjectionResult buildForRange({
    required Iterable<InjectionEvent> loggedInjections,
    required DateTime now,
    required ChartRange range,
    required RegimenProjectionConfig config,
  }) {
    return build(
      loggedInjections: loggedInjections,
      now: now,
      windowStart: now.subtract(range.pastDuration),
      windowEnd: now.add(range.futureDuration),
      config: config,
      step: range.sampleStep,
    );
  }

  static List<PkPoint> _sampleWithEvaluator({
    required DateTime originUtc,
    required DateTime segmentStartUtc,
    required DateTime segmentEndUtc,
    required Duration step,
    required bool preserveUtcFlag,
    required double Function(DateTime tUtc) evaluatePgMl,
  }) {
    final originMicros = originUtc.microsecondsSinceEpoch;
    final segStartMicros = segmentStartUtc.microsecondsSinceEpoch;
    final segEndMicros = segmentEndUtc.microsecondsSinceEpoch;
    final stepMicros = step.inMicroseconds;

    final points = <PkPoint>[];
    var cursorMicros = segStartMicros;

    while (cursorMicros <= segEndMicros) {
      final sampleUtc = DateTime.fromMillisecondsSinceEpoch(
        0,
        isUtc: true,
      ).add(Duration(microseconds: cursorMicros));
      points.add(
        PkPoint(
          timestamp: preserveUtcFlag ? sampleUtc : sampleUtc.toLocal(),
          daysFromStart:
              (cursorMicros - originMicros) / Duration.microsecondsPerDay,
          concentrationPgMl: evaluatePgMl(sampleUtc),
        ),
      );
      cursorMicros += stepMicros;
    }

    if (cursorMicros - stepMicros < segEndMicros) {
      points.add(
        PkPoint(
          timestamp: preserveUtcFlag ? segmentEndUtc : segmentEndUtc.toLocal(),
          daysFromStart:
              (segEndMicros - originMicros) / Duration.microsecondsPerDay,
          concentrationPgMl: evaluatePgMl(segmentEndUtc),
        ),
      );
    }

    return points;
  }

  static ({double slopePgMlPerDay, PkTrend trend}) _computeTrend({
    required double Function(DateTime tUtc) evalAtUtc,
    required DateTime nowUtc,
    required double currentPgMl,
    required double baselinePgMl,
  }) {
    const halfWindow = Duration(hours: 1);
    const crestHalfWindow = Duration(hours: 3);
    const windowDays = 2.0 / 24.0;
    const relativePeakSlopePerDay = 0.015;

    final cBefore = evalAtUtc(nowUtc.subtract(halfWindow));
    final cAfter = evalAtUtc(nowUtc.add(halfWindow));
    final slope = (cAfter - cBefore) / windowDays;

    final aboveBaseline = currentPgMl - baselinePgMl;
    if (aboveBaseline < 0.5 && slope.abs() < 1.0) {
      return (slopePgMlPerDay: slope, trend: PkTrend.baseline);
    }

    final isStrictCrest = currentPgMl >= cBefore && currentPgMl >= cAfter;
    final relativeSlope = currentPgMl > 0.0
        ? slope.abs() / currentPgMl
        : double.infinity;
    final bool isNearCrest;
    if (isStrictCrest) {
      isNearCrest = true;
    } else if (relativeSlope < relativePeakSlopePerDay) {
      final cBeforeWide = evalAtUtc(nowUtc.subtract(crestHalfWindow));
      final cAfterWide = evalAtUtc(nowUtc.add(crestHalfWindow));
      isNearCrest = currentPgMl >= cBeforeWide && currentPgMl >= cAfterWide;
    } else {
      isNearCrest = false;
    }

    if (aboveBaseline >= 1.0 && isNearCrest) {
      return (slopePgMlPerDay: slope, trend: PkTrend.peaking);
    }

    return (
      slopePgMlPerDay: slope,
      trend: slope > 0.0 ? PkTrend.rising : PkTrend.tapering,
    );
  }
}
