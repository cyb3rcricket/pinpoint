// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/data/models/injection_site.dart';

import 'widgets/body_site_picker.dart';
import 'widgets/dose_volume_converter.dart';

/// Modal bottom sheet for quick-logging a new estradiol injection or editing an
/// existing [Injection] row.
class LogShotSheet extends StatefulWidget {
  /// Creates a [LogShotSheet].
  const LogShotSheet({super.key, this.existingInjection});

  /// Existing injection row when opened in tap-to-edit mode, or `null` when
  /// logging a new shot.
  final Injection? existingInjection;

  /// Presents [LogShotSheet] as a Material 3 modal bottom sheet and returns
  /// `true` if a record was saved.
  static Future<bool?> show(
    BuildContext context, {
    Injection? existingInjection,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => LogShotSheet(existingInjection: existingInjection),
    );
  }

  @override
  State<LogShotSheet> createState() => _LogShotSheetState();
}

class _LogShotSheetState extends State<LogShotSheet> {
  final _doseController = TextEditingController();
  final _drawnMlController = TextEditingController();
  final _u100Controller = TextEditingController();
  final _manualConcentrationController = TextEditingController(text: '40');
  final _notesController = TextEditingController();

  bool _initialized = false;
  bool _saving = false;
  String? _errorText;

