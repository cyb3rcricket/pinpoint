// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// Validates that [dateKey] is a real calendar date formatted as `YYYY-MM-DD`.
bool isValidCalendarDateKey(String dateKey) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(dateKey);
  if (match == null) return false;

  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);

  if (month < 1 || month > 12 || day < 1 || day > 31) return false;
  final reconstructed = DateTime.utc(year, month, day);
  return reconstructed.year == year &&
      reconstructed.month == month &&
      reconstructed.day == day;
}

/// Repository managing daily subjective mood, energy, and symptom [CheckIn]
/// entries keyed uniquely by `YYYY-MM-DD`.
class CheckInRepository {
  /// Creates a [CheckInRepository] backed by [db].
  CheckInRepository(this._db);

  final AppDatabase _db;

  /// Formats a [DateTime] into a local calendar `YYYY-MM-DD` key.
  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Inserts or updates the [CheckIn] for [dateKey] (`YYYY-MM-DD`).
  ///
  /// Throws an [ArgumentError] if [dateKey] is not a valid `YYYY-MM-DD`
  /// calendar date or if [moodScore] / [energyScore] lies outside `1..5`.
  Future<void> upsertCheckIn({
    required String dateKey,
    int? moodScore,
    int? energyScore,
    List<String> tags = const [],
    String notes = '',
  }) async {
    _validateDateKey(dateKey, 'dateKey');
    _validateScore(moodScore, 'moodScore');
    _validateScore(energyScore, 'energyScore');

    final companion = CheckInsCompanion.insert(
      dateKey: dateKey,
      moodScore: Value(moodScore),
      energyScore: Value(energyScore),
      tagsJson: Value(List<String>.unmodifiable(tags)),
      notes: Value(notes),
    );

    await _db
        .into(_db.checkIns)
        .insert(
          companion,
          onConflict: DoUpdate(
            (_) => CheckInsCompanion(
              moodScore: Value(moodScore),
              energyScore: Value(energyScore),
              tagsJson: Value(List<String>.unmodifiable(tags)),
              notes: Value(notes),
            ),
            target: [_db.checkIns.dateKey],
          ),
        );
  }

  /// Deletes the check-in entry matching [dateKey], returning the number of
  /// deleted rows (`0` or `1`).
  Future<int> deleteCheckInByDateKey(String dateKey) {
    return (_db.delete(
      _db.checkIns,
    )..where((t) => t.dateKey.equals(dateKey))).go();
  }

  /// Fetches the [CheckIn] for [dateKey], or `null` if none was logged.
  Future<CheckIn?> getCheckInForDate(String dateKey) {
    _validateDateKey(dateKey, 'dateKey');
    return (_db.select(
      _db.checkIns,
    )..where((t) => t.dateKey.equals(dateKey))).getSingleOrNull();
  }

  /// Watches the [CheckIn] for [dateKey].
  Stream<CheckIn?> watchCheckInForDate(String dateKey) {
    _validateDateKey(dateKey, 'dateKey');
    return (_db.select(
      _db.checkIns,
    )..where((t) => t.dateKey.equals(dateKey))).watchSingleOrNull();
  }

  /// Watches all [CheckIn] rows ordered newest-first by default (or
  /// chronologically when [descending] is `false`).
  Stream<List<CheckIn>> watchAllCheckIns({bool descending = true}) {
    return (_db.select(_db.checkIns)..orderBy([
          (t) => descending
              ? OrderingTerm.desc(t.dateKey)
              : OrderingTerm.asc(t.dateKey),
        ]))
        .watch();
  }

  /// Watches all [CheckIn] rows within `[startDateKey, endDateKey]` inclusive,
  /// ordered chronologically (`ASC`).
  Stream<List<CheckIn>> watchCheckInsInRange({
    required String startDateKey,
    required String endDateKey,
  }) {
    _validateDateKey(startDateKey, 'startDateKey');
    _validateDateKey(endDateKey, 'endDateKey');
    if (endDateKey.compareTo(startDateKey) < 0) {
      throw ArgumentError('endDateKey must not precede startDateKey.');
    }

    return (_db.select(_db.checkIns)
          ..where((t) => t.dateKey.isBetweenValues(startDateKey, endDateKey))
          ..orderBy([(t) => OrderingTerm.asc(t.dateKey)]))
        .watch();
  }

  static void _validateDateKey(String dateKey, String name) {
    if (!isValidCalendarDateKey(dateKey)) {
      throw ArgumentError.value(
        dateKey,
        name,
        'Expected a valid calendar date formatted as YYYY-MM-DD.',
      );
    }
  }

  static void _validateScore(int? score, String name) {
    if (score != null && (score < 1 || score > 5)) {
      throw ArgumentError.value(
        score,
        name,
        'Check-in score must be between 1 and 5 inclusive.',
      );
    }
  }
}
