// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/pk_projection.dart';

void main() {
  group('ChartRange presets', () {
    test('matches approved past/future splits around now', () {
      expect(ChartRange.days7.pastDuration, const Duration(days: 4));
      expect(ChartRange.days7.futureDuration, const Duration(days: 3));

      expect(ChartRange.days14.pastDuration, const Duration(days: 7));
      expect(ChartRange.days14.futureDuration, const Duration(days: 7));

      expect(ChartRange.days30.pastDuration, const Duration(days: 21));
      expect(ChartRange.days30.futureDuration, const Duration(days: 9));

      expect(ChartRange.days90.pastDuration, const Duration(days: 63));
      expect(ChartRange.days90.futureDuration, const Duration(days: 27));
    });
  });

  group('PkProjection — Normal cadence, overdue shots, and empty preview', () {
    final now = DateTime.utc(2026, 6, 15, 12, 0);
    final config = RegimenProjectionConfig(
      defaultEster: EstradiolEster.een,
      defaultDoseMg: 5.0,
      intervalDays: 7.0,
      baselinePgMl: 10.0,
    );

    test(
      'normal cadence projects virtual doses from lastShot + interval with seamless continuity at now',
      () {
        final lastShot = now.subtract(const Duration(days: 3));
        final logged = [
          InjectionEvent(
            timestamp: lastShot,
            ester: EstradiolEster.een,
            doseMg: 5.0,
          ),
        ];

        final result = PkProjection.buildForRange(
          loggedInjections: logged,
          now: now,
          range: ChartRange.days14, // [now - 7d, now + 7d]
          config: config,
        );

        expect(result.isSteadyStatePreview, isFalse);
        expect(result.isOverdue, isFalse);
        expect(result.timeUntilNextShot, equals(const Duration(days: 4)));
        expect(
          result.nextProjectedDoseAt,
          equals(now.add(const Duration(days: 4))),
        );

        // Only one virtual shot falls inside [now, now + 7d]: at `now + 4d`.
        expect(result.virtualFutureInjections.length, equals(1));
        expect(
          result.virtualFutureInjections.single.timestamp,
          equals(now.add(const Duration(days: 4))),
        );

        // Solid history and dashed projection meet at identical (x, y) at `now`.
        expect(
          result.historicalPoints.last.daysFromStart,
          closeTo(result.nowOffsetDays, 1e-12),
        );
        expect(
          result.projectedPoints.first.daysFromStart,
          closeTo(result.nowOffsetDays, 1e-12),
        );
        expect(
          result.historicalPoints.last.concentrationPgMl,
          closeTo(result.currentPgMl, 1e-12),
        );
        expect(
          result.projectedPoints.first.concentrationPgMl,
          closeTo(result.currentPgMl, 1e-12),
        );

        // At +3 days after a single 5 mg EEn shot (tmax ~6.52d), curve is rising.
        expect(result.trend, equals(PkTrend.rising));
        expect(result.slopePgMlPerDay, greaterThan(0.0));
      },
    );

    test(
      'overdue shot starts virtual projection at max(lastShot + interval, now) == now without seam jump',
      () {
        final overdueShot = now.subtract(const Duration(days: 9));
        final logged = [
          InjectionEvent(
            timestamp: overdueShot,
            ester: EstradiolEster.ev,
            doseMg: 4.0,
          ),
        ];

        final result = PkProjection.buildForRange(
          loggedInjections: logged,
          now: now,
          range: ChartRange.days14,
          config: config,
        );

        expect(result.isSteadyStatePreview, isFalse);
        expect(result.isOverdue, isTrue);
        expect(result.timeUntilNextShot, equals(const Duration(days: -2)));
        expect(result.nextProjectedDoseAt, equals(now));

        // Virtual shots placed at `now` and `now + 7d` across [now, now + 7d].
        expect(result.virtualFutureInjections.length, equals(2));
        expect(result.virtualFutureInjections.first.timestamp, equals(now));
        expect(
          result.virtualFutureInjections.last.timestamp,
          equals(now.add(const Duration(days: 7))),
        );

        // Because C_single(0) == 0, placing a virtual shot at `now` causes zero
        // vertical jump between historicalPoints.last and projectedPoints.first!
        expect(
          result.historicalPoints.last.concentrationPgMl,
          closeTo(result.projectedPoints.first.concentrationPgMl, 1e-12),
        );

        // Physiological trend at day 9 after EV (tmax ~2.11d) is tapering.
        expect(result.trend, equals(PkTrend.tapering));
      },
    );

    test('empty history falls back to steady-state regimen preview', () {
      final result = PkProjection.buildForRange(
        loggedInjections: const [],
        now: now,
        range: ChartRange.days14,
        config: config,
      );

      expect(result.isSteadyStatePreview, isTrue);
      expect(result.isOverdue, isFalse);
      expect(result.lastInjectionAt, isNull);
      expect(result.timeUntilNextShot, isNull);

      final expectedSteadyAtZero = PkModel.steadyStateConcentration(
        ester: config.defaultEster,
        doseMg: config.defaultDoseMg,
        intervalDays: config.intervalDays,
        timeInCycleDays: 0.0,
        baselinePgMl: config.baselinePgMl,
      );

      expect(result.currentPgMl, closeTo(expectedSteadyAtZero, 1e-10));
      expect(
        result.historicalPoints.last.concentrationPgMl,
        closeTo(result.projectedPoints.first.concentrationPgMl, 1e-12),
      );
    });

    test('classifies peaking near tmax and baseline after full washout', () {
      // Single 5 mg EV peaks around 2.11 days.
      final peakShot = now.subtract(
        Duration(microseconds: (2.11 * Duration.microsecondsPerDay).round()),
      );
      final nearPeak = PkProjection.buildForRange(
        loggedInjections: [
          InjectionEvent(
            timestamp: peakShot,
            ester: EstradiolEster.ev,
            doseMg: 5.0,
          ),
        ],
        now: now,
        range: ChartRange.days7,
        config: config,
      );
      expect(nearPeak.trend, equals(PkTrend.peaking));

      // Single 5 mg EV 365 days ago is completely washed out -> baseline.
      final ancientShot = now.subtract(const Duration(days: 365));
      final atBaseline = PkProjection.buildForRange(
        loggedInjections: [
          InjectionEvent(
            timestamp: ancientShot,
            ester: EstradiolEster.ev,
            doseMg: 5.0,
          ),
        ],
        now: now,
        range: ChartRange.days7,
        config: config,
      );
      expect(atBaseline.trend, equals(PkTrend.baseline));
    });

    test(
      'future-only logged shots report upcoming countdown and nextProjectedDoseAt',
      () {
        final plannedShot = now.add(const Duration(days: 2));
        final result = PkProjection.buildForRange(
          loggedInjections: [
            InjectionEvent(
              timestamp: plannedShot,
              ester: EstradiolEster.een,
              doseMg: 5.0,
            ),
          ],
          now: now,
          range: ChartRange.days14,
          config: config,
        );

        expect(result.isSteadyStatePreview, isFalse);
        expect(result.isOverdue, isFalse);
        expect(result.lastInjectionAt, isNull);
        expect(result.rawNextScheduledAt, equals(plannedShot));
        expect(result.nextProjectedDoseAt, equals(plannedShot));
        expect(result.timeUntilNextShot, equals(const Duration(days: 2)));
        expect(result.virtualFutureInjections.isEmpty, isTrue);
      },
    );

    test(
      'flat steady EEn and EUn regimens distinguish rising, peaking, and tapering legs',
      () {
        for (final ester in [EstradiolEster.een, EstradiolEster.eun]) {
          final summary = PkModel.steadyStateSummary(
            ester: ester,
            doseMg: 5.0,
            intervalDays: 7.0,
            baselinePgMl: 10.0,
          );
          final steadyConfig = RegimenProjectionConfig(
            defaultEster: ester,
            defaultDoseMg: 5.0,
            intervalDays: 7.0,
            baselinePgMl: 10.0,
          );

          // Simulate a reached steady-state cycle with 40 weekly logged doses ending
          // at `now` (`timeInCycleDays = 0`), then probe across the cycle.
          final steadyInjections = <InjectionEvent>[
            for (var i = 39; i >= 0; i--)
              InjectionEvent(
                timestamp: now.subtract(Duration(days: i * 7)),
                ester: ester,
                doseMg: 5.0,
              ),
          ];

          // At trough: must NOT be labeled peaking.
          final atTrough = PkProjection.buildForRange(
            loggedInjections: steadyInjections,
            now: now.add(
              Duration(
                microseconds:
                    (summary.troughTimeDays * Duration.microsecondsPerDay)
                        .round(),
              ),
            ),
            range: ChartRange.days14,
            config: steadyConfig,
          );
          expect(atTrough.trend, isNot(equals(PkTrend.peaking)));

          // Midpoint between trough and peak on rising leg (wrapping modulo 7d) -> rising.
          final risingSpan =
              (summary.peakTimeDays - summary.troughTimeDays + 7.0) % 7.0;
          final risingT = (summary.troughTimeDays + 0.5 * risingSpan) % 7.0;
          final onRisingLeg = PkProjection.buildForRange(
            loggedInjections: steadyInjections,
            now: now.add(
              Duration(
                microseconds: (risingT * Duration.microsecondsPerDay).round(),
              ),
            ),
            range: ChartRange.days14,
            config: steadyConfig,
          );
          expect(onRisingLeg.trend, equals(PkTrend.rising));

          // At true cycle peak -> peaking.
          final atPeak = PkProjection.buildForRange(
            loggedInjections: steadyInjections,
            now: now.add(
              Duration(
                microseconds:
                    (summary.peakTimeDays * Duration.microsecondsPerDay)
                        .round(),
              ),
            ),
            range: ChartRange.days14,
            config: steadyConfig,
          );
          expect(atPeak.trend, equals(PkTrend.peaking));

          // Midpoint between peak and trough on tapering leg (wrapping modulo 7d) -> tapering.
          final taperingSpan =
              (summary.troughTimeDays - summary.peakTimeDays + 7.0) % 7.0;
          final taperingT = (summary.peakTimeDays + 0.5 * taperingSpan) % 7.0;
          final onTaperingLeg = PkProjection.buildForRange(
            loggedInjections: steadyInjections,
            now: now.add(
              Duration(
                microseconds: (taperingT * Duration.microsecondsPerDay).round(),
              ),
            ),
            range: ChartRange.days14,
            config: steadyConfig,
          );
          expect(onTaperingLeg.trend, equals(PkTrend.tapering));
        }
      },
    );
  });
}
