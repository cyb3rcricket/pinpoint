// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/features/log_shot/widgets/dose_volume_converter.dart';

/// Dialog for creating a new [Vial] or editing an existing one.
class VialFormDialog extends StatefulWidget {
  /// Creates a [VialFormDialog].
  const VialFormDialog({super.key, required this.copy, this.existingVial});

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  /// Existing vial when editing, or `null` when creating a new vial.
  final Vial? existingVial;

  /// Shows [VialFormDialog] and returns `true` if saved.
  static Future<bool?> show(
    BuildContext context, {
    required StealthCopy copy,
    Vial? existingVial,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => VialFormDialog(copy: copy, existingVial: existingVial),
    );
  }

  @override
  State<VialFormDialog> createState() => _VialFormDialogState();
}

class _VialFormDialogState extends State<VialFormDialog> {
  final _labelController = TextEditingController();
  final _concentrationController = TextEditingController(text: '40');
  final _totalVolumeController = TextEditingController(text: '5');

  EstradiolEster _ester = EstradiolEster.een;
  bool _isActive = true;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingVial;
    if (existing != null) {
      _labelController.text = existing.label;
      _ester = existing.ester;
      _concentrationController.text = formatCleanDecimal(
        existing.concentrationMgPerMl,
        maxDecimals: 2,
      );
      _totalVolumeController.text = existing.totalVolumeMl == null
          ? ''
          : formatCleanDecimal(existing.totalVolumeMl!, maxDecimals: 2);
      _isActive = existing.isActive;
    }
  }

  @override
  void dispose() {
    _labelController.dispose();
    _concentrationController.dispose();
    _totalVolumeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final copy = widget.copy;
    final label = _labelController.text.trim();
    if (label.isEmpty) {
      setState(() => _errorText = copy.supplyLabelRequiredError);
      return;
    }

    final conc = double.tryParse(_concentrationController.text.trim());
    if (conc == null || !conc.isFinite || conc <= 0.0) {
      setState(
        () => _errorText =
            '${copy.strengthLabel} must be greater than 0 ${copy.strengthUnitSuffix}.',
      );
      return;
    }

    final rawVol = _totalVolumeController.text.trim();
    double? totalVol;
    if (rawVol.isNotEmpty) {
      totalVol = double.tryParse(rawVol);
      if (totalVol == null || !totalVol.isFinite || totalVol <= 0.0) {
        setState(
          () => _errorText =
              '${copy.totalVolumeLabel} must be > 0 ${copy.volumeUnitSuffix} (or left blank).',
        );
        return;
      }
    }

    final deps = AppScope.of(context);
    final existing = widget.existingVial;

    if (existing == null) {
      await deps.vialRepository.createVial(
        label: label,
        ester: _ester,
        concentrationMgPerMl: conc,
        totalVolumeMl: totalVol,
        openedAt: deps.clock(),
        isActive: _isActive,
      );
    } else {
      await deps.vialRepository.updateVial(
        Vial(
          id: existing.id,
          label: label,
          ester: _ester,
          concentrationMgPerMl: conc,
          totalVolumeMl: totalVol,
          openedAtUtcMs: existing.openedAtUtcMs,
          isActive: _isActive,
        ),
      );
    }

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.existingVial != null;

    return AlertDialog(
      title: Text(
        isEditing
            ? 'Edit ${widget.copy.activeVialTitle}'
            : 'Add ${widget.copy.activeVialTitle}',
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('vial_label_field'),
                controller: _labelController,
                decoration: InputDecoration(
                  labelText: 'Label',
                  hintText: widget.copy.supplyLabelHint,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<EstradiolEster>(
                initialValue: _ester,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: widget.copy.esterFieldLabel,
                ),
                items: [
                  for (final e in EstradiolEster.values)
                    DropdownMenuItem(
                      value: e,
                      child: Text(
                        widget.copy.esterLabel(e),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _ester = val);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('vial_concentration_field'),
                      controller: _concentrationController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: AppTheme.tabular(theme.textTheme.bodyLarge),
                      decoration: InputDecoration(
                        labelText: widget.copy.strengthLabel,
                        suffixText: widget.copy.strengthUnitSuffix,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      key: const Key('vial_volume_field'),
                      controller: _totalVolumeController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: AppTheme.tabular(theme.textTheme.bodyLarge),
                      decoration: InputDecoration(
                        labelText: widget.copy.totalVolumeLabel,
                        suffixText: widget.copy.volumeUnitSuffix,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active for quick-logging'),
                value: _isActive,
                onChanged: (val) => setState(() => _isActive = val),
              ),
              if (_errorText != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _errorText!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('save_vial_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
