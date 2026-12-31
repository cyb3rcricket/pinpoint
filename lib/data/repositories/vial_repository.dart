// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:pinpoint/core/pk/pk_model.dart';

import '../db/app_database.dart';

/// Aggregated usage snapshot for a [Vial] joined with its linked injections.
class VialUsage {
  /// Creates an immutable [VialUsage] summary.
  const VialUsage({
    required this.vial,
    required this.totalDrawnMl,
    required this.injectionCount,
  });

  /// Underlying vial metadata row.
  final Vial vial;

  /// Sum of non-null `drawnMl` values across all injections linked to [vial].
  final double totalDrawnMl;

  /// Number of logged injections linked to [vial].
  final int injectionCount;

  /// Estimated remaining liquid volume (`mL`), or `null` if
  /// `vial.totalVolumeMl` was not specified.
  ///
  /// Clamped at `0.0` so manufacturer overfill never produces negative values.
  double? get estimatedRemainingMl {
    final initial = vial.totalVolumeMl;
    if (initial == null) return null;
    return math.max(0.0, initial - totalDrawnMl);
  }
}

/// Repository managing multi-dose estradiol [Vial] inventory and drawn-volume
/// tracking.
class VialRepository {
  /// Creates a [VialRepository] backed by [db].
  VialRepository(this._db);

  final AppDatabase _db;

  /// Inserts a new [Vial] and returns its generated primary key.
  ///
  /// Throws an [ArgumentError] if [label] is blank, [concentrationMgPerMl] is
  /// not strictly positive, or [totalVolumeMl] is non-null and not strictly
  /// positive.
  Future<int> createVial({
    required String label,
    required EstradiolEster ester,
    required double concentrationMgPerMl,
    double? totalVolumeMl,
    DateTime? openedAt,
    bool isActive = true,
  }) {
    final trimmedLabel = label.trim();
    if (trimmedLabel.isEmpty) {
      throw ArgumentError.value(label, 'label', 'Vial label cannot be empty.');
    }
    _validatePositiveFinite(concentrationMgPerMl, 'concentrationMgPerMl');
    if (totalVolumeMl != null) {
      _validatePositiveFinite(totalVolumeMl, 'totalVolumeMl');
    }

    return _db
        .into(_db.vials)
        .insert(
          VialsCompanion.insert(
            label: trimmedLabel,
            ester: ester,
            concentrationMgPerMl: concentrationMgPerMl,
            totalVolumeMl: Value(totalVolumeMl),
            openedAtUtcMs: Value(openedAt?.toUtc().millisecondsSinceEpoch),
            isActive: Value(isActive),
          ),
        );
  }

  /// Replaces an existing [vial] row.
  ///
  /// Modifying a vial's concentration or ester never alters historical
  /// [Injection] rows because injections snapshot their own ester and dose.
  Future<bool> updateVial(Vial vial) {
    final trimmedLabel = vial.label.trim();
    if (trimmedLabel.isEmpty) {
      throw ArgumentError.value(
        vial.label,
        'vial.label',
        'Vial label cannot be empty.',
      );
    }
    _validatePositiveFinite(
      vial.concentrationMgPerMl,
      'vial.concentrationMgPerMl',
    );
    final totalVol = vial.totalVolumeMl;
    if (totalVol != null) {
      _validatePositiveFinite(totalVol, 'vial.totalVolumeMl');
    }

    return _db.update(_db.vials).replace(vial.copyWith(label: trimmedLabel));
  }

  /// Archives or reactivates the vial identified by [vialId].
  Future<int> setVialActive(int vialId, {required bool isActive}) {
    return (_db.update(_db.vials)..where((t) => t.id.equals(vialId))).write(
      VialsCompanion(isActive: Value(isActive)),
    );
  }

  /// Deletes the vial identified by [vialId].
  ///
  /// Linked historical rows in `injections` retain their snapshotted `ester`
  /// and `doseMg` while `vialId` is set to `null` via `ON DELETE SET NULL`.
  Future<int> deleteVial(int vialId) {
    return (_db.delete(_db.vials)..where((t) => t.id.equals(vialId))).go();
  }

  /// Fetches a single [Vial] by [id], or `null` if none exists.
  Future<Vial?> getVialById(int id) {
    return (_db.select(
      _db.vials,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Fetches all vials ordered from newest to oldest.
  Future<List<Vial>> getAllVials() {
    return (_db.select(
      _db.vials,
    )..orderBy([(t) => OrderingTerm.desc(t.id)])).get();
  }

  /// Fetches all active vials (`isActive == true`) ordered newest first.
  Future<List<Vial>> getActiveVials() {
    return (_db.select(_db.vials)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm.desc(t.id)]))
        .get();
  }

  /// Watches all active vials (`isActive == true`), ordered newest first.
  Stream<List<Vial>> watchActiveVials() {
    return (_db.select(_db.vials)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([(t) => OrderingTerm.desc(t.id)]))
        .watch();
  }

  /// Watches all vials regardless of active status, ordered newest first.
  Stream<List<Vial>> watchAllVials() {
    return (_db.select(
      _db.vials,
    )..orderBy([(t) => OrderingTerm.desc(t.id)])).watch();
  }

  /// Watches the cumulative `drawnMl` summed across all injections referencing
  /// [vialId] (`0.0` when no injections with `drawnMl` are linked).
  Stream<double> watchDrawnVolumeForVial(int vialId) {
    final sumExpr = _db.injections.drawnMl.sum();
    final query = _db.selectOnly(_db.injections)
      ..addColumns([sumExpr])
      ..where(_db.injections.vialId.equals(vialId));

    return query.watchSingle().map((row) => row.read(sumExpr) ?? 0.0);
  }

  /// Watches vials paired with their aggregated [VialUsage] (`totalDrawnMl`,
  /// `injectionCount`, and `estimatedRemainingMl`).
  ///
  /// When [activeOnly] is `true` (the default), only active vials are included.
  Stream<List<VialUsage>> watchVialsWithUsage({bool activeOnly = true}) {
    final sumExpr = _db.injections.drawnMl.sum();
    final countExpr = _db.injections.id.count();

    final query = _db.select(_db.vials).join([
      leftOuterJoin(
        _db.injections,
        _db.injections.vialId.equalsExp(_db.vials.id),
      ),
    ]);

    if (activeOnly) {
      query.where(_db.vials.isActive.equals(true));
    }

    query
      ..addColumns([sumExpr, countExpr])
      ..groupBy([_db.vials.id])
      ..orderBy([OrderingTerm.desc(_db.vials.id)]);

    return query.watch().map(
      (rows) => rows
          .map(
            (row) => VialUsage(
              vial: row.readTable(_db.vials),
              totalDrawnMl: row.read(sumExpr) ?? 0.0,
              injectionCount: row.read(countExpr) ?? 0,
            ),
          )
          .toList(growable: false),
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
}
