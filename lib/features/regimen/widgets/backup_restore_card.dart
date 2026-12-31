// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';
import 'package:pinpoint/data/export/backup_service.dart';

/// Modular Regimen card exposing OS file-picker JSON backup export and
/// pre-validated atomic restore.
class BackupRestoreCard extends StatefulWidget {
  /// Creates a [BackupRestoreCard].
  const BackupRestoreCard({super.key, required this.copy});

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  @override
  State<BackupRestoreCard> createState() => _BackupRestoreCardState();
}

class _BackupRestoreCardState extends State<BackupRestoreCard> {
  bool _busy = false;

  Future<void> _exportJson() async {
    final deps = AppScope.of(context);
    setState(() => _busy = true);
    try {
      final jsonString = await deps.backupService.exportToJsonString(
        exportedAt: deps.clock(),
      );
      final stamp = DateFormat('yyyy-MM-dd').format(deps.clock().toLocal());
      final bytes = Uint8List.fromList(utf8.encode(jsonString));

      final uri = await deps.appLockService.runWithoutRelocking(
        () => FilePicker.saveFile(
          dialogTitle: 'Export Pinpoint Backup',
          fileName: 'pinpoint_backup_$stamp.json',
          bytes: bytes,
          mimeType: 'application/json',
        ),
      );
      if (!mounted) return;
      if (uri != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup exported successfully.')),
        );
      }
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _importJson() async {
    final deps = AppScope.of(context);
    setState(() => _busy = true);
    try {
      final picked = await deps.appLockService.runWithoutRelocking(
        () => FilePicker.pickFile(
          dialogTitle: 'Import Pinpoint Backup',
          type: FileType.custom,
          allowedExtensions: const ['json'],
        ),
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      final rawJson = utf8.decode(bytes);
      final preview = deps.backupService.inspectBackupJson(rawJson);

      if (!mounted) return;
      final exportedDate = DateFormat('MMM d, yyyy · h:mm a').format(
        DateTime.fromMillisecondsSinceEpoch(
          preview.exportedAtUtcMs,
          isUtc: true,
        ).toLocal(),
      );
      final copy = widget.copy;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Restore backup?'),
          content: Text(
            'Schema v${preview.schemaVersion} backup from $exportedDate:\n\n'
            '• ${preview.vialsCount} ${copy.stealthMode ? 'supplies' : 'vials'}\n'
            '• ${preview.injectionsCount} ${copy.stealthMode ? 'entries' : 'shots'}\n'
            '• ${preview.labResultsCount} ${copy.stealthMode ? 'metrics' : 'labs'}\n'
            '• ${preview.checkInsCount} check-ins\n\n'
            'This replaces all current local records atomically. '
            'Device App Lock stays unchanged.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('confirm_restore_button'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );

      if (!(confirmed ?? false) || !mounted) return;

      await deps.backupService.importFromJsonString(rawJson);
      await deps.reminderCoordinator.syncNow();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restored successfully.')),
      );
    } on BackupFormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invalid backup file: ${e.message}')),
      );
    } on FormatException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not read UTF-8 JSON: ${e.message}')),
      );
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Import failed: $e')));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.copy.backupSectionTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.copy.backupSectionSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.tonalIcon(
                  key: const Key('backup_export_button'),
                  onPressed: _busy ? null : _exportJson,
                  icon: const Icon(Icons.upload_file_rounded, size: 18),
                  label: const Text('Export JSON'),
                ),
                OutlinedButton.icon(
                  key: const Key('backup_import_button'),
                  onPressed: _busy ? null : _importJson,
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Import JSON'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
