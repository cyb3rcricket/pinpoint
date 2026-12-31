// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/security/app_lock_gate.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/features/shell/pinpoint_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = AppDependencies.fromDatabase(AppDatabase());
  runApp(PinpointApp(dependencies: dependencies));
}

/// Root Material 3 application widget for Pinpoint.
class PinpointApp extends StatefulWidget {
  /// Creates the root [PinpointApp] powered by [dependencies].
  const PinpointApp({super.key, required this.dependencies});

  /// Application repositories, services, theme notifier, and clock.
  final AppDependencies dependencies;

  @override
  State<PinpointApp> createState() => _PinpointAppState();
}

class _PinpointAppState extends State<PinpointApp> {
  StreamSubscription<RegimenSettings>? _settingsSub;

  @override
  void initState() {
    super.initState();
    widget.dependencies.reminderCoordinator.start();
    _settingsSub = widget.dependencies.settingsRepository
        .watchSettings()
        .listen((settings) {
          final mode = themeModeFromPreference(settings.themeMode);
          if (widget.dependencies.themeModeNotifier.value != mode) {
            widget.dependencies.themeModeNotifier.value = mode;
          }
        });
  }

  @override
  void dispose() {
    _settingsSub?.cancel();
    widget.dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: widget.dependencies,
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: widget.dependencies.themeModeNotifier,
        builder: (context, themeMode, _) {
          return MaterialApp(
            title: 'Pinpoint',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            home: AppLockGate(
              lockService: widget.dependencies.appLockService,
              child: const PinpointShell(),
            ),
          );
        },
      ),
    );
  }
}
