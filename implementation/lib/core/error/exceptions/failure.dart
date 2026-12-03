// Typed operation failure and diagnostics. UI uses public messages without exposing internal
// stacks or SQL.
//
import 'package:equatable/equatable.dart';
import 'package:zamaan/core/utils/failure_location.dart';
import 'package:zamaan/shared/domain/enums/failure_type.dart';

// Import the getCurrentLocation function

/// An abstract class representing a failure or error.
///
/// This class extends [Equatable] to allow for value comparison and implements
/// [Exception] to be used as an exception type.
abstract class Failure extends Equatable implements Exception {
  /// Creates Failure from its explicit dependencies and values.
  ///
  /// [message]: Public failure text, separate from internal diagnostics.
  /// [stackTrace]: Captured diagnostic call stack; not ordinary public UI text.
  Failure({
    required this.message,
    required this.stackTrace,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.timestamp();

  /// A message describing the failure.
  final String message;

  /// The location where the failure occurred.
  final StackTrace stackTrace;

  /// Categorizes the failure for callers without exposing internal diagnostics.
  FailureType get failureType;

  // UTC timestamp for consistency
  /// Retained timestamp component of this representing value.
  final DateTime timestamp;

  /// Extracts the first diagnostic stack location using the shared helper.
  String get errorLocation => getFailureLocation(stackTrace);

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [message, stackTrace, timestamp];

  /// Provides a string representation of the [Failure].
  @override
  String toString() => message;

  /// Formats detailed exception type, location and timestamp for diagnostics, not
  /// ordinary public UI.
  String get diagnosticDescription =>
      '''
       ⚠️ Failure Details ⚠️
       Exception Type : ${failureType.name}
        - Error Message : $message
        - Error Location : $errorLocation
        - Time: ${timestamp.toIso8601String()}

      ''';
}
