// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/models/app_theme_preference.dart';

import '../generated_migrations/schema.dart';

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('Drift Schema v1 -> v2 Migration', () {
    test(
      'preserves all existing v1 data and populates default v2 settings columns',
      () async {
        final schemaV1 = await verifier.schemaAt(1);
        final rawDb = schemaV1.rawDatabase;

        // Seed realistic v1 rows across all 5 tables using the exact v1 SQL schema.
        final shotTs = DateTime.utc(2026, 5, 1, 9).millisecondsSinceEpoch;
        final labTs = DateTime.utc(2026, 5, 8, 8).millisecondsSinceEpoch;

        rawDb.execute(
          'INSERT INTO vials (id, label, ester, concentration_mg_per_ml, '
          'total_volume_ml, is_active) VALUES (1, ?, ?, ?, ?, 1)',
          ['Primary EEn 40', 'een', 40.0, 5.0],
        );
        rawDb.execute(
          'INSERT INTO injections (id, timestamp_utc_ms, ester, dose_mg, '
          'drawn_ml, vial_id, route, injection_site, notes, created_at_utc_ms) '
          'VALUES (1, ?, ?, ?, ?, 1, ?, ?, ?, ?)',
          [
            shotTs,
            'een',
            5.0,
            0.125,
            'subq',
            'left_abdomen',
            'Migrated shot',
            shotTs,
          ],
        );
        rawDb.execute(
          'INSERT INTO lab_results (id, drawn_at_utc_ms, estradiol_pg_ml, '
          'testosterone_ng_dl, is_trough_draw, notes) '
          'VALUES (1, ?, ?, ?, 1, ?)',
          [labTs, 280.0, 15.0, ''],
        );
        rawDb.execute(
          'INSERT INTO check_ins (id, date_key, mood_score, energy_score, '
          'tags_json, notes) VALUES (1, ?, 4, 5, ?, ?)',
          ['2026-05-08', '["Steady","Calm"]', ''],
        );
        rawDb.execute(
          'INSERT INTO regimen_settings (id, display_unit, default_ester, '
          'default_dose_mg, interval_days, baseline_pg_ml, preferred_route, '
          'stealth_mode) VALUES (1, ?, ?, ?, ?, ?, ?, 1)',
          ['pmol/L', 'ev', 4.0, 5.0, 12.0, 'im'],
        );

        // Migrate v1 -> v2 using AppDatabase and verify schema matches v2.
        final dbV2 = AppDatabase.forTesting(schemaV1.newConnection());
        await verifier.migrateAndValidate(dbV2, 2);

        final settings = await dbV2
            .select(dbV2.regimenSettingsTable)
            .getSingle();
        expect(settings.id, equals(1));
        expect(settings.defaultEster, equals(EstradiolEster.ev));
        expect(settings.defaultDoseMg, equals(4.0));
        expect(settings.intervalDays, equals(5.0));
        expect(settings.baselinePgMl, equals(12.0));
        expect(settings.stealthMode, isTrue);
        // Verify new v2 column defaults.
        expect(settings.themeMode, equals(AppThemePreference.system));
        expect(settings.remindersEnabled, isFalse);
        expect(settings.reminderMinutesFromMidnight, equals(540));

        final vials = await dbV2.select(dbV2.vials).get();
        expect(vials.length, equals(1));
        expect(vials.single.label, equals('Primary EEn 40'));

        final injections = await dbV2.select(dbV2.injections).get();
        expect(injections.length, equals(1));
        expect(injections.single.notes, equals('Migrated shot'));
        expect(injections.single.vialId, equals(1));

        final labs = await dbV2.select(dbV2.labResults).get();
        expect(labs.length, equals(1));
        expect(labs.single.estradiolPgMl, equals(280.0));

        final checkIns = await dbV2.select(dbV2.checkIns).get();
        expect(checkIns.length, equals(1));
        expect(checkIns.single.tagsJson, equals(['Steady', 'Calm']));

        await dbV2.close();
      },
    );
  });
}
