// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:drift/drift.dart';
import 'package:pinpoint/core/pk/pk_model.dart';

import '../db/app_database.dart';
import '../models/administration_route.dart';
import '../models/injection_site.dart';

/// Bridges stored Drift [Injection] rows into pure-Dart [PkModel] primitives.
extension InjectionPkBridge on Injection {
  /// Administration timestamp reconstructed as a UTC [DateTime].
  DateTime get timestampUtc =>
      DateTime.fromMillisecondsSinceEpoch(timestampUtcMs, isUtc: true);

  /// Creation timestamp reconstructed as a UTC [DateTime].
  DateTime get createdAtUtc =>
      DateTime.fromMillisecondsSinceEpoch(createdAtUtcMs, isUtc: true);

  /// Converts this stored database row into an immutable [InjectionEvent] for
  /// [PkModel].
  InjectionEvent toInjectionEvent() {
    return InjectionEvent(
      timestamp: timestampUtc,
      ester: ester,
      doseMg: doseMg,
    );
  }
}

/// Batch conversion helper mapping stored [Injection] rows to
/// [InjectionEvent]s.
extension InjectionIterablePkBridge on Iterable<Injection> {
  /// Converts each stored [Injection] row into a pure-Dart [InjectionEvent].
  List<InjectionEvent> toInjectionEvents() =>
      map((row) => row.toInjectionEvent()).toList(growable: false);
}

/// Repository managing logged estradiol [Injection] records, pharmacokinetic
/// curve queries, and site-rotation suggestions.
class InjectionRepository {
  /// Creates an [InjectionRepository] backed by [db].
  InjectionRepository(this._db);

  final AppDatabase _db;

  /// Default lookback buffer (`365 days`) included before a chart's start date
  /// so slow-depot esters (including [EstradiolEster.eun]) retain residual
  /// concentration tails from earlier doses.
  static const Duration defaultPkLookback = Duration(days: 365);

  /// Logs a new estradiol injection and returns its generated primary key.
  ///
  /// Both [ester] and [doseMg] are snapshotted directly on the row so future
  /// edits or deletions of [vialId] never alter past pharmacokinetic curves.
  ///
  /// Throws an [ArgumentError] if [doseMg] is not strictly positive or if
  /// [drawnMl] is non-null and not strictly positive.
  Future<int> logInjection({
    required DateTime timestamp,
    required EstradiolEster ester,
    required double doseMg,
    required AdministrationRoute route,
    double? drawnMl,
    int? vialId,
    InjectionSite? injectionSite,
    String notes = '',
    DateTime? createdAt,
  }) {
    _validatePositiveFinite(doseMg, 'doseMg');
    if (drawnMl != null) {
      _validatePositiveFinite(drawnMl, 'drawnMl');
    }

    final nowUtcMs = (createdAt ?? DateTime.now())
        .toUtc()
        .millisecondsSinceEpoch;

    return _db
        .into(_db.injections)
        .insert(
          InjectionsCompanion.insert(
            timestampUtcMs: timestamp.toUtc().millisecondsSinceEpoch,
            ester: ester,
            doseMg: doseMg,
            drawnMl: Value(drawnMl),
            vialId: Value(vialId),
            route: route,
            injectionSite: Value(injectionSite),
            notes: Value(notes),
            createdAtUtcMs: nowUtcMs,
          ),
        );
  }

  /// Replaces an existing [injection] row after validating its numeric fields.
  Future<bool> updateInjection(Injection injection) {
    _validatePositiveFinite(injection.doseMg, 'injection.doseMg');
    final drawn = injection.drawnMl;
    if (drawn != null) {
      _validatePositiveFinite(drawn, 'injection.drawnMl');
    }
    return _db.update(_db.injections).replace(injection);
  }

  /// Deletes the injection identified by [id].
  Future<int> deleteInjection(int id) {
    return (_db.delete(_db.injections)..where((t) => t.id.equals(id))).go();
  }

