// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';

/// Calm, soft-tinted Material 3 light and dark themes for Pinpoint.
///
/// Deliberately avoids harsh `#FFFFFF` or `#000000` backgrounds in favor of
/// gentle lavender-slate surfaces and applies tabular numeral helpers for
/// jitter-free hormone readings and countdowns.
final class AppTheme {
  const AppTheme._();

  /// Builds the soft-tinted Material 3 light theme.
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF665394),
      onPrimary: Color(0xFFFDFBFF),
      primaryContainer: Color(0xFFE7DCFC),
      onPrimaryContainer: Color(0xFF221249),
      secondary: Color(0xFFB46483),
      onSecondary: Color(0xFFFFF8FA),
      secondaryContainer: Color(0xFFF8DCE7),
      onSecondaryContainer: Color(0xFF3E1325),
      tertiary: Color(0xFF47759D),
      onTertiary: Color(0xFFF9FCFF),
      tertiaryContainer: Color(0xFFD5E7F8),
      onTertiaryContainer: Color(0xFF0B253C),
      error: Color(0xFFB33A4A),
      onError: Color(0xFFFFF8F8),
      errorContainer: Color(0xFFFADADD),
      onErrorContainer: Color(0xFF410A12),
      surface: Color(0xFFF3F1F8),
      onSurface: Color(0xFF1F1C2A),
      onSurfaceVariant: Color(0xFF5D5870),
      outline: Color(0xFF8C86A0),
      outlineVariant: Color(0xFFDDD7EA),
      shadow: Color(0x141A1528),
      scrim: Color(0x5213101D),
      inverseSurface: Color(0xFF2E2B3B),
      onInverseSurface: Color(0xFFF4F1FA),
      inversePrimary: Color(0xFFCCBDFE),
      surfaceContainerLowest: Color(0xFFF8F6FC),
      surfaceContainerLow: Color(0xFFFAF8FE),
      surfaceContainer: Color(0xFFEDE9F5),
      surfaceContainerHigh: Color(0xFFE4DFEF),
      surfaceContainerHighest: Color(0xFFDBD5E8),
    );

    return _buildTheme(scheme);
  }

  /// Builds the soft-tinted Material 3 dark theme (twilight slate, no `#000000`
  /// glare).
  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFFC8B8F8),
      onPrimary: Color(0xFF2E1E5C),
      primaryContainer: Color(0xFF493978),
      onPrimaryContainer: Color(0xFFEAE1FF),
      secondary: Color(0xFFEF9FBC),
      onSecondary: Color(0xFF4A1A2E),
      secondaryContainer: Color(0xFF662E44),
      onSecondaryContainer: Color(0xFFFFD9E5),
      tertiary: Color(0xFF93C4EC),
      onTertiary: Color(0xFF103452),
      tertiaryContainer: Color(0xFF284B6B),
      onTertiaryContainer: Color(0xFFD5E7F9),
      error: Color(0xFFF29CA6),
      onError: Color(0xFF56131D),
      errorContainer: Color(0xFF782430),
      onErrorContainer: Color(0xFFFFDADF),
      surface: Color(0xFF13121A),
      onSurface: Color(0xFFEEEBF6),
      onSurfaceVariant: Color(0xFFA7A2BC),
      outline: Color(0xFF76708B),
      outlineVariant: Color(0xFF312E42),
      shadow: Color(0x3305040A),
      scrim: Color(0x7305040A),
      inverseSurface: Color(0xFFE6E2F0),
      onInverseSurface: Color(0xFF23202E),
      inversePrimary: Color(0xFF665394),
      surfaceContainerLowest: Color(0xFF0F0E15),
      surfaceContainerLow: Color(0xFF1B1924),
      surfaceContainer: Color(0xFF221F2D),
      surfaceContainerHigh: Color(0xFF2B2838),
      surfaceContainerHighest: Color(0xFF353144),
    );

    return _buildTheme(scheme);
  }

  /// Applies [FontFeature.tabularFigures] to [style] so live hormone metrics,
  /// countdowns, and syringe unit conversions never shift horizontally.
  static TextStyle tabular(TextStyle? style) {
    final base = style ?? const TextStyle();
    return base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  }

  static ThemeData _buildTheme(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        height: 70,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            if (states.contains(WidgetState.selected)) {
              return scheme.surface.withValues(alpha: 0.7);
            }
            return scheme.onSurface.withValues(alpha: 0.38);
          }
          if (states.contains(WidgetState.selected)) {
            return scheme.onPrimary;
          }
          return scheme.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return scheme.surfaceContainerHighest.withValues(alpha: 0.5);
          }
          if (states.contains(WidgetState.selected)) {
            return scheme.primary;
          }
          return scheme.surfaceContainerHighest;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return scheme.outlineVariant;
        }),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        hourMinuteColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primaryContainer
              : scheme.surfaceContainerHighest,
        ),
        hourMinuteTextColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.onPrimaryContainer
              : scheme.onSurface,
        ),
        dayPeriodColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.secondaryContainer
              : Colors.transparent,
        ),
        dayPeriodTextColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.onSecondaryContainer
              : scheme.onSurfaceVariant,
        ),
        dayPeriodBorderSide: BorderSide(color: scheme.outline),
        dialBackgroundColor: scheme.surfaceContainerHighest,
        dialHandColor: scheme.primary,
        dialTextColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.onSurface,
        ),
        entryModeIconColor: scheme.onSurfaceVariant,
      ),
    );
  }
}
