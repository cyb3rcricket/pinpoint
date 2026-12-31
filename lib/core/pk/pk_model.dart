// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:math' as math;

/// Injectable estradiol formulations supported by the three-compartment
/// pharmacokinetic model (`v3c`) from the Transfem Science Injectable
/// Estradiol Simulator.
///
/// All parameters ([d], [k1], [k2], [k3]) are fitted to clinical serum
/// 17β-estradiol (`pg/mL`) concentration-time data at a [fitDoseMg] of
/// `5.0 mg`, with time measured in days and rate constants in `days^-1`.
enum EstradiolEster {
  /// Estradiol benzoate in oil (`EB`).
  eb(
    code: 'eb',
    shortName: 'EB',
    displayName: 'Estradiol benzoate (oil)',
    formulation: 'oil',
    fitDoseMg: 5.0,
    d: 1.7050e8,
    k1: 3.22397192,
    k2: 0.58870148,
    k3: 70721.4018,
  ),

  /// Estradiol valerate in oil (`EV`).
  ev(
    code: 'ev',
    shortName: 'EV',
    displayName: 'Estradiol valerate (oil)',
    formulation: 'oil',
    fitDoseMg: 5.0,
    d: 2596.05956,
    k1: 2.38229125,
    k2: 0.23345814,
    k3: 1.37642769,
  ),

  /// Estradiol cypionate in oil (`EC oil`), the primary default EC formulation.
  ecOil(
    code: 'ec_o',
    shortName: 'EC',
    displayName: 'Estradiol cypionate (oil)',
    formulation: 'oil',
    fitDoseMg: 5.0,
    d: 1920.89671,
    k1: 0.10321089,
    k2: 0.89854779,
    k3: 0.89359759,
  ),

  /// Estradiol cypionate in aqueous microcrystalline suspension (`EC susp.`).
  ecSuspension(
    code: 'ec_s',
    shortName: 'EC susp.',
    displayName: 'Estradiol cypionate (aqueous suspension)',
    formulation: 'aqueous suspension',
    fitDoseMg: 5.0,
    d: 1.5669e8,
    k1: 0.13586726,
    k2: 2.51772731,
    k3: 74768.1493,
  ),

  /// Estradiol enanthate in oil (`EEn`).
  een(
    code: 'een',
    shortName: 'EEn',
    displayName: 'Estradiol enanthate (oil)',
    formulation: 'oil',
    fitDoseMg: 5.0,
    d: 333.874181,
    k1: 0.42412968,
    k2: 0.43452980,
    k3: 0.15291485,
  ),

  /// Estradiol undecylate in oil (`EUn`).
  eun(
    code: 'eu',
    shortName: 'EUn',
    displayName: 'Estradiol undecylate (oil)',
    formulation: 'oil',
    fitDoseMg: 5.0,
    d: 65.9493374,
    k1: 0.29634323,
    k2: 4799337.57,
    k3: 0.03141554,
  );

  const EstradiolEster({
    required this.code,
    required this.shortName,
    required this.displayName,
    required this.formulation,
    required this.fitDoseMg,
    required this.d,
    required this.k1,
    required this.k2,
    required this.k3,
  });

  /// Canonical Transfem Science simulator identifier (e.g., `'ev'`, `'ec_o'`).
  final String code;

  /// Abbreviated label suitable for compact UI badges (e.g., `'EV'`, `'EEn'`).
  final String shortName;

  /// Human-readable name including vehicle formulation.
  final String displayName;

  /// Carrier vehicle description (`'oil'` or `'aqueous suspension'`).
  final String formulation;

  /// Reference ester dose (`mg`) at which [d] was fitted (`5.0 mg`).
  final double fitDoseMg;

  /// Fitted scaling coefficient (`pg/mL * days^-1` scaling factor at [fitDoseMg]).
  final double d;

  /// First-order depot absorption rate constant (`days^-1`).
  final double k1;

  /// First-order secondary compartment rate constant (`days^-1`).
  final double k2;

