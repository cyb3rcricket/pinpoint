// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/pk/pk_model.dart';

void main() {
  group('PkModel — Single-dose 5 mg reference peaks (Transfem Science v3c)', () {
    test('EB 5 mg single dose peaks at ~970.70 pg/mL around 0.65 days', () {
      final peak = PkModel.singleDosePeak(
        ester: EstradiolEster.eb,
        doseMg: 5.0,
      );
      expect(peak.peakPgMl, closeTo(970.70, 0.15));
      expect(peak.peakTimeDays, closeTo(0.65, 0.02));
    });

    test('EV 5 mg single dose peaks at ~294.79 pg/mL around 2.11 days', () {
      final peak = PkModel.singleDosePeak(
        ester: EstradiolEster.ev,
        doseMg: 5.0,
      );
      expect(peak.peakPgMl, closeTo(294.79, 0.10));
      expect(peak.peakTimeDays, closeTo(2.11, 0.02));
    });

    test(
      'EC (oil) 5 mg single dose peaks at ~155.31 pg/mL around 4.32 days',
      () {
        final peak = PkModel.singleDosePeak(
          ester: EstradiolEster.ecOil,
          doseMg: 5.0,
        );
        expect(peak.peakPgMl, closeTo(155.31, 0.10));
        expect(peak.peakTimeDays, closeTo(4.32, 0.02));
      },
    );

    test(
      'EC (aqueous suspension) 5 mg single dose peaks at ~241.05 pg/mL around 1.23 days',
      () {
        final peak = PkModel.singleDosePeak(
          ester: EstradiolEster.ecSuspension,
          doseMg: 5.0,
        );
        expect(peak.peakPgMl, closeTo(241.05, 0.15));
        expect(peak.peakTimeDays, closeTo(1.23, 0.02));
      },
    );

    test('EEn 5 mg single dose peaks at ~159.83 pg/mL around 6.52 days', () {
      final peak = PkModel.singleDosePeak(
        ester: EstradiolEster.een,
        doseMg: 5.0,
      );
      expect(peak.peakPgMl, closeTo(159.83, 0.10));
      expect(peak.peakTimeDays, closeTo(6.52, 0.02));
    });

    test('EUn 5 mg single dose peaks at ~50.54 pg/mL around 8.47 days', () {
      final peak = PkModel.singleDosePeak(
        ester: EstradiolEster.eun,
        doseMg: 5.0,
      );
      expect(peak.peakPgMl, closeTo(50.54, 0.10));
      expect(peak.peakTimeDays, closeTo(8.47, 0.03));
    });

    test('scales linearly with dose and adds baselinePgMl offset', () {
      const t = 3.0;
      final c5 = PkModel.singleDoseConcentration(
        ester: EstradiolEster.een,
        doseMg: 5.0,
        elapsedDays: t,
      );
      final c10WithBaseline = PkModel.singleDoseConcentration(
        ester: EstradiolEster.een,
        doseMg: 10.0,
        elapsedDays: t,
        baselinePgMl: 20.0,
      );
      expect(c10WithBaseline, closeTo(2.0 * c5 + 20.0, 1e-10));
    });
  });

  group('PkModel — Boundary & numerical stability (t = 0, 1s, 365d)', () {
    const oneSecondInDays = 1.0 / 86400.0;
    const oneMinuteInDays = 60.0 / 86400.0;

    for (final ester in EstradiolEster.values) {
      test('${ester.name} has zero NaNs or spikes at t <= 0, 1s, and 365d', () {
        const baseline = 12.5;

        final cNeg = PkModel.singleDoseConcentration(
          ester: ester,
          doseMg: 5.0,
          elapsedDays: -1.0,
          baselinePgMl: baseline,
        );
        final cZero = PkModel.singleDoseConcentration(
          ester: ester,
          doseMg: 5.0,
          elapsedDays: 0.0,
          baselinePgMl: baseline,
        );
        final cOneSec = PkModel.singleDoseConcentration(
          ester: ester,
          doseMg: 5.0,
          elapsedDays: oneSecondInDays,
          baselinePgMl: baseline,
        );
        final cOneMin = PkModel.singleDoseConcentration(
          ester: ester,
          doseMg: 5.0,
          elapsedDays: oneMinuteInDays,
          baselinePgMl: baseline,
        );
        final cOneYear = PkModel.singleDoseConcentration(
          ester: ester,
          doseMg: 5.0,
          elapsedDays: 365.0,
          baselinePgMl: baseline,
        );

        for (final v in [cNeg, cZero, cOneSec, cOneMin, cOneYear]) {
          expect(v.isNaN, isFalse);
          expect(v.isInfinite, isFalse);
          expect(v, greaterThanOrEqualTo(baseline));
        }

        // Exact baseline at t <= 0.
        expect(cNeg, equals(baseline));
        expect(cZero, equals(baseline));

        // At t = 1 second, rise above baseline must be tiny (no numerical
        // cancellation spike even for stiff constants in EB, EC susp., EUn)
        // and strictly less than t = 1 minute.
        expect(cOneSec - baseline, greaterThan(0.0));
        expect(cOneSec - baseline, lessThan(0.05));
        expect(cOneSec, lessThan(cOneMin));

        // At t = 365 days, a single 5 mg dose has decayed to near-zero above
        // baseline (< 0.01 pg/mL even for ultra-long EUn).
        expect(cOneYear - baseline, lessThan(0.01));
      });

      test(
        '${ester.name} timestamp superposition is stable at 0, +1s, +365d',
        () {
          final shotTime = DateTime.utc(2026, 6, 1, 9, 0, 0);
          final events = [
            InjectionEvent(timestamp: shotTime, ester: ester, doseMg: 5.0),
          ];

          final atZero = PkModel.concentrationAt(
            injections: events,
            at: shotTime,
          );
          final atOneSec = PkModel.concentrationAt(
            injections: events,
            at: shotTime.add(const Duration(seconds: 1)),
          );
          final atOneYear = PkModel.concentrationAt(
            injections: events,
            at: shotTime.add(const Duration(days: 365)),
          );

          expect(atZero, equals(0.0));
          expect(atOneSec.isFinite, isTrue);
          expect(atOneSec, greaterThan(0.0));
          expect(atOneSec, lessThan(0.05));
          expect(atOneYear.isFinite, isTrue);
          expect(atOneYear, greaterThanOrEqualTo(0.0));
          expect(atOneYear, lessThan(0.01));
        },
      );
    }

    test(
      'steadyStateConcentration guards exp(-tau*k) underflow at ultra-small tau',
      () {
        for (final ester in EstradiolEster.values) {
          final c = PkModel.steadyStateConcentration(
            ester: ester,
            doseMg: 5.0,
            intervalDays: 1e-17,
            timeInCycleDays: 0.0,
            baselinePgMl: 10.0,
          );
          expect(c.isNaN, isFalse);
          expect(c.isFinite, isTrue);
          expect(c, greaterThanOrEqualTo(10.0));
        }
      },
    );
  });

  group('PkModel — Steady-state curves & exact analytical mean', () {
    test('EB 5 mg every 3.5 days matches Transfem Science steady state', () {
      final s = PkModel.steadyStateSummary(
        ester: EstradiolEster.eb,
        doseMg: 5.0,
        intervalDays: 3.5,
      );
      expect(s.troughPgMl, closeTo(253.47, 0.2));
      expect(s.peakPgMl, closeTo(1146.84, 0.3));
      expect(s.averagePgMl, closeTo(688.82, 0.05));
    });

    test('EV 5 mg every 5 days and every 7 days match Transfem Science', () {
      final s5 = PkModel.steadyStateSummary(
        ester: EstradiolEster.ev,
        doseMg: 5.0,
        intervalDays: 5.0,
      );
      expect(s5.troughPgMl, closeTo(263.04, 0.2));
      expect(s5.preDoseTroughPgMl, closeTo(264.33, 0.2));
      expect(s5.peakPgMl, closeTo(464.51, 0.2));
      expect(s5.averagePgMl, closeTo(377.22, 0.05));

      final s7 = PkModel.steadyStateSummary(
        ester: EstradiolEster.ev,
        doseMg: 5.0,
        intervalDays: 7.0,
      );
      expect(s7.troughPgMl, closeTo(142.03, 0.2));
      expect(s7.preDoseTroughPgMl, closeTo(142.42, 0.2));
      expect(s7.peakPgMl, closeTo(384.06, 0.2));
      expect(s7.averagePgMl, closeTo(269.44, 0.05));
    });

    test(
      'EC (oil & suspension) 5 mg every 7 days match Transfem Science steady state',
      () {
        final sOil = PkModel.steadyStateSummary(
          ester: EstradiolEster.ecOil,
          doseMg: 5.0,
          intervalDays: 7.0,
        );
        expect(sOil.troughPgMl, closeTo(262.04, 0.2));
        expect(sOil.preDoseTroughPgMl, closeTo(263.95, 0.2));
        expect(sOil.peakPgMl, closeTo(338.80, 0.2));
        expect(sOil.averagePgMl, closeTo(307.09, 0.05));

        final sSusp = PkModel.steadyStateSummary(
          ester: EstradiolEster.ecSuspension,
          doseMg: 5.0,
          intervalDays: 7.0,
        );
        expect(sSusp.troughPgMl, closeTo(189.47, 0.2));
        expect(sSusp.preDoseTroughPgMl, closeTo(189.47, 0.2));
        expect(sSusp.peakPgMl, closeTo(403.90, 0.2));
        expect(sSusp.averagePgMl, closeTo(299.38, 0.05));
      },
    );

    test('EEn 5 mg every 7 days matches Transfem Science steady state', () {
      final s = PkModel.steadyStateSummary(
        ester: EstradiolEster.een,
        doseMg: 5.0,
        intervalDays: 7.0,
      );
      expect(s.troughPgMl, closeTo(288.35, 0.2));
      expect(s.preDoseTroughPgMl, closeTo(292.86, 0.2));
      expect(s.peakPgMl, closeTo(329.18, 0.2));
      expect(s.averagePgMl, closeTo(311.91, 0.05));
    });

    test('EUn 5 mg/7d and 40 mg/30d match Transfem Science steady state', () {
      final sWeekly = PkModel.steadyStateSummary(
        ester: EstradiolEster.eun,
        doseMg: 5.0,
        intervalDays: 7.0,
      );
      expect(sWeekly.troughPgMl, closeTo(289.32, 0.2));
      expect(sWeekly.peakPgMl, closeTo(305.43, 0.2));
      expect(sWeekly.averagePgMl, closeTo(299.89, 0.05));

      final sMonthly = PkModel.steadyStateSummary(
        ester: EstradiolEster.eun,
        doseMg: 40.0,
        intervalDays: 30.0,
      );
      expect(sMonthly.troughPgMl, closeTo(376.7, 0.5));
      expect(sMonthly.peakPgMl, closeTo(702.4, 0.5));
      expect(sMonthly.averagePgMl, closeTo(559.80, 0.05));
    });

    test(
      'SteadyStateSummary.averagePgMl equals exact closed-form formula and matches numerical integral',
      () {
        for (final ester in EstradiolEster.values) {
          const doseMg = 4.0;
          const intervalDays = 7.0;
          const baseline = 18.0;

          final summary = PkModel.steadyStateSummary(
            ester: ester,
            doseMg: doseMg,
            intervalDays: intervalDays,
            baselinePgMl: baseline,
          );

          final expectedExact =
              baseline + (doseMg / 5.0) * (ester.d / ester.k3) / intervalDays;
          expect(summary.averagePgMl, closeTo(expectedExact, 1e-12));

          // Cross-check against trapezoidal rule over 2000 sub-intervals.
          const n = 2000;
          const dt = intervalDays / n;
          var integral = 0.0;
          for (var i = 0; i < n; i++) {
            final c0 = PkModel.steadyStateConcentration(
              ester: ester,
              doseMg: doseMg,
              intervalDays: intervalDays,
              timeInCycleDays: i * dt,
              baselinePgMl: baseline,
            );
            final c1 = PkModel.steadyStateConcentration(
              ester: ester,
              doseMg: doseMg,
              intervalDays: intervalDays,
              timeInCycleDays: (i + 1) * dt,
              baselinePgMl: baseline,
            );
            integral += 0.5 * (c0 + c1) * dt;
          }
          final numericalMean = integral / intervalDays;
          expect(numericalMean, closeTo(summary.averagePgMl, 0.02));
        }
      },
    );

    test(
      'closed-form steady state matches explicit multi-dose linear superposition',
      () {
        final origin = DateTime.utc(2025, 1, 1, 8, 0);
        // 40 weekly doses of 5 mg EEn (280 days >> EEn terminal half-life).
        final eenInjections = List<InjectionEvent>.generate(
          40,
          (i) => InjectionEvent(
            timestamp: origin.add(Duration(days: i * 7)),
            ester: EstradiolEster.een,
            doseMg: 5.0,
          ),
        );
        final lastEenShot = origin.add(const Duration(days: 39 * 7));

        for (final offsetHours in [0, 12, 48, 96, 156]) {
          final queryTime = lastEenShot.add(Duration(hours: offsetHours));
          final superimposed = PkModel.concentrationAt(
            injections: eenInjections,
            at: queryTime,
            baselinePgMl: 15.0,
          );
          final closedForm = PkModel.steadyStateConcentration(
            ester: EstradiolEster.een,
            doseMg: 5.0,
            intervalDays: 7.0,
            timeInCycleDays: offsetHours / 24.0,
            baselinePgMl: 15.0,
          );
          expect(superimposed, closeTo(closedForm, 1e-4));
        }

        // 30 monthly doses of 40 mg EUn (900 days >> ~22-day terminal half-life).
        final eunInjections = List<InjectionEvent>.generate(
          30,
          (i) => InjectionEvent(
            timestamp: origin.add(Duration(days: i * 30)),
            ester: EstradiolEster.eun,
            doseMg: 40.0,
          ),
        );
        final lastEunShot = origin.add(const Duration(days: 29 * 30));
        final eunSuperimposed = PkModel.concentrationAt(
          injections: eunInjections,
          at: lastEunShot.add(const Duration(days: 8)),
        );
        final eunClosedForm = PkModel.steadyStateConcentration(
          ester: EstradiolEster.eun,
          doseMg: 40.0,
          intervalDays: 30.0,
          timeInCycleDays: 8.0,
        );
        expect(eunSuperimposed, closeTo(eunClosedForm, 1e-3));
      },
    );
  });

  group('PkModel — Arbitrary superposition, mixed esters, and sampling', () {
    test(
      'handles unsorted mixed-ester history, baseline, and ignores future shots',
      () {
        final t0 = DateTime.utc(2026, 3, 1, 10, 0);
        final t1 = DateTime.utc(2026, 3, 6, 10, 0);
        final tFuture = DateTime.utc(2026, 3, 13, 10, 0);
        final query = DateTime.utc(
          2026,
          3,
          10,
          22,
          0,
        ); // +9.5d from t0, +4.5d from t1

        final unsorted = [
          InjectionEvent(
            timestamp: tFuture,
            ester: EstradiolEster.een,
            doseMg: 6.0,
          ),
          InjectionEvent(timestamp: t1, ester: EstradiolEster.een, doseMg: 4.5),
          InjectionEvent(timestamp: t0, ester: EstradiolEster.ev, doseMg: 3.5),
        ];

        final actual = PkModel.concentrationAt(
          injections: unsorted,
          at: query,
          baselinePgMl: 22.0,
        );

        final expected =
            22.0 +
            PkModel.singleDoseConcentration(
              ester: EstradiolEster.ev,
              doseMg: 3.5,
              elapsedDays: 9.5,
            ) +
            PkModel.singleDoseConcentration(
              ester: EstradiolEster.een,
              doseMg: 4.5,
              elapsedDays: 4.5,
            );

        expect(actual, closeTo(expected, 1e-11));
      },
    );

    test(
      'sampleCurve generates expected points and appends non-aligned end',
      () {
        final start = DateTime.utc(2026, 5, 1, 0, 0);
        final end = DateTime.utc(2026, 5, 2, 3, 0); // 27 hours
        final events = [
          InjectionEvent(
            timestamp: start,
            ester: EstradiolEster.ev,
            doseMg: 4.0,
          ),
        ];

        final curve = PkModel.sampleCurve(
          injections: events,
          start: start,
          end: end,
          step: const Duration(hours: 6), // 0h, 6h, 12h, 18h, 24h + 27h
          baselinePgMl: 10.0,
        );

        expect(curve.length, equals(6));
        expect(curve.first.timestamp.isAtSameMomentAs(start), isTrue);
        expect(curve.first.concentrationPgMl, equals(10.0));
        expect(curve.last.timestamp.isAtSameMomentAs(end), isTrue);
        expect(curve.last.daysFromStart, closeTo(27.0 / 24.0, 1e-12));
      },
    );

    test('validates invalid arguments', () {
      expect(
        () => InjectionEvent(
          timestamp: DateTime.utc(2026),
          ester: EstradiolEster.ev,
          doseMg: -1.0,
        ),
        throwsArgumentError,
      );
      expect(
        () => PkModel.steadyStateConcentration(
          ester: EstradiolEster.een,
          doseMg: 5.0,
          intervalDays: 0.0,
          timeInCycleDays: 1.0,
        ),
        throwsArgumentError,
      );
      expect(
        () => PkModel.sampleCurve(
          injections: const [],
          start: DateTime.utc(2026, 5, 2),
          end: DateTime.utc(2026, 5, 1),
        ),
        throwsArgumentError,
      );
    });
  });
}
