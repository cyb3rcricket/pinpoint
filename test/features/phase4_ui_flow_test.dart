// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/notifications/reminder_service.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/pk_projection.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/security/app_lock_gate.dart';
import 'package:pinpoint/core/security/app_lock_service.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/data/models/app_theme_preference.dart';
import 'package:pinpoint/data/models/injection_site.dart';
import 'package:pinpoint/features/check_ins/check_in_sheet.dart';
import 'package:pinpoint/features/dashboard/widgets/hormone_chart_card.dart';
import 'package:pinpoint/features/labs/log_lab_sheet.dart';
import 'package:pinpoint/features/log_shot/widgets/body_site_picker.dart';
import 'package:pinpoint/features/regimen/widgets/app_lock_card.dart';
import 'package:pinpoint/main.dart';

class _InMemoryLockStore implements LockPreferenceStore {
  _InMemoryLockStore({bool initialEnabled = false})
    : _values = {
        AppLockService.lockEnabledStorageKey: initialEnabled ? 'true' : 'false',
      };

  final Map<String, String> _values;
  Completer<void>? readGate;

  @override
  Future<String?> read(String key) async {
    if (readGate != null) {
      await readGate!.future;
    }
    return _values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }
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

class _FakeBiometricAuthenticator implements BiometricAuthenticator {
  _FakeBiometricAuthenticator({
    this.available = true,
    this.succeeds = true,
    this.onAuthenticate,
  });

  bool available;
  bool succeeds;
  int authCalls = 0;
  Completer<bool>? authCompleter;
  void Function()? onAuthenticate;

  @override
  Future<bool> isAuthAvailable() async => available;

