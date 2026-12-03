// Typed custom auth exception failure metadata; public messages remain separate from
// diagnostic stacks.
//
import 'package:zamaan/core/error/exceptions/remote_exception.dart';
import 'package:zamaan/shared/domain/enums/failure_type.dart';

/// A class representing an authentication failure or error.
class CustomAuthException extends RemoteException {
  /// Creates CustomAuthException from its explicit dependencies and values.
  ///
  /// [message]: Public failure text, separate from internal diagnostics.
  /// [stackTrace]: Captured diagnostic call stack; not ordinary public UI text.
  CustomAuthException({
    required super.message,
    required super.stackTrace,
    super.code,
    super.statusCode,
    super.requestedUrl,
    super.timestamp,
  });

  /// Categorizes the failure for callers without exposing internal diagnostics.
  @override
  FailureType get failureType => FailureType.authentication;
}