  /// First-order elimination / tertiary rate constant (`days^-1`).
  final double k3;
}

/// An immutable timestamped estradiol injection record used for pharmacokinetic
/// superposition.
class InjectionEvent {
  /// Creates an [InjectionEvent] with a non-negative finite [doseMg].
  ///
  /// Throws an [ArgumentError] if [doseMg] is negative, `NaN`, or infinite.
  InjectionEvent({
    required this.timestamp,
    required this.ester,
    required this.doseMg,
  }) {
    if (doseMg.isNaN || doseMg.isInfinite || doseMg < 0.0) {
      throw ArgumentError.value(
        doseMg,
        'doseMg',
        'Dose must be a finite non-negative number.',
      );
    }
  }

  /// Exact instant the injection was administered.
  final DateTime timestamp;

  /// Injected estradiol ester formulation.
  final EstradiolEster ester;

  /// Administered ester mass in milligrams (`mg`).
  final double doseMg;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InjectionEvent &&
          timestamp.isAtSameMomentAs(other.timestamp) &&
          ester == other.ester &&
          doseMg == other.doseMg;

  @override
  int get hashCode =>
      Object.hash(timestamp.toUtc().microsecondsSinceEpoch, ester, doseMg);

  @override
  String toString() =>
      'InjectionEvent(${ester.shortName}, ${doseMg}mg @ ${timestamp.toUtc().toIso8601String()})';
}

/// A single sampled concentration point along an estimated serum estradiol
/// curve.
class PkPoint {
  /// Creates an immutable [PkPoint].
  const PkPoint({
    required this.timestamp,
    required this.daysFromStart,
    required this.concentrationPgMl,
  });

  /// Timestamp corresponding to this sample.
  final DateTime timestamp;

  /// Elapsed time in days since the start of the sampled window.
  final double daysFromStart;

  /// Estimated serum 17β-estradiol concentration in `pg/mL`.
  final double concentrationPgMl;

  @override
  String toString() =>
      'PkPoint(t=${daysFromStart.toStringAsFixed(3)}d, ${concentrationPgMl.toStringAsFixed(2)} pg/mL)';
}

/// Summary metrics for a repeating steady-state injection cycle.
class SteadyStateSummary {
  /// Creates an immutable [SteadyStateSummary].
  const SteadyStateSummary({
    required this.troughPgMl,
    required this.troughTimeDays,
    required this.preDoseTroughPgMl,
    required this.peakPgMl,
    required this.peakTimeDays,
    required this.averagePgMl,
  });

  /// Minimum serum E2 concentration (`pg/mL`) across the steady-state cycle.
  ///
  /// For slow-absorbing esters (such as [EstradiolEster.ecOil] and
  /// [EstradiolEster.een]), the curve continues dipping slightly for a few
  /// hours after injection before the new depot overtakes decay from prior
  /// doses.
  final double troughPgMl;

  /// Time within the dosing cycle (`0 <= t < intervalDays`) at which
  /// [troughPgMl] occurs.
  final double troughTimeDays;

  /// Serum E2 concentration (`pg/mL`) at the exact instant of injection
  /// (`t = 0` / `t = intervalDays`), matching a pre-dose blood draw.
  final double preDoseTroughPgMl;

  /// Maximum serum E2 concentration (`pg/mL`) across the steady-state cycle.
  final double peakPgMl;

  /// Time within the dosing cycle (`0 <= t < intervalDays`) at which
  /// [peakPgMl] occurs.
  final double peakTimeDays;

  /// Exact closed-form mean serum E2 concentration (`pg/mL`) across the dosing
  /// interval: `baselinePgMl + (doseMg / 5.0) * (D / k3) / intervalDays`.
  final double averagePgMl;
}

/// Pure-Dart three-compartment (`v3c`) pharmacokinetic calculator for
/// injectable estradiol esters.
///
/// Implements the analytical three-compartment solution and linear
/// superposition engine from the Transfem Science Injectable Estradiol
/// Simulator (`transfemscience.org`).
final class PkModel {
  const PkModel._();

