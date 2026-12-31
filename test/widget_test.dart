// SPDX-License-Identifier: MPL-2.0
//
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/core/notifications/reminder_service.dart';
import 'package:pinpoint/core/security/app_lock_service.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/main.dart';

class _NoopLockStore implements LockPreferenceStore {
  @override
  Future<String?> read(String key) async => 'false';

  @override
  Future<void> write(String key, String value) async {}
}

class _NoopAuth implements BiometricAuthenticator {
  @override
  Future<bool> isAuthAvailable() async => false;

  @override
  Future<bool> authenticate({required String reason}) async => false;
}

class _NoopReminderClient implements ReminderNotificationClient {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => true;

  @override
  Future<void> schedule(int id, ReminderPlan plan) async {}

  @override
  Future<void> cancel(int id) async {}
}

void main() {
  testWidgets('PinpointApp shell renders cleanly', (WidgetTester tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final deps = AppDependencies.fromDatabase(
      db,
      clock: () => DateTime.utc(2026, 6, 15, 12, 0),
      reminderService: ReminderService(client: _NoopReminderClient()),
      appLockService: AppLockService(
        store: _NoopLockStore(),
        authenticator: _NoopAuth(),
      ),
    );

    await tester.pumpWidget(PinpointApp(dependencies: deps));
    await tester.pumpAndSettle();

    expect(find.text('Pinpoint'), findsWidgets);
    expect(find.byKey(const Key('log_shot_fab')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    await deps.dispose();
  });
}
