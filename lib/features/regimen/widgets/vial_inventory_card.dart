// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/repositories/vial_repository.dart';
import 'package:pinpoint/features/log_shot/widgets/dose_volume_converter.dart';

import 'vial_form_dialog.dart';

/// Card managing active and archived multi-dose vials/supplies.
class VialInventoryCard extends StatelessWidget {
  /// Creates a [VialInventoryCard].
  const VialInventoryCard({super.key, required this.copy});

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  Future<void> _confirmDeleteVial(BuildContext context, Vial vial) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete "${vial.label}"?'),
        content: Text(copy.deleteSupplyBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(copy.deleteSupplyConfirmLabel),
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: StreamBuilder<List<VialUsage>>(
          stream: deps.vialRepository.watchVialsWithUsage(activeOnly: false),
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
                        copy.suppliesSectionTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      key: const Key('add_vial_button'),
                      onPressed: () => VialFormDialog.show(context, copy: copy),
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
                      copy.emptySuppliesMessage,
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
                      onToggleActive: () => deps.vialRepository.setVialActive(
                        usage.vial.id,
                        isActive: false,
                      ),
                      onDelete: () => _confirmDeleteVial(context, usage.vial),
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
                            onToggleActive: () => deps.vialRepository
                                .setVialActive(usage.vial.id, isActive: true),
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
      copy.formatStrength(
        formatCleanDecimal(vial.concentrationMgPerMl, maxDecimals: 1),
      ),
      if (remaining != null && vial.totalVolumeMl != null)
        copy.remainingVolumeText(remaining, vial.totalVolumeMl!)
      else
        copy.drawnVolumeText(usage.totalDrawnMl, usage.injectionCount),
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
            tooltip: copy.stealthMode ? 'Supply actions' : 'Vial actions',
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
