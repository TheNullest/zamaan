import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/utils/uuid.dart';
import 'package:zamaan/core/value_objects/hour_minute.dart';
import 'package:zamaan/features/task_center/domain/entities/date_time_ranges/date_range.dart';
import 'package:zamaan/features/task_center/domain/entities/date_time_ranges/time_range.dart';

DateRangeEntity _range({DateTime? start, DateTime? end}) => DateRangeEntity.createFromDates(
  start: start ?? DateTime(2025, 4, 20, 9, 30),
  end: end ?? DateTime(2025, 4, 25, 17),
  userId: 'user-1',
  parentId: 'parent-1',
);

void main() {
  group('DateRangeEntity', () {
    test('createFromDates generates a valid uuid and no updatedAt', () {
      final range = _range();

      expect(isValidUUID(range.id), isTrue);
      expect(range.updatedAt, isNull);
      expect(range.userId, 'user-1');
      expect(range.parentId, 'parent-1');
    });

    test('duration spans start to end', () {
      final range = _range(start: DateTime(2025, 4, 20, 9), end: DateTime(2025, 4, 20, 11, 30));

      expect(range.duration, const Duration(hours: 2, minutes: 30));
    });

    test('startTime and endTime expose the hour and minute', () {
      final range = _range();

      expect(range.startTime, const HourMinute(9, 30));
      expect(range.endTime, const HourMinute(17, 0));
    });

    test('endTime is null for an open ended range', () {
      final range = DateRangeEntity(
        id: uuidGenerator,
        userId: 'user-1',
        createdAt: DateTime.now(),
        parentId: 'parent-1',
        startDate: DateTime(2025, 4, 20),
        endDate: null,
      );

      expect(range.endTime, isNull);
      expect(range.isValid, isTrue);
    });

    test('isValid requires a uuid id and a non inverted range', () {
      expect(_range().isValid, isTrue);
      expect(
        _range(start: DateTime(2025, 4, 25), end: DateTime(2025, 4, 20)).isValid,
        isFalse,
      );
      expect(
        DateRangeEntity(
          id: 'not-a-uuid',
          userId: 'user-1',
          createdAt: DateTime.now(),
          parentId: 'parent-1',
          startDate: DateTime(2025, 4, 20),
          endDate: DateTime(2025, 4, 25),
        ).isValid,
        isFalse,
      );
    });

    test('overlapsWith is inclusive of the bounding days', () {
      final range = _range();

      expect(range.overlapsWith(DateTime(2025, 4, 20, 1)), isTrue);
      expect(range.overlapsWith(DateTime(2025, 4, 22)), isTrue);
      expect(range.overlapsWith(DateTime(2025, 4, 25, 23)), isTrue);
      expect(range.overlapsWith(DateTime(2025, 4, 19)), isFalse);
      expect(range.overlapsWith(DateTime(2025, 4, 26)), isFalse);
    });

    test('createFromTimeRange projects a time range onto a date', () {
      final time = TimeRangeEntity.setNewTimeRange(
        start: 90,
        end: 150,
        userId: 'user-1',
        parentId: 'parent-1',
      );

      final range = DateRangeEntity.createFromTimeRange(time, DateTime(2025, 4, 24, 20));

      expect(range.startDate, DateTime(2025, 4, 24, 1, 30));
      expect(range.endDate, DateTime(2025, 4, 24, 2, 30));
      expect(range.parentId, 'parent-1');
    });

    test('updateFromData replaces the dates and stamps updatedAt', () {
      final old = _range();

      final updated = DateRangeEntity.updateFromData(
        old: old,
        start: DateTime(2025, 5, 1),
        end: DateTime(2025, 5, 2),
        description: 'trip',
      );

      expect(updated.id, old.id);
      expect(updated.createdAt, old.createdAt);
      expect(updated.startDate, DateTime(2025, 5, 1));
      expect(updated.endDate, DateTime(2025, 5, 2));
      expect(updated.description, 'trip');
      expect(updated.updatedAt, isNotNull);
    });

    test('updateFromTimeRange keeps identity and takes the time range dates', () {
      final old = _range();
      final time = TimeRangeEntity.setNewTimeRange(
        start: 0,
        end: 60,
        userId: 'user-1',
        parentId: 'other-parent',
      );

      final updated = DateRangeEntity.updateFromTimeRange(
        old: old,
        time: time,
        date: DateTime(2025, 4, 24),
      );

      expect(updated.id, old.id);
      expect(updated.parentId, 'other-parent');
      expect(updated.startDate, DateTime(2025, 4, 24));
      expect(updated.endDate, DateTime(2025, 4, 24, 1));
    });

    test('copyWith keeps untouched fields and sets updatedAt', () {
      final old = _range();

      final copy = old.copyWith(order: 3);

      expect(copy.order, 3);
      expect(copy.startDate, old.startDate);
      expect(copy.endDate, old.endDate);
      expect(copy.updatedAt, isNotNull);
    });
  });
}
