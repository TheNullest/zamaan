import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/extensions/string.dart';

void main() {
  group('toSentenceCase', () {
    test('capitalizes the first letter and lowercases the rest', () {
      expect('hELLO'.toSentenceCase(), 'Hello');
      expect('inProgress'.toSentenceCase(), 'Inprogress');
    });

    test('returns an empty string unchanged', () {
      expect(''.toSentenceCase(), '');
    });
  });

  group('toTimeOfDay', () {
    test('parses HH:mm', () {
      expect('14:30'.toTimeOfDay(), const TimeOfDay(hour: 14, minute: 30));
      expect('00:05'.toTimeOfDay(), const TimeOfDay(hour: 0, minute: 5));
    });

    test('throws when the format is not HH:mm', () {
      expect(() => '1430'.toTimeOfDay(), throwsFormatException);
      expect(() => '14:30:00'.toTimeOfDay(), throwsFormatException);
    });
  });

  group('ordinal suffixes', () {
    test('getMonthDayWithOrdinalSuffix delegates to the int extension', () {
      expect('1'.getMonthDayWithOrdinalSuffix, '1st');
      expect('11'.getMonthDayWithOrdinalSuffix, '11th');
      expect('23'.getMonthDayWithOrdinalSuffix, '23rd');
    });

    test('getMonthDayWithOrdinalSuffix returns "null" for non numeric input', () {
      expect('abc'.getMonthDayWithOrdinalSuffix, 'null');
    });

    test('getMonthDayRemovedOrdinalSuffix strips suffixes case insensitively', () {
      expect('21st'.getMonthDayRemovedOrdinalSuffix, '21');
      expect('3rd day'.getMonthDayRemovedOrdinalSuffix, '3 day');
      expect('The 4TH time'.getMonthDayRemovedOrdinalSuffix, 'The 4 time');
    });
  });

  group('date parsing', () {
    test('toDate parses yyyy/MM/dd with an optional time', () {
      expect('2025/04/24'.toDate(), DateTime(2025, 4, 24));
      expect(
        '2025/04/24'.toDate(const TimeOfDay(hour: 14, minute: 30)),
        DateTime(2025, 4, 24, 14, 30),
      );
    });

    test('toDate throws when the format is wrong', () {
      expect(() => '2025-04-24'.toDate(), throwsFormatException);
    });

    test('toDateStringWithWeekDay accepts both separators', () {
      expect('2025-04-24'.toDateStringWithWeekDay, 'Thursday, 2025/04/24');
      expect('2025/04/24'.toDateStringWithWeekDay, 'Thursday, 2025/04/24');
    });

    test('toDateFromStringWithWeekDay drops the weekday prefix', () {
      expect('Thursday, 2025/04/24'.toDateFromStringWithWeekDay(), DateTime(2025, 4, 24));
      expect(
        'Thursday, 2025/04/24'.toDateFromStringWithWeekDay(const TimeOfDay(hour: 9, minute: 5)),
        DateTime(2025, 4, 24, 9, 5),
      );
    });
  });
}
