// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/notifications/reminder_service.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/security/app_lock_service.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/data/models/app_theme_preference.dart';
import 'package:pinpoint/data/models/injection_site.dart';
import 'package:pinpoint/data/repositories/check_in_repository.dart';
import 'package:pinpoint/main.dart';

const bool _updateEnv = bool.fromEnvironment('UPDATE_SCREENSHOTS');
bool get _shouldWriteScreenshots => autoUpdateGoldenFiles || _updateEnv;

const List<int> _pngSignature = [0x89, 0x50, 0x4E, 0x47];
const int _minPngBytes = 10000;
const Size _logicalViewport = Size(390, 844);
const double _pixelRatio = 2.0;

bool _fontsLoaded = false;

class _UnlockedLockStore implements LockPreferenceStore {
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

Directory? _findMaterialFontsDir() {
  final candidates = <Directory>[];
  final envRoot = Platform.environment['FLUTTER_ROOT'];
  if (envRoot != null && envRoot.isNotEmpty) {
    candidates.add(Directory('$envRoot/bin/cache/artifacts/material_fonts'));
  }

  Directory current = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    candidates.add(Directory('${current.path}/artifacts/material_fonts'));
    candidates.add(
      Directory('${current.path}/bin/cache/artifacts/material_fonts'),
    );
    final parent = current.parent;
    if (parent.path == current.path) break;
    current = parent;
  }

  for (final dir in candidates) {
    if (File('${dir.path}/Roboto-Regular.ttf').existsSync()) {
      return dir;
    }
  }
  return null;
}

Future<void> _ensureRealFontsLoaded(WidgetTester tester) async {
  if (_fontsLoaded) return;

  await tester.runAsync(() async {
    final fontsDir = _findMaterialFontsDir();
    if (fontsDir == null) {
      if (_shouldWriteScreenshots) {
        fail(
          'Could not locate Flutter artifacts/material_fonts directory. '
          'Set FLUTTER_ROOT or run via `flutter test`.',
        );
      }
      return;
    }

    final robotoLoader = FontLoader('Roboto');
    const robotoFiles = [
      'Roboto-Thin.ttf',
      'Roboto-Light.ttf',
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
      'Roboto-Black.ttf',
      'Roboto-Italic.ttf',
      'Roboto-MediumItalic.ttf',
      'Roboto-BoldItalic.ttf',
    ];
    for (final fileName in robotoFiles) {
      final file = File('${fontsDir.path}/$fileName');
      if (file.existsSync()) {
        final bytes = await file.readAsBytes();
        robotoLoader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
    }
    await robotoLoader.load();

    final iconsFile = File('${fontsDir.path}/MaterialIcons-Regular.otf');
    if (!iconsFile.existsSync()) {
      if (_shouldWriteScreenshots) {
        fail('MaterialIcons-Regular.otf not found in ${fontsDir.path}.');
      }
      return;
    }
    final iconBytes = await iconsFile.readAsBytes();
    final iconsLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(iconBytes)));
    await iconsLoader.load();

    _fontsLoaded = true;
  });
}

Future<void> _seedDemoData(
  AppDependencies deps, {
  required DateTime demoNowLocal,
  required AppThemePreference themeMode,
  required bool stealthMode,
}) async {
  await deps.settingsRepository.updateSettings(
    defaultEster: EstradiolEster.een,
    defaultDoseMg: 5.0,
    intervalDays: 7.0,
    baselinePgMl: 15.0,
    preferredRoute: AdministrationRoute.subq,
    displayUnit: ConcentrationUnit.pgMl,
    themeMode: themeMode,
    stealthMode: stealthMode,
  );

  final vialId = await deps.vialRepository.createVial(
    label: stealthMode ? 'Primary Supply #1' : 'Primary EEn #1',
    ester: EstradiolEster.een,
    concentrationMgPerMl: 40.0,
    totalVolumeMl: 5.0,
    openedAt: demoNowLocal.subtract(const Duration(days: 65)),
    isActive: true,
  );

  // Ten weekly SubQ shots (5 mg / 0.125 mL) at 09:00 local so both June and
  // May blood draws sit cleanly at steady state, Last Site is Left Abdomen
  // (Zone L1), Next Shot is in ~4d 18h, and opening LogShotSheet recommends
  // Right Abdomen opposite it.
  final shotSchedule = <(int daysAgo, InjectionSite site)>[
    (65, InjectionSite.leftGluteSubq),
    (58, InjectionSite.rightGluteSubq),
    (51, InjectionSite.leftAbdomen),
    (44, InjectionSite.rightAbdomen),
    (37, InjectionSite.leftThighSubq),
    (30, InjectionSite.rightThighSubq),
    (23, InjectionSite.leftGluteSubq),
    (16, InjectionSite.rightGluteSubq),
    (9, InjectionSite.rightAbdomen),
    (2, InjectionSite.leftAbdomen),
  ];

  for (final (daysAgo, site) in shotSchedule) {
    final day = demoNowLocal.subtract(Duration(days: daysAgo));
    final shotLocal = DateTime(day.year, day.month, day.day, 9, 0);
    await deps.injectionRepository.logInjection(
      timestamp: shotLocal.toUtc(),
      ester: EstradiolEster.een,
      doseMg: 5.0,
      drawnMl: 0.125,
      vialId: vialId,
      route: AdministrationRoute.subq,
      injectionSite: site,
      createdAt: shotLocal.toUtc(),
    );
  }

  // Three bloodwork entries (two inside the default 14D Dashboard window:
  // one filled trough marker and one outlined non-trough marker).
  await deps.labResultRepository.logLabResult(
    drawnAt: DateTime(2026, 6, 13, 8, 15).toUtc(),
    estradiolPgMl: 295.0,
    testosteroneNgDl: 18.0,
    isTroughDraw: true,
    notes: 'Pre-dose morning draw, fasting',
  );
  await deps.labResultRepository.logLabResult(
    drawnAt: DateTime(2026, 6, 10, 10, 30).toUtc(),
    estradiolPgMl: 342.0,
    isTroughDraw: false,
    notes: 'Mid-cycle spot check',
  );
  await deps.labResultRepository.logLabResult(
    drawnAt: DateTime(2026, 5, 16, 8, 20).toUtc(),
    estradiolPgMl: 288.0,
    testosteroneNgDl: 21.0,
    isTroughDraw: true,
    notes: 'Follow-up hormone panel',
  );

  await deps.checkInRepository.upsertCheckIn(
    dateKey: CheckInRepository.formatDateKey(demoNowLocal),
    moodScore: 4,
    energyScore: 5,
    tags: const ['Steady', 'Calm', 'Good sleep'],
    notes: 'Feeling balanced and rested today.',
  );
}

