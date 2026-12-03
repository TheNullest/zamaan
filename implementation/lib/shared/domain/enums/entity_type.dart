// Typed entity type vocabulary/labels. Declaring a value does not execute a workflow or
// establish ordinal persistence.
//
import 'package:zamaan/core/utils/domain_text.dart';

/// Typed entity type vocabulary/labels. Declaring a value does not execute a workflow or
/// establish ordinal persistence.
enum EntityType {
  /// Top-level task association.
  task,

  /// One-level child-task association.
  subtask,

  /// Goal category in the retained EntityType vocabulary.
  goal,

  /// Schedule category in the retained EntityType vocabulary.
  schedule,

  /// Activity category in the retained EntityType vocabulary.
  activity,

  /// Single optional category relationship.
  category,

  /// Reusable task label.
  tag,

  /// Task grouping with task-owned membership.
  project,

  /// User category in the retained EntityType vocabulary.
  user,

  /// Settings category in the retained EntityType vocabulary.
  settings,
}

/// Typed entity type vocabulary/labels. Declaring a value does not execute a workflow or
/// establish ordinal persistence.
extension EntityTypeExtension on EntityType {
  /// English display label selected for this legacy entity category.
  String get displayName => toString().split('.').last.toSentenceCase();
}
