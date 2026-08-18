import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/extensions/time_of_day.dart';

void main() {
  group('TimeOfDayExtension', () {
    test('toDayTimeString is zero padded', () {
      expect(const TimeOfDay(hour: 14, minute: 30).toDayTimeString, '14:30');
      expect(const TimeOfDay(hour: 0, minute: 0).toDayTimeString, '00:00');
      expect(const TimeOfDay(hour: 9, minute: 5).toDayTimeString, '09:05');
    });

    test('toMinuteAsInt returns minutes since midnight', () {
      expect(const TimeOfDay(hour: 0, minute: 0).toMinuteAsInt, 0);
      expect(const TimeOfDay(hour: 1, minute: 30).toMinuteAsInt, 90);
      expect(const TimeOfDay(hour: 23, minute: 59).toMinuteAsInt, 1439);
    });

    test('toDateTime applies the time to the given date', () {
      expect(
        const TimeOfDay(hour: 14, minute: 30).toDateTime(DateTime(2025, 4, 24, 8, 15)),
        DateTime(2025, 4, 24, 14, 30),
      );
    });

    test('toDuration converts to a Duration', () {
      expect(
        const TimeOfDay(hour: 1, minute: 30).toDuration(),
        const Duration(hours: 1, minutes: 30),
      );
    });
  });
}
