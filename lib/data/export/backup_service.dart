// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';

import '../db/app_database.dart';
import '../db/converters.dart';
import '../models/administration_route.dart';
import '../models/app_theme_preference.dart';
import '../models/injection_site.dart';
import '../repositories/check_in_repository.dart';

/// Exception thrown when a backup JSON payload fails schema or domain
/// validation prior to database restore.
class BackupFormatException implements Exception {
  /// Creates a [BackupFormatException] with a human-readable [message].
  const BackupFormatException(this.message);

  /// Detailed validation error explanation.
  final String message;

  @override
  String toString() => 'BackupFormatException: $message';
}

/// Summary counts returned after a successful atomic backup restore.
class BackupImportSummary {
  /// Creates an immutable [BackupImportSummary].
  const BackupImportSummary({
    required this.vialsImported,
    required this.injectionsImported,
    required this.labResultsImported,
    required this.checkInsImported,
  });

  /// Number of [Vial] rows restored.
  final int vialsImported;

  /// Number of [Injection] rows restored.
  final int injectionsImported;

  /// Number of [LabResult] rows restored.
  final int labResultsImported;

  /// Number of [CheckIn] rows restored.
  final int checkInsImported;
}

/// Read-only preview returned by [BackupService.inspectBackupJson] after full
/// pre-flight validation and before mutating the local database.
class BackupPreviewSummary {
  /// Creates an immutable [BackupPreviewSummary].
  const BackupPreviewSummary({
    required this.schemaVersion,
    required this.exportedAtUtcMs,
    required this.vialsCount,
    required this.injectionsCount,
    required this.labResultsCount,
    required this.checkInsCount,
  });

  /// Schema version declared by the backup payload (`1` or `2`).
  final int schemaVersion;

  /// Export timestamp in UTC epoch milliseconds (`ms`).
  final int exportedAtUtcMs;

  /// Validated count of vial rows in the backup.
  final int vialsCount;

  /// Validated count of injection rows in the backup.
  final int injectionsCount;

  /// Validated count of lab result rows in the backup.
  final int labResultsCount;

  /// Validated count of check-in rows in the backup.
  final int checkInsCount;
}

class _ParsedBackup {
  const _ParsedBackup({
    required this.preview,
    required this.settings,
    required this.vials,
    required this.injections,
    required this.labResults,
    required this.checkIns,
  });

  final BackupPreviewSummary preview;
  final RegimenSettingsTableCompanion settings;
  final List<VialsCompanion> vials;
  final List<InjectionsCompanion> injections;
  final List<LabResultsCompanion> labResults;
  final List<CheckInsCompanion> checkIns;
}

/// Schema-versioned local JSON export and atomic replace-all restore service.
class BackupService {
  /// Creates a [BackupService] operating on [db].
  BackupService(this._db);

  final AppDatabase _db;

  /// Canonical backup application identifier.
  static const String appIdentifier = 'fun.tommi.pinpoint';

  /// Current exported backup JSON schema version.
  static const int currentSchemaVersion = 2;

  /// Minimum supported backup JSON schema version for import/upgrade.
  static const int minSupportedSchemaVersion = 1;

  /// Minimum valid Dart [DateTime] epoch timestamp in milliseconds (`-8.64e15`).
  static const int minDateTimeUtcMs = -8640000000000000;

  /// Maximum valid Dart [DateTime] epoch timestamp in milliseconds (`+8.64e15`).
  static const int maxDateTimeUtcMs = 8640000000000000;

  /// Minimum supported dosing interval (`0.25` days) in backup payloads.
  static const double minIntervalDays = 0.25;

  /// Maximum supported dosing interval (`3650` days) in backup payloads.
  static const double maxIntervalDays = 3650.0;