  /// Evaluates the single-dose serum E2 concentration (`pg/mL`) at
  /// [elapsedDays] after a single injection of [doseMg] of [ester], plus an
  /// optional endogenous [baselinePgMl].
  ///
  /// Returns [baselinePgMl] whenever [elapsedDays] is less than or equal to
  /// `0.0` or [doseMg] is `0.0`.
  ///
  /// Throws an [ArgumentError] if [doseMg] or [baselinePgMl] is negative, or
  /// if any numeric argument is `NaN` or infinite.
  static double singleDoseConcentration({
    required EstradiolEster ester,
    required double doseMg,
    required double elapsedDays,
    double baselinePgMl = 0.0,
  }) {
    _validateNonNegativeFinite(doseMg, 'doseMg');
    _validateNonNegativeFinite(baselinePgMl, 'baselinePgMl');
    if (elapsedDays.isNaN || elapsedDays.isInfinite) {
      throw ArgumentError.value(
        elapsedDays,
        'elapsedDays',
        'Elapsed days must be finite.',
      );
    }

    if (elapsedDays <= 0.0 || doseMg == 0.0) {
      return baselinePgMl;
    }

    final doseScale = doseMg / ester.fitDoseMg;
    return baselinePgMl + doseScale * _v3cUnitResponse(ester, elapsedDays);
  }

  /// Evaluates the total estimated serum E2 concentration (`pg/mL`) at instant
  /// [at] via linear superposition across arbitrary timestamped [injections],
  /// plus an optional endogenous [baselinePgMl].
  ///
  /// Injections do not need to be sorted and may mix different
  /// [EstradiolEster] formulations and doses. Any injection occurring at or
  /// after [at] contributes `0.0`.
  ///
  /// Elapsed time is computed in UTC microseconds so Daylight Saving Time
  /// transitions never distort elapsed days.
  static double concentrationAt({
    required Iterable<InjectionEvent> injections,
    required DateTime at,
    double baselinePgMl = 0.0,
  }) {
    _validateNonNegativeFinite(baselinePgMl, 'baselinePgMl');

    final atUtcMicros = at.toUtc().microsecondsSinceEpoch;
    var totalPgMl = baselinePgMl;

    for (final injection in injections) {
      if (injection.doseMg == 0.0) continue;
      final deltaMicros =
          atUtcMicros - injection.timestamp.toUtc().microsecondsSinceEpoch;
      if (deltaMicros <= 0) continue;

      final elapsedDays = deltaMicros / Duration.microsecondsPerDay;
      final doseScale = injection.doseMg / injection.ester.fitDoseMg;
      totalPgMl += doseScale * _v3cUnitResponse(injection.ester, elapsedDays);
    }

    return totalPgMl;
  }

  /// Samples the superimposed serum E2 curve (`pg/mL`) across `[start, end]`
  /// at regular [step] increments.
  ///
  /// If [end] does not fall on an exact multiple of [step] from [start], a
  /// final sample at [end] is appended so the returned curve spans the full
  /// requested window.
  ///
  /// Throws an [ArgumentError] if [end] is before [start], [step] is zero or
  /// negative, or [baselinePgMl] is negative.
  static List<PkPoint> sampleCurve({
    required Iterable<InjectionEvent> injections,
    required DateTime start,
    required DateTime end,
    Duration step = const Duration(hours: 2),
    double baselinePgMl = 0.0,
  }) {
    _validateNonNegativeFinite(baselinePgMl, 'baselinePgMl');
    if (step <= Duration.zero) {
      throw ArgumentError.value(
        step,
        'step',
        'Sampling step must be strictly positive.',
      );
    }

    final startUtc = start.toUtc();
    final endUtc = end.toUtc();
    final windowMicros =
        endUtc.microsecondsSinceEpoch - startUtc.microsecondsSinceEpoch;
    if (windowMicros < 0) {
      throw ArgumentError('End timestamp must not be before start timestamp.');
    }

    // Materialize once so repeated evaluations across the grid don't re-iterate
    // lazy iterables.
    final eventList = injections.toList(growable: false);
    final stepMicros = step.inMicroseconds;
    final points = <PkPoint>[];

    var offsetMicros = 0;
    while (offsetMicros <= windowMicros) {
      final sampleTimeUtc = startUtc.add(Duration(microseconds: offsetMicros));
      points.add(
        PkPoint(
          timestamp: start.isUtc ? sampleTimeUtc : sampleTimeUtc.toLocal(),
          daysFromStart: offsetMicros / Duration.microsecondsPerDay,
          concentrationPgMl: concentrationAt(
            injections: eventList,
            at: sampleTimeUtc,
            baselinePgMl: baselinePgMl,
          ),
        ),
      );
      offsetMicros += stepMicros;
    }

    if (offsetMicros - stepMicros < windowMicros) {
      points.add(
        PkPoint(
          timestamp: end,
          daysFromStart: windowMicros / Duration.microsecondsPerDay,
          concentrationPgMl: concentrationAt(
            injections: eventList,
            at: endUtc,
            baselinePgMl: baselinePgMl,
          ),
        ),
      );
    }

    return points;
  }

