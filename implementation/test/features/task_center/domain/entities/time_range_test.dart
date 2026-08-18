import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/utils/uuid.dart';
import 'package:zamaan/features/task_center/domain/entities/date_time_ranges/time_range.dart';

TimeRangeEntity _range({int start = 60, int end = 120}) => TimeRangeEntity.setNewTimeRange(
  start: start,
  end: end,
  userId: 'user-1',
  parentId: 'parent-1',
);

void main() {
  group('TimeRangeEntity', () {
    test('setNewTimeRange generates a valid uuid and createdAt', () {
      final range = _range();

      expect(isValidUUID(range.id), isTrue);
      expect(range.updatedAt, isNull);
      expect(range.userId, 'user-1');
      expect(range.parentId, 'parent-1');
    });

    test('rejects out of range and inverted bounds', () {
      expect(() => _range(start: -1), throwsA(isA<AssertionError>()));
      expect(() => _range(end: TimeRangeEntity.minutesPerDay + 1), throwsA(isA<AssertionError>()));
      expect(() => _range(start: 120, end: 60), throwsA(isA<AssertionError>()));
    });

    test('duration is the span in minutes', () {
      expect(_range(start: 60, end: 150).duration, const Duration(minutes: 90));
    });

    test('startAsDateTime and endAsDateTime project onto a date', () {
      final range = _range(start: 90, end: 150);
      final date = DateTime(2025, 4, 24, 18, 45);

      expect(range.startAsDateTime(date), DateTime(2025, 4, 24, 1, 30));
      expect(range.endAsDateTime(date), DateTime(2025, 4, 24, 2, 30));
    });

    test('contains is inclusive of both bounds', () {
      final range = _range(start: 60, end: 120);

      expect(range.contains(60), isTrue);
      expect(range.contains(90), isTrue);
      expect(range.contains(120), isTrue);
      expect(range.contains(59), isFalse);
      expect(range.contains(121), isFalse);
    });

    test('fullDay spans the whole day', () {
      final range = TimeRangeEntity.fullDay(userId: 'user-1', parentId: 'parent-1');

      expect(range.start, 0);
      expect(range.end, TimeRangeEntity.minutesPerDay);
      expect(range.duration, const Duration(days: 1));
    });

    test('updateFromData only replaces the provided fields and stamps updatedAt', () {
      final old = _range();

      final updated = TimeRangeEntity.updateFromData(old: old, end: 200, description: 'gym');

      expect(updated.id, old.id);
      expect(updated.createdAt, old.createdAt);
      expect(updated.start, old.start);
      expect(updated.end, 200);
      expect(updated.description, 'gym');
      expect(updated.updatedAt, isNotNull);
    });

    test('copyWith keeps untouched fields and sets updatedAt', () {
      final old = _range();

      final copy = old.copyWith(start: 30);

      expect(copy.start, 30);
      expect(copy.end, old.end);
      expect(copy.id, old.id);
      expect(copy.updatedAt, isNotNull);
    });

    test('equality is value based over the entity props', () {
      final old = _range();
      final same = TimeRangeEntity(
        id: old.id,
        userId: old.userId,
        createdAt: old.createdAt,
        parentId: old.parentId,
        start: old.start,
        end: old.end,
      );

      expect(same, old);
      expect(same.copyWith(end: 300), isNot(old));
    });

    test('validate rejects a description longer than 500 characters', () {
      final range = TimeRangeEntity(
        id: uuidGenerator,
        userId: 'user-1',
        createdAt: DateTime.now(),
        parentId: 'parent-1',
        start: 0,
        end: 60,
        description: 'a' * 501,
      );

      expect(range.validate, throwsA(isA<ArgumentError>()));
      expect(_range().validate, returnsNormally);
    });
  });
}
