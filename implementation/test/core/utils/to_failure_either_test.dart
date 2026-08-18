import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/core/error/exceptions/hive_exception.dart';
import 'package:zamaan/core/error/exceptions/local_exception.dart';
import 'package:zamaan/core/error/exceptions/unexpected_exception.dart';
import 'package:zamaan/core/utils/to_failure_either.dart';

Failure _left(Either<Failure, dynamic> either) =>
    either.fold((failure) => failure, (_) => throw StateError('expected a Left'));

void main() {
  group('toFailureEither', () {
    test('passes an existing Failure through untouched', () async {
      final original = LocalException(message: 'original', stackTrace: StackTrace.current);

      final result = await toFailureEither<int>(e: original, stackTrace: StackTrace.current);

      expect(_left(result), same(original));
    });

    test('maps FormatException to LocalException', () async {
      final result = await toFailureEither<int>(
        e: const FormatException('bad json'),
        stackTrace: StackTrace.current,
      );

      final failure = _left(result);
      expect(failure, isA<LocalException>());
      expect(failure.message, 'bad json');
    });

    test('maps hive errors to HiveException', () async {
      final result = await toFailureEither<int>(
        e: Exception('HiveError: box not found'),
        stackTrace: StackTrace.current,
      );

      expect(_left(result), isA<HiveException>());
    });

    test('maps anything else to UnexpectedException', () async {
      final result = await toFailureEither<int>(e: 'plain string', stackTrace: StackTrace.current);

      expect(_left(result), isA<UnexpectedException>());
    });

    test('appends the custom message to the failure message', () async {
      final result = await toFailureEither<int>(
        e: const FormatException('bad json'),
        stackTrace: StackTrace.current,
        customMessage: 'Failed to save task',
      );

      expect(_left(result).message, contains('Failed to save task'));
    });

    test('awaits rollback actions in order before returning', () async {
      final performed = <String>[];

      await toFailureEither<int>(
        e: 'boom',
        stackTrace: StackTrace.current,
        rollbackActions: [
          () async => performed.add('first'),
          () async => performed.add('second'),
        ],
      );

      expect(performed, ['first', 'second']);
    });
  });
}
