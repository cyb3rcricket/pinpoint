// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import 'app_lock_service.dart';

/// Lifecycle-aware privacy curtain and biometric/passcode unlock gate.
///
/// On cold start, renders a neutral curtain until [AppLockService.isLockEnabled]
/// resolves so private Dashboard metrics never flash briefly before locking.
/// Distinguishes visual shielding (`_showCurtain` on `inactive`/`hidden`/
/// `paused`) from full lock (`_isLocked` only on `paused`/`hidden` when NOT
/// currently authenticating) so the OS biometric dialog's own lifecycle never
/// triggers an infinite unlock loop.
class AppLockGate extends StatefulWidget {
  /// Creates an [AppLockGate] protecting [child].
  const AppLockGate({
    super.key,
    required this.lockService,
    required this.child,
  });

  /// Device-local lock state and authenticator service.
  final AppLockService lockService;

  /// Protected application subtree.
  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  bool _initialized = false;
  bool _lockEnabled = false;
  bool _isLocked = false;
  bool _showCurtain = true;
  bool _isAuthenticating = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.lockService.lockEnabledNotifier.addListener(_onLockSettingChanged);
    _bootstrap();
  }

  @override
  void dispose() {
    widget.lockService.lockEnabledNotifier.removeListener(
      _onLockSettingChanged,
    );
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onLockSettingChanged() {
    if (!mounted) return;
    final enabled = widget.lockService.lockEnabledNotifier.value;
    setState(() {
      _lockEnabled = enabled;
      if (!enabled) {
        _isLocked = false;
        _showCurtain = false;
        _statusMessage = null;
      }
    });
  }

  Future<void> _bootstrap() async {
    final enabled = await widget.lockService.isLockEnabled();
    if (!mounted) return;

    if (!enabled) {
      setState(() {
        _initialized = true;
        _lockEnabled = false;
        _isLocked = false;
        _showCurtain = false;
      });
      return;
    }

    final available = await widget.lockService.isAuthAvailable();
    if (!mounted) return;

    if (!available) {
      // Graceful fallback so unavailable hardware never permanently locks out
      // the user.
      setState(() {
        _initialized = true;
        _lockEnabled = true;
        _isLocked = false;
        _showCurtain = false;
      });
      return;
    }

    setState(() {
      _initialized = true;
      _lockEnabled = true;
      _isLocked = true;
      _showCurtain = true;
    });
    unawaited(_triggerUnlock());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_initialized || !_lockEnabled) return;
    if (widget.lockService.isRelockSuppressed) return;

    switch (state) {
      case AppLifecycleState.inactive:
        // Visual privacy shield for app-switcher snapshots without setting
        // `_isLocked = true`, so brief OS biometric prompts do not re-lock.
        if (!_showCurtain) {
          setState(() => _showCurtain = true);
        }
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        setState(() {
          _showCurtain = true;
          if (!_isAuthenticating) {
            _isLocked = true;
            _statusMessage = null;
          }
        });
      case AppLifecycleState.resumed:
        if (!_isLocked) {
          if (_showCurtain) {
            setState(() => _showCurtain = false);
          }
        } else if (!_isAuthenticating) {
          unawaited(_triggerUnlock());
        }
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> _triggerUnlock() async {
    if (_isAuthenticating || !mounted) return;
    final available = await widget.lockService.isAuthAvailable();
    if (!mounted) return;
    if (!available) {
      setState(() {
        _isLocked = false;
        _showCurtain = false;
        _statusMessage = null;
      });
      return;
    }

    setState(() {
      _isAuthenticating = true;
      _statusMessage = null;
    });

    final ok = await widget.lockService.authenticate(
      reason: 'Unlock Pinpoint to view your private records',
    );
    if (!mounted) return;

    setState(() {
      _isAuthenticating = false;
      if (ok) {
        _isLocked = false;
        _showCurtain = false;
        _statusMessage = null;
      } else {
        _isLocked = true;
        _showCurtain = true;
        _statusMessage = 'Authentication was cancelled. Tap Unlock to retry.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Cold-start neutral curtain: never mount or flash protected child data
    // before `isLockEnabled()` resolves.
    if (!_initialized) {
      return ColoredBox(
        key: const Key('app_lock_curtain'),
        color: scheme.surface,
        child: Center(
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              Icons.lock_outline_rounded,
              color: scheme.onPrimaryContainer,
              size: 26,
            ),
          ),
        ),
      );
    }

    final obscured = _isLocked || _showCurtain;
    return Stack(
      children: [
        ExcludeSemantics(
          excluding: obscured,
          child: Focus(
            canRequestFocus: false,
            descendantsAreFocusable: !obscured,
            child: AbsorbPointer(absorbing: obscured, child: widget.child),
          ),
        ),
        if (obscured)
          Positioned.fill(
            key: Key(_isLocked ? 'app_lock_overlay' : 'app_lock_curtain'),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: ColoredBox(
                color: scheme.surface.withValues(
                  alpha: _isLocked ? 0.94 : 0.98,
                ),
                child: SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: _isLocked
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Icon(
                                    Icons.lock_rounded,
                                    size: 28,
                                    color: scheme.onPrimaryContainer,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'Pinpoint is locked',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _statusMessage ?? 'Authenticate to continue.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                FilledButton.icon(
                                  key: const Key('app_lock_unlock_button'),
                                  onPressed: _isAuthenticating
                                      ? null
                                      : _triggerUnlock,
                                  icon: const Icon(Icons.fingerprint_rounded),
                                  label: Text(
                                    _isAuthenticating
                                        ? 'Authenticating...'
                                        : 'Unlock',
                                  ),
                                ),
                              ],
                            )
                          : Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Icon(
                                Icons.shield_outlined,
                                color: scheme.onPrimaryContainer,
                                size: 26,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
