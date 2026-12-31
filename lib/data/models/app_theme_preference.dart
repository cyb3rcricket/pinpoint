// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

/// Persisted appearance mode preference stored in `regimen_settings`.
enum AppThemePreference {
  /// Follow the operating system light/dark setting.
  system(code: 'system', displayName: 'System'),

  /// Always use the calm light theme.
  light(code: 'light', displayName: 'Light'),

  /// Always use the twilight dark theme.
  dark(code: 'dark', displayName: 'Dark');

  const AppThemePreference({required this.code, required this.displayName});

  /// Stable serialized identifier stored in SQLite and JSON backups.
  final String code;

  /// Human-readable label for selectors.
  final String displayName;

  /// Resolves an [AppThemePreference] from its serialized [code].
  ///
  /// Throws an [ArgumentError] if [code] is unrecognized.
  static AppThemePreference fromCode(String code) {
    final match = tryFromCode(code);
    if (match == null) {
      throw ArgumentError.value(
        code,
        'code',
        'Unknown AppThemePreference code.',
      );
    }
    return match;
  }

  /// Resolves an [AppThemePreference] from [code], or returns `null` if
  /// unrecognized.
  static AppThemePreference? tryFromCode(String? code) {
    if (code == null) return null;
    for (final mode in AppThemePreference.values) {
      if (mode.code == code) return mode;
    }
    return null;
  }
}
