import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/shared/domain/enums/hive/task_status.dart';

void main() {
  group('TaskStatus', () {
    test('fromName is case and space insensitive', () {
      expect(TaskStatus.fromName('done'), TaskStatus.done);
      expect(TaskStatus.fromName('In Progress'), TaskStatus.inProgress);
      expect(TaskStatus.fromName('DONELATE'), TaskStatus.doneLate);
    });

    test('fromName throws FormatException for unknown names', () {
      expect(() => TaskStatus.fromName('archived'), throwsA(isA<FormatException>()));
    });

    test('fromIndex returns the English or Persian name', () {
      expect(TaskStatus.fromIndex(2), TaskStatus.done.name);
      expect(TaskStatus.fromIndex(2, usePersianName: true), 'انجام شده');
    });

    test('fromIndex rejects out of range indexes', () {
      expect(() => TaskStatus.fromIndex(-1), throwsException);
      expect(() => TaskStatus.fromIndex(TaskStatus.values.length), throwsException);
    });

    test('isRunning is only true while in progress or paused', () {
      expect(TaskStatus.inProgress.isRunning, isTrue);
      expect(TaskStatus.paused.isRunning, isTrue);
      expect(TaskStatus.pending.isRunning, isFalse);
      expect(TaskStatus.done.isRunning, isFalse);
    });

    test('isFinalized is only true for done or cancelled', () {
      expect(TaskStatus.done.isFinalized, isTrue);
      expect(TaskStatus.cancelled.isFinalized, isTrue);
      expect(TaskStatus.failed.isFinalized, isFalse);
      expect(TaskStatus.overdue.isFinalized, isFalse);
    });

    test('name is sentence cased', () {
      expect(TaskStatus.done.name, 'Done');
      expect(TaskStatus.overdue.name, 'Overdue');
    });

    test('nameInPersian exposes the Persian label', () {
      expect(TaskStatus.pending.nameInPersian, 'در انتظار');
    });
  });
}
