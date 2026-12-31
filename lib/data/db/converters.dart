// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';

import '../models/administration_route.dart';
import '../models/app_theme_preference.dart';
import '../models/injection_site.dart';

/// Resolves an [EstradiolEster] from its canonical serialized [code] (`'eb'`,
/// `'ev'`, `'ec_o'`, `'ec_s'`, `'een'`, `'eu'`).
///
/// Throws an [ArgumentError] if [code] does not match a known ester.
EstradiolEster estradiolEsterFromCode(String code) {
  for (final ester in EstradiolEster.values) {
    if (ester.code == code) return ester;
  }
  throw ArgumentError.value(code, 'code', 'Unknown EstradiolEster code.');
}

/// Resolves a [ConcentrationUnit] from its display [symbol] (`'pg/mL'` or
/// `'pmol/L'`).
///
/// Throws an [ArgumentError] if [symbol] is unrecognized.
ConcentrationUnit concentrationUnitFromSymbol(String symbol) {
  for (final unit in ConcentrationUnit.values) {
    if (unit.symbol == symbol) return unit;
  }
  throw ArgumentError.value(
    symbol,
    'symbol',
    'Unknown ConcentrationUnit symbol.',
  );
}

/// Maps [EstradiolEster] values to and from their canonical string codes in
/// SQLite.
class EstradiolEsterConverter extends TypeConverter<EstradiolEster, String> {
  /// Creates a const [EstradiolEsterConverter].
  const EstradiolEsterConverter();

  @override
  EstradiolEster fromSql(String fromDb) => estradiolEsterFromCode(fromDb);

  @override
  String toSql(EstradiolEster value) => value.code;
}

/// Maps [AdministrationRoute] values to and from their string codes in SQLite.
class AdministrationRouteConverter
    extends TypeConverter<AdministrationRoute, String> {
  /// Creates a const [AdministrationRouteConverter].
  const AdministrationRouteConverter();

  @override
  AdministrationRoute fromSql(String fromDb) =>
      AdministrationRoute.fromCode(fromDb);

  @override
  String toSql(AdministrationRoute value) => value.code;
}

/// Maps [InjectionSite] values to and from their string codes in SQLite.
class InjectionSiteConverter extends TypeConverter<InjectionSite, String> {
  /// Creates a const [InjectionSiteConverter].
  const InjectionSiteConverter();

  @override
  InjectionSite fromSql(String fromDb) => InjectionSite.fromCode(fromDb);

  @override
  String toSql(InjectionSite value) => value.code;
}

/// Maps [AppThemePreference] values to and from their string codes in SQLite.
class AppThemePreferenceConverter
    extends TypeConverter<AppThemePreference, String> {
  /// Creates a const [AppThemePreferenceConverter].
  const AppThemePreferenceConverter();

  @override
  AppThemePreference fromSql(String fromDb) =>
      AppThemePreference.fromCode(fromDb);

  @override
  String toSql(AppThemePreference value) => value.code;
}

/// Maps [ConcentrationUnit] values to and from their unit symbols in SQLite.
class ConcentrationUnitConverter
    extends TypeConverter<ConcentrationUnit, String> {
  /// Creates a const [ConcentrationUnitConverter].
  const ConcentrationUnitConverter();

  @override
  ConcentrationUnit fromSql(String fromDb) =>
      concentrationUnitFromSymbol(fromDb);

  @override
  String toSql(ConcentrationUnit value) => value.symbol;
}

/// Maps an immutable `List<String>` of tags to and from a JSON string array in
/// SQLite.
class StringListJsonConverter extends TypeConverter<List<String>, String> {
  /// Creates a const [StringListJsonConverter].
  const StringListJsonConverter();

  @override
  List<String> fromSql(String fromDb) {
    final decoded = jsonDecode(fromDb);
    if (decoded is! List<Object?>) {
      throw FormatException('Expected a JSON string array, got: $fromDb');
    }
    return List<String>.unmodifiable(
      decoded.map((item) {
        if (item is! String) {
          throw FormatException(
            'Expected string elements in tagsJson, got: $item',
          );
        }
        return item;
      }),
    );
  }

  @override
  String toSql(List<String> value) => jsonEncode(value);
}
