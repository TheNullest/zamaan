import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/shared/domain/enums/hive/week_day.dart';

void main() {
  group('WeekDay', () {
    test('name is sentence cased and monday is the first day', () {
      expect(WeekDay.values.first, WeekDay.monday);
      expect(WeekDay.monday.name, 'Monday');
      expect(WeekDay.sunday.name, 'Sunday');
    });

    test('threeWordsFormat abbreviates the name', () {
      expect(WeekDay.monday.threeWordsFormat, 'Mon');
      expect(WeekDay.thursday.threeWordsFormat, 'Thu');
    });

    test('nameInPersian exposes the Persian label', () {
      expect(WeekDay.friday.nameInPersian, 'جمعه');
    });

    test('fromName is case insensitive and throws for unknown names', () {
      expect(WeekDay.fromName('FRIDAY'), WeekDay.friday);
      expect(() => WeekDay.fromName('funday'), throwsException);
    });

    test('fromIndex returns the English or Persian name', () {
      expect(WeekDay.fromIndex(0), 'Monday');
      expect(WeekDay.fromIndex(3, inPersian: true), 'پنج‌شنبه');
    });

    test('fromIndex and fromDateTimeIndex reject out of range indexes', () {
      expect(() => WeekDay.fromIndex(-1), throwsException);
      expect(() => WeekDay.fromIndex(WeekDay.values.length), throwsException);
      expect(() => WeekDay.fromDateTimeIndex(7), throwsException);
    });

    test('dateTimeWeekDayIndex matches DateTime.weekday', () {
      expect(WeekDay.monday.dateTimeWeekDayIndex, DateTime.monday);
      expect(WeekDay.sunday.dateTimeWeekDayIndex, DateTime.sunday);
    });

    test('dateTimeWeekDayCompare matches only the same weekday', () {
      final thursday = DateTime(2025, 4, 24);

      expect(WeekDay.thursday.dateTimeWeekDayCompare(thursday), isTrue);
      expect(WeekDay.friday.dateTimeWeekDayCompare(thursday), isFalse);
    });
  });
}
