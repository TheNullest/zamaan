import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/extensions/int.dart';

void main() {
  group('IntX conversions', () {
    test('toDuration treats the int as minutes of day', () {
      expect(0.toDuration, Duration.zero);
      expect(90.toDuration, const Duration(hours: 1, minutes: 30));
      expect(1439.toDuration, const Duration(hours: 23, minutes: 59));
    });

    test('toDayTime converts minutes of day to TimeOfDay', () {
      expect(0.toDayTime, const TimeOfDay(hour: 0, minute: 0));
      expect(90.toDayTime, const TimeOfDay(hour: 1, minute: 30));
    });

    test('toDayTimeString is zero padded', () {
      expect(0.toDayTimeString, '00:00');
      expect(90.toDayTimeString, '01:30');
      expect(1439.toDayTimeString, '23:59');
    });

    test('toDateTimeForDate combines the date with the minute offset', () {
      final date = DateTime(2025, 4, 24, 22, 15);

      expect(90.toDateTimeForDate(date), DateTime(2025, 4, 24, 1, 30));
      expect(0.toDateTimeForDate(date), DateTime(2025, 4, 24));
    });
  });

  group('IntX.getMonthDayWithOrdinalSuffix', () {
    test('uses th for the 11-13 exception range', () {
      expect(11.getMonthDayWithOrdinalSuffix, '11th');
      expect(12.getMonthDayWithOrdinalSuffix, '12th');
      expect(13.getMonthDayWithOrdinalSuffix, '13th');
    });

    test('uses st, nd and rd suffixes', () {
      expect(1.getMonthDayWithOrdinalSuffix, '1st');
      expect(2.getMonthDayWithOrdinalSuffix, '2nd');
      expect(3.getMonthDayWithOrdinalSuffix, '3rd');
      expect(21.getMonthDayWithOrdinalSuffix, '21st');
      expect(22.getMonthDayWithOrdinalSuffix, '22nd');
      expect(23.getMonthDayWithOrdinalSuffix, '23rd');
    });

    test('falls back to th', () {
      expect(4.getMonthDayWithOrdinalSuffix, '4th');
      expect(10.getMonthDayWithOrdinalSuffix, '10th');
      expect(30.getMonthDayWithOrdinalSuffix, '30th');
    });
  });
}
