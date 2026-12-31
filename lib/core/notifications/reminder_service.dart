// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/repositories/injection_repository.dart';
import 'package:pinpoint/data/repositories/settings_repository.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Immutable notification schedule payload produced by
/// [ReminderService.computeNextReminder].
class ReminderPlan {
  /// Creates an immutable [ReminderPlan].
  const ReminderPlan({
    required this.scheduledAtUtc,
    required this.title,
    required this.body,
  });

  /// Strictly future UTC instant when the reminder should fire.
  final DateTime scheduledAtUtc;

  /// Notification title (neutral when stealth mode is active).
  final String title;

  /// Notification body (zero medical terms when stealth mode is active).
  final String body;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReminderPlan &&
          scheduledAtUtc.isAtSameMomentAs(other.scheduledAtUtc) &&
          title == other.title &&
          body == other.body;

  @override
  int get hashCode =>
      Object.hash(scheduledAtUtc.toUtc().microsecondsSinceEpoch, title, body);

  @override
  String toString() =>
      'ReminderPlan(${scheduledAtUtc.toIso8601String()}, "$title", "$body")';
}

/// Platform notification adapter allowing unit tests to verify scheduling and
/// cancellation without native platform channels.
abstract interface class ReminderNotificationClient {
  /// Initializes the underlying notification plugin once.
  Future<void> initialize();

  /// Requests OS notification permission where required.
  Future<bool> requestPermissions();

  /// Schedules or replaces notification [id] with [plan].
  Future<void> schedule(int id, ReminderPlan plan);

  /// Cancels notification [id] if scheduled.
  Future<void> cancel(int id);
}

