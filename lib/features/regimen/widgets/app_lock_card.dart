// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/material.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/theme/stealth_copy.dart';

/// Modular Regimen card toggling device-local biometric/passcode app lock.
///
/// The preference lives strictly in `flutter_secure_storage` and is excluded
/// from JSON backups so restoring onto another device never locks the user out.
class AppLockCard extends StatefulWidget {
  /// Creates an [AppLockCard].
  const AppLockCard({super.key, required this.copy});

  /// Normal vs. stealth label resolver.
  final StealthCopy copy;

  @override
  State<AppLockCard> createState() => _AppLockCardState();
}

class _AppLockCardState extends State<AppLockCard> {
  bool _checking = true;
  bool _available = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAvailability());
  }

  Future<void> _checkAvailability() async {
    if (!mounted) return;
    final available = await AppScope.of(
      context,
    ).appLockService.isAuthAvailable();
    if (!mounted) return;
    setState(() {
      _available = available;
      _checking = false;
    });
  }

  Future<void> _toggleLock(bool targetEnabled) async {
    final service = AppScope.of(context).appLockService;
    if (!_available && targetEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Biometric or device passcode lock is unavailable on this device.',
          ),
        ),
      );
      return;
    }

    if (!targetEnabled) {
      final available = await service.isAuthAvailable();
      if (!mounted) return;
      if (!available) {
        setState(() => _available = false);
        await service.setLockEnabled(false);
        return;
      }
    }

    final ok = await service.runWithoutRelocking(
      () => service.authenticate(
        reason: targetEnabled
            ? 'Confirm identity to enable App Lock'
            : 'Confirm identity to disable App Lock',
      ),
    );
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Authentication failed — App Lock setting unchanged.'),
        ),
      );
      return;
    }

    await service.setLockEnabled(targetEnabled);
  }

  @override
  Widget build(BuildContext context) {
    final service = AppScope.of(context).appLockService;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.copy.appLockSectionTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            ValueListenableBuilder<bool>(
              valueListenable: service.lockEnabledNotifier,
              builder: (context, isEnabled, _) {
                final subtitle = _checking
                    ? 'Checking device security capabilities...'
                    : (_available
                          ? 'Require biometrics or passcode when returning to the app. Stored only on this device.'
                          : 'Biometric/passcode authentication is unavailable on this device.');

                return SwitchListTile(
                  key: const Key('app_lock_switch'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Lock on background',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  value: isEnabled,
                  onChanged: _checking || (!_available && !isEnabled)
                      ? null
                      : _toggleLock,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
