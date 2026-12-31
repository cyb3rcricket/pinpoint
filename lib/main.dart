import 'package:flutter/material.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/features/shell/pinpoint_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = AppDependencies.fromDatabase(AppDatabase());
  runApp(PinpointApp(dependencies: dependencies));
}

/// Root Material 3 application widget for Pinpoint.
class PinpointApp extends StatelessWidget {
  /// Creates the root [PinpointApp] powered by [dependencies].
  const PinpointApp({super.key, required this.dependencies});

  /// Application repositories, theme notifier, and clock.
  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: dependencies,
      child: ValueListenableBuilder<ThemeMode>(
        valueListenable: dependencies.themeModeNotifier,
        builder: (context, themeMode, _) {
          return MaterialApp(
            title: 'Pinpoint',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            home: const PinpointShell(),
          );
        },
      ),
    );
  }
}
