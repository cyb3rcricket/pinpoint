// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/pk_projection.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/data/models/injection_site.dart';

/// Resolves user-facing titles and terminology according to whether
/// `regimen_settings.stealthMode` is enabled.
///
/// When [stealthMode] is `true`, hormone- and injection-specific headings,
/// units, routes, and anatomical zones are replaced with neutral wellness
/// labels suitable for glances in public.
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

  /// Navigation label for the Labs tab.
  String get labsTab => stealthMode ? 'Metrics' : 'Labs';

  /// Navigation label for the History tab.
  String get historyTab => stealthMode ? 'Entries' : 'History';

  /// Navigation label for the Regimen tab.
  String get regimenTab => stealthMode ? 'Schedule' : 'Regimen';

  /// Primary FloatingActionButton label.
  String get logActionLabel => stealthMode ? 'Log Entry' : 'Log Shot';

  /// Contextual FloatingActionButton label when on the Labs tab.
  String get logLabActionLabel => stealthMode ? 'Log Metric' : 'Log Lab';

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
  String get nextShotLabel => stealthMode ? 'Next Entry' : 'Next Shot';

  /// Empty-history headline for the countdown card.
  String get noShotsHeadline => stealthMode ? 'Preview active' : 'No shots yet';

  /// Empty-history subtitle for the countdown card.
  String get noShotsSubtitle =>
      stealthMode ? 'Tap + to start' : 'Tap + Log Shot below';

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

  /// Heading on the vials/supplies section in Regimen.
  String get suppliesSectionTitle => stealthMode ? 'Supplies' : 'Vials';

  /// Empty-state prompt for the supplies/vials section.
  String get emptySuppliesMessage => stealthMode
      ? 'No supplies tracked yet.'
      : 'No vials added yet. Add a vial to track remaining mL and auto-fill draw volumes.';

  /// Label for the "no vial / custom concentration" dropdown option.
  String get noSupplyOptionLabel => stealthMode
      ? 'No supply / Custom ratio'
      : 'No vial / Custom concentration';

  /// Hint text for the supply/vial label field.
  String get supplyLabelHint =>
      stealthMode ? 'e.g., Supply Batch #1' : 'e.g., EEn 40 mg/mL #1';

  /// Validation error when supply/vial label is blank.
  String get supplyLabelRequiredError => stealthMode
      ? 'Please enter a label for this supply.'
      : 'Please enter a label for this vial.';

  /// Confirmation dialog body when deleting a supply/vial.
  String get deleteSupplyBody => stealthMode
      ? 'Deleting a supply removes it from inventory while preserving all '
            'past logged entries and your projected trend.'
      : 'Deleting a vial removes it from inventory while preserving all '
            'past logged doses and your historical hormone curve.';

  /// Confirmation button label when deleting a supply/vial.
  String get deleteSupplyConfirmLabel =>
      stealthMode ? 'Delete Supply' : 'Delete Vial';

  /// Section label for formulation/ester dropdowns.
  String get esterFieldLabel => stealthMode ? 'Formulation' : 'Ester';

  /// Section label for default formulation/ester dropdown in Regimen.
  String get defaultEsterFieldLabel =>
      stealthMode ? 'Default Formulation' : 'Default Ester';

  /// Section title for target regimen card.
  String get targetRegimenTitle =>
      stealthMode ? 'Schedule Defaults' : 'Target Regimen';

  /// Display unit label in Appearance & Privacy.
  String get displayScaleLabel =>
      stealthMode ? 'Display Scale' : 'Hormone Display Unit';

  /// Dose field label.
  String get doseLabel => stealthMode ? 'Amount' : 'Dose';

  /// Default dose field label in Regimen.
  String get defaultDoseLabel =>
      stealthMode ? 'Default Amount' : 'Default Dose';

  /// Dose unit suffix (`amt` vs `mg`).
  String get doseUnitSuffix => stealthMode ? 'amt' : 'mg';

  /// Volume field label.
  String get volumeLabel => stealthMode ? 'Measure' : 'Volume';

  /// Total volume field label in the supply/vial dialog.
  String get totalVolumeLabel => stealthMode ? 'Total Capacity' : 'Total Vol';

  /// Volume unit suffix (`vol` vs `mL`).
  String get volumeUnitSuffix => stealthMode ? 'vol' : 'mL';

  /// Syringe U-100 field label.
  String get u100Label => stealthMode ? 'Scale' : 'U-100';

  /// Syringe U-100 suffix (`s` vs `u`).
  String get u100UnitSuffix => stealthMode ? 's' : 'u';

  /// Concentration/strength field label.
  String get strengthLabel => stealthMode ? 'Ratio' : 'Strength';

  /// Concentration/strength suffix (`ratio` vs `mg/mL`).
  String get strengthUnitSuffix => stealthMode ? 'ratio' : 'mg/mL';

  /// Baseline field label in Regimen.
  String get baselineFieldLabel =>
      stealthMode ? 'Baseline Offset' : 'Endogenous Baseline';

  /// Display concentration unit symbol (`idx` vs `pg/mL` / `pmol/L`).
  String concentrationUnitSymbol(ConcentrationUnit unit) =>
      stealthMode ? 'idx' : unit.symbol;

  /// Label for the unit selector segments in Appearance & Privacy.
  String displayUnitOptionLabel(ConcentrationUnit unit) {
    if (!stealthMode) return unit.symbol;
    return switch (unit) {
      ConcentrationUnit.pgMl => 'Standard',
      ConcentrationUnit.pmolL => 'SI',
    };
  }

  /// Route section label.
  String get routeLabel => stealthMode ? 'Mode' : 'Route';

  /// Preferred route label in Regimen.
  String get preferredRouteLabel =>
      stealthMode ? 'Preferred Mode' : 'Preferred Route';

  /// Administration route label (`Type A`/`Type B` vs `SubQ`/`IM`).
  String routeShortLabel(AdministrationRoute route) {
    if (!stealthMode) return route.shortName;
    return switch (route) {
      AdministrationRoute.subq => 'Type A',
      AdministrationRoute.im => 'Type B',
    };
  }

  /// Anatomical zone section heading.
  String get siteSectionLabel =>
      stealthMode ? 'Rotation Zone' : 'Injection Site';

  /// History empty-state headline.
  String get emptyHistoryTitle =>
      stealthMode ? 'No entries recorded yet' : 'No shots logged yet';

  /// History empty-state body.
  String get emptyHistoryBody => stealthMode
      ? 'Log your first entry to build your timeline.'
      : 'Log a shot to build your personal estradiol history.';

  /// History delete dialog title.
  String get deleteShotTitle =>
      stealthMode ? 'Delete entry?' : 'Delete logged shot?';

  /// History delete dialog body.
  String deleteShotBody(String formattedDose, String formattedDate) =>
      stealthMode
      ? 'Remove $formattedDose ($formattedDate)? This immediately updates your trend.'
      : 'Remove $formattedDose ($formattedDate)? This immediately updates your curve.';

  /// Dose validation error in LogShotSheet.
  String get invalidDoseError => stealthMode
      ? 'Please enter a valid amount greater than 0.'
      : 'Please enter a valid dose greater than 0 mg.';

  /// Volume validation error in LogShotSheet.
  String get invalidVolumeError => stealthMode
      ? 'Measure must be greater than 0 (or left blank).'
      : 'Drawn volume must be greater than 0 mL (or left blank).';

  /// Regimen dose/interval validation error.
  String get invalidRegimenDoseOrIntervalError => stealthMode
      ? 'Amount and interval must both be greater than 0.'
      : 'Dose and interval must both be greater than 0.';

  /// Regimen defaults saved snackbar text.
  String get regimenSavedMessage =>
      stealthMode ? 'Schedule defaults saved.' : 'Regimen defaults saved.';

  /// Converter sync helper caption.
  String converterSyncCaption(String formattedStrength) => stealthMode
      ? 'Synced at $formattedStrength'
      : 'Synced at $formattedStrength · 100 u = 1.00 mL';

  /// Formats dose (`5 amt` vs `5 mg`).
  String formatDose(String formattedNumber) =>
      '$formattedNumber $doseUnitSuffix';

  /// Formats strength (`40 ratio` vs `40 mg/mL`).
  String formatStrength(String formattedNumber) =>
      '$formattedNumber $strengthUnitSuffix';

  /// Formats remaining supply volume text.
  String remainingVolumeText(double remaining, double total) => stealthMode
      ? '${remaining.toStringAsFixed(2)} / ${total.toStringAsFixed(2)} $volumeUnitSuffix left'
      : '${remaining.toStringAsFixed(2)} / ${total.toStringAsFixed(2)} mL est. remaining';

  /// Formats drawn supply volume text when total capacity is unset.
  String drawnVolumeText(double drawn, int count) {
    final usesLabel = count == 1 ? 'use' : 'uses';
    return stealthMode
        ? '${drawn.toStringAsFixed(2)} $volumeUnitSuffix used · $count $usesLabel'
        : '${drawn.toStringAsFixed(2)} mL drawn across $count $usesLabel';
  }

  /// Formats an [InjectionSite] for cards and history rows.
  String siteDisplayName(InjectionSite? site, {bool isEmptyHistory = false}) {
    if (site == null) {
      if (isEmptyHistory) return 'None logged yet';
      return stealthMode ? 'Zone not recorded' : 'Site not recorded';
    }
    if (!stealthMode) return site.displayName;
    return siteChipLabel(site);
  }

  /// Compact site/zone label for chips and stealth display.
  String siteChipLabel(InjectionSite site) {
    if (!stealthMode) {
      return switch (site) {
        InjectionSite.leftDeltoid => 'L Arm',
        InjectionSite.rightDeltoid => 'R Arm',
        InjectionSite.leftVentrogluteal => 'L Hip',
        InjectionSite.rightVentrogluteal => 'R Hip',
        InjectionSite.leftVastusLateralis => 'L Thigh',
        InjectionSite.rightVastusLateralis => 'R Thigh',
        InjectionSite.leftAbdomen => 'L Abdomen',
        InjectionSite.rightAbdomen => 'R Abdomen',
        InjectionSite.leftGluteSubq => 'L Flank',
        InjectionSite.rightGluteSubq => 'R Flank',
        InjectionSite.leftThighSubq => 'L Thigh',
        InjectionSite.rightThighSubq => 'R Thigh',
      };
    }
    return switch (site) {
      InjectionSite.leftAbdomen => 'Zone L1',
      InjectionSite.rightAbdomen => 'Zone R1',
      InjectionSite.leftThighSubq => 'Zone L2',
      InjectionSite.rightThighSubq => 'Zone R2',
      InjectionSite.leftGluteSubq => 'Zone L3',
      InjectionSite.rightGluteSubq => 'Zone R3',
      InjectionSite.leftVastusLateralis => 'Zone L1',
      InjectionSite.rightVastusLateralis => 'Zone R1',
      InjectionSite.leftVentrogluteal => 'Zone L2',
      InjectionSite.rightVentrogluteal => 'Zone R2',
      InjectionSite.leftDeltoid => 'Zone L3',
      InjectionSite.rightDeltoid => 'Zone R3',
    };
  }

  /// Neutral short label for an [EstradiolEster] when [stealthMode] is enabled.
  String _stealthEsterName(EstradiolEster ester) {
    return switch (ester) {
      EstradiolEster.eb => 'Formula A',
      EstradiolEster.ev => 'Formula B',
      EstradiolEster.ecOil => 'Formula C',
      EstradiolEster.ecSuspension => 'Formula D',
      EstradiolEster.een => 'Formula E',
      EstradiolEster.eun => 'Formula F',
    };
  }

  /// Formats an [EstradiolEster] name respecting [stealthMode].
  String esterLabel(EstradiolEster ester) => stealthMode
      ? _stealthEsterName(ester)
      : '${ester.shortName} · ${ester.displayName}';

  /// Compact badge label for [EstradiolEster].
  String esterShortLabel(EstradiolEster ester) =>
      stealthMode ? _stealthEsterName(ester) : ester.shortName;

  /// Human-readable label for a [PkTrend].
  String trendLabel(PkTrend trend) {
    return switch (trend) {
      PkTrend.rising => 'Rising',
      PkTrend.peaking => 'Near peak',
      PkTrend.tapering => 'Tapering',
      PkTrend.baseline => 'Baseline',
    };
  }

  // --- Phase 4: Labs, Check-Ins, Backup, Reminders & App Lock ---

  /// Empty-state title on the Labs screen.
  String get labsEmptyTitle =>
      stealthMode ? 'No metrics recorded yet' : 'No blood labs logged yet';

  /// Empty-state body on the Labs screen.
  String get labsEmptyBody => stealthMode
      ? 'Log a measurement to compare against your projected trend.'
      : 'Log lab results to overlay measured points on your curve and compare against the model.';

  /// Title for the log/edit lab bottom sheet.
  String logLabSheetTitle({required bool isEditing}) {
    if (stealthMode) {
      return isEditing ? 'Edit Metric' : 'Log Metric';
    }
    return isEditing ? 'Edit Lab Result' : 'Log Lab Result';
  }

  /// Primary measured estradiol field label.
  String get primaryLabFieldLabel =>
      stealthMode ? 'Primary Value' : 'Estradiol (E2)';

  /// Optional secondary testosterone field label.
  String get secondaryLabFieldLabel =>
      stealthMode ? 'Secondary Value (optional)' : 'Testosterone (optional)';

  /// Secondary measurement unit suffix.
  String get secondaryLabUnitSuffix => stealthMode ? 'sec' : 'ng/dL';

  /// Toggle label indicating a trough blood draw.
  String get troughDrawLabel =>
      stealthMode ? 'Baseline measurement' : 'Trough draw (pre-dose)';

  /// Short badge for a trough lab reading.
  String get troughBadgeLabel => stealthMode ? 'Baseline' : 'Trough';

  /// Short badge for a non-trough lab reading.
  String get nonTroughBadgeLabel => stealthMode ? 'Mid-cycle' : 'Non-trough';

  /// Label accompanying the signed percentage delta vs. PK model.
  String get actualVsModelLabel => stealthMode ? 'vs. Trend' : 'vs. Model';

  /// Chart legend label for filled trough lab dots.
  String get chartLabLegendTrough =>
      stealthMode ? 'Baseline metric' : 'Trough lab';

  /// Chart legend label for outlined non-trough lab dots.
  String get chartLabLegendNonTrough => stealthMode ? 'Metric' : 'Lab';

  /// Title for the delete lab confirmation dialog.
  String get deleteLabTitle =>
      stealthMode ? 'Delete metric?' : 'Delete lab result?';

  /// Body for the delete lab confirmation dialog.
  String deleteLabBody(String formattedValue, String formattedDate) =>
      stealthMode
      ? 'Remove $formattedValue ($formattedDate)?'
      : 'Remove lab result $formattedValue ($formattedDate)?';

  /// Label for the Dashboard daily check-in card.
  String get todayCheckInTitle => "Today's Check-In";

  /// Segmented toggle label for entries/shots in History.
  String get historyShotsSegment => stealthMode ? 'Entries' : 'Shots';

  /// Segmented toggle label for check-ins in History.
  String get historyCheckInsSegment => 'Check-Ins';

  /// Mood rating label in CheckInSheet.
  String get checkInMoodLabel => 'Mood';

  /// Energy rating label in CheckInSheet.
  String get checkInEnergyLabel => 'Energy';

  /// Tags label in CheckInSheet.
  String get checkInTagsLabel => 'Tags';

  /// Backup & Restore card title in Regimen.
  String get backupSectionTitle => 'Backup & Restore';

  /// Backup & Restore card description (free of medical terms in stealth mode).
  String get backupSectionSubtitle => stealthMode
      ? 'Export or restore all local records as a versioned JSON file.'
      : 'Export or restore injections, vials, labs, and check-ins as a local JSON file.';

  /// Reminders card title in Regimen.
  String get remindersSectionTitle =>
      stealthMode ? 'Schedule Reminders' : 'Shot Reminders';

  /// Reminders switch subtitle in Regimen.
  String get remindersToggleSubtitle => stealthMode
      ? 'Send a discreet local reminder when the next entry is due.'
      : 'Send an offline local notification when your next shot is due.';

  /// App Lock card title in Regimen.
  String get appLockSectionTitle => 'App Lock';

  /// Save button label for numeric target regimen / schedule defaults.
  String get saveRegimenButtonLabel =>
      stealthMode ? 'Save Schedule' : 'Save Regimen';

  /// Direct action label to open the daily check-in sheet.
  String get logCheckInActionLabel => 'Log Check-In';
}