/// Default offline adapter backed by `flutter_local_notifications` and
/// `timezone`.
class FlutterLocalNotificationsClient implements ReminderNotificationClient {
  /// Creates a [FlutterLocalNotificationsClient].
  FlutterLocalNotificationsClient({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  bool _available = true;

  static const String _channelId = 'pinpoint_reminders';
  static const String _channelName = 'Schedule Reminders';
  static const String _channelDescription = 'Local on-device reminders.';

  @override
  Future<void> initialize() async {
    if (_initialized || !_available) return;
    if (kIsWeb) {
      _available = false;
      return;
    }

    try {
      tzdata.initializeTimeZones();
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } on MissingPluginException {
      _available = false;
    } on PlatformException {
      _available = false;
    } on UnsupportedError {
      _available = false;
    } on Error {
      // Headless widget/unit tests do not register a platform instance
      // (`LateInitializationError` from `FlutterLocalNotificationsPlatform`).
      _available = false;
    }
  }

  @override
  Future<bool> requestPermissions() async {
    await initialize();
    if (!_available) return false;

    try {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final android = _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
          return await android?.requestNotificationsPermission() ?? true;
        case TargetPlatform.iOS:
          final ios = _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >();
          return await ios?.requestPermissions(
                alert: true,
                badge: false,
                sound: true,
              ) ??
              false;
        case TargetPlatform.macOS:
          final macos = _plugin
              .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin
              >();
          return await macos?.requestPermissions(
                alert: true,
                badge: false,
                sound: true,
              ) ??
              false;
        case TargetPlatform.linux:
        case TargetPlatform.windows:
        case TargetPlatform.fuchsia:
          return false;
      }
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on UnsupportedError {
      return false;
    } on Error {
      return false;
    }
  }

  @override
  Future<void> schedule(int id, ReminderPlan plan) async {
    await initialize();
    if (!_available) return;

    try {
      final scheduledTz = tz.TZDateTime.from(
        plan.scheduledAtUtc.toUtc(),
        tz.UTC,
      );
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(presentBadge: false),
        macOS: DarwinNotificationDetails(presentBadge: false),
      );
      await _plugin.zonedSchedule(
        id: id,
        title: plan.title,
        body: plan.body,
        scheduledDate: scheduledTz,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } on MissingPluginException {
      _available = false;
    } on PlatformException {
      // Ignore transient platform scheduling failures (e.g., revoked alarm access).
    } on UnsupportedError {
      _available = false;
    } on Error {
      _available = false;
    }
  }

  @override
  Future<void> cancel(int id) async {
    await initialize();
    if (!_available) return;

    try {
      await _plugin.cancel(id: id);
    } on MissingPluginException {
      _available = false;
    } on PlatformException {
      // Ignore transient platform cancellation failures.
    } on UnsupportedError {
      _available = false;
    } on Error {
      _available = false;
    }
  }
}

/// Pure schedule planner and platform wrapper for local on-device reminders.
class ReminderService {
  /// Creates a [ReminderService] backed by [client].
  ReminderService({ReminderNotificationClient? client})
    : _client = client ?? FlutterLocalNotificationsClient();

  final ReminderNotificationClient _client;

  /// Fixed notification ID for the single pending next-shot reminder.
  static const int nextShotNotificationId = 1001;

  /// Computes the next strictly future [ReminderPlan] from [latestInjection],
  /// [settings], and [now].
  ///
  /// Returns `null` when reminders are disabled or when no injection has been
  /// logged yet. For overdue shots (or when the configured time of day has
  /// already elapsed today), advances to the next strictly future local
  /// wall-clock occurrence of `reminderMinutesFromMidnight` so `zonedSchedule`
  /// never receives a past timestamp.
  static ReminderPlan? computeNextReminder({
    required Injection? latestInjection,
    required RegimenSettings settings,
    required DateTime now,
  }) {
    if (!settings.remindersEnabled || latestInjection == null) {
      return null;
    }

    final rawIntervalDays = settings.intervalDays;
    if (!rawIntervalDays.isFinite || rawIntervalDays <= 0.0) {
      return null;
    }
    final clampedIntervalDays = rawIntervalDays.clamp(0.25, 3650.0);

    final minutes = settings.reminderMinutesFromMidnight.clamp(0, 1439);
    final hour = minutes ~/ 60;
    final minute = minutes % 60;

    final intervalMicros = (clampedIntervalDays * Duration.microsecondsPerDay)
        .round();
    final rawDueUtc = latestInjection.timestampUtc.add(
      Duration(microseconds: intervalMicros),
    );
    final dueLocal = rawDueUtc.toLocal();
    final nowUtc = now.toUtc();
    final nowLocal = nowUtc.toLocal();

    DateTime candidateLocal = DateTime(
      dueLocal.year,
      dueLocal.month,
      dueLocal.day,
      hour,
      minute,
    );

    // Overdue / past-time guard: always pick a strictly future occurrence.
    if (!candidateLocal.toUtc().isAfter(nowUtc)) {
      candidateLocal = DateTime(
        nowLocal.year,
        nowLocal.month,
        nowLocal.day,
        hour,
        minute,
      );
      if (!candidateLocal.toUtc().isAfter(nowUtc)) {
        candidateLocal = DateTime(
          nowLocal.year,
          nowLocal.month,
          nowLocal.day + 1,
          hour,
          minute,
        );
      }
    }

    final scheduledAtUtc = candidateLocal.toUtc();

    if (settings.stealthMode) {
      return ReminderPlan(
        scheduledAtUtc: scheduledAtUtc,
        title: 'Pinpoint',
        body: 'Scheduled check-in reminder.',
      );
    }

    final doseText = _formatDose(settings.defaultDoseMg);
    return ReminderPlan(
      scheduledAtUtc: scheduledAtUtc,
      title: 'Pinpoint — Shot Reminder',
      body:
          'Your scheduled ${settings.defaultEster.shortName} ($doseText mg) dose is due.',
    );
  }

  /// Requests OS notification permissions.
  Future<bool> requestPermissions() => _client.requestPermissions();

  /// Synchronizes notification [nextShotNotificationId] with the latest
  /// injection and settings. Cancels when [computeNextReminder] returns `null`.
  Future<ReminderPlan?> sync({
    required Injection? latestInjection,
    required RegimenSettings settings,
    required DateTime now,
  }) async {
    final plan = computeNextReminder(
      latestInjection: latestInjection,
      settings: settings,
      now: now,
    );
    if (plan == null) {
      await _client.cancel(nextShotNotificationId);
      return null;
    }
    await _client.schedule(nextShotNotificationId, plan);
    return plan;
  }

  /// Cancels any pending scheduled reminder.
  Future<void> cancelAll() => _client.cancel(nextShotNotificationId);

  static String _formatDose(double value) {
    final fixed = value.toStringAsFixed(2);
    var trimmed = fixed.replaceFirst(RegExp(r'0+$'), '');
    if (trimmed.endsWith('.')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed == '-0' ? '0' : trimmed;
  }
}

/// Keeps the single scheduled local reminder automatically aligned with
/// database changes (new/edited/deleted shots, regimen edits, backup restores,
/// and `stealthMode` toggles).
class ReminderSyncCoordinator {
  /// Creates and starts a [ReminderSyncCoordinator].
  ReminderSyncCoordinator({
    required this._reminderService,
    required this._settingsRepository,
    required this._injectionRepository,
    required this._clock,
  });

  final ReminderService _reminderService;
  final SettingsRepository _settingsRepository;
  final InjectionRepository _injectionRepository;
  final Clock _clock;

  StreamSubscription<RegimenSettings>? _settingsSub;
  StreamSubscription<Injection?>? _latestSub;
  RegimenSettings? _settings;
  Injection? _latestInjection;
  bool _latestLoaded = false;
  bool _started = false;
  bool _disposed = false;
  Future<void> _syncQueue = Future<void>.value();
  int _syncGeneration = 0;

  /// Starts listening to settings and latest injection streams.
  void start() {
    if (_started || _disposed) return;
    _started = true;

    _settingsSub = _settingsRepository.watchSettings().listen((settings) {
      _settings = settings;
      _syncIfReady();
    });

    _latestSub = _injectionRepository.watchLatestInjection().listen((latest) {
      _latestInjection = latest;
      _latestLoaded = true;
      _syncIfReady();
    });
  }

  /// Forces an immediate resync using the latest observed state.
  Future<void> syncNow() async {
    if (_disposed) return;
    final settings = _settings ?? await _settingsRepository.getSettings();
    final latest = _latestLoaded
        ? _latestInjection
        : await _injectionRepository.watchLatestInjection().first;
    if (_disposed) return;
    _settings ??= settings;
    if (!_latestLoaded) {
      _latestInjection = latest;
      _latestLoaded = true;
    }
    await _enqueueSync(_latestInjection, _settings!);
  }

  void _syncIfReady() {
    final settings = _settings;
    if (settings == null || !_latestLoaded || _disposed) return;
    unawaited(_enqueueSync(_latestInjection, settings));
  }

  Future<void> _enqueueSync(
    Injection? latestInjection,
    RegimenSettings settings,
  ) {
    final generation = ++_syncGeneration;
    final next = _syncQueue.catchError((Object _) {}).then((_) async {
      if (_disposed || generation != _syncGeneration) return;
      await _reminderService.sync(
        latestInjection: latestInjection,
        settings: settings,
        now: _clock(),
      );
    });
    _syncQueue = next;
    return next;
  }

  /// Stops stream subscriptions.
  Future<void> dispose() async {
    _disposed = true;
    await _settingsSub?.cancel();
    await _latestSub?.cancel();
  }
}
