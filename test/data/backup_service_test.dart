// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/export/backup_service.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/data/models/app_theme_preference.dart';
import 'package:pinpoint/data/models/injection_site.dart';
import 'package:pinpoint/data/repositories/check_in_repository.dart';
import 'package:pinpoint/data/repositories/injection_repository.dart';
import 'package:pinpoint/data/repositories/lab_result_repository.dart';
import 'package:pinpoint/data/repositories/settings_repository.dart';
import 'package:pinpoint/data/repositories/vial_repository.dart';

void main() {
  group('BackupService — Schema v2 JSON export, v1 upgrade & atomic restore', () {
    late AppDatabase sourceDb;
    late AppDatabase targetDb;

    setUp(() {
      sourceDb = AppDatabase.forTesting(NativeDatabase.memory());
      targetDb = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await sourceDb.close();
      await targetDb.close();
    });

    test(
      'round-trips all 5 tables with FK preservation and replaces prior target data atomically',
      () async {
        final sourceSettings = SettingsRepository(sourceDb);
        final sourceVials = VialRepository(sourceDb);
        final sourceInjections = InjectionRepository(sourceDb);
        final sourceLabs = LabResultRepository(sourceDb);
        final sourceCheckIns = CheckInRepository(sourceDb);

        await sourceSettings.updateSettings(
          displayUnit: ConcentrationUnit.pmolL,
          defaultEster: EstradiolEster.ev,
          defaultDoseMg: 4.0,
          intervalDays: 5.0,
          baselinePgMl: 16.5,
          preferredRoute: AdministrationRoute.im,
          stealthMode: true,
          themeMode: AppThemePreference.dark,
          remindersEnabled: true,
          reminderMinutesFromMidnight: 630,
        );

        final vial1Id = await sourceVials.createVial(
          label: 'EV 20 mg/mL Primary',
          ester: EstradiolEster.ev,
          concentrationMgPerMl: 20.0,
          totalVolumeMl: 5.0,
          openedAt: DateTime.utc(2026, 3, 1),
        );
        final vial2Id = await sourceVials.createVial(
          label: 'Archived EEn 40 mg/mL',
          ester: EstradiolEster.een,
          concentrationMgPerMl: 40.0,
          isActive: false,
        );

        await sourceInjections.logInjection(
          timestamp: DateTime.utc(2026, 3, 1, 9, 0),
          ester: EstradiolEster.ev,
          doseMg: 4.0,
          drawnMl: 0.20,
          vialId: vial1Id,
          route: AdministrationRoute.im,
          injectionSite: InjectionSite.leftVastusLateralis,
          notes: 'Smooth draw',
          createdAt: DateTime.utc(2026, 3, 1, 9, 5),
        );
        // Historical backfill with null vialId, null drawnMl, and null site.
        await sourceInjections.logInjection(
          timestamp: DateTime.utc(2026, 2, 15, 9, 0),
          ester: EstradiolEster.een,
          doseMg: 5.0,
          route: AdministrationRoute.subq,
          createdAt: DateTime.utc(2026, 3, 1, 9, 10),
        );

        await sourceLabs.logLabResult(
          drawnAt: DateTime.utc(2026, 3, 6, 8, 30),
          estradiolPgMl: 262.5,
          testosteroneNgDl: 14.0,
          isTroughDraw: true,
          notes: 'Pre-dose morning draw',
        );
        await sourceLabs.logLabResult(
          drawnAt: DateTime.utc(2026, 3, 3, 12, 0),
          estradiolPgMl: 440.0,
          isTroughDraw: false,
        );

        await sourceCheckIns.upsertCheckIn(
          dateKey: '2026-03-04',
          moodScore: 5,
          energyScore: 4,
          tags: const ['steady', 'focused'],
          notes: 'Great day',
        );
        await sourceCheckIns.upsertCheckIn(dateKey: '2026-03-05', moodScore: 4);

        // Seed targetDb with unrelated dummy rows that should be replaced cleanly.
        await VialRepository(targetDb).createVial(
          label: 'Stale Target Vial',
          ester: EstradiolEster.eb,
          concentrationMgPerMl: 5.0,
        );
        await InjectionRepository(targetDb).logInjection(
          timestamp: DateTime.utc(2024, 1, 1),
          ester: EstradiolEster.eb,
          doseMg: 2.0,
          route: AdministrationRoute.im,
        );

        // Export via file and restore into targetDb.
        final tempDir = Directory.systemTemp.createTempSync('pinpoint_backup_');
        addTearDown(() => tempDir.deleteSync(recursive: true));
        final backupFile = File('${tempDir.path}/pinpoint_backup_v1.json');

        final exporter = BackupService(sourceDb);
        final exportTime = DateTime.utc(2026, 3, 10, 18, 0);
        await exporter.exportToFile(backupFile, exportedAt: exportTime);

        final rawMap =
            jsonDecode(await backupFile.readAsString()) as Map<String, Object?>;
        expect(rawMap['app'], equals('fun.tommi.pinpoint'));
        expect(rawMap['schemaVersion'], equals(2));
        expect(
          rawMap['exportedAtUtcMs'],
          equals(exportTime.millisecondsSinceEpoch),
        );
        // Device-local app lock must never be included in JSON backups.
        final exportedSettings =
            (rawMap['data']! as Map<String, Object?>)['regimenSettings']!
                as Map<String, Object?>;
        expect(exportedSettings.containsKey('appLockEnabled'), isFalse);

        final preview = BackupService(
          targetDb,
        ).inspectBackupJson(await backupFile.readAsString());
        expect(preview.schemaVersion, equals(2));
        expect(preview.vialsCount, equals(2));
        expect(preview.injectionsCount, equals(2));
        expect(preview.labResultsCount, equals(2));
        expect(preview.checkInsCount, equals(2));

        final summary = await BackupService(
          targetDb,
        ).importFromFile(backupFile);
        expect(summary.vialsImported, equals(2));
        expect(summary.injectionsImported, equals(2));
        expect(summary.labResultsImported, equals(2));
        expect(summary.checkInsImported, equals(2));

        // Verify restored targetDb matches sourceDb across all 5 tables.
        final restoredSettings = await SettingsRepository(
          targetDb,
        ).getSettings();
        expect(restoredSettings.displayUnit, equals(ConcentrationUnit.pmolL));
        expect(restoredSettings.defaultEster, equals(EstradiolEster.ev));
        expect(restoredSettings.defaultDoseMg, equals(4.0));
        expect(restoredSettings.intervalDays, equals(5.0));
        expect(restoredSettings.baselinePgMl, equals(16.5));
        expect(restoredSettings.preferredRoute, equals(AdministrationRoute.im));
        expect(restoredSettings.stealthMode, isTrue);
        expect(restoredSettings.themeMode, equals(AppThemePreference.dark));
        expect(restoredSettings.remindersEnabled, isTrue);
        expect(restoredSettings.reminderMinutesFromMidnight, equals(630));

        final restoredVials = await VialRepository(targetDb).getAllVials();
        expect(
          restoredVials.map((v) => v.id).toSet(),
          equals({vial1Id, vial2Id}),
        );

        final restoredInjections = await InjectionRepository(
          targetDb,
        ).getAllInjections();
        expect(restoredInjections.length, equals(2));
        final linkedShot = restoredInjections.firstWhere(
          (i) => i.vialId == vial1Id,
        );
        expect(linkedShot.doseMg, equals(4.0));
        expect(linkedShot.drawnMl, equals(0.20));
        expect(
          linkedShot.injectionSite,
          equals(InjectionSite.leftVastusLateralis),
        );

        final restoredLabs = await LabResultRepository(
          targetDb,
        ).getAllLabResults();
        expect(restoredLabs.length, equals(2));

        final restoredCheckIn = await CheckInRepository(
          targetDb,
        ).getCheckInForDate('2026-03-04');
        expect(restoredCheckIn, isNotNull);
        expect(restoredCheckIn!.tagsJson, equals(['steady', 'focused']));
      },
    );

    test(
      'accepts and upgrades frozen schemaVersion 1 backup JSON with v2 defaults',
      () async {
        final v1Json = jsonEncode(<String, Object?>{
          'app': BackupService.appIdentifier,
          'schemaVersion': 1,
          'exportedAtUtcMs': DateTime.utc(
            2026,
            2,
            1,
            12,
          ).millisecondsSinceEpoch,
          'data': <String, Object?>{
            'regimenSettings': <String, Object?>{
              'displayUnit': 'pg/mL',
              'defaultEster': 'ev',
              'defaultDoseMg': 4.0,
              'intervalDays': 5.0,
              'baselinePgMl': 10.0,
              'preferredRoute': 'subq',
              'stealthMode': false,
            },
            'vials': <Object?>[],
            'injections': <Object?>[],
            'labResults': <Object?>[],
            'checkIns': <Object?>[],
          },
        });

        final backupService = BackupService(targetDb);
        final preview = backupService.inspectBackupJson(v1Json);
        expect(preview.schemaVersion, equals(1));

        await backupService.importFromJsonString(v1Json);
        final settings = await SettingsRepository(targetDb).getSettings();
        expect(settings.defaultEster, equals(EstradiolEster.ev));
        expect(settings.defaultDoseMg, equals(4.0));
        expect(settings.themeMode, equals(AppThemePreference.system));
        expect(settings.remindersEnabled, isFalse);
        expect(settings.reminderMinutesFromMidnight, equals(540));
      },
    );

    test(
      'rejects malformed or invalid payloads before mutating existing local data',
      () async {
        // Seed targetDb with precious user data that must survive failed imports.
        final settingsRepo = SettingsRepository(targetDb);
        final vialRepo = VialRepository(targetDb);
        final injectionRepo = InjectionRepository(targetDb);

        await settingsRepo.updateSettings(baselinePgMl: 24.0);
        final existingVialId = await vialRepo.createVial(
          label: 'Precious Active Vial',
          ester: EstradiolEster.een,
          concentrationMgPerMl: 40.0,
        );
        await injectionRepo.logInjection(
          timestamp: DateTime.utc(2026, 6, 1, 9, 0),
          ester: EstradiolEster.een,
          doseMg: 5.0,
          vialId: existingVialId,
          route: AdministrationRoute.subq,
        );

        final backupService = BackupService(targetDb);
        final validTemplate = await backupService.exportToMap();

        String encodeModified(void Function(Map<String, Object?> root) mutate) {
          final copy =
              jsonDecode(jsonEncode(validTemplate)) as Map<String, Object?>;
          mutate(copy);
          return jsonEncode(copy);
        }

        final invalidPayloads = <String>[
          // 1. Syntax error
          '{not-valid-json',
          // 2. Wrong app identifier
          encodeModified((r) => r['app'] = 'com.example.otherapp'),
          // 3. Missing app identifier
          encodeModified((r) => r.remove('app')),
          // 4. Unsupported schema version
          encodeModified((r) => r['schemaVersion'] = 3),
          // 5. Invalid v2 themeMode
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            final s = data['regimenSettings']! as Map<String, Object?>;
            s['themeMode'] = 'neon_pink';
          }),
          // 6. Out-of-range reminderMinutesFromMidnight (< 0 and > 1439)
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            final s = data['regimenSettings']! as Map<String, Object?>;
            s['reminderMinutesFromMidnight'] = -1;
          }),
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            final s = data['regimenSettings']! as Map<String, Object?>;
            s['reminderMinutesFromMidnight'] = 1440;
          }),
          // 3. Zero doseMg (must enforce doseMg > 0)
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            final injs = data['injections']! as List<Object?>;
            (injs.first! as Map<String, Object?>)['doseMg'] = 0.0;
          }),
          // 4. Non-positive drawnMl when non-null
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            final injs = data['injections']! as List<Object?>;
            (injs.first! as Map<String, Object?>)['drawnMl'] = -0.05;
          }),
          // 5. Dangling vialId foreign key
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            final injs = data['injections']! as List<Object?>;
            (injs.first! as Map<String, Object?>)['vialId'] = 9999;
          }),
          // 6. Unknown ester code
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            final injs = data['injections']! as List<Object?>;
            (injs.first! as Map<String, Object?>)['ester'] = 'unknown_ester';
          }),
          // 7. Out-of-range check-in moodScore
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            data['checkIns'] = <Object?>[
              <String, Object?>{
                'id': 1,
                'dateKey': '2026-06-01',
                'moodScore': 9,
                'energyScore': 3,
                'tags': <String>[],
                'notes': '',
              },
            ];
          }),
          // 8. Out-of-range timestampUtcMs (> 8640000000000000)
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            final injs = data['injections']! as List<Object?>;
            (injs.first! as Map<String, Object?>)['timestampUtcMs'] =
                8640000000000001;
          }),
          // 9. Out-of-range createdAtUtcMs (< -8640000000000000)
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            final injs = data['injections']! as List<Object?>;
            (injs.first! as Map<String, Object?>)['createdAtUtcMs'] =
                -8640000000000001;
          }),
          // 10. Out-of-range openedAtUtcMs
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            final vials = data['vials']! as List<Object?>;
            (vials.first! as Map<String, Object?>)['openedAtUtcMs'] =
                8640000000000001;
          }),
          // 11. Out-of-range drawnAtUtcMs
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            data['labResults'] = <Object?>[
              <String, Object?>{
                'id': 1,
                'drawnAtUtcMs': 8640000000000001,
                'estradiolPgMl': 200.0,
                'testosteroneNgDl': null,
                'isTroughDraw': true,
                'notes': '',
              },
            ];
          }),
          // 12. Extreme intervalDays (1e12 and < 0.25)
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            final s = data['regimenSettings']! as Map<String, Object?>;
            s['intervalDays'] = 1e12;
          }),
          encodeModified((r) {
            final data = r['data']! as Map<String, Object?>;
            final s = data['regimenSettings']! as Map<String, Object?>;
            s['intervalDays'] = 0.1;
          }),
        ];

        for (final badJson in invalidPayloads) {
          await expectLater(
            () => backupService.importFromJsonString(badJson),
            throwsA(isA<BackupFormatException>()),
          );
        }

        // Confirm pre-existing user data was never wiped or altered.
        expect((await settingsRepo.getSettings()).baselinePgMl, equals(24.0));
        final survivingVials = await vialRepo.getAllVials();
        expect(survivingVials.length, equals(1));
        expect(survivingVials.single.label, equals('Precious Active Vial'));
        final survivingInjections = await injectionRepo.getAllInjections();
        expect(survivingInjections.length, equals(1));
        expect(survivingInjections.single.doseMg, equals(5.0));
      },
    );
  });
}
