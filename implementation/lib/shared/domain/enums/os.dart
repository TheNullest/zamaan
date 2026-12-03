// Typed os vocabulary/labels. Declaring a value does not execute a workflow or establish
// ordinal persistence.
//
import 'package:zamaan/core/utils/domain_text.dart';

/// Typed os vocabulary/labels. Declaring a value does not execute a workflow or
/// establish ordinal persistence.
enum OS {
  /// Android category in the retained OS vocabulary.
  android,

  /// Ios category in the retained OS vocabulary.
  ios,

  /// Web category in the retained OS vocabulary.
  web,

  /// Windows category in the retained OS vocabulary.
  windows,

  /// Macos category in the retained OS vocabulary.
  macos,

  /// Linux category in the retained OS vocabulary.
  linux,

  /// Unknown category in the retained OS vocabulary.
  unknown;

  /// Legacy English display label. Production storage uses explicit mappings where needed.
  String get name => toString().split('.').last.toSentenceCase();

  /// Finds the matching declared value using the comparison below; unknown input throws
  /// rather than inventing a default.
  static OS fromName(String value) => values.firstWhere(
    (os) => os.toString().split('.').last.toLowerCase() == value.toLowerCase(),
    orElse: () => OS.unknown,
  );
}
