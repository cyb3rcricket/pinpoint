import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pinpoint/core/di/app_scope.dart';
import 'package:pinpoint/data/db/app_database.dart';
import 'package:pinpoint/main.dart';

void main() {
  testWidgets('PinpointApp shell renders cleanly', (WidgetTester tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final deps = AppDependencies.fromDatabase(
      db,
      clock: () => DateTime.utc(2026, 6, 15, 12, 0),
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