  List<Vial> _vials = const [];
  int? _selectedVialId;
  EstradiolEster _ester = EstradiolEster.een;
  AdministrationRoute _route = AdministrationRoute.subq;
  late DateTime _timestamp;
  InjectionSite? _selectedSite;
  InjectionSite? _previousSite;
  InjectionSite _recommendedSite = InjectionSite.leftAbdomen;
  StealthCopy _copy = const StealthCopy(stealthMode: false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _timestamp = AppScope.of(context).clock();
      _loadInitialDefaults();
    }
  }

  @override
  void dispose() {
    _doseController.dispose();
    _drawnMlController.dispose();
    _u100Controller.dispose();
    _manualConcentrationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Vial? get _selectedVial {
    final targetId = _selectedVialId;
    if (targetId == null) return null;
    for (final v in _vials) {
      if (v.id == targetId) return v;
    }
    return null;
  }

  double? get _activeConcentrationMgPerMl {
    final vial = _selectedVial;
    if (vial != null) return vial.concentrationMgPerMl;
    final manual = double.tryParse(_manualConcentrationController.text.trim());
    if (manual != null && manual.isFinite && manual > 0.0) {
      return manual;
    }
    return null;
  }

  Future<void> _loadInitialDefaults() async {
    final deps = AppScope.of(context);
    final settings = await deps.settingsRepository.getSettings();
    final activeVials = await deps.vialRepository.getActiveVials();
    final existing = widget.existingInjection;
    final availableVials = List<Vial>.of(activeVials);
    if (existing?.vialId != null &&
        !availableVials.any((v) => v.id == existing!.vialId)) {
      final archivedVial = await deps.vialRepository.getVialById(
        existing!.vialId!,
      );
      if (archivedVial != null) {
        availableVials.add(archivedVial);
      }
    }
    final allInjections = await deps.injectionRepository.getAllInjections();

    InjectionSite? lastRecordedSite;
    for (var i = allInjections.length - 1; i >= 0; i--) {
      final row = allInjections[i];
      if (existing != null && row.id == existing.id) {
        continue;
      }
      if (row.injectionSite != null) {
        lastRecordedSite = row.injectionSite;
        break;
      }
    }

    if (!mounted) return;

    setState(() {
      _copy = StealthCopy(stealthMode: settings.stealthMode);
      _vials = availableVials;
      _previousSite = lastRecordedSite;

      if (existing != null) {
        _timestamp = DateTime.fromMillisecondsSinceEpoch(
          existing.timestampUtcMs,
          isUtc: true,
        ).toLocal();
        _selectedVialId = existing.vialId;
        _ester = existing.ester;
        _route = existing.route;
        _selectedSite = existing.injectionSite;
        _recommendedSite = SiteRotationHelper.suggestNextSite(
          preferredRoute: existing.route,
          lastSite: lastRecordedSite,
        );
        _doseController.text = formatCleanDecimal(
          existing.doseMg,
          maxDecimals: 2,
        );
        if (existing.drawnMl != null) {
          _drawnMlController.text = formatCleanDecimal(
            existing.drawnMl!,
            maxDecimals: 3,
          );
          _u100Controller.text = formatCleanDecimal(
            UnitConverters.volumeMlToU100Units(existing.drawnMl!),
            maxDecimals: 1,
          );
          if (existing.vialId == null && existing.drawnMl! > 0) {
            final impliedConc =
                UnitConverters.doseAndVolumeToConcentrationMgPerMl(
                  doseMg: existing.doseMg,
                  volumeMl: existing.drawnMl!,
                );
            _manualConcentrationController.text = formatCleanDecimal(
              impliedConc,
              maxDecimals: 1,
            );
          }
        }
        _notesController.text = existing.notes;
      } else {
        _route = settings.preferredRoute;
        _recommendedSite = SiteRotationHelper.suggestNextSite(
          preferredRoute: settings.preferredRoute,
          lastSite: lastRecordedSite,
        );
        _selectedSite = _recommendedSite;

        if (activeVials.isNotEmpty) {
          final primaryVial = activeVials.first;
          _selectedVialId = primaryVial.id;
          _ester = primaryVial.ester;
        } else {
          _selectedVialId = null;
          _ester = settings.defaultEster;
        }

        _doseController.text = formatCleanDecimal(
          settings.defaultDoseMg,
          maxDecimals: 2,
        );
        DoseVolumeConverter.syncVolumeFromDose(
          doseMgController: _doseController,
          drawnMlController: _drawnMlController,
          u100UnitsController: _u100Controller,
          concentrationMgPerMl: _activeConcentrationMgPerMl,
        );
      }
    });
  }

  void _onVialChanged(int? vialId) {
    setState(() {
      _selectedVialId = vialId;
      final vial = _selectedVial;
      if (vial != null) {
        _ester = vial.ester;
      }
      DoseVolumeConverter.syncVolumeFromDose(
        doseMgController: _doseController,
        drawnMlController: _drawnMlController,
        u100UnitsController: _u100Controller,
        concentrationMgPerMl: _activeConcentrationMgPerMl,
      );
    });
  }

  void _onRouteChanged(AdministrationRoute newRoute) {
    if (_route == newRoute) return;
    final nextRecommended = SiteRotationHelper.suggestNextSite(
      preferredRoute: newRoute,
      lastSite: _previousSite,
    );
    setState(() {
      _route = newRoute;
      _recommendedSite = nextRecommended;
      if (widget.existingInjection == null ||
          (_selectedSite != null && _selectedSite!.primaryRoute != newRoute)) {
        _selectedSite = nextRecommended;
      }
    });
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _timestamp,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_timestamp),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _timestamp = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _save() async {
    final dose = double.tryParse(_doseController.text.trim());
    if (dose == null || !dose.isFinite || dose <= 0.0) {
      setState(() {
        _errorText = _copy.invalidDoseError;
      });
      return;
    }

    final rawMl = _drawnMlController.text.trim();
    double? drawnMl;
    if (rawMl.isNotEmpty) {
      drawnMl = double.tryParse(rawMl);
      if (drawnMl == null || !drawnMl.isFinite || drawnMl <= 0.0) {
        setState(() {
          _errorText = _copy.invalidVolumeError;
        });
        return;
      }
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });

    final deps = AppScope.of(context);
    final existing = widget.existingInjection;

    try {
      if (existing == null) {
        await deps.injectionRepository.logInjection(
          timestamp: _timestamp,
          ester: _ester,
          doseMg: dose,
          drawnMl: drawnMl,
          vialId: _selectedVialId,
          route: _route,
          injectionSite: _selectedSite,
          notes: _notesController.text.trim(),
          createdAt: deps.clock(),
        );
      } else {
        await deps.injectionRepository.updateInjection(
          Injection(
            id: existing.id,
            timestampUtcMs: _timestamp.toUtc().millisecondsSinceEpoch,
            ester: _ester,
            doseMg: dose,
            drawnMl: drawnMl,
            vialId: _selectedVialId,
            route: _route,
            injectionSite: _selectedSite,
            notes: _notesController.text.trim(),
            createdAtUtcMs: existing.createdAtUtcMs,
          ),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = e.message?.toString() ?? 'Invalid input.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final isEditing = widget.existingInjection != null;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.55,
        maxChildSize: 0.96,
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
                      _copy.logSheetTitle(isEditing: isEditing),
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

              // Date & Time picker row
              InkWell(
                key: const Key('shot_datetime_button'),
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
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          DateFormat(
                            'EEE, MMM d, yyyy · h:mm a',
                          ).format(_timestamp),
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

              // Vial selector (if vials exist)
              if (_vials.isNotEmpty) ...[
                DropdownButtonFormField<int?>(
                  key: const Key('vial_dropdown'),
                  isExpanded: true,
                  initialValue: _vials.any((v) => v.id == _selectedVialId)
                      ? _selectedVialId
                      : null,
                  decoration: InputDecoration(labelText: _copy.activeVialTitle),
                  items: [
                    for (final v in _vials)
                      DropdownMenuItem<int?>(
                        value: v.id,
                        child: Text(
                          _copy.stealthMode
                              ? '${v.label}${v.isActive ? '' : ' (Archived)'} '
                                    '(${_copy.formatStrength(formatCleanDecimal(v.concentrationMgPerMl, maxDecimals: 1))})'
                              : '${v.label}${v.isActive ? '' : ' (Archived)'} '
                                    '(${v.ester.shortName} · '
                                    '${_copy.formatStrength(formatCleanDecimal(v.concentrationMgPerMl, maxDecimals: 1))})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(
                        _copy.noSupplyOptionLabel,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  onChanged: _onVialChanged,
                ),
                const SizedBox(height: 14),
              ],

              // Ester & Manual concentration when no vial is selected
              if (_selectedVial == null) ...[
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<EstradiolEster>(
                        key: const Key('ester_dropdown'),
                        initialValue: _ester,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: _copy.esterFieldLabel,
                        ),
                        items: [
                          for (final e in EstradiolEster.values)
                            DropdownMenuItem(
                              value: e,
                              child: Text(
                                _copy.esterLabel(e),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _ester = val);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        key: const Key('manual_concentration_field'),
                        controller: _manualConcentrationController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: AppTheme.tabular(theme.textTheme.bodyLarge),
                        decoration: InputDecoration(
                          labelText: _copy.strengthLabel,
                          suffixText: _copy.strengthUnitSuffix,
                        ),
                        onChanged: (_) {
                          setState(() {
                            DoseVolumeConverter.syncVolumeFromDose(
                              doseMgController: _doseController,
                              drawnMlController: _drawnMlController,
                              u100UnitsController: _u100Controller,
                              concentrationMgPerMl: _activeConcentrationMgPerMl,
                            );
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],

              // Bidirectional Dose <-> Volume <-> U-100 Converter
              DoseVolumeConverter(
                doseMgController: _doseController,
                drawnMlController: _drawnMlController,
                u100UnitsController: _u100Controller,
                concentrationMgPerMl: _activeConcentrationMgPerMl,
                copy: _copy,
              ),
              const SizedBox(height: 18),

              // Route selector (`SubQ` / `IM` or stealth modes)
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(
                    _copy.routeLabel,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SegmentedButton<AdministrationRoute>(
                    segments: [
                      ButtonSegment(
                        value: AdministrationRoute.subq,
                        label: Text(
                          _copy.routeShortLabel(AdministrationRoute.subq),
                        ),
                      ),
                      ButtonSegment(
                        value: AdministrationRoute.im,
                        label: Text(
                          _copy.routeShortLabel(AdministrationRoute.im),
                        ),
                      ),
                    ],
                    selected: {_route},
                    onSelectionChanged: (sel) => _onRouteChanged(sel.first),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Visual Body Site Picker
              Text(
                _copy.siteSectionLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              BodySitePicker(
                route: _route,
                selectedSite: _selectedSite,
                previousSite: _previousSite,
                recommendedSite: _recommendedSite,
                copy: _copy,
                onSiteChanged: (site) => setState(() => _selectedSite = site),
              ),
              const SizedBox(height: 16),

              // Optional notes
              TextField(
                key: const Key('shot_notes_field'),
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
                key: const Key('save_shot_button'),
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  isEditing ? 'Save Changes' : _copy.logActionLabel,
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
