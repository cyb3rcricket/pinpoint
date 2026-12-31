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
import 'package:pinpoint/features/log_shot/log_shot_sheet.dart';
import 'package:pinpoint/features/log_shot/widgets/dose_volume_converter.dart';

/// Chronological log of past injections supporting tap-to-edit and
/// swipe-or-button deletion with confirmation.
class HistoryScreen extends StatelessWidget {
  /// Creates a [HistoryScreen].
  const HistoryScreen({
    super.key,
    required this.copy,
    required this.onLogShotRequested,
  });

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  /// Callback opening the quick shot logger from the empty state CTA.
  final VoidCallback onLogShotRequested;

  Future<bool> _confirmDelete(BuildContext context, Injection shot) async {
    final formattedDate = DateFormat('MMM d, yyyy · h:mm a').format(
      DateTime.fromMillisecondsSinceEpoch(
        shot.timestampUtcMs,
        isUtc: true,
      ).toLocal(),
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(copy.deleteShotTitle),
        content: Text(
          copy.deleteShotBody(
            copy.formatDose(formatCleanDecimal(shot.doseMg, maxDecimals: 2)),
            formattedDate,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return StreamBuilder<List<Injection>>(
      stream: deps.injectionRepository.watchAllInjections(descending: true),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final injections = snapshot.data!;
        if (injections.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history_rounded, size: 46, color: scheme.outline),
                  const SizedBox(height: 14),
                  Text(
                    copy.emptyHistoryTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    copy.emptyHistoryBody,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.tonalIcon(
                    onPressed: onLogShotRequested,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(copy.logActionLabel),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          itemCount: injections.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final shot = injections[index];
            final localTime = DateTime.fromMillisecondsSinceEpoch(
              shot.timestampUtcMs,
              isUtc: true,
            ).toLocal();

            final doseText = copy.formatDose(
              formatCleanDecimal(shot.doseMg, maxDecimals: 2),
            );
            final String? volumeSubtitle;
            if (shot.drawnMl != null) {
              final units = UnitConverters.volumeMlToU100Units(shot.drawnMl!);
              volumeSubtitle =
                  '${formatCleanDecimal(shot.drawnMl!, maxDecimals: 3)} ${copy.volumeUnitSuffix} '
                  '(${formatCleanDecimal(units, maxDecimals: 1)} ${copy.u100UnitSuffix})';
            } else {
              volumeSubtitle = null;
            }

            return Dismissible(
              key: ValueKey('history_shot_${shot.id}'),
              direction: DismissDirection.endToStart,
              confirmDismiss: (_) => _confirmDelete(context, shot),
              onDismissed: (_) =>
                  deps.injectionRepository.deleteInjection(shot.id),
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: scheme.onErrorContainer,
                ),
              ),
              child: Card(
                child: InkWell(
                  key: Key('history_item_${shot.id}'),
                  borderRadius: BorderRadius.circular(22),
                  onTap: () =>
                      LogShotSheet.show(context, existingInjection: shot),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            copy.esterShortLabel(shot.ester),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.onPrimaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    doseText,
                                    style: AppTheme.tabular(
                                      theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (volumeSubtitle != null) ...[
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        '· $volumeSubtitle',
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.tabular(
                                          theme.textTheme.bodySmall?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat(
                                  'EEE, MMM d, yyyy · h:mm a',
                                ).format(localTime),
                                style: AppTheme.tabular(
                                  theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${copy.routeShortLabel(shot.route)} · '
                                '${shot.injectionSite == null ? (copy.stealthMode ? 'Zone unspecified' : 'Site unspecified') : copy.siteDisplayName(shot.injectionSite)}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.onSurface,
                                ),
                              ),
                              if (shot.notes.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  shot.notes,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          key: Key('delete_shot_button_${shot.id}'),
                          tooltip: 'Delete',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                          onPressed: () async {
                            final ok = await _confirmDelete(context, shot);
                            if (ok) {
                              await deps.injectionRepository.deleteInjection(
                                shot.id,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