  /// Evaluates the exact closed-form steady-state serum E2 concentration
  /// (`pg/mL`) at [timeInCycleDays] for a regimen administering [doseMg] of
  /// [ester] every [intervalDays], plus an optional [baselinePgMl].
  ///
  /// The cycle offset [timeInCycleDays] is wrapped modulo [intervalDays] into
  /// `[0, intervalDays)`, so both `0.0` and [intervalDays] evaluate to the
  /// exact pre-dose concentration.
  ///
  /// Uses the split geometric-series identity
  /// `C_single(t) + sum_{n >= 1} C_single(t + n * tau)` so stiff rate
  /// constants (`k3` in [EstradiolEster.eb] and `k2` in [EstradiolEster.eun])
  /// suffer zero catastrophic cancellation at `t = 0`.
  static double steadyStateConcentration({
    required EstradiolEster ester,
    required double doseMg,
    required double intervalDays,
    required double timeInCycleDays,
    double baselinePgMl = 0.0,
  }) {
    _validateNonNegativeFinite(doseMg, 'doseMg');
    _validatePositiveFinite(intervalDays, 'intervalDays');
    _validateNonNegativeFinite(baselinePgMl, 'baselinePgMl');
    if (timeInCycleDays.isNaN || timeInCycleDays.isInfinite) {
      throw ArgumentError.value(
        timeInCycleDays,
        'timeInCycleDays',
        'Time in cycle must be finite.',
      );
    }

    if (doseMg == 0.0) {
      return baselinePgMl;
    }

    var t = timeInCycleDays % intervalDays;
    if (t < 0.0) {
      t += intervalDays;
    }

    final doseScale = doseMg / ester.fitDoseMg;
    final currentDose = _v3cUnitResponse(ester, t);
    final priorDosesTail = _v3cUnitSteadyStateTail(ester, t, intervalDays);

    return baselinePgMl + doseScale * (currentDose + priorDosesTail);
  }

