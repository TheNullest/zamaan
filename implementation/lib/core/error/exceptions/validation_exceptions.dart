// Typed validation exceptions failure metadata; public messages remain separate from
// diagnostic stacks.
//
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/shared/domain/enums/failure_type.dart';

/// Typed validation exceptions failure metadata; public messages remain separate from
/// diagnostic stacks.
class ValidationExceptions extends Failure {
  /// Creates ValidationExceptions from its explicit dependencies and values.
  ///
  /// [message]: Public failure text, separate from internal diagnostics.
  /// [stackTrace]: Captured diagnostic call stack; not ordinary public UI text.
  ValidationExceptions({
    required this.exceptions,
    required super.message,
    required super.stackTrace,
    super.timestamp,
  });

  /// Retained exceptions component of this validation exceptions value.
  final List<String> exceptions;

  /// Categorizes the failure for callers without exposing internal diagnostics.
  @override
  FailureType get failureType => FailureType.validation;

  /// Returns a list of properties to be used for value comparison.
  @override
  List<Object?> get props => [...super.props, exceptions];
}
