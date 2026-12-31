// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/export/backup_service.dart';
import 'package:pinpoint/data/repositories/check_in_repository.dart';
import 'package:pinpoint/data/repositories/injection_repository.dart';
import 'package:pinpoint/data/repositories/lab_result_repository.dart';
import 'package:pinpoint/data/repositories/settings_repository.dart';
import 'package:pinpoint/data/repositories/vial_repository.dart';

/// Signature for retrieving the current wall-clock [DateTime].
typedef Clock = DateTime Function();

/// Application-wide dependency container holding repositories, UI-scoped theme
/// mode state, and an injectable [clock].
class AppDependencies {
  /// Creates an [AppDependencies] bundle.
  AppDependencies({
    required this.database,
    required this.injectionRepository,
    required this.vialRepository,
    required this.labResultRepository,
    required this.checkInRepository,
    required this.settingsRepository,
    required this.backupService,
    required this.themeModeNotifier,
    Clock? clock,
  }) : clock = clock ?? DateTime.now;

  /// Constructs all repositories around [database].
  factory AppDependencies.fromDatabase(
    AppDatabase database, {
    Clock? clock,
    ThemeMode initialThemeMode = ThemeMode.system,
  }) {
    return AppDependencies(
      database: database,
      injectionRepository: InjectionRepository(database),
      vialRepository: VialRepository(database),
      labResultRepository: LabResultRepository(database),
      checkInRepository: CheckInRepository(database),
      settingsRepository: SettingsRepository(database),
      backupService: BackupService(database),
      themeModeNotifier: ValueNotifier<ThemeMode>(initialThemeMode),
      clock: clock,
    );
  }

  /// Underlying local SQLite database.
  final AppDatabase database;

  /// Injection log and PK bridge repository.
  final InjectionRepository injectionRepository;

  /// Multi-dose vial inventory repository.
  final VialRepository vialRepository;

  /// Blood lab result repository.
  final LabResultRepository labResultRepository;

  /// Daily mood/energy check-in repository.
  final CheckInRepository checkInRepository;

  /// Singleton regimen and privacy settings repository.
  final SettingsRepository settingsRepository;

  /// Versioned JSON backup export/import service.
  final BackupService backupService;

  /// Lightweight UI-scoped theme mode notifier (`System`, `Light`, `Dark`).
  final ValueNotifier<ThemeMode> themeModeNotifier;

  /// Injectable time source (`DateTime.now` in production, fixed in tests).
  final Clock clock;

  bool _disposed = false;

  /// Releases notifier resources and closes [database].
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    themeModeNotifier.dispose();
    await database.close();
  }
}

/// Lightweight [InheritedWidget] exposing [AppDependencies] down the widget
/// tree without external DI packages.
class AppScope extends InheritedWidget {
  /// Creates an [AppScope] providing [dependencies] to [child].
  const AppScope({super.key, required this.dependencies, required super.child});

  /// Application repositories, theme notifier, and clock.
  final AppDependencies dependencies;

  /// Retrieves the nearest [AppDependencies] from [context].
  static AppDependencies of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    if (scope == null) {
      throw StateError('No AppScope found in widget tree.');
    }
    return scope.dependencies;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      !identical(dependencies, oldWidget.dependencies);
}
