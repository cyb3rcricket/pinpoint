// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/pk/lab_comparison.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/repositories/injection_repository.dart';
import 'package:pinpoint/features/log_shot/widgets/dose_volume_converter.dart';

import 'log_lab_sheet.dart';

/// Displays blood laboratory results with signed `Actual vs. Model` deltas
/// computed via [PkModel.concentrationAt] (365-day lookback).
class LabsScreen extends StatelessWidget {
  /// Creates a [LabsScreen].
  const LabsScreen({
    super.key,
    required this.copy,
    required this.onLogLabRequested,
  });

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  /// Callback opening the log-lab sheet from the empty state CTA.
  final VoidCallback onLogLabRequested;

  Future<bool> _confirmDelete(
    BuildContext context,
    LabResult lab,
    ConcentrationUnit displayUnit,
  ) async {
    final displayVal = UnitConverters.convertConcentration(
      lab.estradiolPgMl,
      from: ConcentrationUnit.pgMl,
      to: displayUnit,
    );
    final formattedValue =
        '${NumberFormat('#,##0.#').format(displayVal)} ${copy.concentrationUnitSymbol(displayUnit)}';
    final formattedDate = DateFormat('MMM d, yyyy · h:mm a').format(
      DateTime.fromMillisecondsSinceEpoch(
        lab.drawnAtUtcMs,
        isUtc: true,
      ).toLocal(),
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(copy.deleteLabTitle),
        content: Text(copy.deleteLabBody(formattedValue, formattedDate)),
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

    return StreamBuilder<RegimenSettings>(
      stream: deps.settingsRepository.watchSettings(),
      builder: (context, settingsSnap) {
        if (!settingsSnap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final settings = settingsSnap.data!;
        final displayUnit = settings.displayUnit;

        return StreamBuilder<List<Injection>>(
          stream: deps.injectionRepository.watchAllInjections(),
          builder: (context, injectionsSnap) {
            final allEvents = (injectionsSnap.data ?? const <Injection>[])
                .toInjectionEvents();

            return StreamBuilder<List<LabResult>>(
              stream: deps.labResultRepository.watchAllLabResults(
                descending: true,
              ),
              builder: (context, labsSnap) {
                if (!labsSnap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final labs = labsSnap.data!;
                if (labs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.science_outlined,
                            size: 46,
                            color: scheme.outline,
                          ),
                          const SizedBox(height: 14),
                          Text(
                            copy.labsEmptyTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            copy.labsEmptyBody,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.tonalIcon(
                            onPressed: onLogLabRequested,
                            icon: const Icon(Icons.add_rounded),
                            label: Text(copy.logLabActionLabel),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  itemCount: labs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final lab = labs[index];
                    final drawnAtUtc = DateTime.fromMillisecondsSinceEpoch(
                      lab.drawnAtUtcMs,
                      isUtc: true,
                    );
                    final lookbackStartUtc = drawnAtUtc.subtract(
                      InjectionRepository.defaultPkLookback,
                    );
                    final relevantEvents = allEvents.where((e) {
                      final t = e.timestamp.toUtc();
                      return !t.isBefore(lookbackStartUtc) &&
                          !t.isAfter(drawnAtUtc);
                    });

                    final comparison = LabComparison.evaluate(
                      actualPgMl: lab.estradiolPgMl,
                      drawnAt: drawnAtUtc,
                      injections: relevantEvents,
                      baselinePgMl: settings.baselinePgMl,
                    );

                    final displayActual = UnitConverters.convertConcentration(
                      comparison.actualPgMl,
                      from: ConcentrationUnit.pgMl,
                      to: displayUnit,
                    );
                    final displayPredicted =
                        UnitConverters.convertConcentration(
                          comparison.predictedPgMl,
                          from: ConcentrationUnit.pgMl,
                          to: displayUnit,
                        );
                    final unitLabel = copy.concentrationUnitSymbol(displayUnit);
                    final percentText = comparison.formatPercentDelta();

                    return Dismissible(
                      key: ValueKey('lab_result_${lab.id}'),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (_) =>
                          _confirmDelete(context, lab, displayUnit),
                      onDismissed: (_) =>
                          deps.labResultRepository.deleteLabResult(lab.id),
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
                          key: Key('lab_item_${lab.id}'),
                          borderRadius: BorderRadius.circular(22),
                          onTap: () =>
                              LogLabSheet.show(context, existingLab: lab),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 14,
                                  height: 14,
                                  margin: const EdgeInsets.only(top: 5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: lab.isTroughDraw
                                        ? scheme.tertiary
                                        : Colors.transparent,
                                    border: Border.all(
                                      color: scheme.tertiary,
                                      width: 2.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            '${NumberFormat('#,##0').format(displayActual.round())} $unitLabel',
                                            style: AppTheme.tabular(
                                              theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: scheme.tertiaryContainer,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              lab.isTroughDraw
                                                  ? copy.troughBadgeLabel
                                                  : copy.nonTroughBadgeLabel,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: scheme
                                                        .onTertiaryContainer,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                          ),
                                          if (comparison.percentDelta != null)
                                            Container(
                                              key: Key('lab_delta_${lab.id}'),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color:
                                                    scheme.surfaceContainerHigh,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '$percentText ${copy.actualVsModelLabel}',
                                                style: AppTheme.tabular(
                                                  theme.textTheme.labelSmall
                                                      ?.copyWith(
                                                        color: scheme.onSurface,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        '${DateFormat('EEE, MMM d, yyyy · h:mm a').format(drawnAtUtc.toLocal())}'
                                        ' · Est. ${NumberFormat('#,##0').format(displayPredicted.round())} $unitLabel',
                                        style: AppTheme.tabular(
                                          theme.textTheme.bodySmall?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                      if (lab.testosteroneNgDl != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          '${copy.stealthMode ? 'Secondary' : 'Testosterone'}: '
                                          '${formatCleanDecimal(lab.testosteroneNgDl!, maxDecimals: 1)} '
                                          '${copy.secondaryLabUnitSuffix}',
                                          style: AppTheme.tabular(
                                            theme.textTheme.labelMedium
                                                ?.copyWith(
                                                  color: scheme.onSurface,
                                                ),
                                          ),
                                        ),
                                      ],
                                      if (lab.notes.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          lab.notes,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                                fontStyle: FontStyle.italic,
                                              ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                IconButton(
                                  key: Key('delete_lab_button_${lab.id}'),
                                  tooltip: 'Delete',
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  onPressed: () async {
                                    final ok = await _confirmDelete(
                                      context,
                                      lab,
                                      displayUnit,
                                    );
                                    if (ok) {
                                      await deps.labResultRepository
                                          .deleteLabResult(lab.id);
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
          },
        );
      },
    );
  }
}
