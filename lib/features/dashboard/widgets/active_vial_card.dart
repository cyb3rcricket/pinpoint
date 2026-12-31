// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/repositories/vial_repository.dart';

/// Compact Dashboard card summarizing the primary active vial's concentration,
/// cumulative drawn volume, and estimated remaining `mL`.
class ActiveVialCard extends StatelessWidget {
  /// Creates an [ActiveVialCard].
  const ActiveVialCard({
    super.key,
    required this.activeVials,
    required this.copy,
  });

  /// Active vials with usage summaries (`activeVials.first` is displayed
  /// prominently).
  final List<VialUsage> activeVials;

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  @override
  Widget build(BuildContext context) {
    if (activeVials.isEmpty) {
      return const SizedBox.shrink();
    }

    final primary = activeVials.first;
    final vial = primary.vial;
    final remaining = primary.estimatedRemainingMl;
    final total = vial.totalVolumeMl;

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final double? progress = (remaining != null && total != null && total > 0)
        ? (remaining / total).clamp(0.0, 1.0)
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.medication_liquid_rounded,
                  size: 18,
                  color: scheme.tertiary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    copy.activeVialTitle,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (activeVials.length > 1)
                  Text(
                    '+${activeVials.length - 1} more',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    vial.label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    copy.stealthMode
                        ? copy.formatStrength(
                            vial.concentrationMgPerMl.toStringAsFixed(0),
                          )
                        : '${vial.ester.shortName} · ${copy.formatStrength(vial.concentrationMgPerMl.toStringAsFixed(0))}',
                    style: AppTheme.tabular(
                      theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (progress != null && remaining != null && total != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: scheme.surfaceContainerHigh,
                  valueColor: AlwaysStoppedAnimation<Color>(scheme.tertiary),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      copy.remainingVolumeText(remaining, total),
                      key: const Key('active_vial_remaining_text'),
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.tabular(
                        theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${primary.injectionCount} ${primary.injectionCount == 1 ? 'use' : 'uses'}',
                    style: AppTheme.tabular(
                      theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ] else
              Text(
                copy.drawnVolumeText(
                  primary.totalDrawnMl,
                  primary.injectionCount,
                ),
                style: AppTheme.tabular(
                  theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