  /// Serializes all database tables into a versioned JSON-compatible map.
  Future<Map<String, Object?>> exportToMap({DateTime? exportedAt}) async {
    await _db.ensureDefaultSettings();

    final settings = await (_db.select(
      _db.regimenSettingsTable,
    )..where((t) => t.id.equals(AppDatabase.singletonSettingsId))).getSingle();
    final vials = await (_db.select(
      _db.vials,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    final injections = await (_db.select(
      _db.injections,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    final labResults = await (_db.select(
      _db.labResults,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    final checkIns = await (_db.select(
      _db.checkIns,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

    final exportedUtcMs = (exportedAt ?? DateTime.now())
        .toUtc()
        .millisecondsSinceEpoch;

    return <String, Object?>{
      'app': appIdentifier,
      'schemaVersion': currentSchemaVersion,
      'exportedAtUtcMs': exportedUtcMs,
      'data': <String, Object?>{
        'regimenSettings': <String, Object?>{
          'displayUnit': settings.displayUnit.symbol,
          'defaultEster': settings.defaultEster.code,
          'defaultDoseMg': settings.defaultDoseMg,
          'intervalDays': settings.intervalDays,
          'baselinePgMl': settings.baselinePgMl,
          'preferredRoute': settings.preferredRoute.code,
          'stealthMode': settings.stealthMode,
          'themeMode': settings.themeMode.code,
          'remindersEnabled': settings.remindersEnabled,
          'reminderMinutesFromMidnight': settings.reminderMinutesFromMidnight,
        },
        'vials': vials
            .map(
              (v) => <String, Object?>{
                'id': v.id,
                'label': v.label,
                'ester': v.ester.code,
                'concentrationMgPerMl': v.concentrationMgPerMl,
                'totalVolumeMl': v.totalVolumeMl,
                'openedAtUtcMs': v.openedAtUtcMs,
                'isActive': v.isActive,
              },
            )
            .toList(growable: false),
        'injections': injections
            .map(
              (inj) => <String, Object?>{
                'id': inj.id,
                'timestampUtcMs': inj.timestampUtcMs,
                'ester': inj.ester.code,
                'doseMg': inj.doseMg,
                'drawnMl': inj.drawnMl,
                'vialId': inj.vialId,
                'route': inj.route.code,
                'injectionSite': inj.injectionSite?.code,
                'notes': inj.notes,
                'createdAtUtcMs': inj.createdAtUtcMs,
              },
            )
            .toList(growable: false),
        'labResults': labResults
            .map(
              (lab) => <String, Object?>{
                'id': lab.id,
                'drawnAtUtcMs': lab.drawnAtUtcMs,
                'estradiolPgMl': lab.estradiolPgMl,
                'testosteroneNgDl': lab.testosteroneNgDl,
                'isTroughDraw': lab.isTroughDraw,
                'notes': lab.notes,
              },
            )
            .toList(growable: false),
        'checkIns': checkIns
            .map(
              (c) => <String, Object?>{
                'id': c.id,
                'dateKey': c.dateKey,
                'moodScore': c.moodScore,
                'energyScore': c.energyScore,
                'tags': c.tagsJson,
                'notes': c.notes,
              },
            )
            .toList(growable: false),
      },
    };
  }

  /// Exports all database records as a formatted JSON string.
  Future<String> exportToJsonString({
    bool pretty = true,
    DateTime? exportedAt,
  }) async {
    final payload = await exportToMap(exportedAt: exportedAt);
    if (pretty) {
      return const JsonEncoder.withIndent('  ').convert(payload);
    }
    return jsonEncode(payload);
  }

  /// Writes a full JSON backup to [file].
  Future<void> exportToFile(
    File file, {
    bool pretty = true,
    DateTime? exportedAt,
  }) async {
    final content = await exportToJsonString(
      pretty: pretty,
      exportedAt: exportedAt,
    );
    await file.writeAsString(content, flush: true);
  }

  /// Reads and atomically restores a JSON backup from [file].
  Future<BackupImportSummary> importFromFile(File file) async {
    final rawJson = await file.readAsString();
    return importFromJsonString(rawJson);
  }

  /// Validates [rawJson] completely in memory without mutating SQLite and
  /// returns its metadata and record counts for a pre-restore confirmation
  /// dialog.
  ///
  /// Throws a [BackupFormatException] if the payload is malformed or invalid.
  BackupPreviewSummary inspectBackupJson(String rawJson) {
    return _validateAndParse(rawJson).preview;
  }

  /// Validates [rawJson] completely in memory and then replaces all local
  /// database tables inside a single atomic transaction.
  ///
  /// Accepts both `schemaVersion: 1` (upgrading missing v2 settings fields to
  /// defaults) and `schemaVersion: 2`.
  ///
  /// Throws a [BackupFormatException] before performing any database writes if
  /// the JSON syntax, `app`, `schemaVersion`, field types, enum codes, numeric
  /// bounds (including `doseMg > 0`, `drawnMl > 0` when non-null, and
  /// `reminderMinutesFromMidnight` in `0..1439` for v2), or foreign-key
  /// references are invalid.
  Future<BackupImportSummary> importFromJsonString(String rawJson) async {
    final parsed = _validateAndParse(rawJson);

    // All validation passed — execute atomic replace-all restore.
    await _db.transaction(() async {
      // Delete children before parents (`injections` references `vials`).
      await _db.delete(_db.injections).go();
      await _db.delete(_db.vials).go();
      await _db.delete(_db.labResults).go();
      await _db.delete(_db.checkIns).go();

      await _db.batch((b) {
        if (parsed.vials.isNotEmpty) {
          b.insertAll(_db.vials, parsed.vials);
        }
        if (parsed.injections.isNotEmpty) {
          b.insertAll(_db.injections, parsed.injections);
        }
        if (parsed.labResults.isNotEmpty) {
          b.insertAll(_db.labResults, parsed.labResults);
        }
        if (parsed.checkIns.isNotEmpty) {
          b.insertAll(_db.checkIns, parsed.checkIns);
        }
      });

      // Safely upsert the singleton regimen_settings row (`id = 1`).
      await _db
          .into(_db.regimenSettingsTable)
          .insertOnConflictUpdate(parsed.settings);
    });

    return BackupImportSummary(
      vialsImported: parsed.vials.length,
      injectionsImported: parsed.injections.length,
      labResultsImported: parsed.labResults.length,
      checkInsImported: parsed.checkIns.length,
    );
  }

  static _ParsedBackup _validateAndParse(String rawJson) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException catch (e) {
      throw BackupFormatException('Invalid JSON syntax: ${e.message}');
    }

    if (decoded is! Map<String, Object?>) {
      throw const BackupFormatException('Backup root must be a JSON object.');
    }

    final app = _requireString(decoded, 'app', 'root');
    if (app != appIdentifier) {
      throw BackupFormatException(
        'Unsupported backup app identifier: "$app" '
        '(expected "$appIdentifier").',
      );
    }

    final schemaVersion = _requireInt(decoded, 'schemaVersion', 'root');
    if (schemaVersion < minSupportedSchemaVersion ||
        schemaVersion > currentSchemaVersion) {
      throw BackupFormatException(
        'Unsupported backup schemaVersion: $schemaVersion '
        '(expected $minSupportedSchemaVersion..$currentSchemaVersion).',
      );
    }

    final exportedAtUtcMs = _requireTimestampMs(
      decoded,
      'exportedAtUtcMs',
      'root',
    );

    final data = _requireMap(decoded, 'data', 'root');
    final settingsMap = _requireMap(data, 'regimenSettings', 'data');
    final vialsList = _requireList(data, 'vials', 'data');
    final injectionsList = _requireList(data, 'injections', 'data');
    final labResultsList = _requireList(data, 'labResults', 'data');
    final checkInsList = _requireList(data, 'checkIns', 'data');

    // 1. Validate regimenSettings (upgrading v1 defaults cleanly).
    final parsedSettings = _parseSettings(
      settingsMap,
      schemaVersion: schemaVersion,
    );

    // 2. Validate vials and collect valid IDs for FK verification.
    final parsedVials = <VialsCompanion>[];
    final validVialIds = <int>{};
    for (var i = 0; i < vialsList.length; i++) {
      final ctx = 'data.vials[$i]';
      final item = _asMap(vialsList[i], ctx);
      final vial = _parseVial(item, ctx);
      final id = vial.id.value;
      if (!validVialIds.add(id)) {
        throw BackupFormatException('Duplicate vial id $id in $ctx.');
      }
      parsedVials.add(vial);
    }

    // 3. Validate injections (including doseMg > 0, drawnMl > 0, and vialId FK).
    final parsedInjections = <InjectionsCompanion>[];
    final seenInjectionIds = <int>{};
    for (var i = 0; i < injectionsList.length; i++) {
      final ctx = 'data.injections[$i]';
      final item = _asMap(injectionsList[i], ctx);
      final injection = _parseInjection(item, ctx, validVialIds);
      final id = injection.id.value;
      if (!seenInjectionIds.add(id)) {
        throw BackupFormatException('Duplicate injection id $id in $ctx.');
      }
      parsedInjections.add(injection);
    }

    // 4. Validate labResults.
    final parsedLabResults = <LabResultsCompanion>[];
    final seenLabIds = <int>{};
    for (var i = 0; i < labResultsList.length; i++) {
      final ctx = 'data.labResults[$i]';
      final item = _asMap(labResultsList[i], ctx);
      final lab = _parseLabResult(item, ctx);
      final id = lab.id.value;
      if (!seenLabIds.add(id)) {
        throw BackupFormatException('Duplicate labResult id $id in $ctx.');
      }
      parsedLabResults.add(lab);
    }

    // 5. Validate checkIns (unique ids and unique YYYY-MM-DD dateKeys).
    final parsedCheckIns = <CheckInsCompanion>[];
    final seenCheckInIds = <int>{};
    final seenDateKeys = <String>{};
    for (var i = 0; i < checkInsList.length; i++) {
      final ctx = 'data.checkIns[$i]';
      final item = _asMap(checkInsList[i], ctx);
      final checkIn = _parseCheckIn(item, ctx);
      final id = checkIn.id.value;
      if (!seenCheckInIds.add(id)) {
        throw BackupFormatException('Duplicate checkIn id $id in $ctx.');
      }
      final dateKey = checkIn.dateKey.value;
      if (!seenDateKeys.add(dateKey)) {
        throw BackupFormatException(
          'Duplicate checkIn dateKey "$dateKey" in $ctx.',
        );
      }
      parsedCheckIns.add(checkIn);
    }

    return _ParsedBackup(
      preview: BackupPreviewSummary(
        schemaVersion: schemaVersion,
        exportedAtUtcMs: exportedAtUtcMs,
        vialsCount: parsedVials.length,
        injectionsCount: parsedInjections.length,
        labResultsCount: parsedLabResults.length,
        checkInsCount: parsedCheckIns.length,
      ),
      settings: parsedSettings,
      vials: parsedVials,
      injections: parsedInjections,
      labResults: parsedLabResults,
      checkIns: parsedCheckIns,
    );
  }

  static RegimenSettingsTableCompanion _parseSettings(
    Map<String, Object?> map, {
    required int schemaVersion,
  }) {
    const ctx = 'data.regimenSettings';
    final unitSymbol = _requireString(map, 'displayUnit', ctx);
    final esterCode = _requireString(map, 'defaultEster', ctx);
    final defaultDoseMg = _requirePositiveDouble(map, 'defaultDoseMg', ctx);
    final intervalDays = _requirePositiveDouble(map, 'intervalDays', ctx);
    if (intervalDays < minIntervalDays || intervalDays > maxIntervalDays) {
      throw BackupFormatException(
        'Expected "intervalDays" in $ctx to be in '
        '$minIntervalDays..$maxIntervalDays, got $intervalDays.',
      );
    }
    final baselinePgMl = _requireNonNegativeDouble(map, 'baselinePgMl', ctx);
    final routeCode = _requireString(map, 'preferredRoute', ctx);
    final stealthMode = _requireBool(map, 'stealthMode', ctx);

    AppThemePreference themeMode = AppThemePreference.system;
    bool remindersEnabled = false;
    int reminderMinutesFromMidnight = 540;

    if (schemaVersion >= 2) {
      final themeCode = _requireString(map, 'themeMode', ctx);
      themeMode = _parseThemeMode(themeCode, '$ctx.themeMode');
      remindersEnabled = _requireBool(map, 'remindersEnabled', ctx);
      reminderMinutesFromMidnight = _requireInt(
        map,
        'reminderMinutesFromMidnight',
        ctx,
      );
      if (reminderMinutesFromMidnight < 0 ||
          reminderMinutesFromMidnight > 1439) {
        throw BackupFormatException(
          'Expected "reminderMinutesFromMidnight" in $ctx to be in 0..1439, '
          'got $reminderMinutesFromMidnight.',
        );
      }
    }

    return RegimenSettingsTableCompanion(
      id: const Value(AppDatabase.singletonSettingsId),
      displayUnit: Value(_parseUnit(unitSymbol, '$ctx.displayUnit')),
      defaultEster: Value(_parseEster(esterCode, '$ctx.defaultEster')),
      defaultDoseMg: Value(defaultDoseMg),
      intervalDays: Value(intervalDays),
      baselinePgMl: Value(baselinePgMl),
      preferredRoute: Value(_parseRoute(routeCode, '$ctx.preferredRoute')),
      stealthMode: Value(stealthMode),
      themeMode: Value(themeMode),
      remindersEnabled: Value(remindersEnabled),
      reminderMinutesFromMidnight: Value(reminderMinutesFromMidnight),
    );
  }

  static VialsCompanion _parseVial(Map<String, Object?> map, String ctx) {
    final id = _requirePositiveInt(map, 'id', ctx);
    final label = _requireString(map, 'label', ctx).trim();
    if (label.isEmpty) {
      throw BackupFormatException('Empty vial label in $ctx.label.');
    }
    final esterCode = _requireString(map, 'ester', ctx);
    final concentration = _requirePositiveDouble(
      map,
      'concentrationMgPerMl',
      ctx,
    );
    final totalVolume = _optionalPositiveDouble(map, 'totalVolumeMl', ctx);
    final openedAtUtcMs = _optionalTimestampMs(map, 'openedAtUtcMs', ctx);
    final isActive = _requireBool(map, 'isActive', ctx);

    return VialsCompanion(
      id: Value(id),
      label: Value(label),
      ester: Value(_parseEster(esterCode, '$ctx.ester')),
      concentrationMgPerMl: Value(concentration),
      totalVolumeMl: Value(totalVolume),
      openedAtUtcMs: Value(openedAtUtcMs),
      isActive: Value(isActive),
    );
  }

  static InjectionsCompanion _parseInjection(
    Map<String, Object?> map,
    String ctx,
    Set<int> validVialIds,
  ) {
    final id = _requirePositiveInt(map, 'id', ctx);
    final timestampUtcMs = _requireTimestampMs(map, 'timestampUtcMs', ctx);
    final esterCode = _requireString(map, 'ester', ctx);
    final doseMg = _requirePositiveDouble(map, 'doseMg', ctx);
    final drawnMl = _optionalPositiveDouble(map, 'drawnMl', ctx);
    final vialId = _optionalInt(map, 'vialId', ctx);
    if (vialId != null && !validVialIds.contains(vialId)) {
      throw BackupFormatException(
        'Dangling vialId $vialId in $ctx (not found in backup vials).',
      );
    }
    final routeCode = _requireString(map, 'route', ctx);
    final siteCode = _optionalString(map, 'injectionSite', ctx);
    final notes = _optionalString(map, 'notes', ctx) ?? '';
    final createdAtUtcMs = _requireTimestampMs(map, 'createdAtUtcMs', ctx);

    return InjectionsCompanion(
      id: Value(id),
      timestampUtcMs: Value(timestampUtcMs),
      ester: Value(_parseEster(esterCode, '$ctx.ester')),
      doseMg: Value(doseMg),
      drawnMl: Value(drawnMl),
      vialId: Value(vialId),
      route: Value(_parseRoute(routeCode, '$ctx.route')),
      injectionSite: Value(
        siteCode == null ? null : _parseSite(siteCode, '$ctx.injectionSite'),
      ),
      notes: Value(notes),
      createdAtUtcMs: Value(createdAtUtcMs),
    );
  }

  static LabResultsCompanion _parseLabResult(
    Map<String, Object?> map,
    String ctx,
  ) {
    final id = _requirePositiveInt(map, 'id', ctx);
    final drawnAtUtcMs = _requireTimestampMs(map, 'drawnAtUtcMs', ctx);
    final estradiolPgMl = _requireNonNegativeDouble(map, 'estradiolPgMl', ctx);
    final testosteroneNgDl = _optionalNonNegativeDouble(
      map,
      'testosteroneNgDl',
      ctx,
    );
    final isTroughDraw = _requireBool(map, 'isTroughDraw', ctx);
    final notes = _optionalString(map, 'notes', ctx) ?? '';

    return LabResultsCompanion(
      id: Value(id),
      drawnAtUtcMs: Value(drawnAtUtcMs),
      estradiolPgMl: Value(estradiolPgMl),
      testosteroneNgDl: Value(testosteroneNgDl),
      isTroughDraw: Value(isTroughDraw),
      notes: Value(notes),
    );
  }

  static CheckInsCompanion _parseCheckIn(Map<String, Object?> map, String ctx) {
    final id = _requirePositiveInt(map, 'id', ctx);
    final dateKey = _requireString(map, 'dateKey', ctx);
    if (!isValidCalendarDateKey(dateKey)) {
      throw BackupFormatException(
        'Invalid dateKey "$dateKey" in $ctx.dateKey (expected YYYY-MM-DD).',
      );
    }
    final moodScore = _optionalScore(map, 'moodScore', ctx);
    final energyScore = _optionalScore(map, 'energyScore', ctx);

    final rawTags = map['tags'];
    if (rawTags is! List<Object?>) {
      throw BackupFormatException('Expected string array at $ctx.tags.');
    }
    final tags = <String>[];
    for (var j = 0; j < rawTags.length; j++) {
      final tag = rawTags[j];
      if (tag is! String) {
        throw BackupFormatException('Non-string tag at $ctx.tags[$j].');
      }
      tags.add(tag);
    }

    final notes = _optionalString(map, 'notes', ctx) ?? '';

    return CheckInsCompanion(
      id: Value(id),
      dateKey: Value(dateKey),
      moodScore: Value(moodScore),
      energyScore: Value(energyScore),
      tagsJson: Value(List<String>.unmodifiable(tags)),
      notes: Value(notes),
    );
  }

  static Map<String, Object?> _asMap(Object? raw, String ctx) {
    if (raw is! Map<String, Object?>) {
      throw BackupFormatException('Expected JSON object at $ctx.');
    }
    return raw;
  }

  static Map<String, Object?> _requireMap(
    Map<String, Object?> parent,
    String key,
    String ctx,
  ) {
    if (!parent.containsKey(key) || parent[key] is! Map<String, Object?>) {
      throw BackupFormatException('Missing or invalid object "$key" in $ctx.');
    }
    return parent[key]! as Map<String, Object?>;
  }

  static List<Object?> _requireList(
    Map<String, Object?> parent,
    String key,
    String ctx,
  ) {
    if (!parent.containsKey(key) || parent[key] is! List<Object?>) {
      throw BackupFormatException('Missing or invalid list "$key" in $ctx.');
    }
    return parent[key]! as List<Object?>;
  }

  static String _requireString(
    Map<String, Object?> map,
    String key,
    String ctx,
  ) {
    final val = map[key];
    if (val is! String) {
      throw BackupFormatException('Missing or invalid string "$key" in $ctx.');
    }
    return val;
  }

  static String? _optionalString(
    Map<String, Object?> map,
    String key,
    String ctx,
  ) {
    final val = map[key];
    if (val == null) return null;
    if (val is! String) {
      throw BackupFormatException(
        'Expected string or null for "$key" in $ctx.',
      );
    }
    return val;
  }

  static int _requireInt(Map<String, Object?> map, String key, String ctx) {
    final val = map[key];
    if (val is! int) {
      throw BackupFormatException('Missing or invalid integer "$key" in $ctx.');
    }
    return val;
  }

  static int _requirePositiveInt(
    Map<String, Object?> map,
    String key,
    String ctx,
  ) {
    final val = _requireInt(map, key, ctx);
    if (val <= 0) {
      throw BackupFormatException(
        'Expected strictly positive integer for "$key" in $ctx, got $val.',
      );
    }
    return val;
  }

  static int? _optionalInt(Map<String, Object?> map, String key, String ctx) {
    final val = map[key];
    if (val == null) return null;
    if (val is! int) {
      throw BackupFormatException(
        'Expected integer or null for "$key" in $ctx.',
      );
    }
    return val;
  }

  static int _requireTimestampMs(
    Map<String, Object?> map,
    String key,
    String ctx,
  ) {
    final val = _requireInt(map, key, ctx);
    if (val < minDateTimeUtcMs || val > maxDateTimeUtcMs) {
      throw BackupFormatException(
        'Timestamp "$key" in $ctx must be within '
        '$minDateTimeUtcMs..$maxDateTimeUtcMs, got $val.',
      );
    }
    return val;
  }

  static int? _optionalTimestampMs(
    Map<String, Object?> map,
    String key,
    String ctx,
  ) {
    final val = _optionalInt(map, key, ctx);
    if (val != null && (val < minDateTimeUtcMs || val > maxDateTimeUtcMs)) {
      throw BackupFormatException(
        'Timestamp "$key" in $ctx must be within '
        '$minDateTimeUtcMs..$maxDateTimeUtcMs, got $val.',
      );
    }
    return val;
  }

  static int? _optionalScore(Map<String, Object?> map, String key, String ctx) {
    final val = _optionalInt(map, key, ctx);
    if (val != null && (val < 1 || val > 5)) {
      throw BackupFormatException(
        'Score "$key" in $ctx must be between 1 and 5, got $val.',
      );
    }
    return val;
  }

  static double _requirePositiveDouble(
    Map<String, Object?> map,
    String key,
    String ctx,
  ) {
    final val = map[key];
    if (val is! num) {
      throw BackupFormatException('Missing or invalid number "$key" in $ctx.');
    }
    final d = val.toDouble();
    if (!d.isFinite || d <= 0.0) {
      throw BackupFormatException(
        'Expected strictly positive number for "$key" in $ctx, got $val.',
      );
    }
    return d;
  }

  static double? _optionalPositiveDouble(
    Map<String, Object?> map,
    String key,
    String ctx,
  ) {
    final val = map[key];
    if (val == null) return null;
    if (val is! num) {
      throw BackupFormatException(
        'Expected number or null for "$key" in $ctx.',
      );
    }
    final d = val.toDouble();
    if (!d.isFinite || d <= 0.0) {
      throw BackupFormatException(
        'Expected strictly positive number for "$key" in $ctx, got $val.',
      );
    }
    return d;
  }

  static double _requireNonNegativeDouble(
    Map<String, Object?> map,
    String key,
    String ctx,
  ) {
    final val = map[key];
    if (val is! num) {
      throw BackupFormatException('Missing or invalid number "$key" in $ctx.');
    }
    final d = val.toDouble();
    if (!d.isFinite || d < 0.0) {
      throw BackupFormatException(
        'Expected non-negative number for "$key" in $ctx, got $val.',
      );
    }
    return d;
  }

  static double? _optionalNonNegativeDouble(
    Map<String, Object?> map,
    String key,
    String ctx,
  ) {
    final val = map[key];
    if (val == null) return null;
    if (val is! num) {
      throw BackupFormatException(
        'Expected number or null for "$key" in $ctx.',
      );
    }
    final d = val.toDouble();
    if (!d.isFinite || d < 0.0) {
      throw BackupFormatException(
        'Expected non-negative number for "$key" in $ctx, got $val.',
      );
    }
    return d;
  }

  static bool _requireBool(Map<String, Object?> map, String key, String ctx) {
    final val = map[key];
    if (val is! bool) {
      throw BackupFormatException('Missing or invalid boolean "$key" in $ctx.');
    }
    return val;
  }

  static EstradiolEster _parseEster(String code, String ctx) {
    try {
      return estradiolEsterFromCode(code);
    } on ArgumentError {
      throw BackupFormatException('Unknown EstradiolEster "$code" at $ctx.');
    }
  }

  static AdministrationRoute _parseRoute(String code, String ctx) {
    try {
      return AdministrationRoute.fromCode(code);
    } on ArgumentError {
      throw BackupFormatException(
        'Unknown AdministrationRoute "$code" at $ctx.',
      );
    }
  }

  static InjectionSite _parseSite(String code, String ctx) {
    try {
      return InjectionSite.fromCode(code);
    } on ArgumentError {
      throw BackupFormatException('Unknown InjectionSite "$code" at $ctx.');
    }
  }

  static ConcentrationUnit _parseUnit(String symbol, String ctx) {
    try {
      return concentrationUnitFromSymbol(symbol);
    } on ArgumentError {
      throw BackupFormatException(
        'Unknown ConcentrationUnit "$symbol" at $ctx.',
      );
    }
  }

  static AppThemePreference _parseThemeMode(String code, String ctx) {
    try {
      return AppThemePreference.fromCode(code);
    } on ArgumentError {
      throw BackupFormatException(
        'Unknown AppThemePreference "$code" at $ctx.',
      );
    }
  }
}
