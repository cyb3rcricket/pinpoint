// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/notifications/reminder_service.dart';
import 'package:pinpoint/core/security/app_lock_service.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/export/backup_service.dart';
import 'package:pinpoint/data/models/app_theme_preference.dart';
import 'package:pinpoint/data/repositories/check_in_repository.dart';
import 'package:pinpoint/data/repositories/injection_repository.dart';
import 'package:pinpoint/data/repositories/lab_result_repository.dart';
import 'package:pinpoint/data/repositories/settings_repository.dart';
import 'package:pinpoint/data/repositories/vial_repository.dart';

/// Maps persisted [AppThemePreference] values to Flutter [ThemeMode].
ThemeMode themeModeFromPreference(AppThemePreference preference) {
  return switch (preference) {
    AppThemePreference.system => ThemeMode.system,
    AppThemePreference.light => ThemeMode.light,
    AppThemePreference.dark => ThemeMode.dark,
  };
}

/// Maps Flutter [ThemeMode] values to persisted [AppThemePreference].
AppThemePreference preferenceFromThemeMode(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.system => AppThemePreference.system,
    ThemeMode.light => AppThemePreference.light,
    ThemeMode.dark => AppThemePreference.dark,
  };
}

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
    required this.reminderService,
    required this.reminderCoordinator,
    required this.appLockService,
    Clock? clock,
  }) : clock = clock ?? DateTime.now;

  /// Constructs all repositories and local services around [database].
  factory AppDependencies.fromDatabase(
    AppDatabase database, {
    Clock? clock,
    ThemeMode initialThemeMode = ThemeMode.system,
    ReminderService? reminderService,
    AppLockService? appLockService,
  }) {
    final effectiveClock = clock ?? DateTime.now;
    final injectionRepository = InjectionRepository(database);
    final vialRepository = VialRepository(database);
    final labResultRepository = LabResultRepository(database);
    final checkInRepository = CheckInRepository(database);
    final settingsRepository = SettingsRepository(database);
    final backupService = BackupService(database);
    final effectiveReminderService = reminderService ?? ReminderService();
    final effectiveAppLockService = appLockService ?? AppLockService();
    final coordinator = ReminderSyncCoordinator(
      reminderService: effectiveReminderService,
      settingsRepository: settingsRepository,
      injectionRepository: injectionRepository,
      clock: effectiveClock,
    );

    return AppDependencies(
      database: database,
      injectionRepository: injectionRepository,
      vialRepository: vialRepository,
      labResultRepository: labResultRepository,
      checkInRepository: checkInRepository,
      settingsRepository: settingsRepository,
      backupService: backupService,
      themeModeNotifier: ValueNotifier<ThemeMode>(initialThemeMode),
      reminderService: effectiveReminderService,
      reminderCoordinator: coordinator,
      appLockService: effectiveAppLockService,
      clock: effectiveClock,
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

  /// Reactive mirror of persisted `regimen_settings.themeMode`.
  final ValueNotifier<ThemeMode> themeModeNotifier;

  /// Offline local shot reminder service.
  final ReminderService reminderService;

  /// Stream coordinator keeping the pending notification synced with DB edits.
  final ReminderSyncCoordinator reminderCoordinator;

  /// Device-local biometric/passcode app lock service.
  final AppLockService appLockService;

  /// Injectable time source (`DateTime.now` in production, fixed in tests).
  final Clock clock;

  bool _disposed = false;

  /// Releases notifier resources, stops reminder sync, and closes [database].
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await reminderCoordinator.dispose();
    appLockService.dispose();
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
