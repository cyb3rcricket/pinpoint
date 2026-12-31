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
import 'package:pinpoint/data/repositories/check_in_repository.dart';

import '../check_in_sheet.dart';

/// Compact Dashboard card summarizing today's daily check-in and opening
/// [CheckInSheet] on tap.
class TodayCheckInCard extends StatelessWidget {
  /// Creates a [TodayCheckInCard].
  const TodayCheckInCard({super.key, required this.copy});

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final todayKey = CheckInRepository.formatDateKey(deps.clock().toLocal());

    return StreamBuilder<CheckIn?>(
      stream: deps.checkInRepository.watchCheckInForDate(todayKey),
      builder: (context, snapshot) {
        final checkIn = snapshot.data;

        return Card(
          child: InkWell(
            key: const Key('today_check_in_card'),
            borderRadius: BorderRadius.circular(22),
            onTap: () => CheckInSheet.show(
              context,
              dateKey: todayKey,
              existingCheckIn: checkIn,
              copy: copy,
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.mood_rounded,
                        size: 18,
                        color: scheme.secondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          copy.todayCheckInTitle,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        checkIn == null ? 'Log' : 'Edit',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (checkIn == null)
                    Text(
                      'How are you feeling today? Tap to log mood, energy, or tags.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    )
                  else ...[
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        if (checkIn.moodScore != null)
                          Text(
                            '${copy.checkInMoodLabel} ${checkIn.moodScore}/5',
                            style: AppTheme.tabular(
                              theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (checkIn.energyScore != null)
                          Text(
                            '${copy.checkInEnergyLabel} ${checkIn.energyScore}/5',
                            style: AppTheme.tabular(
                              theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (checkIn.tagsJson.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final tag in checkIn.tagsJson)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                tag,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: scheme.onSecondaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (checkIn.notes.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        checkIn.notes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
