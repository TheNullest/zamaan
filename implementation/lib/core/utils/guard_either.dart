import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:zamaan/core/utils/to_failure_either.dart';
import 'package:zamaan/core/utils/typedef.dart';

/// Runs [action] and converts anything it throws into a [Left] [Failure].
///
/// [customMessage] is appended to the failure message for context.
///
/// Example:
/// ```dart
/// EResultFutureVoid delete(String id) => guardEither(
///   () => dataSource.delete(id),
///   customMessage: 'Failed to delete task',
/// );
/// ```
EResultFuture<T> guardEither<T>(EResultFuture<T> Function() action, {String? customMessage}) async {
  try {
    return await action();
  } catch (e, st) {
    return toFailureEither<T>(e: e, stackTrace: st, customMessage: customMessage);
  }
}

/// Runs [action] and wraps its value in a [Right], converting anything it
/// throws into a [Left] [Failure].
///
/// Example:
/// ```dart
/// EResultFuture<Model?> getById(String id) => guardValue(() => box.get(id));
/// ```
EResultFuture<T> guardValue<T>(FutureOr<T> Function() action, {String? customMessage}) =>
    guardEither<T>(() async => Right(await action()), customMessage: customMessage);
