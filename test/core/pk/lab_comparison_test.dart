// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/pk/lab_comparison.dart';
import 'package:pinpoint/core/pk/pk_model.dart';

void main() {
  group('LabComparison', () {
    test('computes signed positive and negative percent deltas accurately', () {
      final shotTime = DateTime.utc(2026, 6, 1, 9, 0);
      final drawTime = shotTime.add(const Duration(days: 4));
      final injections = [
        InjectionEvent(
          timestamp: shotTime,
          ester: EstradiolEster.een,
          doseMg: 5.0,
        ),
      ];

      final predicted = PkModel.concentrationAt(
        injections: injections,
        at: drawTime,
      );

      final higher = LabComparison.evaluate(
        actualPgMl: predicted * 1.14,
        drawnAt: drawTime,
        injections: injections,
      );
      expect(higher.predictedPgMl, closeTo(predicted, 1e-10));
      expect(higher.percentDelta, closeTo(14.0, 1e-9));
      expect(higher.formatPercentDelta(), equals('+14%'));

      final lower = LabComparison.evaluate(
        actualPgMl: predicted * 0.92,
        drawnAt: drawTime,
        injections: injections,
      );
      expect(lower.percentDelta, closeTo(-8.0, 1e-9));
      expect(lower.formatPercentDelta(), equals('-8%'));
    });

    test('returns null percentDelta when predicted level is below 1 pg/mL', () {
      final result = LabComparison.evaluate(
        actualPgMl: 25.0,
        drawnAt: DateTime.utc(2026, 6, 1),
        injections: const [],
        baselinePgMl: 0.0,
      );
      expect(result.predictedPgMl, equals(0.0));
      expect(result.deltaPgMl, equals(25.0));
      expect(result.percentDelta, isNull);
      expect(result.formatPercentDelta(), equals('—'));
    });

    test('formats zero and non-finite deltas cleanly', () {
      expect(LabComparison.formatPercentDelta(0.2), equals('0%'));
      expect(LabComparison.formatPercentDelta(-0.4), equals('0%'));
      expect(LabComparison.formatPercentDelta(double.nan), equals('—'));
      expect(LabComparison.formatPercentDelta(double.infinity), equals('—'));
    });

    test('throws ArgumentError on negative, NaN, or infinite actualPgMl', () {
      final drawTime = DateTime.utc(2026, 6, 1);
      for (final invalid in [-1.0, double.nan, double.infinity]) {
        expect(
          () => LabComparison.evaluate(
            actualPgMl: invalid,
            drawnAt: drawTime,
            injections: const [],
          ),
          throwsArgumentError,
        );
      }
    });
  });
}
