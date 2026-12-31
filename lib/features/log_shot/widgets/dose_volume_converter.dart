import 'package:flutter/material.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/theme/app_theme.dart';

/// Formats a floating-point number with at most [maxDecimals] places while
/// stripping redundant trailing zeros (e.g., `0.125`, `4.5`, `12`).
String formatCleanDecimal(double value, {int maxDecimals = 3}) {
  final fixed = value.toStringAsFixed(maxDecimals);
  if (!fixed.contains('.')) return fixed;
  var trimmed = fixed.replaceFirst(RegExp(r'0+$'), '');
  if (trimmed.endsWith('.')) {
    trimmed = trimmed.substring(0, trimmed.length - 1);
  }
  return trimmed == '-0' ? '0' : trimmed;
}

/// Live bidirectional syringe converter syncing `Dose (mg)` <-> `Volume (mL)`
/// <-> `U-100 Units` strictly through the actively edited field's `onChanged`
/// callback so intermediate decimals (`"0."`, `"0.20"`) never jump the cursor.
class DoseVolumeConverter extends StatelessWidget {
  /// Creates a [DoseVolumeConverter].
  const DoseVolumeConverter({
    super.key,
    required this.doseMgController,
    required this.drawnMlController,
    required this.u100UnitsController,
    required this.concentrationMgPerMl,
    this.onValuesChanged,
  });

  /// Controller for target ester dose in milligrams (`mg`).
  final TextEditingController doseMgController;

  /// Controller for syringe draw volume in milliliters (`mL`).
  final TextEditingController drawnMlController;

  /// Controller for U-100 insulin syringe units (`100 units = 1.0 mL`).
  final TextEditingController u100UnitsController;

  /// Active vial or manual concentration (`mg/mL`), or `null` if unspecified.
  final double? concentrationMgPerMl;

  /// Optional callback fired after any field edit updates sibling controllers.
  final VoidCallback? onValuesChanged;

  /// Recomputes `mL` and `U-100` units from the current `doseMgController` text
  /// when the selected vial or concentration changes externally.
  static void syncVolumeFromDose({
    required TextEditingController doseMgController,
    required TextEditingController drawnMlController,
    required TextEditingController u100UnitsController,
    required double? concentrationMgPerMl,
  }) {
    final conc = concentrationMgPerMl;
    if (conc == null || !conc.isFinite || conc <= 0.0) return;

    final dose = double.tryParse(doseMgController.text.trim());
    if (dose == null || !dose.isFinite || dose < 0.0) return;

    final ml = UnitConverters.doseMgToVolumeMl(
      doseMg: dose,
      concentrationMgPerMl: conc,
    );
    final units = UnitConverters.volumeMlToU100Units(ml);

    drawnMlController.text = formatCleanDecimal(ml, maxDecimals: 3);
    u100UnitsController.text = formatCleanDecimal(units, maxDecimals: 1);
  }

  void _handleDoseChanged(String raw) {
    final conc = concentrationMgPerMl;
    final dose = double.tryParse(raw.trim());
    if (conc != null && conc > 0.0 && dose != null && dose >= 0.0) {
      final ml = UnitConverters.doseMgToVolumeMl(
        doseMg: dose,
        concentrationMgPerMl: conc,
      );
      final units = UnitConverters.volumeMlToU100Units(ml);
      drawnMlController.text = formatCleanDecimal(ml, maxDecimals: 3);
      u100UnitsController.text = formatCleanDecimal(units, maxDecimals: 1);
    } else if (raw.trim().isEmpty && conc != null && conc > 0.0) {
      drawnMlController.text = '';
      u100UnitsController.text = '';
    }
    onValuesChanged?.call();
  }

  void _handleVolumeChanged(String raw) {
    final ml = double.tryParse(raw.trim());
    final conc = concentrationMgPerMl;
    if (ml != null && ml >= 0.0) {
      final units = UnitConverters.volumeMlToU100Units(ml);
      u100UnitsController.text = formatCleanDecimal(units, maxDecimals: 1);
      if (conc != null && conc > 0.0) {
        final dose = UnitConverters.volumeMlToDoseMg(
          volumeMl: ml,
          concentrationMgPerMl: conc,
        );
        doseMgController.text = formatCleanDecimal(dose, maxDecimals: 2);
      }
    } else if (raw.trim().isEmpty) {
      u100UnitsController.text = '';
    }
    onValuesChanged?.call();
  }

  void _handleUnitsChanged(String raw) {
    final units = double.tryParse(raw.trim());
    final conc = concentrationMgPerMl;
    if (units != null && units >= 0.0) {
      final ml = UnitConverters.u100UnitsToVolumeMl(units);
      drawnMlController.text = formatCleanDecimal(ml, maxDecimals: 3);
      if (conc != null && conc > 0.0) {
        final dose = UnitConverters.volumeMlToDoseMg(
          volumeMl: ml,
          concentrationMgPerMl: conc,
        );
        doseMgController.text = formatCleanDecimal(dose, maxDecimals: 2);
      }
    } else if (raw.trim().isEmpty) {
      drawnMlController.text = '';
    }
    onValuesChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasConcentration =
        concentrationMgPerMl != null && concentrationMgPerMl! > 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('dose_mg_field'),
                controller: doseMgController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: AppTheme.tabular(theme.textTheme.bodyLarge),
                decoration: const InputDecoration(
                  labelText: 'Dose',
                  suffixText: 'mg',
                ),
                onChanged: _handleDoseChanged,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                key: const Key('drawn_ml_field'),
                controller: drawnMlController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: AppTheme.tabular(theme.textTheme.bodyLarge),
                decoration: const InputDecoration(
                  labelText: 'Volume',
                  suffixText: 'mL',
                ),
                onChanged: _handleVolumeChanged,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                key: const Key('u100_units_field'),
                controller: u100UnitsController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: AppTheme.tabular(theme.textTheme.bodyLarge),
                decoration: const InputDecoration(
                  labelText: 'U-100',
                  suffixText: 'u',
                ),
                onChanged: _handleUnitsChanged,
              ),
            ),
          ],
        ),
        if (hasConcentration) ...[
          const SizedBox(height: 6),
          Text(
            'Synced at ${formatCleanDecimal(concentrationMgPerMl!, maxDecimals: 1)} mg/mL · 100 u = 1.00 mL',
            style: AppTheme.tabular(
              theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
