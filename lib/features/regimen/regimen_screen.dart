// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/db/app_database.dart';

import 'widgets/app_lock_card.dart';
import 'widgets/appearance_privacy_card.dart';
import 'widgets/backup_restore_card.dart';
import 'widgets/reminders_card.dart';
import 'widgets/target_regimen_card.dart';
import 'widgets/vial_inventory_card.dart';

/// Regimen configuration, appearance (`System / Light / Dark`), display unit
/// (`pg/mL` / `pmol/L`), stealth mode, reminders, app lock, vial inventory,
/// and JSON backup/restore.
class RegimenScreen extends StatelessWidget {
  /// Creates a [RegimenScreen].
  const RegimenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);

    return StreamBuilder<RegimenSettings>(
      stream: deps.settingsRepository.watchSettings(),
      builder: (context, settingsSnap) {
        if (!settingsSnap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final settings = settingsSnap.data!;
        final copy = StealthCopy(stealthMode: settings.stealthMode);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            AppearancePrivacyCard(settings: settings, copy: copy),
            const SizedBox(height: 14),
            TargetRegimenCard(settings: settings, copy: copy),
            const SizedBox(height: 14),
            RemindersCard(settings: settings, copy: copy),
            const SizedBox(height: 14),
            AppLockCard(copy: copy),
            const SizedBox(height: 14),
            VialInventoryCard(copy: copy),
            const SizedBox(height: 14),
            BackupRestoreCard(copy: copy),
          ],
        );
      },
    );
  }
}
