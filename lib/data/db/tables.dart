// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:drift/drift.dart';

import 'converters.dart';

/// Multi-dose injectable estradiol vials tracked by the user.
class Vials extends Table {
  /// Auto-incrementing primary key.
  IntColumn get id => integer().autoIncrement()();

  /// User-facing vial label (e.g., `'EEn 40 mg/mL #1'`).
  TextColumn get label => text()();

  /// Estradiol ester formulation contained in this vial.
  TextColumn get ester => text().map(const EstradiolEsterConverter())();

  /// Concentration in milligrams per milliliter (`mg/mL`).
  RealColumn get concentrationMgPerMl => real()();

  /// Optional initial fill volume in milliliters (`mL`).
  RealColumn get totalVolumeMl => real().nullable()();

  /// Optional UTC epoch timestamp (`ms`) when the vial was first punctured.
  IntColumn get openedAtUtcMs => integer().nullable()();

  /// Whether this vial is currently active for quick-logging.
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}

/// Logged estradiol injections.
///
/// Each row snapshots [ester] and [doseMg] directly so editing or deleting a
/// referenced row in [Vials] never mutates historical pharmacokinetic curves.
@TableIndex(name: 'idx_injections_timestamp', columns: {#timestampUtcMs})
@TableIndex(name: 'idx_injections_vial_id', columns: {#vialId})
class Injections extends Table {
  /// Auto-incrementing primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Administration timestamp in UTC epoch milliseconds (`ms`).
  IntColumn get timestampUtcMs => integer()();

  /// Snapshotted estradiol ester formulation administered.
  TextColumn get ester => text().map(const EstradiolEsterConverter())();

  /// Snapshotted administered ester dose in milligrams (`mg`).
  RealColumn get doseMg => real()();

  /// Optional syringe volume drawn in milliliters (`mL`).
  RealColumn get drawnMl => real().nullable()();

  /// Optional foreign key referencing [Vials.id] (`ON DELETE SET NULL`).
  IntColumn get vialId => integer().nullable().references(
    Vials,
    #id,
    onDelete: KeyAction.setNull,
  )();

  /// Parenteral administration route (`im` or `subq`).
  TextColumn get route => text().map(const AdministrationRouteConverter())();

  /// Optional anatomical injection site (nullable for historical backfills).
  TextColumn get injectionSite =>
      text().map(const InjectionSiteConverter()).nullable()();

  /// Free-text user notes.
  TextColumn get notes => text().withDefault(const Constant(''))();

  /// Record creation timestamp in UTC epoch milliseconds (`ms`).
  IntColumn get createdAtUtcMs => integer()();
}

/// Blood laboratory results used for comparing measured levels against the
/// estimated pharmacokinetic curve.
@TableIndex(name: 'idx_lab_results_drawn_at', columns: {#drawnAtUtcMs})
class LabResults extends Table {
  /// Auto-incrementing primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Venipuncture timestamp in UTC epoch milliseconds (`ms`).
  IntColumn get drawnAtUtcMs => integer()();

  /// Measured serum 17β-estradiol stored canonically in `pg/mL`.
  RealColumn get estradiolPgMl => real()();

  /// Optional measured total testosterone stored in `ng/dL`.
  RealColumn get testosteroneNgDl => real().nullable()();

  /// Whether the blood sample was drawn near cycle trough.
  BoolColumn get isTroughDraw => boolean().withDefault(const Constant(true))();

  /// Free-text lab or assay notes.
  TextColumn get notes => text().withDefault(const Constant(''))();
}

/// Daily subjective mood, energy, and symptom check-ins keyed by `YYYY-MM-DD`.
class CheckIns extends Table {
  /// Auto-incrementing primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Calendar date key (`YYYY-MM-DD`, unique).
  TextColumn get dateKey => text().unique()();

  /// Optional subjective mood rating (`1..5`).
  IntColumn get moodScore => integer().nullable()();

  /// Optional subjective energy rating (`1..5`).
  IntColumn get energyScore => integer().nullable()();

  /// Symptom or context tags stored as a JSON string array.
  TextColumn get tagsJson => text()
      .map(const StringListJsonConverter())
      .withDefault(const Constant('[]'))();

  /// Free-text daily notes.
  TextColumn get notes => text().withDefault(const Constant(''))();
}

/// Singleton application & regimen configuration table (`id = 1`).
@DataClassName('RegimenSettings')
class RegimenSettingsTable extends Table {
  @override
  String get tableName => 'regimen_settings';

  /// Singleton primary key constrained to `1`.
  IntColumn get id => integer().withDefault(const Constant(1))();

  /// Preferred serum estradiol display unit (`pg/mL` or `pmol/L`).
  TextColumn get displayUnit => text()
      .map(const ConcentrationUnitConverter())
      .withDefault(const Constant('pg/mL'))();

  /// Default estradiol ester pre-selected when logging or projecting shots.
  TextColumn get defaultEster => text()
      .map(const EstradiolEsterConverter())
      .withDefault(const Constant('een'))();

  /// Default ester dose in milligrams (`mg`).
  RealColumn get defaultDoseMg => real().withDefault(const Constant(5.0))();

  /// Target recurring dosing interval in days.
  RealColumn get intervalDays => real().withDefault(const Constant(7.0))();

  /// Optional endogenous baseline serum estradiol in `pg/mL`.
  RealColumn get baselinePgMl => real().withDefault(const Constant(0.0))();

  /// Preferred parenteral route (`im` or `subq`).
  TextColumn get preferredRoute => text()
      .map(const AdministrationRouteConverter())
      .withDefault(const Constant('subq'))();

  /// Whether stealth / privacy-redacted labels are enabled in the UI.
  BoolColumn get stealthMode => boolean().withDefault(const Constant(false))();

  /// Persisted UI theme preference (`system`, `light`, or `dark`).
  TextColumn get themeMode => text()
      .map(const AppThemePreferenceConverter())
      .withDefault(const Constant('system'))();

  /// Whether local scheduled shot reminders are enabled.
  BoolColumn get remindersEnabled =>
      boolean().withDefault(const Constant(false))();

  /// Preferred reminder time expressed as minutes from local midnight
  /// (`0..1439`; default `540` = 9:00 AM).
  IntColumn get reminderMinutesFromMidnight =>
      integer().withDefault(const Constant(540))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];
}
