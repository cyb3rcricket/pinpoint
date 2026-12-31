import 'package:flutter/material.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/data/repositories/vial_repository.dart';
import 'package:pinpoint/features/log_shot/widgets/dose_volume_converter.dart';

import 'widgets/vial_form_dialog.dart';

/// Regimen configuration, appearance (`System / Light / Dark`), display unit
/// (`pg/mL` / `pmol/L`), stealth mode, and multi-dose vial inventory manager.
class RegimenScreen extends StatefulWidget {
  /// Creates a [RegimenScreen].
  const RegimenScreen({super.key});

  @override
  State<RegimenScreen> createState() => _RegimenScreenState();
}

class _RegimenScreenState extends State<RegimenScreen> {
  final _doseController = TextEditingController();
  final _intervalController = TextEditingController();
  final _baselineController = TextEditingController();

  RegimenSettings? _lastHydratedSettings;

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
        prev.baselinePgMl != settings.baselinePgMl) {
      _lastHydratedSettings = settings;
      _doseController.text = formatCleanDecimal(
        settings.defaultDoseMg,
        maxDecimals: 2,
      );
      _intervalController.text = formatCleanDecimal(
        settings.intervalDays,
        maxDecimals: 2,
      );
      _baselineController.text = formatCleanDecimal(
        settings.baselinePgMl,
        maxDecimals: 1,
      );
    }
  }

  Future<void> _saveNumericRegimen() async {
    final dose = double.tryParse(_doseController.text.trim());
    final interval = double.tryParse(_intervalController.text.trim());
    final baseline = double.tryParse(_baselineController.text.trim());

    if (dose == null || dose <= 0.0 || interval == null || interval <= 0.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dose and interval must both be greater than 0.'),
        ),
      );
      return;
    }
    if (baseline == null || baseline < 0.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Baseline must be 0 or greater.')),
      );
      return;
    }

    await AppScope.of(context).settingsRepository.updateSettings(
      defaultDoseMg: dose,
      intervalDays: interval,
      baselinePgMl: baseline,
    );

    if (!mounted) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Regimen defaults saved.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _confirmDeleteVial(BuildContext context, Vial vial) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete "${vial.label}"?'),
        content: const Text(
          'Deleting a vial removes it from inventory while preserving all '
          'past logged doses and your historical hormone curve.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete Vial'),
          ),
        ],
      ),
    );

    if ((confirmed ?? false) && context.mounted) {
      await AppScope.of(context).vialRepository.deleteVial(vial.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return StreamBuilder<RegimenSettings>(
      stream: deps.settingsRepository.watchSettings(),
      builder: (context, settingsSnap) {
        if (!settingsSnap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final settings = settingsSnap.data!;
        _hydrateTextFieldsIfNeeded(settings);
        final copy = StealthCopy(stealthMode: settings.stealthMode);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            // 1. Display, Appearance & Privacy Card
            Card(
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
                              deps.themeModeNotifier.value = sel.first;
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      copy.stealthMode
                          ? 'Display Scale'
                          : 'Hormone Display Unit',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ConcentrationUnit>(
                        key: const Key('display_unit_segmented'),
                        segments: const [
                          ButtonSegment(
                            value: ConcentrationUnit.pgMl,
                            label: Text('pg/mL'),
                          ),
                          ButtonSegment(
                            value: ConcentrationUnit.pmolL,
                            label: Text('pmol/L'),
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
                    SwitchListTile.adaptive(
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
                        deps.settingsRepository.updateSettings(
                          stealthMode: enabled,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 2. Default Regimen & PK Projection Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.stealthMode ? 'Schedule Defaults' : 'Target Regimen',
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
                        labelText: copy.stealthMode
                            ? 'Default Formulation'
                            : 'Default Ester',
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
                          deps.settingsRepository.updateSettings(
                            defaultEster: val,
                          );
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
                            decoration: const InputDecoration(
                              labelText: 'Default Dose',
                              suffixText: 'mg',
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
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('regimen_baseline_field'),
                            controller: _baselineController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: AppTheme.tabular(theme.textTheme.bodyLarge),
                            decoration: InputDecoration(
                              labelText: copy.stealthMode
                                  ? 'Baseline Offset'
                                  : 'Endogenous Baseline',
                              suffixText: 'pg/mL',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton.tonal(
                          key: const Key('save_regimen_defaults_button'),
                          onPressed: _saveNumericRegimen,
                          child: const Text('Apply'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Text(
                          'Preferred Route',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SegmentedButton<AdministrationRoute>(
                          key: const Key('preferred_route_segmented'),
                          segments: const [
                            ButtonSegment(
                              value: AdministrationRoute.subq,
                              label: Text('SubQ'),
                            ),
                            ButtonSegment(
                              value: AdministrationRoute.im,
                              label: Text('IM'),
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
            ),
            const SizedBox(height: 14),

            // 3. Multi-Dose Vials Inventory Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: StreamBuilder<List<VialUsage>>(
                  stream: deps.vialRepository.watchVialsWithUsage(
                    activeOnly: false,
                  ),
                  builder: (context, vialsSnap) {
                    final allVials = vialsSnap.data ?? const <VialUsage>[];
                    final activeVials = allVials
                        .where((u) => u.vial.isActive)
                        .toList(growable: false);
                    final archivedVials = allVials
                        .where((u) => !u.vial.isActive)
                        .toList(growable: false);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                copy.stealthMode ? 'Supplies' : 'Vials',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            FilledButton.tonalIcon(
                              key: const Key('add_vial_button'),
                              onPressed: () =>
                                  VialFormDialog.show(context, copy: copy),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Add'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (allVials.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              copy.stealthMode
                                  ? 'No supplies tracked yet.'
                                  : 'No vials added yet. Add a vial to track remaining mL and auto-fill draw volumes.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          )
                        else ...[
                          for (final usage in activeVials)
                            _VialInventoryTile(
                              usage: usage,
                              copy: copy,
                              onEdit: () => VialFormDialog.show(
                                context,
                                copy: copy,
                                existingVial: usage.vial,
                              ),
                              onToggleActive: () =>
                                  deps.vialRepository.setVialActive(
                                    usage.vial.id,
                                    isActive: false,
                                  ),
                              onDelete: () =>
                                  _confirmDeleteVial(context, usage.vial),
                            ),
                          if (archivedVials.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              title: Text(
                                'Archived (${archivedVials.length})',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              children: [
                                for (final usage in archivedVials)
                                  _VialInventoryTile(
                                    usage: usage,
                                    copy: copy,
                                    onEdit: () => VialFormDialog.show(
                                      context,
                                      copy: copy,
                                      existingVial: usage.vial,
                                    ),
                                    onToggleActive: () =>
                                        deps.vialRepository.setVialActive(
                                          usage.vial.id,
                                          isActive: true,
                                        ),
                                    onDelete: () =>
                                        _confirmDeleteVial(context, usage.vial),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _VialInventoryTile extends StatelessWidget {
  const _VialInventoryTile({
    required this.usage,
    required this.copy,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
  });

  final VialUsage usage;
  final StealthCopy copy;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vial = usage.vial;
    final remaining = usage.estimatedRemainingMl;

    final subtitleParts = <String>[
      if (!copy.stealthMode) vial.ester.shortName,
      '${formatCleanDecimal(vial.concentrationMgPerMl, maxDecimals: 1)} mg/mL',
      if (remaining != null && vial.totalVolumeMl != null)
        '${remaining.toStringAsFixed(2)} / ${vial.totalVolumeMl!.toStringAsFixed(2)} mL left'
      else
        '${usage.totalDrawnMl.toStringAsFixed(2)} mL drawn',
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vial.label,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleParts.join(' · '),
                  style: AppTheme.tabular(
                    theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Vial actions',
            onSelected: (action) {
              switch (action) {
                case 'edit':
                  onEdit();
                case 'toggle':
                  onToggleActive();
                case 'delete':
                  onDelete();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(
                value: 'toggle',
                child: Text(vial.isActive ? 'Archive' : 'Reactivate'),
              ),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}
