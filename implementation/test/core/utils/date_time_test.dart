import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/utils/date_time.dart';
import 'package:zamaan/shared/domain/enums/hive/interval_unit.dart';

void main() {
  group('justDate', () {
    test('strips the time component', () {
      expect(justDate(DateTime(2025, 4, 20, 14, 30, 45)), DateTime(2025, 4, 20));
    });

    test('justDateUTC returns midnight in UTC', () {
      final result = justDateUTC(DateTime(2025, 4, 20, 10, 45));

      expect(result.isUtc, isTrue);
      expect(result, DateTime(2025, 4, 20).toUtc());
    });
  });

  group('isWithinDates', () {
    final current = DateTime(2025, 4, 22, 13);

    test('is inclusive of both bounds', () {
      expect(
        isWithinDates(
          currentDate: current,
          fromDate: DateTime(2025, 4, 20),
          toDate: DateTime(2025, 4, 25),
        ),
        isTrue,
      );
      expect(
        isWithinDates(
          currentDate: current,
          fromDate: DateTime(2025, 4, 22, 23),
          toDate: DateTime(2025, 4, 22),
        ),
        isTrue,
      );
    });

    test('is false outside the range', () {
      expect(
        isWithinDates(
          currentDate: current,
          fromDate: DateTime(2025, 4, 23),
          toDate: DateTime(2025, 4, 25),
        ),
        isFalse,
      );
      expect(
        isWithinDates(
          currentDate: current,
          fromDate: DateTime(2025, 4, 18),
          toDate: DateTime(2025, 4, 21),
        ),
        isFalse,
      );
    });

    test('null bounds default to the current date', () {
      expect(isWithinDates(currentDate: current), isTrue);
      expect(isWithinDates(currentDate: current, fromDate: DateTime(2025, 4, 20)), isTrue);
      expect(isWithinDates(currentDate: current, toDate: DateTime(2025, 4, 25)), isTrue);
      expect(isWithinDates(currentDate: current, toDate: DateTime(2025, 4, 21)), isFalse);
    });
  });

  group('compareDates', () {
    test('returns 1 when past is null and -1 when future is null', () {
      expect(compareDates(future: DateTime(2025, 4, 20)), 1);
      expect(compareDates(past: DateTime(2025, 4, 20)), -1);
    });

    test('compares dates ignoring the time component', () {
      expect(
        compareDates(past: DateTime(2025, 4, 20, 23), future: DateTime(2025, 4, 20, 1)),
        0,
      );
      expect(compareDates(past: DateTime(2025, 4, 20), future: DateTime(2025, 4, 21)), -1);
      expect(compareDates(past: DateTime(2025, 4, 22), future: DateTime(2025, 4, 21)), 1);
    });
  });

  group('toDateTruncQuery', () {
    test('defaults to the days interval unit', () {
      expect(toDateTruncQuery('created_at'), 'date_trunc("Days", created_at)');
    });

    test('uses the provided interval unit', () {
      expect(
        toDateTruncQuery('created_at', unit: IntervalUnit.months),
        'date_trunc("Months", created_at)',
      );
    });
  });
}
