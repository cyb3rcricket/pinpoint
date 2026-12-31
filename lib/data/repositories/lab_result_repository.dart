// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:drift/drift.dart';

import '../db/app_database.dart';

/// Repository managing blood laboratory results (`estradiolPgMl` and optional
/// `testosteroneNgDl`) for curve overlay and clinical tracking.
class LabResultRepository {
  /// Creates a [LabResultRepository] backed by [db].
  LabResultRepository(this._db);

  final AppDatabase _db;

  /// Logs a new blood [LabResult] and returns its generated primary key.
  ///
  /// Throws an [ArgumentError] if [estradiolPgMl] or [testosteroneNgDl] is
  /// negative, `NaN`, or infinite.
  Future<int> logLabResult({
    required DateTime drawnAt,
    required double estradiolPgMl,
    double? testosteroneNgDl,
    bool isTroughDraw = true,
    String notes = '',
  }) {
    _validateNonNegativeFinite(estradiolPgMl, 'estradiolPgMl');
    if (testosteroneNgDl != null) {
      _validateNonNegativeFinite(testosteroneNgDl, 'testosteroneNgDl');
    }

    return _db
        .into(_db.labResults)
        .insert(
          LabResultsCompanion.insert(
            drawnAtUtcMs: drawnAt.toUtc().millisecondsSinceEpoch,
            estradiolPgMl: estradiolPgMl,
            testosteroneNgDl: Value(testosteroneNgDl),
            isTroughDraw: Value(isTroughDraw),
            notes: Value(notes),
          ),
        );
  }

  /// Replaces an existing [result] row after validating its hormone readings.
  Future<bool> updateLabResult(LabResult result) {
    _validateNonNegativeFinite(result.estradiolPgMl, 'result.estradiolPgMl');
    final tVal = result.testosteroneNgDl;
    if (tVal != null) {
      _validateNonNegativeFinite(tVal, 'result.testosteroneNgDl');
    }
    return _db.update(_db.labResults).replace(result);
  }

  /// Deletes the lab result identified by [id].
  Future<int> deleteLabResult(int id) {
    return (_db.delete(_db.labResults)..where((t) => t.id.equals(id))).go();
  }

  /// Fetches all stored lab results ordered chronologically (`ASC`).
  Future<List<LabResult>> getAllLabResults() {
    return (_db.select(_db.labResults)..orderBy([
          (t) => OrderingTerm.asc(t.drawnAtUtcMs),
          (t) => OrderingTerm.asc(t.id),
        ]))
        .get();
  }

  /// Watches all stored lab results ordered newest-first by default (or
  /// chronologically when [descending] is `false`).
  Stream<List<LabResult>> watchAllLabResults({bool descending = true}) {
    return (_db.select(_db.labResults)..orderBy([
          (t) => descending
              ? OrderingTerm.desc(t.drawnAtUtcMs)
              : OrderingTerm.asc(t.drawnAtUtcMs),
          (t) => descending ? OrderingTerm.desc(t.id) : OrderingTerm.asc(t.id),
        ]))
        .watch();
  }

  /// Watches lab results drawn starting at [start] (and optionally bounded
  /// above by [end]), ordered chronologically (`ASC`) for overlaying onto the
  /// PK chart.
  ///
  /// When [end] is omitted, no stale upper cap is applied so newly logged labs
  /// continue appearing immediately during long-running sessions.
  ///
  /// Throws an [ArgumentError] if [end] is non-null and before [start].
  Stream<List<LabResult>> watchLabResultsInRange({
    required DateTime start,
    DateTime? end,
  }) {
    final startMs = start.toUtc().millisecondsSinceEpoch;
    if (end == null) {
      return (_db.select(_db.labResults)
            ..where((t) => t.drawnAtUtcMs.isBiggerOrEqualValue(startMs))
            ..orderBy([
              (t) => OrderingTerm.asc(t.drawnAtUtcMs),
              (t) => OrderingTerm.asc(t.id),
            ]))
          .watch();
    }

    final endMs = end.toUtc().millisecondsSinceEpoch;
    if (endMs < startMs) {
      throw ArgumentError('End timestamp must not be before start timestamp.');
    }

    return (_db.select(_db.labResults)
          ..where((t) => t.drawnAtUtcMs.isBetweenValues(startMs, endMs))
          ..orderBy([
            (t) => OrderingTerm.asc(t.drawnAtUtcMs),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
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
