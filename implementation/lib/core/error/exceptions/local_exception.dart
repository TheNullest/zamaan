// Typed local exception failure metadata; public messages remain separate from diagnostic
// stacks.
//
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/shared/domain/enums/failure_type.dart';

/// A class representing a local failure or error.
class LocalException extends Failure {
  /// Creates LocalException from its explicit dependencies and values.
  ///
  /// [message]: Public failure text, separate from internal diagnostics.
  /// [stackTrace]: Captured diagnostic call stack; not ordinary public UI text.
  LocalException({
    required super.message,
    required super.stackTrace,
    super.timestamp,
  });

  /// Categorizes the failure for callers without exposing internal diagnostics.
  @override
  FailureType get failureType => FailureType.local;
}
