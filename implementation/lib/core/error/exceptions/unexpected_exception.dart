// Typed unexpected exception failure metadata; public messages remain separate from
// diagnostic stacks.
//
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/shared/domain/enums/failure_type.dart';

/// A class representing an unexpected failure or error.
class UnexpectedException extends Failure {
  /// Creates UnexpectedException from its explicit dependencies and values.
  ///
  /// [message]: Public failure text, separate from internal diagnostics.
  /// [stackTrace]: Captured diagnostic call stack; not ordinary public UI text.
  UnexpectedException({
    required super.message,
    required super.stackTrace,
    super.timestamp,
  });

  /// Categorizes the failure for callers without exposing internal diagnostics.
  @override
  FailureType get failureType => FailureType.unexpected;
}
