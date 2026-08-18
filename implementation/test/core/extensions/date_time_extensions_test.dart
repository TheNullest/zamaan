import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/extensions/date_time.dart';

void main() {
  group('DateTimeExtensions formatting', () {
    test('toDateString pads month and day', () {
      expect(DateTime(2025, 4, 24).toDateString, '2025/04/24');
      expect(DateTime(2025, 12, 9).toDateString, '2025/12/09');
    });

    test('toDateStringWithWeekDay prefixes the weekday name', () {
      // 2025-04-24 is a Thursday.
      expect(DateTime(2025, 4, 24).toDateStringWithWeekDay, 'Thursday, 2025/04/24');
    });

    test('toDateTimeString appends zero padded time', () {
      expect(DateTime(2025, 4, 24, 14, 30).toDateTimeString, '2025/04/24 14:30');
      expect(DateTime(2025, 4, 24, 9, 5).toDateTimeString, '2025/04/24 09:05');
    });

    test('toTimeString returns only the time part', () {
      expect(DateTime(2025, 4, 24, 14, 30).toTimeString, '14:30');
      expect(DateTime(2025, 4, 24).toTimeString, '00:00');
    });

    test('toDayTime returns the time as TimeOfDay', () {
      expect(DateTime(2025, 4, 24, 14, 30).toDayTime, const TimeOfDay(hour: 14, minute: 30));
    });
  });

  group('DateTimeExtensions comparisons', () {
    test('isToday only matches the current calendar day', () {
      expect(DateTime.now().isToday, isTrue);
      expect(DateTime.now().subtract(const Duration(days: 1)).isToday, isFalse);
    });

    test('isPast and isFuture', () {
      final past = DateTime.now().subtract(const Duration(minutes: 1));
      final future = DateTime.now().add(const Duration(minutes: 1));

      expect(past.isPast, isTrue);
      expect(past.isFuture, isFalse);
      expect(future.isFuture, isTrue);
      expect(future.isPast, isFalse);
    });
  });

  group('DateTimeExtensions differences', () {
    test('differenceInDays ignores the time of day', () {
      final a = DateTime(2025, 9, 20, 1);
      final b = DateTime(2025, 9, 18, 23);

      expect(a.differenceInDays(b), 2);
      expect(b.differenceInDays(a), -2);
    });

    test('isAtSameDate compares calendar days only', () {
      expect(DateTime(2025, 9, 18, 8).isAtSameDate(DateTime(2025, 9, 18, 23)), isTrue);
      expect(DateTime(2025, 9, 18).isAtSameDate(DateTime(2025, 9, 19)), isFalse);
    });

    test('overlapsWith is exclusive of the range bounds', () {
      final start = DateTime(2025, 9, 18);
      final end = DateTime(2025, 9, 20);

      expect(DateTime(2025, 9, 19).overlapsWith(startDate: start, endDate: end), isTrue);
      expect(start.overlapsWith(startDate: start, endDate: end), isFalse);
      expect(end.overlapsWith(startDate: start, endDate: end), isFalse);
      expect(DateTime(2025, 9, 21).overlapsWith(startDate: start, endDate: end), isFalse);
    });
  });
}
