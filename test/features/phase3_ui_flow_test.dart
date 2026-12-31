import 'package:drift/native.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/pk_projection.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/features/dashboard/widgets/hormone_chart_card.dart';
import 'package:pinpoint/main.dart';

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
      final deps = AppDependencies.fromDatabase(db, clock: () => fixedNow);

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

          // 4. Save the shot.
          final saveButton = find.byKey(const Key('save_shot_button'));
          await tester.ensureVisible(saveButton);
          await tester.pumpAndSettle();
          await tester.tap(saveButton);
          await tester.pumpAndSettle();

          // 5. Dashboard exits preview mode and updates active vial remaining mL.
          expect(
            find.byKey(const Key('steady_state_preview_banner')),
            findsNothing,
          );
          expect(find.text('4.80 / 5.00 mL est. remaining'), findsOneWidget);
          expect(find.text('in 7d'), findsOneWidget);

          // 6. Navigate to History tab and verify the logged shot appears.
          await tester.tap(find.byKey(const Key('nav_tab_history')));
          await tester.pumpAndSettle();
          expect(find.text('8 mg'), findsOneWidget);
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
          expect(find.text('Next Check-In'), findsOneWidget);
          expect(find.text('Log Entry'), findsOneWidget);
          expect(find.text('Estimated Estradiol (E2)'), findsNothing);
        });
      },
    );
  });
}
