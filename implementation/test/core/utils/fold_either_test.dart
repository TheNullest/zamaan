import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/core/error/exceptions/local_exception.dart';
import 'package:zamaan/core/utils/fold_either.dart';

void main() {
  final failure = LocalException(message: 'boom', stackTrace: StackTrace.current);

  group('foldEitherRight', () {
    test('returns the right value cast to T', () {
      final Either<Failure, dynamic> either = const Right(42);

      expect(foldEitherRight<int>(either), 42);
    });

    test('throws the contained failure for a Left', () {
      final Either<Failure, dynamic> either = Left(failure);

      expect(() => foldEitherRight<int>(either), throwsA(same(failure)));
    });
  });

  group('foldEitherJob', () {
    test('returns the right value and ignores the job callback', () {
      final Either<Failure, dynamic> either = const Right('ok');
      var jobRan = false;

      final result = foldEitherJob<String>(either, () async => jobRan = true);

      expect(result, 'ok');
      expect(jobRan, isFalse);
    });

    test('throws the contained failure for a Left', () {
      final Either<Failure, dynamic> either = Left(failure);

      expect(() => foldEitherJob<String>(either, null), throwsA(same(failure)));
    });
  });
}
