// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/notifications/reminder_service.dart';
import 'package:pinpoint/core/pk/pk_model.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/data/models/administration_route.dart';
import 'package:pinpoint/data/repositories/injection_repository.dart';
import 'package:pinpoint/data/repositories/settings_repository.dart';

class _FakeNotificationClient implements ReminderNotificationClient {
  final List<(int id, ReminderPlan plan)> scheduled = [];
  final List<int> cancelled = [];
  bool permissionResult = true;

  Completer<void>? scheduleGate;
  Completer<void>? scheduleEntered;
  int inFlight = 0;
  int maxInFlight = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => permissionResult;

  @override
  Future<void> schedule(int id, ReminderPlan plan) async {
    inFlight++;
    if (inFlight > maxInFlight) maxInFlight = inFlight;
    scheduleEntered?.complete();
    scheduleEntered = null;
    if (scheduleGate != null) {
      await scheduleGate!.future;
    }
    try {
      scheduled.add((id, plan));
    } finally {
      inFlight--;
    }
  }

  @override
  Future<void> cancel(int id) async {
    inFlight++;
    if (inFlight > maxInFlight) maxInFlight = inFlight;
    try {
      cancelled.add(id);
    } finally {
      inFlight--;
    }
  }
}

void main() {
  group('ReminderService — Future-time & empty-history guards', () {
    late AppDatabase db;
    late SettingsRepository settingsRepo;
    late InjectionRepository injectionRepo;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      settingsRepo = SettingsRepository(db);
      injectionRepo = InjectionRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'returns null and cancels 1001 when disabled or no shots logged',
      () async {
        final client = _FakeNotificationClient();
        final service = ReminderService(client: client);
        final now = DateTime.utc(2026, 6, 15, 12, 0);

        await settingsRepo.updateSettings(remindersEnabled: true);
        final settings = await settingsRepo.getSettings();

        final plan = await service.sync(
          latestInjection: null,
          settings: settings,
          now: now,
        );
        expect(plan, isNull);
        expect(
          client.cancelled,
          equals([ReminderService.nextShotNotificationId]),
        );
        expect(client.scheduled, isEmpty);
      },
    );

    test(
      'advances overdue shots to the next strictly future occurrence of reminderMinutesFromMidnight',
      () async {
        final nowLocal = DateTime(2026, 6, 15, 14, 30);
        final nowUtc = nowLocal.toUtc();

        // Shot logged 10 days ago on a 7-day cadence -> 3 days overdue.
        await injectionRepo.logInjection(
          timestamp: nowUtc.subtract(const Duration(days: 10)),
          ester: EstradiolEster.een,
          doseMg: 5.0,
          route: AdministrationRoute.subq,
        );
        // Reminder time is 9:00 AM (540 min), already passed today (14:30).
        await settingsRepo.updateSettings(
          remindersEnabled: true,
          reminderMinutesFromMidnight: 540,
        );

        final latest = (await injectionRepo.getAllInjections()).last;
        final settings = await settingsRepo.getSettings();
        final plan = ReminderService.computeNextReminder(
          latestInjection: latest,
          settings: settings,
          now: nowUtc,
        );

        expect(plan, isNotNull);
        expect(plan!.scheduledAtUtc.isAfter(nowUtc), isTrue);
        final scheduledLocal = plan.scheduledAtUtc.toLocal();
        expect(scheduledLocal.year, equals(2026));
        expect(scheduledLocal.month, equals(6));
        expect(scheduledLocal.day, equals(16));
        expect(scheduledLocal.hour, equals(9));
        expect(scheduledLocal.minute, equals(0));
      },
    );

    test(
      'toggling stealthMode on immediately reschedules notification 1001 with neutral copy',
      () async {
        final fakeNow = DateTime(2026, 6, 15, 8, 0).toUtc();
        final client = _FakeNotificationClient();
        final service = ReminderService(client: client);
        final coordinator = ReminderSyncCoordinator(
          reminderService: service,
          settingsRepository: settingsRepo,
          injectionRepository: injectionRepo,
          clock: () => fakeNow,
        );

        await injectionRepo.logInjection(
          timestamp: fakeNow.subtract(const Duration(days: 2)),
          ester: EstradiolEster.een,
          doseMg: 5.0,
          route: AdministrationRoute.subq,
        );
        await settingsRepo.updateSettings(
          remindersEnabled: true,
          reminderMinutesFromMidnight: 540,
          stealthMode: false,
        );

        coordinator.start();
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(client.scheduled, isNotEmpty);
        final normalPlan = client.scheduled.last.$2;
        expect(normalPlan.title, contains('Shot Reminder'));
        expect(normalPlan.body, contains('EEn'));

        // Flip stealthMode ON -> coordinator must immediately reschedule 1001.
        final countBefore = client.scheduled.length;
        await settingsRepo.updateSettings(stealthMode: true);
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(client.scheduled.length, greaterThan(countBefore));
        expect(
          client.scheduled.last.$1,
          equals(ReminderService.nextShotNotificationId),
        );
        final stealthPlan = client.scheduled.last.$2;
        expect(stealthPlan.title, equals('Pinpoint'));
        expect(stealthPlan.body, equals('Scheduled check-in reminder.'));
        expect(
          RegExp(
            r'shot|dose|estradiol|hormone|een|ev|mg|injection',
            caseSensitive: false,
          ).hasMatch('${stealthPlan.title} ${stealthPlan.body}'),
          isFalse,
        );

        await coordinator.dispose();
      },
    );

    test(
      'computeNextReminder guards non-finite/non-positive and clamps extreme intervalDays',
      () async {
        final nowUtc = DateTime.utc(2026, 6, 15, 8, 0);
        await injectionRepo.logInjection(
          timestamp: nowUtc.subtract(const Duration(days: 1)),
          ester: EstradiolEster.een,
          doseMg: 5.0,
          route: AdministrationRoute.subq,
        );
        final latest = (await injectionRepo.getAllInjections()).last;
        await settingsRepo.updateSettings(remindersEnabled: true);
        final base = await settingsRepo.getSettings();

        expect(
          ReminderService.computeNextReminder(
            latestInjection: latest,
            settings: base.copyWith(intervalDays: double.nan),
            now: nowUtc,
          ),
          isNull,
        );
        expect(
          ReminderService.computeNextReminder(
            latestInjection: latest,
            settings: base.copyWith(intervalDays: 0.0),
            now: nowUtc,
          ),
          isNull,
        );

        final extremePlan = ReminderService.computeNextReminder(
          latestInjection: latest,
          settings: base.copyWith(intervalDays: 1e12),
          now: nowUtc,
        );
        expect(extremePlan, isNotNull);
        expect(extremePlan!.scheduledAtUtc.isAfter(nowUtc), isTrue);
      },
    );

    test(
      'ReminderSyncCoordinator processes rapid concurrent emissions in order and settles on latest snapshot',
      () async {
        final fakeNow = DateTime(2026, 6, 15, 8, 0).toUtc();
        final gate = Completer<void>();
        final entered = Completer<void>();
        final client = _FakeNotificationClient()
          ..scheduleGate = gate
          ..scheduleEntered = entered;
        final service = ReminderService(client: client);
        final coordinator = ReminderSyncCoordinator(
          reminderService: service,
          settingsRepository: settingsRepo,
          injectionRepository: injectionRepo,
          clock: () => fakeNow,
        );

        await injectionRepo.logInjection(
          timestamp: fakeNow.subtract(const Duration(days: 2)),
          ester: EstradiolEster.een,
          doseMg: 5.0,
          route: AdministrationRoute.subq,
        );
        await settingsRepo.updateSettings(
          remindersEnabled: true,
          reminderMinutesFromMidnight: 540,
          defaultDoseMg: 5.0,
          stealthMode: false,
        );

        coordinator.start();
        await entered.future;

        // While sync #1 is in flight, emit rapid updates in sequence.
        await settingsRepo.updateSettings(defaultDoseMg: 6.0);
        await settingsRepo.updateSettings(
          defaultDoseMg: 7.5,
          stealthMode: true,
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));

        // Release gate -> serialized queue runs without overlapping and settles on latest.
        client.scheduleGate = null;
        gate.complete();
        await coordinator.syncNow();

        expect(client.maxInFlight, equals(1));
        expect(client.scheduled, isNotEmpty);
        expect(client.scheduled.last.$2.title, equals('Pinpoint'));
        expect(
          client.scheduled.last.$2.body,
          equals('Scheduled check-in reminder.'),
        );

        await coordinator.dispose();
      },
    );
  });
}
