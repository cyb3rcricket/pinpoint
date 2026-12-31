// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/features/log_shot/widgets/dose_volume_converter.dart';

/// Card configuring default ester/formulation, default dose, dosing interval,
/// endogenous baseline (displayed in the active unit and stored canonically in
/// `pg/mL`), and preferred administration route.
class TargetRegimenCard extends StatefulWidget {
  /// Creates a [TargetRegimenCard].
  const TargetRegimenCard({
    super.key,
    required this.settings,
    required this.copy,
  });

  /// Active singleton regimen settings.
  final RegimenSettings settings;

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  @override
  State<TargetRegimenCard> createState() => _TargetRegimenCardState();
}

class _TargetRegimenCardState extends State<TargetRegimenCard> {
  static const double _minIntervalDays = 0.25;
  static const double _maxIntervalDays = 365.0;

  final _doseController = TextEditingController();
  final _intervalController = TextEditingController();
  final _baselineController = TextEditingController();

  RegimenSettings? _lastHydratedSettings;

  @override
  void initState() {
    super.initState();
    _hydrateTextFieldsIfNeeded(widget.settings);
  }

  @override
  void didUpdateWidget(covariant TargetRegimenCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _hydrateTextFieldsIfNeeded(widget.settings);
  }

  @override
  void dispose() {
    _doseController.dispose();
    _intervalController.dispose();
    _baselineController.dispose();
    super.dispose();
  }

  void _hydrateTextFieldsIfNeeded(RegimenSettings settings) {
    final prev = _lastHydratedSettings;
    if (prev == null ||
        prev.defaultDoseMg != settings.defaultDoseMg ||
        prev.intervalDays != settings.intervalDays ||
        prev.baselinePgMl != settings.baselinePgMl ||
        prev.displayUnit != settings.displayUnit) {
      _lastHydratedSettings = settings;
      _doseController.text = formatCleanDecimal(
        settings.defaultDoseMg,
        maxDecimals: 2,
      );
      _intervalController.text = formatCleanDecimal(
        settings.intervalDays,
        maxDecimals: 2,
      );
      final displayBaseline = UnitConverters.convertConcentration(
        settings.baselinePgMl,
        from: ConcentrationUnit.pgMl,
        to: settings.displayUnit,
      );
      _baselineController.text = formatCleanDecimal(
        displayBaseline,
        maxDecimals: 1,
      );
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
      );
  }

  Future<void> _saveNumericRegimen() async {
    final copy = widget.copy;
    final dose = double.tryParse(_doseController.text.trim());
    final interval = double.tryParse(_intervalController.text.trim());
    final baselineInput = double.tryParse(_baselineController.text.trim());

    if (dose == null ||
        !dose.isFinite ||
        dose <= 0.0 ||
        interval == null ||
        !interval.isFinite ||
        interval <= 0.0) {
      _showSnackBar(copy.invalidRegimenDoseOrIntervalError);
      return;
    }

    if (interval < _minIntervalDays || interval > _maxIntervalDays) {
      _showSnackBar('Interval must be between 0.25 and 365 days.');
      return;
    }

    if (baselineInput == null ||
        !baselineInput.isFinite ||
        baselineInput < 0.0) {
      _showSnackBar('Baseline must be 0 or greater.');
      return;
    }

    final baselinePgMl = UnitConverters.convertConcentration(
      baselineInput,
      from: widget.settings.displayUnit,
      to: ConcentrationUnit.pgMl,
    );

    try {
      await AppScope.of(context).settingsRepository.updateSettings(
        defaultDoseMg: dose,
        intervalDays: interval,
        baselinePgMl: baselinePgMl,
      );
    } on ArgumentError catch (e) {
      if (!mounted) return;
      _showSnackBar(e.message?.toString() ?? 'Invalid regimen values.');
      return;
    }

    if (!mounted) return;
    FocusScope.of(context).unfocus();
    _showSnackBar(copy.regimenSavedMessage);
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final settings = widget.settings;
    final copy = widget.copy;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              copy.targetRegimenTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Used to pre-fill new entries and project upcoming levels.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<EstradiolEster>(
              key: const Key('regimen_ester_dropdown'),
              initialValue: settings.defaultEster,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: copy.defaultEsterFieldLabel,
              ),
              items: [
                for (final e in EstradiolEster.values)
                  DropdownMenuItem(
                    value: e,
                    child: Text(
                      copy.esterLabel(e),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (val) {
                if (val != null) {
                  deps.settingsRepository.updateSettings(defaultEster: val);
                }
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('regimen_dose_field'),
                    controller: _doseController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: AppTheme.tabular(theme.textTheme.bodyLarge),
                    decoration: InputDecoration(
                      labelText: copy.defaultDoseLabel,
                      suffixText: copy.doseUnitSuffix,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('regimen_interval_field'),
                    controller: _intervalController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: AppTheme.tabular(theme.textTheme.bodyLarge),
                    decoration: const InputDecoration(
                      labelText: 'Interval',
                      suffixText: 'days',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('regimen_baseline_field'),
              controller: _baselineController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: AppTheme.tabular(theme.textTheme.bodyLarge),
              decoration: InputDecoration(
                labelText: copy.baselineFieldLabel,
                suffixText: copy.concentrationUnitSymbol(settings.displayUnit),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                key: const Key('save_regimen_defaults_button'),
                onPressed: _saveNumericRegimen,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(copy.saveRegimenButtonLabel),
              ),
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: scheme.outlineVariant),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  copy.preferredRouteLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SegmentedButton<AdministrationRoute>(
                  key: const Key('preferred_route_segmented'),
                  segments: [
                    ButtonSegment(
                      value: AdministrationRoute.subq,
                      label: Text(
                        copy.routeShortLabel(AdministrationRoute.subq),
                      ),
                    ),
                    ButtonSegment(
                      value: AdministrationRoute.im,
                      label: Text(copy.routeShortLabel(AdministrationRoute.im)),
                    ),
                  ],
                  selected: {settings.preferredRoute},
                  onSelectionChanged: (sel) {
                    deps.settingsRepository.updateSettings(
                      preferredRoute: sel.first,
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
