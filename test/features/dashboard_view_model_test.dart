// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/pk_projection.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/data/repositories/injection_repository.dart';
import 'package:pinpoint/data/repositories/lab_result_repository.dart';
import 'package:pinpoint/data/repositories/settings_repository.dart';
import 'package:pinpoint/data/repositories/vial_repository.dart';
import 'package:pinpoint/features/dashboard/dashboard_view_model.dart';

void main() {
  group('DashboardViewModel — Ticker, range switching & long-uptime sync', () {
    testWidgets(
      'advances projection on minute ticks, switches range, and sees shots and labs logged days later',
      (WidgetTester tester) async {
        var fakeNow = DateTime.utc(2026, 6, 1, 12, 0);
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final injectionRepo = InjectionRepository(db);
        final vialRepo = VialRepository(db);
        final labRepo = LabResultRepository(db);
        final settingsRepo = SettingsRepository(db);

        final vm = DashboardViewModel(
          injectionRepository: injectionRepo,
          vialRepository: vialRepo,
          labResultRepository: labRepo,
          settingsRepository: settingsRepo,
          clock: () => fakeNow,
          initialRange: ChartRange.days7, // initial futureDuration = 3d
        );

        try {
          // Let initial Drift streams emit.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          expect(vm.state.isLoading, isFalse);
          expect(vm.state.selectedRange, equals(ChartRange.days7));
          expect(vm.state.projection!.now, equals(fakeNow));

          // 1. Periodic minute ticker refreshes `projection.now`.
          fakeNow = fakeNow.add(const Duration(minutes: 2));
          await tester.pump(const Duration(minutes: 2));
          expect(vm.state.projection!.now, equals(fakeNow));

          // 2. Range switching updates selectedRange and window span.
          vm.selectRange(ChartRange.days30);
          await tester.pump(const Duration(milliseconds: 50));
          expect(vm.state.selectedRange, equals(ChartRange.days30));
          expect(vm.state.projection!.totalWindowDays, closeTo(30.0, 1e-9));

          vm.selectRange(ChartRange.days7);
          await tester.pump(const Duration(milliseconds: 50));

          // 3. Advance clock by 5 days (beyond 7D's old 3d+1d upper cap)
          // and log a brand-new shot; ViewModel must still include it.
          fakeNow = fakeNow.add(const Duration(days: 5));
          final newShotTime = fakeNow.subtract(const Duration(hours: 12));
          await injectionRepo.logInjection(
            timestamp: newShotTime,
            ester: EstradiolEster.ev,
            doseMg: 6.0,
            route: AdministrationRoute.subq,
          );
          await labRepo.logLabResult(
            drawnAt: newShotTime.add(const Duration(hours: 6)),
            estradiolPgMl: 275.0,
            isTroughDraw: true,
          );
          await tester.pump(const Duration(minutes: 1));
          await tester.pump(const Duration(milliseconds: 50));

          final proj = vm.state.projection!;
          expect(proj.isSteadyStatePreview, isFalse);
          expect(proj.loggedInWindow.length, equals(1));
          expect(vm.state.windowLabs.length, equals(1));
          expect(vm.state.windowLabs.single.estradiolPgMl, equals(275.0));
          expect(
            proj.currentPgMl,
            closeTo(
              PkModel.singleDoseConcentration(
                ester: EstradiolEster.ev,
                doseMg: 6.0,
                elapsedDays: 0.5,
              ),
              1e-6,
            ),
          );
        } finally {
          vm.dispose();
          await tester.pump(const Duration(seconds: 1));
          await db.close();
        }
      },
    );
  });
}
