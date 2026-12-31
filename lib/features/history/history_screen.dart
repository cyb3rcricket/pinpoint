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
import 'package:pinpoint/data/repositories/check_in_repository.dart';
import 'package:pinpoint/features/check_ins/check_in_sheet.dart';
import 'package:pinpoint/features/log_shot/log_shot_sheet.dart';
import 'package:pinpoint/features/log_shot/widgets/dose_volume_converter.dart';

enum _HistorySegment { shots, checkIns }

/// Chronological log of past injections and daily check-ins supporting
/// tap-to-edit and swipe-or-button deletion with confirmation.
class HistoryScreen extends StatefulWidget {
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

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  _HistorySegment _segment = _HistorySegment.shots;

  Future<bool> _confirmDeleteShot(BuildContext context, Injection shot) async {
    final copy = widget.copy;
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

  Future<bool> _confirmDeleteCheckIn(
    BuildContext context,
    CheckIn checkIn,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete check-in?'),
        content: Text('Remove check-in for ${checkIn.dateKey}?'),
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
    final copy = widget.copy;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_HistorySegment>(
              key: const Key('history_segment_toggle'),
              segments: [
                ButtonSegment(
                  value: _HistorySegment.shots,
                  label: Text(
                    copy.historyShotsSegment,
                    key: const Key('history_segment_shots'),
                  ),
                ),
                ButtonSegment(
                  value: _HistorySegment.checkIns,
                  label: Text(
                    copy.historyCheckInsSegment,
                    key: const Key('history_segment_check_ins'),
                  ),
                ),
              ],
              selected: {_segment},
              onSelectionChanged: (sel) => setState(() => _segment = sel.first),
            ),
          ),
        ),
        Expanded(
          child: _segment == _HistorySegment.shots
              ? _buildShotsList(context)
              : _buildCheckInsList(context),
        ),
      ],
    );
  }

  Widget _buildShotsList(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final copy = widget.copy;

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
              padding: const EdgeInsets.fromLTRB(32, 32, 32, 104),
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
                    onPressed: widget.onLogShotRequested,
                    icon: const Icon(Icons.add_rounded),
                    label: Text(copy.logActionLabel),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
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
              confirmDismiss: (_) => _confirmDeleteShot(context, shot),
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
                            final ok = await _confirmDeleteShot(context, shot);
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

  Widget _buildCheckInsList(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final copy = widget.copy;

    return StreamBuilder<List<CheckIn>>(
      stream: deps.checkInRepository.watchAllCheckIns(descending: true),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final checkIns = snapshot.data!;
        if (checkIns.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(32, 32, 32, 104),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.mood_rounded, size: 46, color: scheme.outline),
                  const SizedBox(height: 14),
                  Text(
                    'No check-ins yet',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Record today\'s mood, energy, or tags to start your check-in log.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.tonalIcon(
                    key: const Key('empty_log_check_in_button'),
                    onPressed: () {
                      final todayKey = CheckInRepository.formatDateKey(
                        deps.clock().toLocal(),
                      );
                      CheckInSheet.show(context, dateKey: todayKey, copy: copy);
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: Text(copy.logCheckInActionLabel),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
          itemCount: checkIns.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = checkIns[index];

            return Dismissible(
              key: ValueKey('history_check_in_${item.id}'),
              direction: DismissDirection.endToStart,
              confirmDismiss: (_) => _confirmDeleteCheckIn(context, item),
              onDismissed: (_) =>
                  deps.checkInRepository.deleteCheckInByDateKey(item.dateKey),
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
                  key: Key('check_in_item_${item.dateKey}'),
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => CheckInSheet.show(
                    context,
                    dateKey: item.dateKey,
                    existingCheckIn: item,
                    copy: copy,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.dateKey,
                                style: AppTheme.tabular(
                                  theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 12,
                                runSpacing: 4,
                                children: [
                                  if (item.moodScore != null)
                                    Text(
                                      '${copy.checkInMoodLabel} ${item.moodScore}/5',
                                      style: AppTheme.tabular(
                                        theme.textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  if (item.energyScore != null)
                                    Text(
                                      '${copy.checkInEnergyLabel} ${item.energyScore}/5',
                                      style: AppTheme.tabular(
                                        theme.textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (item.tagsJson.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final tag in item.tagsJson)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: scheme.secondaryContainer,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          tag,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color:
                                                    scheme.onSecondaryContainer,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              if (item.notes.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  item.notes,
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
                          tooltip: 'Delete',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: scheme.onSurfaceVariant,
                          ),
                          onPressed: () async {
                            final ok = await _confirmDeleteCheckIn(
                              context,
                              item,
                            );
                            if (ok) {
                              await deps.checkInRepository
                                  .deleteCheckInByDateKey(item.dateKey);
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
