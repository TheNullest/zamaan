import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/value_objects/hour_minute.dart';

void main() {
  group('HourMinute', () {
    test('fromDateTime keeps only hour and minute', () {
      final value = HourMinute.fromDateTime(DateTime(2025, 4, 24, 14, 30, 59));

      expect(value.hour, 14);
      expect(value.minute, 30);
    });

    test('minutesSinceMidnight', () {
      expect(const HourMinute(0, 0).minutesSinceMidnight, 0);
      expect(const HourMinute(1, 30).minutesSinceMidnight, 90);
      expect(const HourMinute(23, 59).minutesSinceMidnight, 1439);
    });

    test('onDate combines the date with the stored time', () {
      expect(
        const HourMinute(14, 30).onDate(DateTime(2025, 4, 24, 8, 15)),
        DateTime(2025, 4, 24, 14, 30),
      );
    });

    test('toString is zero padded', () {
      expect(const HourMinute(9, 5).toString(), '09:05');
      expect(const HourMinute(23, 59).toString(), '23:59');
    });

    test('equality and hashCode are value based', () {
      expect(const HourMinute(9, 5), const HourMinute(9, 5));
      expect(const HourMinute(9, 5).hashCode, const HourMinute(9, 5).hashCode);
      expect(const HourMinute(9, 5), isNot(const HourMinute(9, 6)));
    });

    test('rejects out of range values', () {
      expect(() => HourMinute(24, 0), throwsA(isA<AssertionError>()));
      expect(() => HourMinute(0, 60), throwsA(isA<AssertionError>()));
      expect(() => HourMinute(-1, 0), throwsA(isA<AssertionError>()));
    });
  });
}
