// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';

/// Card managing theme mode (`System / Light / Dark`), concentration display
/// unit (`pg/mL` / `pmol/L`), and discreet `Stealth Mode` toggle.
class AppearancePrivacyCard extends StatelessWidget {
  /// Creates an [AppearancePrivacyCard].
  const AppearancePrivacyCard({
    super.key,
    required this.settings,
    required this.copy,
  });

  /// Active singleton regimen settings.
  final RegimenSettings settings;

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Appearance & Privacy',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Theme',
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ValueListenableBuilder<ThemeMode>(
                valueListenable: deps.themeModeNotifier,
                builder: (context, currentMode, _) {
                  return SegmentedButton<ThemeMode>(
                    key: const Key('theme_mode_segmented'),
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_rounded),
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_rounded),
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_rounded),
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {currentMode},
                    onSelectionChanged: (sel) {
                      final next = sel.first;
                      deps.themeModeNotifier.value = next;
                      deps.settingsRepository.updateSettings(
                        themeMode: preferenceFromThemeMode(next),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Text(
              copy.displayScaleLabel,
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ConcentrationUnit>(
                key: const Key('display_unit_segmented'),
                segments: [
                  ButtonSegment(
                    value: ConcentrationUnit.pgMl,
                    label: Text(
                      copy.displayUnitOptionLabel(ConcentrationUnit.pgMl),
                    ),
                  ),
                  ButtonSegment(
                    value: ConcentrationUnit.pmolL,
                    label: Text(
                      copy.displayUnitOptionLabel(ConcentrationUnit.pmolL),
                    ),
                  ),
                ],
                selected: {settings.displayUnit},
                onSelectionChanged: (sel) {
                  deps.settingsRepository.updateSettings(
                    displayUnit: sel.first,
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              key: const Key('stealth_mode_switch'),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Stealth Mode',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Use discreet neutral labels in headers and cards.',
              ),
              value: settings.stealthMode,
              onChanged: (enabled) {
                deps.settingsRepository.updateSettings(stealthMode: enabled);
              },
            ),
          ],
        ),
      ),
    );
  }
}
