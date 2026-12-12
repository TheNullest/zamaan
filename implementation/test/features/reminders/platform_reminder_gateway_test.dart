import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/features/reminders/application/reminder_contracts.dart';
import 'package:zamaan/features/reminders/data/platform_reminder_gateway.dart';

/// Checks the pinned Dart/plugin method contract. No native alarms are used.
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');

  test(
    'Android forwards UTC one-shots, privacy defaults and typed exact errors',
    () async {
      final previous = debugDefaultTargetPlatformOverride;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      final gateway = PlatformReminderGateway();
      final calls = <MethodCall>[];
      var exact = true;
      var ordinary = true;
      var revokeDuringSchedule = false;
      binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call);
        if (call.method == 'zonedSchedule' && revokeDuringSchedule) {
          revokeDuringSchedule = false;
          exact = false;
          throw PlatformException(
            code: 'error',
            message: 'AlarmManager denied the call.',
          );
        }
        return switch (call.method) {
          'initialize' => true,
          'getNotificationChannels' => [],
          'areNotificationsEnabled' => ordinary,
          'canScheduleExactNotifications' => exact,
          'pendingNotificationRequests' => [
            {'id': 42, 'payload': 'zamaan.reminder/v1/known'},
            {'id': 43, 'payload': 'unrelated'},
          ],
          'zonedSchedule' when exact => throw PlatformException(
            code: 'exact_alarms_not_permitted',
          ),
          _ => null,
        };
      });
      try {
        expect(await gateway.capability(), ReminderCapability.exact);
        expect(
          calls.map((call) => call.method),
          isNot(contains('requestExactAlarmsPermission')),
        );
        final instant = DateTime.utc(2090, 1, 2, 8, 41);
        await expectLater(
          gateway.schedule(42, instant, ReminderPrecision.exact, 'known'),
          throwsA(isA<ExactReminderUnavailable>()),
        );
        exact = false;
        expect(await gateway.capability(), ReminderCapability.approximate);
        await gateway.schedule(
          42,
          instant,
          ReminderPrecision.approximate,
          'known',
        );
        final request = calls.lastWhere(
          (call) => call.method == 'zonedSchedule',
        );
        expect(request.arguments, containsPair('id', 42));
        expect(request.arguments, containsPair('timeZoneName', 'Etc/UTC'));
        expect(
          request.arguments,
          containsPair('scheduledDateTimeISO8601', instant.toIso8601String()),
        );
        expect(
          request.arguments,
          containsPair('payload', 'zamaan.reminder/v1/known'),
        );
        expect(request.arguments, containsPair('body', 'You have a reminder.'));
        expect(
          request.arguments['platformSpecifics'],
          containsPair('scheduleMode', 'inexactAllowWhileIdle'),
        );
        expect(await gateway.pending(), {42: 'known'});
        exact = true;
        revokeDuringSchedule = true;
        await expectLater(
          gateway.schedule(42, instant, ReminderPrecision.exact, 'known'),
          throwsA(isA<ExactReminderUnavailable>()),
        );
        await gateway.cancel(42);
        expect(calls.last.arguments, containsPair('id', 42));
        ordinary = false;
        expect(
          await gateway.capability(),
          ReminderCapability.permissionBlocked,
        );
      } finally {
        binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
        debugDefaultTargetPlatformOverride = previous;
      }
    },
  );
}
