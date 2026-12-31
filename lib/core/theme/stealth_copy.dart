import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/pk_projection.dart';

/// Resolves user-facing titles and terminology according to whether
/// `regimen_settings.stealthMode` is enabled.
///
/// When [stealthMode] is `true`, hormone- and injection-specific headings are
/// replaced with neutral wellness labels suitable for glances in public.
class StealthCopy {
  /// Creates a [StealthCopy] helper for [stealthMode].
  const StealthCopy({required this.stealthMode});

  /// Whether discreet stealth labels are active.
  final bool stealthMode;

  /// Subtitle displayed under the Pinpoint header.
  String get appSubtitle =>
      stealthMode ? 'Personal Rhythm & Schedule' : 'Local-First HRT Tracker';

  /// Navigation label for the Dashboard tab.
  String get dashboardTab => stealthMode ? 'Overview' : 'Dashboard';

  /// Navigation label for the History tab.
  String get historyTab => stealthMode ? 'Entries' : 'History';

  /// Navigation label for the Regimen tab.
  String get regimenTab => stealthMode ? 'Schedule' : 'Regimen';

  /// Primary FloatingActionButton label.
  String get logActionLabel => stealthMode ? 'Log Entry' : 'Log Shot';

  /// Title for the modal logging bottom sheet.
  String logSheetTitle({required bool isEditing}) {
    if (stealthMode) {
      return isEditing ? 'Edit Entry' : 'Log Entry';
    }
    return isEditing ? 'Edit Shot' : 'Log Shot';
  }

  /// Heading on the hero concentration card.
  String get heroLevelTitle =>
      stealthMode ? 'Current Index' : 'Estimated Estradiol (E2)';

  /// Label for the next scheduled shot countdown.
  String get nextShotLabel => stealthMode ? 'Next Check-In' : 'Next Shot';

  /// Label for the most recently used anatomical site.
  String get lastSiteLabel => stealthMode ? 'Last Zone' : 'Last Site';

  /// Heading on the interactive curve card.
  String get chartCardTitle =>
      stealthMode ? 'Projected Trend' : 'Estimated Serum Curve';

  /// Banner label when displaying a steady-state regimen preview before any
  /// shots are logged.
  String get steadyStatePreviewBadge => stealthMode
      ? 'Schedule Preview — log an entry to track personal history'
      : 'Steady-State Preview — log your first shot to track your curve';

  /// Informational PK disclaimer beneath the chart.
  String get chartDisclaimer => stealthMode
      ? 'Population-average model estimate for personal tracking only.'
      : 'Population-average 3-compartment PK estimate — informational only, not medical advice or a substitute for blood tests.';

  /// Heading on the active vial inventory card.
  String get activeVialTitle => stealthMode ? 'Active Supply' : 'Active Vial';

  /// Formats an [EstradiolEster] name respecting [stealthMode].
  String esterLabel(EstradiolEster ester) => stealthMode
      ? ester.shortName
      : '${ester.shortName} · ${ester.displayName}';

  /// Compact badge label for [EstradiolEster].
  String esterShortLabel(EstradiolEster ester) => ester.shortName;

  /// Human-readable label for a [PkTrend].
  String trendLabel(PkTrend trend) {
    return switch (trend) {
      PkTrend.rising => 'Rising',
      PkTrend.peaking => 'Near peak',
      PkTrend.tapering => 'Tapering',
      PkTrend.baseline => 'Baseline',
    };
  }
}
