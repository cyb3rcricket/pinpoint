// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';

import '../models/administration_route.dart';
import '../models/app_theme_preference.dart';
import '../models/injection_site.dart';
import 'app_database.steps.dart';
import 'converters.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// Local on-device SQLite database for Pinpoint.
///
/// Enforces SQLite foreign-key constraints (`PRAGMA foreign_keys = ON`) on
/// every connection so `ON DELETE SET NULL` on [Injections.vialId] always
/// preserves historical injection curves when vials are deleted.
@DriftDatabase(
  tables: [Vials, Injections, LabResults, CheckIns, RegimenSettingsTable],
)
class AppDatabase extends _$AppDatabase {
  /// Opens the local application database (or wraps a custom [executor]).
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? _openDefaultConnection());

  /// Creates an isolated [AppDatabase] backed by [executor] (such as
  /// `NativeDatabase.memory()`) for unit tests.
  factory AppDatabase.forTesting(QueryExecutor executor) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    return AppDatabase(executor);
  }

  /// Singleton primary key value for [RegimenSettingsTable].
  static const int singletonSettingsId = 1;

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.addColumn(
          schema.regimenSettings,
          schema.regimenSettings.themeMode,
        );
        await m.addColumn(
          schema.regimenSettings,
          schema.regimenSettings.remindersEnabled,
        );
        await m.addColumn(
          schema.regimenSettings,
          schema.regimenSettings.reminderMinutesFromMidnight,
        );
      },
    ),
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await ensureDefaultSettings();
    },
  );

  /// Ensures the singleton [RegimenSettingsTable] row (`id = 1`) exists.
  Future<void> ensureDefaultSettings() async {
    await into(regimenSettingsTable).insert(
      const RegimenSettingsTableCompanion(id: Value(singletonSettingsId)),
      mode: InsertMode.insertOrIgnore,
    );
  }

  static QueryExecutor _openDefaultConnection() {
    return driftDatabase(
      name: 'pinpoint_db',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    );
  }
}