Future<void> _captureOrVerifyPng(
  WidgetTester tester,
  GlobalKey captureKey,
  String outputPath,
) async {
  final file = File(outputPath);

  if (_shouldWriteScreenshots) {
    final boundary =
        captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: _pixelRatio);
      try {
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData == null) {
          fail('Failed to encode screenshot PNG for $outputPath.');
        }
        await file.parent.create(recursive: true);
        await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
      } finally {
        image.dispose();
      }
    });
  }

  expect(file.existsSync(), isTrue, reason: 'Expected $outputPath to exist.');
  final bytes = file.readAsBytesSync();
  expect(
    bytes.length,
    greaterThan(_minPngBytes),
    reason: 'Expected $outputPath to be a non-trivial PNG (> 10 KB).',
  );
  expect(
    bytes.take(4).toList(),
    equals(_pngSignature),
    reason: 'Expected $outputPath to start with PNG magic bytes.',
  );
}

Future<void> _runScreenshotScene(
  WidgetTester tester, {
  required String outputPath,
  required AppThemePreference themeMode,
  required bool stealthMode,
  Future<void> Function(WidgetTester tester)? navigate,
}) async {
  await _ensureRealFontsLoaded(tester);

  final demoNowLocal = DateTime(2026, 6, 15, 14, 30);
  tester.view.devicePixelRatio = _pixelRatio;
  tester.view.physicalSize = Size(
    _logicalViewport.width * _pixelRatio,
    _logicalViewport.height * _pixelRatio,
  );

  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final deps = AppDependencies.fromDatabase(
    db,
    clock: () => demoNowLocal,
    reminderService: ReminderService(client: _NoopReminderClient()),
    appLockService: AppLockService(
      store: _UnlockedLockStore(),
      authenticator: _NoopAuth(),
    ),
  );
  final captureKey = GlobalKey();

  try {
    await _seedDemoData(
      deps,
      demoNowLocal: demoNowLocal,
      themeMode: themeMode,
      stealthMode: stealthMode,
    );

    await tester.pumpWidget(
      RepaintBoundary(
        key: captureKey,
        child: PinpointApp(dependencies: deps),
      ),
    );
    await tester.pumpAndSettle();

    if (navigate != null) {
      await navigate(tester);
      await tester.pumpAndSettle();
    }

    await _captureOrVerifyPng(tester, captureKey, outputPath);
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    await deps.dispose();
    tester.view.reset();
  }
}

void main() {
  group('README screenshots', () {
    testWidgets('dashboard-dark.png', (tester) async {
      await _runScreenshotScene(
        tester,
        outputPath: 'docs/screenshots/dashboard-dark.png',
        themeMode: AppThemePreference.dark,
        stealthMode: false,
      );
    });

    testWidgets('dashboard-light.png', (tester) async {
      await _runScreenshotScene(
        tester,
        outputPath: 'docs/screenshots/dashboard-light.png',
        themeMode: AppThemePreference.light,
        stealthMode: false,
      );
    });

    testWidgets('stealth-mode.png', (tester) async {
      await _runScreenshotScene(
        tester,
        outputPath: 'docs/screenshots/stealth-mode.png',
        themeMode: AppThemePreference.dark,
        stealthMode: true,
        navigate: (tester) async {
          expect(find.text('Overview'), findsOneWidget);
          expect(find.text('Current Index'), findsOneWidget);
          expect(find.text('Zone L1'), findsOneWidget);
          expect(find.text('Next Entry'), findsOneWidget);
        },
      );
    });

    testWidgets('log-shot.png', (tester) async {
      await _runScreenshotScene(
        tester,
        outputPath: 'docs/screenshots/log-shot.png',
        themeMode: AppThemePreference.dark,
        stealthMode: false,
        navigate: (tester) async {
          await tester.tap(find.byKey(const Key('log_shot_fab')));
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('body_site_canvas')), findsOneWidget);
        },
      );
    });

    testWidgets('labs.png', (tester) async {
      await _runScreenshotScene(
        tester,
        outputPath: 'docs/screenshots/labs.png',
        themeMode: AppThemePreference.dark,
        stealthMode: false,
        navigate: (tester) async {
          await tester.tap(find.byKey(const Key('nav_tab_labs')));
          await tester.pumpAndSettle();
          expect(find.text('Trough'), findsWidgets);
        },
      );
    });
  });
}