  @override
  Future<bool> authenticate({required String reason}) async {
    authCalls++;
    onAuthenticate?.call();
    if (authCompleter != null) {
      return authCompleter!.future;
    }
    return succeeds;
  }
}

void main() {
  final fixedNow = DateTime.utc(2026, 6, 15, 12, 0);

  group('Phase 4 — Labs, Check-Ins, Persisted Theme & Stealth Mode', () {
    Future<void> runWithInMemoryApp(
      WidgetTester tester,
      Future<void> Function(AppDependencies deps) body, {
      AppDatabase? sharedDb,
    }) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1.0;

      final db = sharedDb ?? AppDatabase.forTesting(NativeDatabase.memory());
      final deps = AppDependencies.fromDatabase(
        db,
        clock: () => fixedNow,
        reminderService: ReminderService(client: _NoopReminderClient()),
        appLockService: AppLockService(
          store: _InMemoryLockStore(),
          authenticator: _FakeBiometricAuthenticator(available: true),
        ),
      );

      try {
        await body(deps);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
        await deps.dispose();
        tester.view.reset();
      }
    }

    testWidgets(
      'logs a lab in pmol/L, stores canonical pg/mL, shows Actual vs. Model delta and chart overlay tooltip',
      (WidgetTester tester) async {
        await runWithInMemoryApp(tester, (deps) async {
          await deps.settingsRepository.updateSettings(
            displayUnit: ConcentrationUnit.pmolL,
          );
          await deps.injectionRepository.logInjection(
            timestamp: fixedNow.subtract(const Duration(days: 4)),
            ester: EstradiolEster.een,
            doseMg: 5.0,
            route: AdministrationRoute.subq,
          );

          await tester.pumpWidget(PinpointApp(dependencies: deps));
          await tester.pumpAndSettle();

          // Switch to Labs tab and open Log Lab sheet.
          await tester.tap(find.byKey(const Key('nav_tab_labs')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('log_lab_fab')));
          await tester.pumpAndSettle();

          await tester.enterText(
            find.byKey(const Key('lab_estradiol_field')),
            '1000',
          );
          await tester.enterText(
            find.byKey(const Key('lab_testosterone_field')),
            '18.5',
          );
          final saveBtn = find.byKey(const Key('save_lab_button'));
          await tester.ensureVisible(saveBtn);
          await tester.pumpAndSettle();
          await tester.tap(saveBtn);
          await tester.pumpAndSettle();

          // Stored canonically in pg/mL.
          final stored = await deps.labResultRepository.getAllLabResults();
          expect(stored.length, equals(1));
          expect(
            stored.single.estradiolPgMl,
            closeTo(UnitConverters.pmolLToPgMl(1000.0), 1e-6),
          );
          expect(stored.single.testosteroneNgDl, closeTo(18.5, 1e-6));

          // Labs card shows signed Actual vs. Model badge.
          expect(
            find.byKey(Key('lab_delta_${stored.single.id}')),
            findsOneWidget,
          );

          // Dashboard legend shows trough lab marker.
          await tester.tap(find.byKey(const Key('nav_tab_dashboard')));
          await tester.pumpAndSettle();
          expect(find.text('Trough lab'), findsOneWidget);

          // Verify lab overlay tooltip (barIndex 2) is NOT dropped by curve seam dedup.
          final proj = PkProjection.buildForRange(
            loggedInjections: const [],
            now: fixedNow,
            range: ChartRange.days14,
            config: RegimenProjectionConfig(
              defaultEster: EstradiolEster.een,
              defaultDoseMg: 5.0,
              intervalDays: 7.0,
            ),
          );
          final barCurve = LineChartBarData(
            spots: [FlSpot(proj.nowOffsetDays, 200)],
          );
          final barLab = LineChartBarData(
            spots: [FlSpot(proj.nowOffsetDays, 1000)],
          );
          final items = HormoneChartCard.buildDeduplicatedTooltipItems(
            touchedSpots: [
              LineBarSpot(barCurve, 0, barCurve.spots.first),
              LineBarSpot(barCurve, 1, barCurve.spots.first),
              LineBarSpot(barLab, 2, barLab.spots.first),
            ],
            projection: proj,
            displayUnit: ConcentrationUnit.pmolL,
            copy: const StealthCopy(stealthMode: false),
            primaryStyle: const TextStyle(),
            secondaryStyle: const TextStyle(),
            labResults: stored,
          );
          expect(items.length, equals(3));
          expect(items[0], isNotNull);
          expect(items[1], isNull); // Seam duplicate dropped.
          expect(items[2], isNotNull); // Lab dot preserved!
          expect(items[2]!.text, contains('1,000 pmol/L'));
        });
      },
    );

    testWidgets(
      'logs a Daily Check-In with custom tag from Dashboard and displays it in History -> Check-Ins',
      (WidgetTester tester) async {
        await runWithInMemoryApp(tester, (deps) async {
          await tester.pumpWidget(PinpointApp(dependencies: deps));
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('today_check_in_card')));
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('mood_score_4')));
          await tester.tap(find.byKey(const Key('energy_score_5')));
          await tester.tap(find.byKey(const Key('check_in_tag_Calm')));
          await tester.enterText(
            find.byKey(const Key('custom_tag_field')),
            'Focused',
          );
          await tester.tap(find.byKey(const Key('add_custom_tag_button')));
          await tester.pump();

          final saveBtn = find.byKey(const Key('save_check_in_button'));
          await tester.ensureVisible(saveBtn);
          await tester.pumpAndSettle();
          await tester.tap(saveBtn);
          await tester.pumpAndSettle();

          // Dashboard Today's Check-In card updated.
          expect(find.text('Mood 4/5'), findsOneWidget);
          expect(find.text('Energy 5/5'), findsOneWidget);
          expect(find.text('Focused'), findsOneWidget);

          // History -> Check-Ins toggle shows the saved entry.
          await tester.tap(find.byKey(const Key('nav_tab_history')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('history_segment_check_ins')));
          await tester.pumpAndSettle();

          expect(find.text('2026-06-15'), findsOneWidget);
          expect(find.text('Mood 4/5'), findsOneWidget);
          expect(find.text('Calm'), findsOneWidget);
          expect(find.text('Focused'), findsOneWidget);
        });
      },
    );

    testWidgets(
      'persists themeMode in Drift across fresh PinpointApp instances',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 1400);
        tester.view.devicePixelRatio = 1.0;

        final tempDir = Directory.systemTemp.createTempSync('pinpoint_theme_');
        final dbFile = File('${tempDir.path}/pinpoint_test.sqlite');

        try {
          // First app session: change themeMode to Dark.
          final db1 = AppDatabase.forTesting(NativeDatabase(dbFile));
          final deps1 = AppDependencies.fromDatabase(
            db1,
            clock: () => fixedNow,
            reminderService: ReminderService(client: _NoopReminderClient()),
            appLockService: AppLockService(
              store: _InMemoryLockStore(),
              authenticator: _FakeBiometricAuthenticator(),
            ),
          );

          await tester.pumpWidget(PinpointApp(dependencies: deps1));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('nav_tab_regimen')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Dark'));
          await tester.pumpAndSettle();

          final stored = await deps1.settingsRepository.getSettings();
          expect(stored.themeMode, equals(AppThemePreference.dark));

          // Fully unmount and dispose session 1 (closes db1 cleanly).
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
          await deps1.dispose();

          // Re-open a brand-new AppDatabase + PinpointApp from the same file.
          final db2 = AppDatabase.forTesting(NativeDatabase(dbFile));
          final deps2 = AppDependencies.fromDatabase(
            db2,
            clock: () => fixedNow,
            reminderService: ReminderService(client: _NoopReminderClient()),
            appLockService: AppLockService(
              store: _InMemoryLockStore(),
              authenticator: _FakeBiometricAuthenticator(),
            ),
          );
          await tester.pumpWidget(PinpointApp(dependencies: deps2));
          await tester.pumpAndSettle();

          expect(deps2.themeModeNotifier.value, equals(ThemeMode.dark));

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
          await deps2.dispose();
        } finally {
          tempDir.deleteSync(recursive: true);
          tester.view.reset();
        }
      },
    );

    testWidgets(
      'stealthMode hides all medical/hormone terms across Labs, Check-Ins, and new Regimen cards',
      (WidgetTester tester) async {
        await runWithInMemoryApp(tester, (deps) async {
          await deps.settingsRepository.updateSettings(
            stealthMode: true,
            remindersEnabled: true,
          );
          await deps.injectionRepository.logInjection(
            timestamp: fixedNow.subtract(const Duration(days: 2)),
            ester: EstradiolEster.een,
            doseMg: 5.0,
            route: AdministrationRoute.subq,
            injectionSite: InjectionSite.leftAbdomen,
          );
          await deps.labResultRepository.logLabResult(
            drawnAt: fixedNow.subtract(const Duration(days: 1)),
            estradiolPgMl: 250.0,
            testosteroneNgDl: 15.0,
            isTroughDraw: true,
          );

          await tester.pumpWidget(PinpointApp(dependencies: deps));
          await tester.pumpAndSettle();

          void assertNoStealthLeaks() {
            final texts = tester
                .widgetList<Text>(find.byType(Text))
                .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
                .join('\n');

            final forbidden = [
              RegExp(r'\bestradiol\b', caseSensitive: false),
              RegExp(r'\btestosterone\b', caseSensitive: false),
              RegExp(r'\bhormone\b', caseSensitive: false),
              RegExp(r'ng/dl', caseSensitive: false),
              RegExp(r'\btrough\b', caseSensitive: false),
              RegExp(r'\bshots?\b', caseSensitive: false),
              RegExp(r'\bvials?\b', caseSensitive: false),
              RegExp(r'\blabs?\b', caseSensitive: false),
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

          // 1. Dashboard (with lab overlay legend + Today's Check-In)
          assertNoStealthLeaks();

          // 2. Labs tab (labelled "Metrics" in stealth mode)
          await tester.tap(find.byKey(const Key('nav_tab_labs')));
          await tester.pumpAndSettle();
          expect(find.text('Baseline'), findsOneWidget);
          expect(find.textContaining('vs. Trend'), findsOneWidget);
          assertNoStealthLeaks();

          // 3. Regimen tab (Reminders, App Lock, Backup cards)
          await tester.tap(find.byKey(const Key('nav_tab_regimen')));
          await tester.pumpAndSettle();
          assertNoStealthLeaks();
          await tester.drag(find.byType(ListView), const Offset(0, -600));
          await tester.pumpAndSettle();
          assertNoStealthLeaks();
        });
      },
    );
  });

  group('AppLockGate — Cold-start curtain & lifecycle re-entrancy safety', () {
    testWidgets(
      'shows neutral curtain on cold start, ignores inactive during auth prompt, and locks on paused',
      (WidgetTester tester) async {
        final store = _InMemoryLockStore(initialEnabled: true)
          ..readGate = Completer<void>();
        final auth = _FakeBiometricAuthenticator(
          available: true,
          succeeds: true,
        )..authCompleter = Completer<bool>();
        final service = AppLockService(store: store, authenticator: auth);

        await tester.pumpWidget(
          MaterialApp(
            home: AppLockGate(
              lockService: service,
              child: const Scaffold(body: Text('SECRET_DASHBOARD')),
            ),
          ),
        );

        // Cold start: neutral curtain shown, protected child NOT mounted yet.
        expect(find.byKey(const Key('app_lock_curtain')), findsOneWidget);
        expect(find.text('SECRET_DASHBOARD'), findsNothing);

        // Resolve secure storage read -> lock screen shown & unlock initiated.
        store.readGate!.complete();
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const Key('app_lock_overlay')), findsOneWidget);
        expect(auth.authCalls, equals(1));

        // Simulate OS biometric dialog causing `inactive -> paused -> resumed`
        // while `_isAuthenticating == true`: must NOT launch a second auth loop.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(auth.authCalls, equals(1));

        // Complete unlock -> protected child visible, overlay dismissed.
        auth.authCompleter!.complete(true);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('app_lock_overlay')), findsNothing);
        expect(find.byKey(const Key('app_lock_curtain')), findsNothing);
        expect(find.text('SECRET_DASHBOARD'), findsOneWidget);

        // Brief `inactive -> resumed` (without `paused`) shows curtain then
        // clears WITHOUT forcing re-authentication.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        expect(find.byKey(const Key('app_lock_curtain')), findsOneWidget);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(find.byKey(const Key('app_lock_curtain')), findsNothing);
        expect(auth.authCalls, equals(1));

        // Full `inactive -> paused -> resumed` locks and triggers
        // re-authentication. Flutter disables frames while `paused`, so assert
        // the lock overlay after `resumed` re-enables frames.
        auth.authCompleter = Completer<bool>();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        expect(find.byKey(const Key('app_lock_curtain')), findsOneWidget);

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const Key('app_lock_overlay')), findsOneWidget);
        expect(auth.authCalls, equals(2));

        auth.authCompleter!.complete(true);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('app_lock_overlay')), findsNothing);
        expect(find.text('SECRET_DASHBOARD'), findsOneWidget);

        // `runWithoutRelocking` (e.g., file_picker modal) suppresses re-lock.
        await service.runWithoutRelocking(() async {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        });
        await tester.pump();
        expect(auth.authCalls, equals(2));
        expect(find.byKey(const Key('app_lock_overlay')), findsNothing);

        service.dispose();
      },
    );

    testWidgets(
      'AppLockCard wraps authenticate() in runWithoutRelocking when available and disables cleanly when isAuthAvailable() == false',
      (WidgetTester tester) async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final store = _InMemoryLockStore(initialEnabled: true);
        late AppLockService service;
        bool? relockSuppressedDuringAuth;

        final auth = _FakeBiometricAuthenticator(
          available: true,
          succeeds: true,
          onAuthenticate: () {
            relockSuppressedDuringAuth = service.isRelockSuppressed;
          },
        );
        service = AppLockService(store: store, authenticator: auth);
        await service.isLockEnabled();

        final deps = AppDependencies.fromDatabase(
          db,
          clock: () => fixedNow,
          reminderService: ReminderService(client: _NoopReminderClient()),
          appLockService: service,
        );

        try {
          // 1. Available == true: disabling wraps authenticate() in runWithoutRelocking.
          await tester.pumpWidget(
            AppScope(
              dependencies: deps,
              child: const MaterialApp(
                home: Scaffold(
                  body: AppLockCard(copy: StealthCopy(stealthMode: false)),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('app_lock_switch')));
          await tester.pumpAndSettle();

          expect(auth.authCalls, equals(1));
          expect(relockSuppressedDuringAuth, isTrue);
          expect(service.isRelockSuppressed, isFalse);
          expect(await service.isLockEnabled(), isFalse);

          // 2. Re-enable while available, then hardware becomes unavailable:
          // toggling OFF must still disable without calling authenticate().
          await service.setLockEnabled(true);
          auth.available = false;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await tester.pumpWidget(
            AppScope(
              dependencies: deps,
              child: const MaterialApp(
                home: Scaffold(
                  body: AppLockCard(copy: StealthCopy(stealthMode: false)),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.byKey(const Key('app_lock_switch')));
          await tester.pumpAndSettle();

          expect(auth.authCalls, equals(1));
          expect(await service.isLockEnabled(), isFalse);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
          await deps.dispose();
        }
      },
    );

    testWidgets(
      'AppLockGate excludes semantics and focus on child while locked',
      (WidgetTester tester) async {
        final semanticsHandle = tester.ensureSemantics();

        final store = _InMemoryLockStore(initialEnabled: true);
        final auth = _FakeBiometricAuthenticator(
          available: true,
          succeeds: true,
        )..authCompleter = Completer<bool>();
        final service = AppLockService(store: store, authenticator: auth);
        final childButtonFocus = FocusNode(debugLabel: 'child_secret_button');

        try {
          await tester.pumpWidget(
            MaterialApp(
              home: AppLockGate(
                lockService: service,
                child: Scaffold(
                  body: Column(
                    children: [
                      const Text('SECRET_DASHBOARD'),
                      ElevatedButton(
                        focusNode: childButtonFocus,
                        onPressed: () {},
                        child: const Text('Secret Action'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(find.byKey(const Key('app_lock_overlay')), findsOneWidget);
          expect(find.bySemanticsLabel('SECRET_DASHBOARD'), findsNothing);
          expect(find.bySemanticsLabel('Secret Action'), findsNothing);
          expect(childButtonFocus.canRequestFocus, isFalse);

          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          expect(childButtonFocus.hasFocus, isFalse);

          // Unlock -> semantics and focus on child are restored.
          auth.authCompleter!.complete(true);
          await tester.pumpAndSettle();

          expect(find.byKey(const Key('app_lock_overlay')), findsNothing);
          expect(find.bySemanticsLabel('SECRET_DASHBOARD'), findsOneWidget);
          expect(childButtonFocus.canRequestFocus, isTrue);
        } finally {
          childButtonFocus.dispose();
          semanticsHandle.dispose();
          service.dispose();
        }
      },
    );

    testWidgets('LogLabSheet resets saving state when repository save throws', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1.0;

      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final deps = AppDependencies.fromDatabase(
        db,
        clock: () => fixedNow,
        reminderService: ReminderService(client: _NoopReminderClient()),
        appLockService: AppLockService(
          store: _InMemoryLockStore(),
          authenticator: _FakeBiometricAuthenticator(available: true),
        ),
      );

      try {
        await tester.pumpWidget(
          AppScope(
            dependencies: deps,
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (ctx) => Center(
                    child: ElevatedButton(
                      key: const Key('open_log_lab_sheet'),
                      onPressed: () => LogLabSheet.show(ctx),
                      child: const Text('Open'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open_log_lab_sheet')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('lab_estradiol_field')),
          '220',
        );
        // Close database before saving so repository call throws.
        await db.close();

        final saveFinder = find.byKey(const Key('save_lab_button'));
        await tester.ensureVisible(saveFinder);
        await tester.pumpAndSettle();
        await tester.tap(saveFinder);
        await tester.pumpAndSettle();

        expect(
          find.text('Could not save result. Please try again.'),
          findsOneWidget,
        );
        final button = tester.widget<ButtonStyleButton>(saveFinder);
        expect(button.onPressed, isNotNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
        await deps.dispose();
        tester.view.reset();
      }
    });

    testWidgets(
      'CheckInSheet delete icon requires confirmation dialog before deleting',
      (WidgetTester tester) async {
        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final deps = AppDependencies.fromDatabase(
          db,
          clock: () => fixedNow,
          reminderService: ReminderService(client: _NoopReminderClient()),
          appLockService: AppLockService(
            store: _InMemoryLockStore(),
            authenticator: _FakeBiometricAuthenticator(available: true),
          ),
        );

        try {
          await deps.checkInRepository.upsertCheckIn(
            dateKey: '2026-06-15',
            moodScore: 4,
          );
          final existing = await deps.checkInRepository.getCheckInForDate(
            '2026-06-15',
          );

          await tester.pumpWidget(
            AppScope(
              dependencies: deps,
              child: MaterialApp(
                home: Scaffold(
                  body: CheckInSheet(
                    dateKey: '2026-06-15',
                    existingCheckIn: existing,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Tap trash icon -> confirmation dialog appears; Cancel keeps record.
          await tester.tap(find.byKey(const Key('delete_check_in_button')));
          await tester.pumpAndSettle();
          expect(find.text('Delete check-in?'), findsOneWidget);
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
          expect(
            await deps.checkInRepository.getCheckInForDate('2026-06-15'),
            isNotNull,
          );

          // Tap trash icon -> confirm Delete removes record.
          await tester.tap(find.byKey(const Key('delete_check_in_button')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Delete'));
          await tester.pumpAndSettle();
          expect(
            await deps.checkInRepository.getCheckInForDate('2026-06-15'),
            isNull,
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
          await deps.dispose();
        }
      },
    );
  });

  group('Phase 4.1 — UI & Visual Polish', () {
    testWidgets(
      'BodySitePicker canvas hits all 6 SubQ and 6 IM zones and stealth grid orders L1/R1 -> L3/R3 with badges',
      (WidgetTester tester) async {
        // 1. Canvas tap hit-testing for SubQ & IM routes.
        for (final route in AdministrationRoute.values) {
          final sites = route == AdministrationRoute.subq
              ? const [
                  InjectionSite.leftAbdomen,
                  InjectionSite.rightAbdomen,
                  InjectionSite.leftGluteSubq,
                  InjectionSite.rightGluteSubq,
                  InjectionSite.leftThighSubq,
                  InjectionSite.rightThighSubq,
                ]
              : const [
                  InjectionSite.leftDeltoid,
                  InjectionSite.rightDeltoid,
                  InjectionSite.leftVentrogluteal,
                  InjectionSite.rightVentrogluteal,
                  InjectionSite.leftVastusLateralis,
                  InjectionSite.rightVastusLateralis,
                ];

          InjectionSite? tapped;
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light(),
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 390,
                    child: BodySitePicker(
                      route: route,
                      selectedSite: sites.first,
                      previousSite: sites[1],
                      recommendedSite: sites[2],
                      onSiteChanged: (site) => tapped = site,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();

          final canvasFinder = find.byKey(const Key('body_site_canvas'));
          final canvasBox = tester.renderObject<RenderBox>(canvasFinder);
          final canvasSize = canvasBox.size;
          final canvasOrigin = canvasBox.localToGlobal(Offset.zero);

          for (final site in sites) {
            tapped = null;
            final localAnchor = BodySitePicker.anchorPositionForTesting(
              route: route,
              site: site,
              canvasSize: canvasSize,
            );
            await tester.tapAt(canvasOrigin + localAnchor);
            await tester.pump();
            expect(
              tapped,
              equals(site),
              reason: 'Expected tap on $route canvas to hit $site',
            );
          }
        }

        // 2. Stealth Mode sequential grid ordering & visible Suggested/Previous
        // badges (including when selectedSite == recommendedSite) on narrow 360px.
        tester.view.physicalSize = const Size(360, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        for (final route in AdministrationRoute.values) {
          final recommended = route == AdministrationRoute.subq
              ? InjectionSite.rightAbdomen
              : InjectionSite.rightVastusLateralis;
          final previous = route == AdministrationRoute.subq
              ? InjectionSite.leftAbdomen
              : InjectionSite.leftVastusLateralis;

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.dark(),
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: BodySitePicker(
                    route: route,
                    selectedSite: recommended,
                    previousSite: previous,
                    recommendedSite: recommended,
                    copy: const StealthCopy(stealthMode: true),
                    onSiteChanged: (_) {},
                  ),
                ),
              ),
            ),
          );
          await tester.pump();

          final gridLabels = tester
              .widgetList<Text>(
                find.descendant(
                  of: find.byKey(const Key('stealth_zone_grid')),
                  matching: find.byType(Text),
                ),
              )
              .map((w) => w.data)
              .where((text) => text != null && text.startsWith('Zone '))
              .toList();

          expect(
            gridLabels,
            equals([
              'Zone L1',
              'Zone R1',
              'Zone L2',
              'Zone R2',
              'Zone L3',
              'Zone R3',
            ]),
            reason: 'Stealth grid for $route must order rows sequentially.',
          );
          expect(
            find.byKey(Key('stealth_badge_suggested_${recommended.code}')),
            findsOneWidget,
          );
          expect(
            find.byKey(Key('stealth_badge_previous_${previous.code}')),
            findsOneWidget,
          );
        }
      },
    );

    testWidgets(
      'FAB hides on Regimen, empty Labs shows single CTA, empty Check-Ins opens sheet, and switches/timePicker use Pinpoint theme',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 1400);
        tester.view.devicePixelRatio = 1.0;

        final db = AppDatabase.forTesting(NativeDatabase.memory());
        final deps = AppDependencies.fromDatabase(
          db,
          clock: () => fixedNow,
          reminderService: ReminderService(client: _NoopReminderClient()),
          appLockService: AppLockService(
            store: _InMemoryLockStore(),
            authenticator: _FakeBiometricAuthenticator(available: true),
          ),
        );

        try {
          await tester.pumpWidget(PinpointApp(dependencies: deps));
          await tester.pumpAndSettle();

          // 1. Dashboard shows log_shot_fab.
          expect(find.byKey(const Key('log_shot_fab')), findsOneWidget);

          // 2. Empty Labs shows exactly ONE "Log Lab" button (the FAB).
          await tester.tap(find.byKey(const Key('nav_tab_labs')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('log_lab_fab')), findsOneWidget);
          expect(find.text('Log Lab'), findsOneWidget);

          // 3. History -> Check-Ins empty state has direct "+ Log Check-In" CTA.
          await tester.tap(find.byKey(const Key('nav_tab_history')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('history_segment_check_ins')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(const Key('empty_log_check_in_button')),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const Key('empty_log_check_in_button')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('save_check_in_button')), findsOneWidget);
          await tester.tap(find.byKey(const Key('save_check_in_button')));
          await tester.pumpAndSettle();

          // 4. Regimen hides FAB, renders "Save Regimen", and uses Material Switch.
          await tester.tap(find.byKey(const Key('nav_tab_regimen')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('log_shot_fab')), findsNothing);
          expect(find.byKey(const Key('log_lab_fab')), findsNothing);
          expect(find.text('Save Regimen'), findsOneWidget);
          expect(find.text('Apply'), findsNothing);
          expect(find.byType(CupertinoSwitch), findsNothing);
          expect(find.byType(Switch), findsWidgets);

          // 5. Verify both Light and Dark themes configure Switch & TimePicker palettes.
          for (final theme in [AppTheme.light(), AppTheme.dark()]) {
            final scheme = theme.colorScheme;
            expect(
              theme.switchTheme.trackColor!.resolve({WidgetState.selected}),
              equals(scheme.primary),
            );
            final dayPeriodColor =
                (theme.timePickerTheme.dayPeriodColor! as WidgetStateColor)
                    .resolve({WidgetState.selected});
            final hourMinuteColor =
                (theme.timePickerTheme.hourMinuteColor! as WidgetStateColor)
                    .resolve({WidgetState.selected});
            expect(dayPeriodColor, equals(scheme.secondaryContainer));
            expect(dayPeriodColor, isNot(equals(scheme.tertiaryContainer)));
            expect(theme.timePickerTheme.dialHandColor, equals(scheme.primary));
            expect(hourMinuteColor, equals(scheme.primaryContainer));
          }
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
          await deps.dispose();
          tester.view.reset();
        }
      },
    );
  });
}