  /// Computes steady-state cycle metrics (minimum trough, pre-dose trough,
  /// peak, timing, and exact closed-form average) for a repeating regimen of
  /// [doseMg] of [ester] every [intervalDays].
  ///
  /// The mean concentration [SteadyStateSummary.averagePgMl] is calculated
  /// analytically from the exact single-dose AUC (`(doseMg / 5.0) * (D / k3)`):
  /// `baselinePgMl + (doseMg / 5.0) * (D / k3) / intervalDays`.
  static SteadyStateSummary steadyStateSummary({
    required EstradiolEster ester,
    required double doseMg,
    required double intervalDays,
    double baselinePgMl = 0.0,
    int gridSamples = 2000,
  }) {
    _validateNonNegativeFinite(doseMg, 'doseMg');
    _validatePositiveFinite(intervalDays, 'intervalDays');
    _validateNonNegativeFinite(baselinePgMl, 'baselinePgMl');
    if (gridSamples < 64) {
      throw ArgumentError.value(
        gridSamples,
        'gridSamples',
        'Grid sample count must be at least 64.',
      );
    }

    final exactAverage =
        baselinePgMl +
        (doseMg / ester.fitDoseMg) * (ester.d / ester.k3) / intervalDays;

    if (doseMg == 0.0) {
      return SteadyStateSummary(
        troughPgMl: baselinePgMl,
        troughTimeDays: 0.0,
        preDoseTroughPgMl: baselinePgMl,
        peakPgMl: baselinePgMl,
        peakTimeDays: 0.0,
        averagePgMl: exactAverage,
      );
    }

    double evalAt(double t) => steadyStateConcentration(
      ester: ester,
      doseMg: doseMg,
      intervalDays: intervalDays,
      timeInCycleDays: t,
      baselinePgMl: baselinePgMl,
    );

    final preDose = evalAt(0.0);
    final dt = intervalDays / gridSamples;

    var minVal = preDose;
    var minIdx = 0;
    var maxVal = preDose;
    var maxIdx = 0;

    for (var i = 1; i < gridSamples; i++) {
      final t = i * dt;
      final c = evalAt(t);
      if (c < minVal) {
        minVal = c;
        minIdx = i;
      }
      if (c > maxVal) {
        maxVal = c;
        maxIdx = i;
      }
    }

    // Refine trough and peak locations via golden-section search around the
    // best grid brackets (handling wrap-around near t = 0 cleanly).
    final minLeft = math.max(0.0, (minIdx - 1) * dt);
    final minRight = math.min(intervalDays, (minIdx + 1) * dt);
    final refinedMinT = _goldenSectionSearch(
      f: evalAt,
      a: minLeft,
      b: minRight,
      findMax: false,
    );
    var refinedMinVal = evalAt(refinedMinT);
    var finalMinT = refinedMinT;
    if (preDose <= refinedMinVal) {
      refinedMinVal = preDose;
      finalMinT = 0.0;
    }

    final maxLeft = math.max(0.0, (maxIdx - 1) * dt);
    final maxRight = math.min(intervalDays, (maxIdx + 1) * dt);
    final refinedMaxT = _goldenSectionSearch(
      f: evalAt,
      a: maxLeft,
      b: maxRight,
      findMax: true,
    );
    final refinedMaxVal = evalAt(refinedMaxT);

    return SteadyStateSummary(
      troughPgMl: refinedMinVal,
      troughTimeDays: finalMinT == intervalDays ? 0.0 : finalMinT,
      preDoseTroughPgMl: preDose,
      peakPgMl: math.max(preDose, refinedMaxVal),
      peakTimeDays: refinedMaxVal >= preDose ? refinedMaxT : 0.0,
      averagePgMl: exactAverage,
    );
  }

  /// Finds the single-dose peak (`(peakTimeDays, peakPgMl)`) for [doseMg] of
  /// [ester] above [baselinePgMl].
  static ({double peakTimeDays, double peakPgMl}) singleDosePeak({
    required EstradiolEster ester,
    required double doseMg,
    double baselinePgMl = 0.0,
  }) {
    _validateNonNegativeFinite(doseMg, 'doseMg');
    _validateNonNegativeFinite(baselinePgMl, 'baselinePgMl');

    if (doseMg == 0.0) {
      return (peakTimeDays: 0.0, peakPgMl: baselinePgMl);
    }

    double evalAt(double t) => singleDoseConcentration(
      ester: ester,
      doseMg: doseMg,
      elapsedDays: t,
      baselinePgMl: baselinePgMl,
    );

    // Bracket peak across [0, 30] days using a fine grid, then polish with
    // golden-section search to ~1e-9 day precision.
    const upperBoundDays = 30.0;
    const samples = 3000;
    const dt = upperBoundDays / samples;

    var bestIdx = 0;
    var bestVal = baselinePgMl;
    for (var i = 1; i <= samples; i++) {
      final c = evalAt(i * dt);
      if (c > bestVal) {
        bestVal = c;
        bestIdx = i;
      }
    }

    final left = math.max(0.0, (bestIdx - 1) * dt);
    final right = math.min(upperBoundDays, (bestIdx + 1) * dt);
    final peakT = _goldenSectionSearch(
      f: evalAt,
      a: left,
      b: right,
      findMax: true,
    );
    return (peakTimeDays: peakT, peakPgMl: evalAt(peakT));
  }

