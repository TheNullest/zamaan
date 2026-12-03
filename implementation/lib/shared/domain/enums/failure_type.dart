// Typed failure type vocabulary/labels. Declaring a value does not execute a workflow or
// establish ordinal persistence.
//
import 'package:zamaan/core/utils/domain_text.dart';

/// Typed failure type vocabulary/labels. Declaring a value does not execute a workflow
/// or establish ordinal persistence.
enum FailureType {
  /// Validation category in the retained FailureType vocabulary.
  validation,

  /// Local category in the retained FailureType vocabulary.
  local,

  /// Remote category in the retained FailureType vocabulary.
  remote,

  /// Authentication category in the retained FailureType vocabulary.
  authentication,

  /// Unexpected category in the retained FailureType vocabulary.
  unexpected;

  /// Legacy English display label. Production storage uses explicit mappings where needed.
  String get name => toString().split('.').last.toSentenceCase();
}
