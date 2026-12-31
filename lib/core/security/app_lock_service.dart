// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Device-local key-value persistence adapter for app lock preferences.
abstract interface class LockPreferenceStore {
  /// Reads the stored string for [key], or `null` if absent.
  Future<String?> read(String key);

  /// Persists [value] under [key].
  Future<void> write(String key, String value);
}

/// Platform biometric/device-credential authentication adapter.
abstract interface class BiometricAuthenticator {
  /// Whether this device supports biometric or passcode authentication.
  Future<bool> isAuthAvailable();

  /// Prompts the user to authenticate with [reason].
  Future<bool> authenticate({required String reason});
}

class _FlutterSecureStorageAdapter implements LockPreferenceStore {
  _FlutterSecureStorageAdapter()
    : _storage = const FlutterSecureStorage(
        mOptions: MacOsOptions(usesDataProtectionKeychain: false),
      );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } on UnsupportedError {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } on MissingPluginException {
      // Ignore on unsupported desktop/test environments.
    } on PlatformException {
      // Ignore transient keychain write failures.
    } on UnsupportedError {
      // Ignore on unsupported platforms.
    }
  }
}

class _LocalAuthAdapter implements BiometricAuthenticator {
  _LocalAuthAdapter() : _auth = LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isAuthAvailable() async {
    if (kIsWeb) return false;
    try {
      final supported = await _auth.isDeviceSupported();
      final canBiometrics = await _auth.canCheckBiometrics;
      return supported || canBiometrics;
    } on LocalAuthException {
      return false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on UnsupportedError {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    if (kIsWeb) return false;
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on UnsupportedError {
      return false;
    }
  }
}

/// Manages strictly device-local biometric/device-credential app lock state.
///
/// Stored exclusively via `flutter_secure_storage` and intentionally excluded
/// from Drift SQLite and JSON backups so restoring a backup on another device
/// never locks the user out.
class AppLockService {
  /// Creates an [AppLockService] backed by platform plugins or injected test
  /// adapters.
  AppLockService({
    LockPreferenceStore? store,
    BiometricAuthenticator? authenticator,
  }) : _store = store ?? _FlutterSecureStorageAdapter(),
       _authenticator = authenticator ?? _LocalAuthAdapter();

  /// Storage key inside `flutter_secure_storage`.
  static const String lockEnabledStorageKey = 'pinpoint_app_lock_enabled';

  final LockPreferenceStore _store;
  final BiometricAuthenticator _authenticator;

  /// Reactive mirror of the persisted app lock toggle for UI cards.
  final ValueNotifier<bool> lockEnabledNotifier = ValueNotifier<bool>(false);

  int _suppressRelockDepth = 0;

  /// Whether transient background transitions (e.g., OS `file_picker` dialogs)
  /// should currently be ignored by the app lock gate.
  bool get isRelockSuppressed => _suppressRelockDepth > 0;

  /// Reads whether app lock is enabled on this device and syncs
  /// [lockEnabledNotifier].
  Future<bool> isLockEnabled() async {
    final raw = await _store.read(lockEnabledStorageKey);
    final enabled = raw == 'true';
    lockEnabledNotifier.value = enabled;
    return enabled;
  }

  /// Persists whether app lock is enabled on this device and syncs
  /// [lockEnabledNotifier].
  Future<void> setLockEnabled(bool enabled) async {
    await _store.write(lockEnabledStorageKey, enabled ? 'true' : 'false');
    lockEnabledNotifier.value = enabled;
  }

  /// Whether biometric or device-credential authentication is available.
  Future<bool> isAuthAvailable() => _authenticator.isAuthAvailable();

  /// Prompts the user to authenticate via biometrics or device passcode.
  Future<bool> authenticate({required String reason}) =>
      _authenticator.authenticate(reason: reason);

  /// Runs an external OS modal flow (such as `file_picker`) while temporarily
  /// suppressing automatic background re-locking.
  Future<T> runWithoutRelocking<T>(Future<T> Function() action) async {
    _suppressRelockDepth++;
    try {
      return await action();
    } finally {
      _suppressRelockDepth = _suppressRelockDepth > 0
          ? _suppressRelockDepth - 1
          : 0;
    }
  }

  /// Releases the internal notifier.
  void dispose() {
    lockEnabledNotifier.dispose();
  }
}