  /// Evaluates the Transfem Science `v3c` formula at [t] days (`t > 0`) for
  /// one reference [EstradiolEster.fitDoseMg] (`5.0 mg`) dose.
  static double _v3cUnitResponse(EstradiolEster e, double t) {
    if (t <= 0.0) return 0.0;

    final d = e.d;
    final k1 = e.k1;
    final k2 = e.k2;
    final k3 = e.k3;

    final term1 = math.exp(-t * k1) / ((k1 - k2) * (k1 - k3));
    final term2 =
        (math.exp(-t * k2) * (k3 - k1)) / ((k1 - k2) * (k1 - k3) * (k2 - k3));
    final term3 = math.exp(-t * k3) / ((k1 - k3) * (k2 - k3));

    final raw = d * k1 * k2 * (term1 + term2 + term3);
    return raw > 0.0 ? raw : 0.0;
  }

  /// Evaluates `sum_{n=1..infinity} _v3cUnitResponse(e, t + n * tau)` for
  /// `t >= 0` and `tau > 0`.
  static double _v3cUnitSteadyStateTail(
    EstradiolEster e,
    double t,
    double tau,
  ) {
    final d = e.d;
    final k1 = e.k1;
    final k2 = e.k2;
    final k3 = e.k3;

    double geomTail(double k) {
      final x = tau * k;
      final expTau = math.exp(-x);
      if (expTau == 0.0) return 0.0;
      final oneMinusExp = expTau >= 1.0 ? x : (1.0 - expTau);
      if (oneMinusExp <= 0.0) return 0.0;
      return math.exp(-(t + tau) * k) / oneMinusExp;
    }

    final e1 = geomTail(k1);
    final e2 = geomTail(k2);
    final e3 = geomTail(k3);

    final term1 = e1 / ((k1 - k2) * (k1 - k3));
    final term2 = (e2 * (k3 - k1)) / ((k1 - k2) * (k1 - k3) * (k2 - k3));
    final term3 = e3 / ((k1 - k3) * (k2 - k3));

    final raw = d * k1 * k2 * (term1 + term2 + term3);
    return raw > 0.0 ? raw : 0.0;
  }

  static double _goldenSectionSearch({
    required double Function(double) f,
    required double a,
    required double b,
    required bool findMax,
    double tolerance = 1e-9,
  }) {
    const invPhi = 0.6180339887498949; // (sqrt(5) - 1) / 2
    var left = a;
    var right = b;
    var c = right - invPhi * (right - left);
    var d = left + invPhi * (right - left);
    var fc = f(c);
    var fd = f(d);

    while ((right - left).abs() > tolerance) {
      final preferLeft = findMax ? (fc > fd) : (fc < fd);
      if (preferLeft) {
        right = d;
        d = c;
        fd = fc;
        c = right - invPhi * (right - left);
        fc = f(c);
      } else {
        left = c;
        c = d;
        fc = fd;
        d = left + invPhi * (right - left);
        fd = f(d);
      }
    }

    return 0.5 * (left + right);
  }

  static void _validateNonNegativeFinite(double value, String name) {
    if (value.isNaN || value.isInfinite || value < 0.0) {
      throw ArgumentError.value(
        value,
        name,
        'Must be a finite non-negative number.',
      );
    }
  }

  static void _validatePositiveFinite(double value, String name) {
    if (value.isNaN || value.isInfinite || value <= 0.0) {
      throw ArgumentError.value(
        value,
        name,
        'Must be a finite strictly positive number.',
      );
    }
  }
}
