import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/extensions/duration.dart';

void main() {
  group('DurationX', () {
    test('toDateTimeForDate keeps the date and applies the duration as time', () {
      final date = DateTime(2025, 4, 24, 18, 45);

      expect(
        const Duration(minutes: 90).toDateTimeForDate(date),
        DateTime(2025, 4, 24, 1, 30),
      );
      expect(Duration.zero.toDateTimeForDate(date), DateTime(2025, 4, 24));
    });

    test('toDateTimeForDate truncates sub-minute precision', () {
      final date = DateTime(2025, 4, 24);

      expect(
        const Duration(minutes: 61, seconds: 59).toDateTimeForDate(date),
        DateTime(2025, 4, 24, 1, 1),
      );
    });

    test('toDayTime converts total minutes to hours and minutes', () {
      expect(const Duration(minutes: 90).toDayTime(), const TimeOfDay(hour: 1, minute: 30));
      expect(const Duration(minutes: 1439).toDayTime(), const TimeOfDay(hour: 23, minute: 59));
      expect(Duration.zero.toDayTime(), const TimeOfDay(hour: 0, minute: 0));
    });
  });
}
