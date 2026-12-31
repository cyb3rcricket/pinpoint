// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

/// Serum 17β-estradiol concentration display units.
enum ConcentrationUnit {
  /// Picograms per milliliter (`pg/mL`), conventional mass/volume unit.
  pgMl('pg/mL'),

  /// Picomoles per liter (`pmol/L`), SI molar concentration unit.
  pmolL('pmol/L');

  const ConcentrationUnit(this.symbol);

  /// Formatted unit label (e.g., `'pg/mL'`, `'pmol/L'`).
  final String symbol;
}

/// Pure-Dart unit conversion helpers for serum 17β-estradiol concentrations
/// and injectable vial dosing calculations.
final class UnitConverters {
  const UnitConverters._();

  /// Molecular weight of 17β-estradiol (`C18H24O2`) in `g/mol`, matching the
  /// exact value (`272.38`) used by the Transfem Science Injectable Estradiol
  /// Simulator.
  static const double estradiolMolecularWeight = 272.38;

  /// Multiplier converting `pg/mL` of 17β-estradiol to `pmol/L`
  /// (`1000.0 / 272.38 ≈ 3.6713415`).
  static const double pgMlToPmolLFactor = 1000.0 / estradiolMolecularWeight;

  /// Multiplier converting `pmol/L` of 17β-estradiol to `pg/mL`
  /// (`272.38 / 1000.0 = 0.27238`).
  static const double pmolLToPgMlFactor = estradiolMolecularWeight / 1000.0;

  /// Standard U-100 insulin syringe graduations per milliliter (`100 units/mL`).
  static const double u100UnitsPerMl = 100.0;

  /// Converts a serum 17β-estradiol concentration from `pg/mL` to `pmol/L`.
  ///
  /// Throws an [ArgumentError] if [pgMl] is negative, `NaN`, or infinite.
  static double pgMlToPmolL(double pgMl) {
    _validateNonNegativeFinite(pgMl, 'pgMl');
    return pgMl * pgMlToPmolLFactor;
  }

  /// Converts a serum 17β-estradiol concentration from `pmol/L` to `pg/mL`.
  ///
  /// Throws an [ArgumentError] if [pmolL] is negative, `NaN`, or infinite.
  static double pmolLToPgMl(double pmolL) {
    _validateNonNegativeFinite(pmolL, 'pmolL');
    return pmolL * pmolLToPgMlFactor;
  }

  /// Converts [value] between [ConcentrationUnit]s (`pg/mL` and `pmol/L`).
  ///
  /// Throws an [ArgumentError] if [value] is negative, `NaN`, or infinite.
  static double convertConcentration(
    double value, {
    required ConcentrationUnit from,
    required ConcentrationUnit to,
  }) {
    _validateNonNegativeFinite(value, 'value');
    if (from == to) return value;
    return switch ((from, to)) {
      (ConcentrationUnit.pgMl, ConcentrationUnit.pmolL) => pgMlToPmolL(value),
      (ConcentrationUnit.pmolL, ConcentrationUnit.pgMl) => pmolLToPgMl(value),
      _ => value,
    };
  }

  /// Computes the syringe volume to draw in milliliters (`mL`) for a target
  /// [doseMg] (`mg`) from a vial with [concentrationMgPerMl] (`mg/mL`).
  ///
  /// Throws an [ArgumentError] if [doseMg] is negative or if
  /// [concentrationMgPerMl] is not strictly positive.
  static double doseMgToVolumeMl({
    required double doseMg,
    required double concentrationMgPerMl,
  }) {
    _validateNonNegativeFinite(doseMg, 'doseMg');
    _validatePositiveFinite(concentrationMgPerMl, 'concentrationMgPerMl');
    return doseMg / concentrationMgPerMl;
  }

  /// Computes the delivered ester mass in milligrams (`mg`) when drawing
  /// [volumeMl] (`mL`) from a vial with [concentrationMgPerMl] (`mg/mL`).
  ///
  /// Throws an [ArgumentError] if [volumeMl] is negative or if
  /// [concentrationMgPerMl] is not strictly positive.
  static double volumeMlToDoseMg({
    required double volumeMl,
    required double concentrationMgPerMl,
  }) {
    _validateNonNegativeFinite(volumeMl, 'volumeMl');
    _validatePositiveFinite(concentrationMgPerMl, 'concentrationMgPerMl');
    return volumeMl * concentrationMgPerMl;
  }

  /// Computes the implied vial concentration (`mg/mL`) given a known [doseMg]
  /// (`mg`) and drawn [volumeMl] (`mL`).
  ///
  /// Throws an [ArgumentError] if [doseMg] is negative or if [volumeMl] is not
  /// strictly positive.
  static double doseAndVolumeToConcentrationMgPerMl({
    required double doseMg,
    required double volumeMl,
  }) {
    _validateNonNegativeFinite(doseMg, 'doseMg');
    _validatePositiveFinite(volumeMl, 'volumeMl');
    return doseMg / volumeMl;
  }

  /// Converts a drawn volume in milliliters (`mL`) to U-100 insulin syringe
  /// units (`1.0 mL = 100 units`).
  ///
  /// Throws an [ArgumentError] if [volumeMl] is negative, `NaN`, or infinite.
  static double volumeMlToU100Units(double volumeMl) {
    _validateNonNegativeFinite(volumeMl, 'volumeMl');
    return volumeMl * u100UnitsPerMl;
  }

  /// Converts U-100 insulin syringe [units] (`100 units = 1.0 mL`) to
  /// milliliters (`mL`).
  ///
  /// Throws an [ArgumentError] if [units] is negative, `NaN`, or infinite.
  static double u100UnitsToVolumeMl(double units) {
    _validateNonNegativeFinite(units, 'units');
    return units / u100UnitsPerMl;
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

  static void _validatePositiveFinite(double value, String name) {
    if (value.isNaN || value.isInfinite || value <= 0.0) {
      throw ArgumentError.value(
        value,
        name,
        'Must be a finite strictly positive number.',
      );
    }
  }
}
