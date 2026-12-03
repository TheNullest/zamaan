// Typed remote exception failure metadata; public messages remain separate from diagnostic
// stacks.
//
import 'package:flutter/foundation.dart';
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/shared/domain/enums/failure_type.dart';

/// A class representing a remote failure or error.
class RemoteException extends Failure {
  /// Creates RemoteException from its explicit dependencies and values.
  ///
  /// [message]: Public failure text, separate from internal diagnostics.
  /// [stackTrace]: Captured diagnostic call stack; not ordinary public UI text.
  RemoteException({
    required super.message,
    required super.stackTrace,
    this.code,
    this.statusCode,
    this.requestedUrl,
    super.timestamp,
  });

  /// An optional code representing the error.
  final String? code;

  /// An optional status code representing the error.
  final String? statusCode;

  /// Retained requested url component of this representing value.
  final Uri? requestedUrl;

  /// Categorizes the failure for callers without exposing internal diagnostics.
  @override
  FailureType get failureType => FailureType.remote;

  /// Returns a list of properties to be used for value comparison.
  @override
  List<Object?> get props => [...super.props, code, statusCode];

  /// Provides a string representation of the [RemoteException].
  @override
  String toString() => kReleaseMode
      ? super.toString()
      : '${super.toString()}\n - Code: $code\n - Status Code: $statusCode\n - Requested URL: $requestedUrl';
}
