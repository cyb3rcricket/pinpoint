// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:drift/drift.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';

import '../db/app_database.dart';
import '../models/administration_route.dart';
import '../models/app_theme_preference.dart';

/// Repository managing the singleton [RegimenSettings] configuration row
/// (`id = 1`).
class SettingsRepository {
  /// Creates a [SettingsRepository] backed by [db].
  SettingsRepository(this._db);

  final AppDatabase _db;

  /// Fetches the current singleton [RegimenSettings] row (`id = 1`), creating
  /// defaults first if needed.
  Future<RegimenSettings> getSettings() async {
    await _db.ensureDefaultSettings();
    return (_db.select(
      _db.regimenSettingsTable,
    )..where((t) => t.id.equals(AppDatabase.singletonSettingsId))).getSingle();
  }

  /// Watches the singleton [RegimenSettings] row (`id = 1`).
  Stream<RegimenSettings> watchSettings() {
    return (_db.select(_db.regimenSettingsTable)
          ..where((t) => t.id.equals(AppDatabase.singletonSettingsId)))
        .watchSingle();
  }

  /// Updates any provided fields on the singleton [RegimenSettings] row
  /// (`id = 1`).
  ///
  /// Throws an [ArgumentError] if [defaultDoseMg] or [intervalDays] is not
  /// strictly positive, or if [baselinePgMl] is negative.
  Future<void> updateSettings({
    ConcentrationUnit? displayUnit,
    EstradiolEster? defaultEster,
    double? defaultDoseMg,
    double? intervalDays,
    double? baselinePgMl,
    AdministrationRoute? preferredRoute,
    bool? stealthMode,
    AppThemePreference? themeMode,
    bool? remindersEnabled,
    int? reminderMinutesFromMidnight,
  }) async {
    if (defaultDoseMg != null) {
      _validatePositiveFinite(defaultDoseMg, 'defaultDoseMg');
    }
    if (intervalDays != null) {
      _validatePositiveFinite(intervalDays, 'intervalDays');
    }
    if (baselinePgMl != null) {
      _validateNonNegativeFinite(baselinePgMl, 'baselinePgMl');
    }
    if (reminderMinutesFromMidnight != null &&
        (reminderMinutesFromMidnight < 0 ||
            reminderMinutesFromMidnight > 1439)) {
      throw ArgumentError.value(
        reminderMinutesFromMidnight,
        'reminderMinutesFromMidnight',
        'Must be between 0 and 1439 inclusive.',
      );
    }

    await _db.ensureDefaultSettings();
    await (_db.update(
      _db.regimenSettingsTable,
    )..where((t) => t.id.equals(AppDatabase.singletonSettingsId))).write(
      RegimenSettingsTableCompanion(
        displayUnit: displayUnit != null
            ? Value(displayUnit)
            : const Value.absent(),
        defaultEster: defaultEster != null
            ? Value(defaultEster)
            : const Value.absent(),
        defaultDoseMg: defaultDoseMg != null
            ? Value(defaultDoseMg)
            : const Value.absent(),
        intervalDays: intervalDays != null
            ? Value(intervalDays)
            : const Value.absent(),
        baselinePgMl: baselinePgMl != null
            ? Value(baselinePgMl)
            : const Value.absent(),
        preferredRoute: preferredRoute != null
            ? Value(preferredRoute)
            : const Value.absent(),
        stealthMode: stealthMode != null
            ? Value(stealthMode)
            : const Value.absent(),
        themeMode: themeMode != null ? Value(themeMode) : const Value.absent(),
        remindersEnabled: remindersEnabled != null
            ? Value(remindersEnabled)
            : const Value.absent(),
        reminderMinutesFromMidnight: reminderMinutesFromMidnight != null
            ? Value(reminderMinutesFromMidnight)
            : const Value.absent(),
      ),
    );
  }

  static void _validatePositiveFinite(double value, String name) {
    if (value.isNaN || value.isInfinite || value <= 0.0) {
      throw ArgumentError.value(
        value,
        name,
        'Must be a finite strictly positive number.',
      );
    }
  }

  static void _validateNonNegativeFinite(double value, String name) {
    if (value.isNaN || value.isInfinite || value < 0.0) {
      throw ArgumentError.value(
        value,
        name,
        'Must be a finite non-negative number.',
      );
    }
  }
}
