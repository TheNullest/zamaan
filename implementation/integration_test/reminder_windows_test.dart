import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:zamaan/features/reminders/application/reminder_contracts.dart';
import 'package:zamaan/features/reminders/data/platform_reminder_gateway.dart';

/// Verifies real unpackaged Windows runtime degrades to unsupported scheduling
/// without sending OS calls. A packaged Windows delivery claim is out of scope.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'native Windows reminder delivery exposes unsupported capability',
    (_) async {
      expect(Platform.isWindows, isTrue);
      final gateway = PlatformReminderGateway();
      expect(await gateway.capability(), ReminderCapability.unsupported);
      await gateway.requestNotifications();
      await gateway.requestExactAlarms();
      expect(await gateway.capability(), ReminderCapability.unsupported);
      await expectLater(gateway.pending(), throwsUnsupportedError);
    },
  );
}
