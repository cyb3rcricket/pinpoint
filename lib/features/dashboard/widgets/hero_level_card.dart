// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pinpoint/core/pk/pk_projection.dart';
import 'package:pinpoint/core/pk/unit_converters.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';

/// Top summary card on the Dashboard showing current estimated serum level,
/// rising/peaking/tapering trend, countdown to next scheduled shot, and last
/// logged injection site.
class HeroLevelCard extends StatelessWidget {
  /// Creates a [HeroLevelCard].
  const HeroLevelCard({
    super.key,
    required this.projection,
    required this.displayUnit,
    required this.displayValue,
    required this.latestInjection,
    required this.copy,
  });

  /// Current historical + projected PK calculation.
  final PkProjectionResult projection;

  /// Active concentration display unit (`pg/mL` or `pmol/L`).
  final ConcentrationUnit displayUnit;

  /// Current estimated concentration already converted into [displayUnit].
  final double displayValue;

  /// Most recent logged injection row, if any.
  final Injection? latestInjection;

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final formattedValue = NumberFormat('#,##0').format(displayValue.round());
    final countdownInfo = _formatCountdown(projection, copy);
    final lastSiteText = copy.siteDisplayName(
      latestInjection?.injectionSite,
      isEmptyHistory: latestInjection == null,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    copy.heroLevelTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _TrendChip(trend: projection.trend, copy: copy),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  formattedValue,
                  key: const Key('hero_concentration_value'),
                  style: AppTheme.tabular(
                    theme.textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                      letterSpacing: -1.0,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  copy.concentrationUnitSymbol(displayUnit),
                  key: const Key('hero_concentration_unit'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Divider(height: 1, color: scheme.outlineVariant),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _MetadataTile(
                    icon: projection.isOverdue
                        ? Icons.schedule_rounded
                        : Icons.event_available_rounded,
                    iconColor: projection.isOverdue
                        ? scheme.secondary
                        : scheme.primary,
                    label: copy.nextShotLabel,
                    primaryValue: countdownInfo.headline,
                    secondaryValue: countdownInfo.subtitle,
                    useTabular: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetadataTile(
                    icon: Icons.place_outlined,
                    iconColor: scheme.tertiary,
                    label: copy.lastSiteLabel,
                    primaryValue: lastSiteText,
                    secondaryValue: latestInjection == null
                        ? null
                        : DateFormat('MMM d · h:mm a').format(
                            DateTime.fromMillisecondsSinceEpoch(
                              latestInjection!.timestampUtcMs,
                              isUtc: true,
                            ).toLocal(),
                          ),
                    useTabular: false,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static ({String headline, String? subtitle}) _formatCountdown(
    PkProjectionResult projection,
    StealthCopy copy,
  ) {
    if (projection.isSteadyStatePreview ||
        projection.timeUntilNextShot == null ||
        projection.rawNextScheduledAt == null) {
      return (headline: copy.noShotsHeadline, subtitle: copy.noShotsSubtitle);
    }

    final remaining = projection.timeUntilNextShot!;
    final scheduledLocal = projection.rawNextScheduledAt!.toLocal();
    final formattedDate = DateFormat(
      'EEE, MMM d · h:mm a',
    ).format(scheduledLocal);

    if (projection.isOverdue) {
      final overdue = remaining.abs();
      if (overdue.inMinutes < 30) {
        return (headline: 'Due now', subtitle: formattedDate);
      }
      return (
        headline: 'Overdue by ${_compactDuration(overdue)}',
        subtitle: formattedDate,
      );
    }

    return (
      headline: 'in ${_compactDuration(remaining)}',
      subtitle: formattedDate,
    );
  }

  static String _compactDuration(Duration d) {
    final totalMinutes = d.inMinutes;
    if (totalMinutes < 60) {
      return '${totalMinutes < 1 ? 1 : totalMinutes}m';
    }
    final days = d.inDays;
    final hours = d.inHours % 24;
    if (days > 0) {
      return hours > 0 ? '${days}d ${hours}h' : '${days}d';
    }
    final mins = totalMinutes % 60;
    return mins > 0 ? '${d.inHours}h ${mins}m' : '${d.inHours}h';
  }
}

class _TrendChip extends StatelessWidget {
  const _TrendChip({required this.trend, required this.copy});

  final PkTrend trend;
  final StealthCopy copy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (IconData icon, Color bg, Color fg) = switch (trend) {
      PkTrend.rising => (
        Icons.trending_up_rounded,
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      PkTrend.peaking => (
        Icons.auto_awesome_rounded,
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      PkTrend.tapering => (
        Icons.trending_down_rounded,
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      PkTrend.baseline => (
        Icons.horizontal_rule_rounded,
        scheme.surfaceContainerHigh,
        scheme.onSurfaceVariant,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 5),
          Text(
            copy.trendLabel(trend),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetadataTile extends StatelessWidget {
  const _MetadataTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.primaryValue,
    required this.secondaryValue,
    required this.useTabular,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String primaryValue;
  final String? secondaryValue;
  final bool useTabular;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final baseValueStyle = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      color: scheme.onSurface,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: iconColor),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          primaryValue,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: useTabular ? AppTheme.tabular(baseValueStyle) : baseValueStyle,
        ),
        if (secondaryValue != null) ...[
          const SizedBox(height: 2),
          Text(
            secondaryValue!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.tabular(
              theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
