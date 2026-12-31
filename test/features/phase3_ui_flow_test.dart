// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:drift/native.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/notifications/reminder_service.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/pk_projection.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/security/app_lock_service.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/data/models/injection_site.dart';
import 'package:pinpoint/features/dashboard/widgets/hormone_chart_card.dart';
import 'package:pinpoint/main.dart';

class _NoopLockStore implements LockPreferenceStore {
  @override
  Future<String?> read(String key) async => 'false';

  @override
  Future<void> write(String key, String value) async {}
}

class _NoopAuth implements BiometricAuthenticator {
  @override
  Future<bool> isAuthAvailable() async => false;

  @override
  Future<bool> authenticate({required String reason}) async => false;
}

class _NoopReminderClient implements ReminderNotificationClient {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> schedule(int id, ReminderPlan plan) async {}

  @override
  Future<void> cancel(int id) async {}
}

void main() {
  final fixedNow = DateTime.utc(2026, 6, 15, 12, 0);

  group('HormoneChartCard — Tooltip seam deduplication', () {
    test(
      'deduplicates shared (now, currentPgMl) seam spot while preserving length',
      () {
        final projection = PkProjection.buildForRange(
          loggedInjections: const [],
          now: fixedNow,
          range: ChartRange.days14,
          config: RegimenProjectionConfig(
            defaultEster: EstradiolEster.een,
            defaultDoseMg: 5.0,
            intervalDays: 7.0,
          ),
        );

        final bar0 = LineChartBarData(
          spots: [FlSpot(projection.nowOffsetDays, projection.currentPgMl)],
        );
        final bar1 = LineChartBarData(
          spots: [FlSpot(projection.nowOffsetDays, projection.currentPgMl)],
        );

        final touchedSpots = [
          LineBarSpot(bar0, 0, bar0.spots.first),
          LineBarSpot(bar1, 1, bar1.spots.first),
        ];

        final items = HormoneChartCard.buildDeduplicatedTooltipItems(
          touchedSpots: touchedSpots,
          projection: projection,
          displayUnit: ConcentrationUnit.pgMl,
          copy: const StealthCopy(stealthMode: false),
          primaryStyle: const TextStyle(),
          secondaryStyle: const TextStyle(),
        );

        // Must keep exact 1:1 length with touchedSpots while setting duplicate to null.
        expect(items.length, equals(2));
        expect(items[0], isNotNull);
        expect(items[1], isNull);
      },
    );
  });

  group('Phase 3 UI Integration Flows', () {
    Future<void> runWithInMemoryApp(
      WidgetTester tester,
      Future<void> Function(AppDependencies deps) body,
    ) async {
      tester.view.physicalSize = const Size(430, 1280);
      tester.view.devicePixelRatio = 1.0;

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final deps = AppDependencies.fromDatabase(
        db,
        clock: () => fixedNow,
        reminderService: ReminderService(client: _NoopReminderClient()),
        appLockService: AppLockService(
          store: _NoopLockStore(),
          authenticator: _NoopAuth(),
        ),
      );

      try {
        await body(deps);
      } finally {
        // Unmount widget tree and flush Drift's zero-duration stream-close
        // timers inside FakeAsync before _verifyInvariants checks !timersPending.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
        await deps.dispose();
        tester.view.reset();
      }
    }

    testWidgets(
      'renders Dashboard empty steady-state preview and logs a shot with bidirectional syringe sync',
      (WidgetTester tester) async {
        await runWithInMemoryApp(tester, (deps) async {
          await deps.vialRepository.createVial(
            label: 'Primary EEn 40',
            ester: EstradiolEster.een,
            concentrationMgPerMl: 40.0,
            totalVolumeMl: 5.0,
            openedAt: fixedNow.subtract(const Duration(days: 1)),
          );

          await tester.pumpWidget(PinpointApp(dependencies: deps));
          await tester.pumpAndSettle();

          // 1. Empty history shows Steady-State Preview banner and full 5.00 mL vial.
          expect(
            find.byKey(const Key('steady_state_preview_banner')),
            findsOneWidget,
          );
          expect(find.text('5.00 / 5.00 mL est. remaining'), findsOneWidget);

          // 2. Open Quick Shot Logger bottom sheet.
          await tester.tap(find.byKey(const Key('log_shot_fab')));
          await tester.pumpAndSettle();

          // Pre-filled 5 mg @ 40 mg/mL -> 0.125 mL & 12.5 U-100 units.
          final doseField = tester.widget<TextField>(
            find.byKey(const Key('dose_mg_field')),
          );
          final volField = tester.widget<TextField>(
            find.byKey(const Key('drawn_ml_field')),
          );
          final u100Field = tester.widget<TextField>(
            find.byKey(const Key('u100_units_field')),
          );
          expect(doseField.controller!.text, equals('5'));
          expect(volField.controller!.text, equals('0.125'));
          expect(u100Field.controller!.text, equals('12.5'));

          // 3. Typing intermediate decimals ("0." then "0.20") into Volume (mL)
          // preserves exact user characters while updating Dose (8 mg) and U-100 (20 u).
          await tester.enterText(find.byKey(const Key('drawn_ml_field')), '0.');
          await tester.pump();
          expect(volField.controller!.text, equals('0.'));

          await tester.enterText(
            find.byKey(const Key('drawn_ml_field')),
            '0.20',
          );
          await tester.pump();
          expect(volField.controller!.text, equals('0.20'));
          expect(doseField.controller!.text, equals('8'));
          expect(u100Field.controller!.text, equals('20'));

          // 4. Clearing Volume (mL) clears U-100 and Dose consistently, then re-enter 0.20.
          await tester.enterText(find.byKey(const Key('drawn_ml_field')), '');
          await tester.pump();
          expect(u100Field.controller!.text, isEmpty);
          expect(doseField.controller!.text, isEmpty);

          await tester.enterText(
            find.byKey(const Key('drawn_ml_field')),
            '0.20',
          );
          await tester.pump();
          expect(doseField.controller!.text, equals('8'));

          // 5. Save the shot.
          final saveButton = find.byKey(const Key('save_shot_button'));
          await tester.ensureVisible(saveButton);
          await tester.pumpAndSettle();
          await tester.tap(saveButton);
          await tester.pumpAndSettle();

          // 6. Dashboard exits preview mode and updates active vial remaining mL.
          expect(
            find.byKey(const Key('steady_state_preview_banner')),
            findsNothing,
          );
          expect(find.text('4.80 / 5.00 mL est. remaining'), findsOneWidget);
          expect(find.text('in 7d'), findsOneWidget);

          // 7. Navigate to History tab and verify the logged shot appears.
          await tester.tap(find.byKey(const Key('nav_tab_history')));
          await tester.pumpAndSettle();
          expect(find.text('8 mg'), findsOneWidget);
        });
      },
    );

    testWidgets(
      'editing a shot linked to an archived vial preserves archived vial concentration',
      (WidgetTester tester) async {
        await runWithInMemoryApp(tester, (deps) async {
          final archivedId = await deps.vialRepository.createVial(
            label: 'Old EV 20',
            ester: EstradiolEster.ev,
            concentrationMgPerMl: 20.0,
            totalVolumeMl: 5.0,
          );
          final shotId = await deps.injectionRepository.logInjection(
            timestamp: fixedNow.subtract(const Duration(days: 2)),
            ester: EstradiolEster.ev,
            doseMg: 4.0,
            drawnMl: 0.20,
            vialId: archivedId,
            route: AdministrationRoute.im,
            injectionSite: InjectionSite.leftVastusLateralis,
          );
          await deps.vialRepository.setVialActive(archivedId, isActive: false);

          await tester.pumpWidget(PinpointApp(dependencies: deps));
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('nav_tab_history')));
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(Key('history_item_$shotId')));
          await tester.pumpAndSettle();

          expect(find.textContaining('(Archived)'), findsOneWidget);

          // Changing dose to 6 mg must compute 0.30 mL at 20 mg/mL (not 0.15 at 40).
          await tester.enterText(find.byKey(const Key('dose_mg_field')), '6');
          await tester.pump();

          final volField = tester.widget<TextField>(
            find.byKey(const Key('drawn_ml_field')),
          );
          expect(volField.controller!.text, equals('0.3'));

          final saveButton = find.byKey(const Key('save_shot_button'));
          await tester.ensureVisible(saveButton);
          await tester.pumpAndSettle();
          await tester.tap(saveButton);
          await tester.pumpAndSettle();

          final updated = await deps.injectionRepository.getInjectionById(
            shotId,
          );
          expect(updated!.vialId, equals(archivedId));
          expect(updated.doseMg, equals(6.0));
          expect(updated.drawnMl, closeTo(0.3, 1e-9));
        });
      },
    );

    testWidgets(
      'RegimenScreen safely rejects Infinity/1e309/out-of-range inputs and converts pmol/L baseline',
      (WidgetTester tester) async {
        await runWithInMemoryApp(tester, (deps) async {
          await tester.pumpWidget(PinpointApp(dependencies: deps));
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('nav_tab_regimen')));
          await tester.pumpAndSettle();

          // 1. Overflow / Infinity input must show SnackBar instead of throwing.
          await tester.enterText(
            find.byKey(const Key('regimen_dose_field')),
            '1e309',
          );
          await tester.tap(
            find.byKey(const Key('save_regimen_defaults_button')),
          );
          await tester.pumpAndSettle();
          expect(
            find.text('Dose and interval must both be greater than 0.'),
            findsOneWidget,
          );

          // Restore valid dose and test out-of-bounds interval (< 0.25 days).
          await tester.enterText(
            find.byKey(const Key('regimen_dose_field')),
            '5',
          );
          await tester.enterText(
            find.byKey(const Key('regimen_interval_field')),
            '0.1',
          );
          await tester.tap(
            find.byKey(const Key('save_regimen_defaults_button')),
          );
          await tester.pumpAndSettle();
          expect(
            find.text('Interval must be between 0.25 and 365 days.'),
            findsOneWidget,
          );

          // 2. Switch display unit to pmol/L and save baseline in pmol/L.
          await tester.tap(find.text('pmol/L'));
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byKey(const Key('regimen_interval_field')),
            '7',
          );
          await tester.enterText(
            find.byKey(const Key('regimen_baseline_field')),
            '100',
          );
          await tester.tap(
            find.byKey(const Key('save_regimen_defaults_button')),
          );
          await tester.pumpAndSettle();

          final stored = await deps.settingsRepository.getSettings();
          expect(
            stored.baselinePgMl,
            closeTo(UnitConverters.pmolLToPgMl(100.0), 1e-6),
          );
        });
      },
    );

    testWidgets(
      'stealthMode hides all hormone, vial, unit, route, and anatomical site strings across screens',
      (WidgetTester tester) async {
        await runWithInMemoryApp(tester, (deps) async {
          final vialId = await deps.vialRepository.createVial(
            label: 'Primary Supply #1',
            ester: EstradiolEster.een,
            concentrationMgPerMl: 40.0,
            totalVolumeMl: 5.0,
          );
          await deps.injectionRepository.logInjection(
            timestamp: fixedNow.subtract(const Duration(days: 2)),
            ester: EstradiolEster.een,
            doseMg: 5.0,
            drawnMl: 0.125,
            vialId: vialId,
            route: AdministrationRoute.subq,
            injectionSite: InjectionSite.leftAbdomen,
          );
          await deps.settingsRepository.updateSettings(stealthMode: true);

          await tester.pumpWidget(PinpointApp(dependencies: deps));
          await tester.pumpAndSettle();

          void assertNoStealthLeaks() {
            final texts = tester
                .widgetList<Text>(find.byType(Text))
                .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
                .join('\n');

            final forbidden = [
              RegExp(r'\bestradiol\b', caseSensitive: false),
              RegExp(r'\bhormone\b', caseSensitive: false),
              RegExp(r'pg/ml', caseSensitive: false),
              RegExp(r'pmol/l', caseSensitive: false),
              RegExp(r'mg/ml', caseSensitive: false),
              RegExp(r'\bsubq\b', caseSensitive: false),
              RegExp(r'\b(?:im|mg|ml)\b', caseSensitive: false),
              RegExp(r'\babdomen\b', caseSensitive: false),
              RegExp(r'\bthigh\b', caseSensitive: false),
              RegExp(r'\bvastus\b', caseSensitive: false),
              RegExp(r'\bdeltoid\b', caseSensitive: false),
              RegExp(r'\bvial\b', caseSensitive: false),
              RegExp(r'\b(?:eb|ev|ec|een|eun)\b', caseSensitive: false),
            ];
            for (final pattern in forbidden) {
              expect(
                pattern.hasMatch(texts),
                isFalse,
                reason: 'Stealth mode leaked "${pattern.pattern}" in:\n$texts',
              );
            }
          }

          // 1. Dashboard
          expect(find.text('Zone L1'), findsOneWidget);
          assertNoStealthLeaks();

          // 2. History
          await tester.tap(find.byKey(const Key('nav_tab_history')));
          await tester.pumpAndSettle();
          expect(find.text('Type A · Zone L1'), findsOneWidget);
          assertNoStealthLeaks();

          // 3. Regimen (FAB hidden, scroll to bottom to ensure VialInventoryCard is built)
          await tester.tap(find.byKey(const Key('nav_tab_regimen')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('log_shot_fab')), findsNothing);
          expect(find.text('Save Schedule'), findsOneWidget);
          await tester.drag(find.byType(ListView), const Offset(0, -300));
          await tester.pumpAndSettle();
          assertNoStealthLeaks();

          // 4. Return to Dashboard, open LogShotSheet, confirm neutral zone grid
          // replaces silhouette and ester dropdown shows Formula E (no EEn leak).
          await tester.tap(find.byKey(const Key('nav_tab_dashboard')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('log_shot_fab')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('stealth_zone_grid')), findsOneWidget);
          expect(find.byKey(const Key('body_site_canvas')), findsNothing);
          assertNoStealthLeaks();

          // Switch vial dropdown to "No supply / Custom ratio" so ester dropdown renders.
          await tester.tap(find.byKey(const Key('vial_dropdown')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('No supply / Custom ratio').last);
          await tester.pumpAndSettle();
          expect(find.text('Formula E'), findsOneWidget);
          assertNoStealthLeaks();
        });
      },
    );

    testWidgets(
      'switches pg/mL <-> pmol/L, theme mode, and stealth mode live from Regimen tab',
      (WidgetTester tester) async {
        await runWithInMemoryApp(tester, (deps) async {
          // Seed a 5 mg EEn shot 4 days prior (~142 pg/mL -> ~521 pmol/L).
          await deps.injectionRepository.logInjection(
            timestamp: fixedNow.subtract(const Duration(days: 4)),
            ester: EstradiolEster.een,
            doseMg: 5.0,
            route: AdministrationRoute.subq,
          );

          await tester.pumpWidget(PinpointApp(dependencies: deps));
          await tester.pumpAndSettle();

          final expectedPgMl = PkModel.singleDoseConcentration(
            ester: EstradiolEster.een,
            doseMg: 5.0,
            elapsedDays: 4.0,
          );
          final expectedPmolL = UnitConverters.pgMlToPmolL(expectedPgMl);

          expect(find.text(expectedPgMl.round().toString()), findsOneWidget);
          expect(find.text('Estimated Estradiol (E2)'), findsOneWidget);

          // Switch to Regimen tab.
          await tester.tap(find.byKey(const Key('nav_tab_regimen')));
          await tester.pumpAndSettle();

          // 1. Toggle theme mode to Dark.
          await tester.tap(find.text('Dark'));
          await tester.pumpAndSettle();
          expect(deps.themeModeNotifier.value, equals(ThemeMode.dark));

          // 2. Switch concentration unit from pg/mL to pmol/L.
          await tester.tap(find.text('pmol/L'));
          await tester.pumpAndSettle();

          // Return to Dashboard and verify converted pmol/L reading.
          await tester.tap(find.byKey(const Key('nav_tab_dashboard')));
          await tester.pumpAndSettle();
          expect(find.text(expectedPmolL.round().toString()), findsOneWidget);
          expect(find.text('pmol/L'), findsOneWidget);

          // 3. Enable Stealth Mode in Regimen and verify discreet labels on Dashboard.
          await tester.tap(find.byKey(const Key('nav_tab_regimen')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('stealth_mode_switch')));
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('nav_tab_dashboard')));
          await tester.pumpAndSettle();
          expect(find.text('Current Index'), findsOneWidget);
          expect(find.text('Next Entry'), findsOneWidget);
          expect(find.text('Next Check-In'), findsNothing);
          expect(find.text('Log Entry'), findsOneWidget);
          expect(find.text('Estimated Estradiol (E2)'), findsNothing);
        });
      },
    );
  });
}
