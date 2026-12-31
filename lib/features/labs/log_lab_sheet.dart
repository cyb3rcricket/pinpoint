// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/features/log_shot/widgets/dose_volume_converter.dart';

/// Modal bottom sheet for logging or editing a blood laboratory result.
///
/// Primary estradiol values are entered and displayed in the user's active
/// [ConcentrationUnit] (`pg/mL` or `pmol/L`) and always persisted canonically
/// in `pg/mL`.
class LogLabSheet extends StatefulWidget {
  /// Creates a [LogLabSheet].
  const LogLabSheet({super.key, this.existingLab});

  /// Existing lab row when editing, or `null` when logging a new lab draw.
  final LabResult? existingLab;

  /// Presents [LogLabSheet] as a Material 3 modal bottom sheet.
  static Future<bool?> show(BuildContext context, {LabResult? existingLab}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => LogLabSheet(existingLab: existingLab),
    );
  }

  @override
  State<LogLabSheet> createState() => _LogLabSheetState();
}

class _LogLabSheetState extends State<LogLabSheet> {
  final _estradiolController = TextEditingController();
  final _testosteroneController = TextEditingController();
  final _notesController = TextEditingController();

  bool _initialized = false;
  bool _saving = false;
  String? _errorText;
  late DateTime _drawnAt;
  bool _isTroughDraw = true;
  ConcentrationUnit _displayUnit = ConcentrationUnit.pgMl;
  StealthCopy _copy = const StealthCopy(stealthMode: false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _drawnAt = AppScope.of(context).clock();
      _loadDefaults();
    }
  }

  @override
  void dispose() {
    _estradiolController.dispose();
    _testosteroneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadDefaults() async {
    final settings = await AppScope.of(
      context,
    ).settingsRepository.getSettings();
    if (!mounted) return;

    final existing = widget.existingLab;
    setState(() {
      _displayUnit = settings.displayUnit;
      _copy = StealthCopy(stealthMode: settings.stealthMode);

      if (existing != null) {
        _drawnAt = DateTime.fromMillisecondsSinceEpoch(
          existing.drawnAtUtcMs,
          isUtc: true,
        ).toLocal();
        final displayE2 = UnitConverters.convertConcentration(
          existing.estradiolPgMl,
          from: ConcentrationUnit.pgMl,
          to: settings.displayUnit,
        );
        _estradiolController.text = formatCleanDecimal(
          displayE2,
          maxDecimals: 1,
        );
        if (existing.testosteroneNgDl != null) {
          _testosteroneController.text = formatCleanDecimal(
            existing.testosteroneNgDl!,
            maxDecimals: 1,
          );
        }
        _isTroughDraw = existing.isTroughDraw;
        _notesController.text = existing.notes;
      }
    });
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _drawnAt,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_drawnAt),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _drawnAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _save() async {
    final rawE2 = _estradiolController.text.trim();
    final enteredE2 = double.tryParse(rawE2);
    if (enteredE2 == null || !enteredE2.isFinite || enteredE2 < 0.0) {
      setState(() {
        _errorText = 'Please enter a valid non-negative value.';
      });
      return;
    }

    final rawT = _testosteroneController.text.trim();
    double? testosteroneNgDl;
    if (rawT.isNotEmpty) {
      testosteroneNgDl = double.tryParse(rawT);
      if (testosteroneNgDl == null ||
          !testosteroneNgDl.isFinite ||
          testosteroneNgDl < 0.0) {
        setState(() {
          _errorText = 'Optional secondary value must be 0 or greater.';
        });
        return;
      }
    }

    final estradiolPgMl = UnitConverters.convertConcentration(
      enteredE2,
      from: _displayUnit,
      to: ConcentrationUnit.pgMl,
    );

    setState(() {
      _saving = true;
      _errorText = null;
    });

    final repo = AppScope.of(context).labResultRepository;
    final existing = widget.existingLab;
    var saved = false;

    try {
      if (existing == null) {
        await repo.logLabResult(
          drawnAt: _drawnAt,
          estradiolPgMl: estradiolPgMl,
          testosteroneNgDl: testosteroneNgDl,
          isTroughDraw: _isTroughDraw,
          notes: _notesController.text.trim(),
        );
      } else {
        await repo.updateLabResult(
          LabResult(
            id: existing.id,
            drawnAtUtcMs: _drawnAt.toUtc().millisecondsSinceEpoch,
            estradiolPgMl: estradiolPgMl,
            testosteroneNgDl: testosteroneNgDl,
            isTroughDraw: _isTroughDraw,
            notes: _notesController.text.trim(),
          ),
        );
      }

      saved = true;
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.message?.toString() ?? 'Invalid input.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Could not save result. Please try again.';
      });
    } finally {
      if (!saved && mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final isEditing = widget.existingLab != null;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (context, scrollController) {
          return ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _copy.logLabSheetTitle(isEditing: isEditing),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              InkWell(
                key: const Key('lab_datetime_button'),
                borderRadius: BorderRadius.circular(14),
                onTap: _pickDateTime,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 18,
                        color: scheme.tertiary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          DateFormat(
                            'EEE, MMM d, yyyy · h:mm a',
                          ).format(_drawnAt),
                          style: AppTheme.tabular(
                            theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        'Edit',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('lab_estradiol_field'),
                controller: _estradiolController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: AppTheme.tabular(theme.textTheme.bodyLarge),
                decoration: InputDecoration(
                  labelText: _copy.primaryLabFieldLabel,
                  suffixText: _copy.concentrationUnitSymbol(_displayUnit),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('lab_testosterone_field'),
                controller: _testosteroneController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: AppTheme.tabular(theme.textTheme.bodyLarge),
                decoration: InputDecoration(
                  labelText: _copy.secondaryLabFieldLabel,
                  suffixText: _copy.secondaryLabUnitSuffix,
                ),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                key: const Key('lab_trough_switch'),
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _copy.troughDrawLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                value: _isTroughDraw,
                onChanged: (val) => setState(() => _isTroughDraw = val),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('lab_notes_field'),
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                ),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorText!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const Key('save_lab_button'),
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  isEditing ? 'Save Changes' : _copy.logLabActionLabel,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