  /// Fetches a single [Injection] by [id], or `null` if not found.
  Future<Injection?> getInjectionById(int id) {
    return (_db.select(
      _db.injections,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Fetches all logged injections ordered chronologically (`ASC`).
  Future<List<Injection>> getAllInjections() {
    return (_db.select(_db.injections)..orderBy([
          (t) => OrderingTerm.asc(t.timestampUtcMs),
          (t) => OrderingTerm.asc(t.id),
        ]))
        .get();
  }

  /// Watches all logged injections, ordered chronologically by default (or
  /// newest-first when [descending] is `true`).
  Stream<List<Injection>> watchAllInjections({bool descending = false}) {
    final query = _db.select(_db.injections)
      ..orderBy([
        (t) => descending
            ? OrderingTerm.desc(t.timestampUtcMs)
            : OrderingTerm.asc(t.timestampUtcMs),
        (t) => descending ? OrderingTerm.desc(t.id) : OrderingTerm.asc(t.id),
      ]);
    return query.watch();
  }

  /// Watches injections whose timestamp lies within `[start, end]` inclusive,
  /// ordered chronologically (`ASC`).
  ///
  /// Throws an [ArgumentError] if [end] is before [start].
  Stream<List<Injection>> watchInjectionsInRange({
    required DateTime start,
    required DateTime end,
  }) {
    final startMs = start.toUtc().millisecondsSinceEpoch;
    final endMs = end.toUtc().millisecondsSinceEpoch;
    if (endMs < startMs) {
      throw ArgumentError('End timestamp must not be before start timestamp.');
    }

    return (_db.select(_db.injections)
          ..where((t) => t.timestampUtcMs.isBetweenValues(startMs, endMs))
          ..orderBy([
            (t) => OrderingTerm.asc(t.timestampUtcMs),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch();
  }

  /// Watches injections contributing to pharmacokinetic estimates starting from
  /// `windowStart - lookback` (and optionally bounded above by [windowEnd]),
  /// mapped directly to pure-Dart [InjectionEvent]s.
  Stream<List<InjectionEvent>> watchInjectionEventsForPkWindow({
    required DateTime windowStart,
    DateTime? windowEnd,
    Duration lookback = defaultPkLookback,
  }) {
    if (lookback.isNegative) {
      throw ArgumentError.value(
        lookback,
        'lookback',
        'Lookback duration must not be negative.',
      );
    }
    final queryStart = windowStart.toUtc().subtract(lookback);
    if (windowEnd != null) {
      return watchInjectionsInRange(
        start: queryStart,
        end: windowEnd,
      ).map((rows) => rows.toInjectionEvents());
    }

    final startMs = queryStart.millisecondsSinceEpoch;
    return (_db.select(_db.injections)
          ..where((t) => t.timestampUtcMs.isBiggerOrEqualValue(startMs))
          ..orderBy([
            (t) => OrderingTerm.asc(t.timestampUtcMs),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .watch()
        .map((rows) => rows.toInjectionEvents());
  }

  /// Watches the single most recent logged [Injection] (or `null` when no
  /// injections have been logged yet).
  Stream<Injection?> watchLatestInjection() {
    return (_db.select(_db.injections)
          ..orderBy([
            (t) => OrderingTerm.desc(t.timestampUtcMs),
            (t) => OrderingTerm.desc(t.id),
          ])
          ..limit(1))
        .watchSingleOrNull();
  }

  /// Suggests the next anatomical [InjectionSite] based on the most recent
  /// logged injection that recorded a site and the user's preferred route (or
  /// [routeOverride] when provided).
  Future<InjectionSite> suggestNextInjectionSite({
    AdministrationRoute? routeOverride,
    List<InjectionSite>? customCycle,
  }) async {
    final targetRoute = routeOverride ?? await _readPreferredRoute();
    final lastSitedInjection =
        await (_db.select(_db.injections)
              ..where((t) => t.injectionSite.isNotNull())
              ..orderBy([
                (t) => OrderingTerm.desc(t.timestampUtcMs),
                (t) => OrderingTerm.desc(t.id),
              ])
              ..limit(1))
            .getSingleOrNull();

    return SiteRotationHelper.suggestNextSite(
      preferredRoute: targetRoute,
      lastSite: lastSitedInjection?.injectionSite,
      customCycle: customCycle,
    );
  }

  /// Evaluates the estimated serum estradiol concentration (`pg/mL`) at [at]
  /// across stored database injections plus [baselineOverridePgMl] (or the
  /// stored `regimen_settings.baselinePgMl` when omitted).
  Future<double> estimateConcentrationAt(
    DateTime at, {
    Duration lookback = defaultPkLookback,
    double? baselineOverridePgMl,
  }) async {
    final atUtc = at.toUtc();
    final startMs = atUtc.subtract(lookback).millisecondsSinceEpoch;
    final endMs = atUtc.millisecondsSinceEpoch;

    final rows = await (_db.select(
      _db.injections,
    )..where((t) => t.timestampUtcMs.isBetweenValues(startMs, endMs))).get();
    final baseline = baselineOverridePgMl ?? await _readBaselinePgMl();

    return PkModel.concentrationAt(
      injections: rows.toInjectionEvents(),
      at: atUtc,
      baselinePgMl: baseline,
    );
  }

  /// Samples the estimated serum estradiol curve (`pg/mL`) across
  /// `[start, end]` from stored database records.
  Future<List<PkPoint>> sampleStoredCurve({
    required DateTime start,
    required DateTime end,
    Duration step = const Duration(hours: 2),
    Duration lookback = defaultPkLookback,
    double? baselineOverridePgMl,
  }) async {
    final startUtc = start.toUtc();
    final endUtc = end.toUtc();
    if (endUtc.isBefore(startUtc)) {
      throw ArgumentError('End timestamp must not be before start timestamp.');
    }

    final queryStartMs = startUtc.subtract(lookback).millisecondsSinceEpoch;
    final queryEndMs = endUtc.millisecondsSinceEpoch;

    final rows =
        await (_db.select(_db.injections)..where(
              (t) => t.timestampUtcMs.isBetweenValues(queryStartMs, queryEndMs),
            ))
            .get();
    final baseline = baselineOverridePgMl ?? await _readBaselinePgMl();

    return PkModel.sampleCurve(
      injections: rows.toInjectionEvents(),
      start: start,
      end: end,
      step: step,
      baselinePgMl: baseline,
    );
  }

  Future<AdministrationRoute> _readPreferredRoute() async {
    await _db.ensureDefaultSettings();
    final settings = await (_db.select(
      _db.regimenSettingsTable,
    )..where((t) => t.id.equals(AppDatabase.singletonSettingsId))).getSingle();
    return settings.preferredRoute;
  }

  Future<double> _readBaselinePgMl() async {
    await _db.ensureDefaultSettings();
    final settings = await (_db.select(
      _db.regimenSettingsTable,
    )..where((t) => t.id.equals(AppDatabase.singletonSettingsId))).getSingle();
    return settings.baselinePgMl;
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
