// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/notifications/reminder_service.dart';
import 'package:pinpoint/core/theme/app_theme.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';

/// Modular Regimen card controlling offline local shot reminders.
class RemindersCard extends StatelessWidget {
  /// Creates a [RemindersCard].
  const RemindersCard({super.key, required this.settings, required this.copy});

  /// Active singleton regimen settings.
  final RegimenSettings settings;

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  Future<void> _toggleReminders(BuildContext context, bool enabled) async {
    final deps = AppScope.of(context);
    if (!enabled) {
      await deps.settingsRepository.updateSettings(remindersEnabled: false);
      return;
    }

    final granted = await deps.reminderService.requestPermissions();
    if (!context.mounted) return;

    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications permission unavailable or denied on this device.',
          ),
        ),
      );
      return;
    }

    await deps.settingsRepository.updateSettings(remindersEnabled: true);
  }

  Future<void> _pickTime(BuildContext context) async {
    final initialHour = settings.reminderMinutesFromMidnight ~/ 60;
    final initialMinute = settings.reminderMinutesFromMidnight % 60;

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: initialMinute),
    );
    if (picked == null || !context.mounted) return;

    final minutes = picked.hour * 60 + picked.minute;
    await AppScope.of(
      context,
    ).settingsRepository.updateSettings(reminderMinutesFromMidnight: minutes);
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final timeOfDay = TimeOfDay(
      hour: settings.reminderMinutesFromMidnight ~/ 60,
      minute: settings.reminderMinutesFromMidnight % 60,
    );
    final formattedTime = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(timeOfDay);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              copy.remindersSectionTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            SwitchListTile.adaptive(
              key: const Key('reminders_enabled_switch'),
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Enable reminders',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(copy.remindersToggleSubtitle),
              value: settings.remindersEnabled,
              onChanged: (enabled) => _toggleReminders(context, enabled),
            ),
            const SizedBox(height: 6),
            InkWell(
              key: const Key('reminder_time_button'),
              borderRadius: BorderRadius.circular(14),
              onTap: () => _pickTime(context),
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
                      Icons.notifications_none_rounded,
                      size: 18,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Reminder time',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      formattedTime,
                      style: AppTheme.tabular(
                        theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (settings.remindersEnabled) ...[
              const SizedBox(height: 10),
              StreamBuilder<Injection?>(
                stream: deps.injectionRepository.watchLatestInjection(),
                builder: (context, snapshot) {
                  final plan = ReminderService.computeNextReminder(
                    latestInjection: snapshot.data,
                    settings: settings,
                    now: deps.clock(),
                  );
                  final previewText = plan == null
                      ? (copy.stealthMode
                            ? 'Log an entry to schedule the next reminder.'
                            : 'Log a shot to schedule the next reminder.')
                      : 'Next: ${DateFormat('EEE, MMM d · h:mm a').format(plan.scheduledAtUtc.toLocal())}';
                  return Text(
                    previewText,
                    style: AppTheme.tabular(
                      theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
