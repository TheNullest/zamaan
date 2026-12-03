import 'package:zamaan/core/utils/domain_text.dart';

/// Represents the different statuses a task can have, with Persian translations.

enum TaskStatus {
  inProgress('در حال اجرا'),

  paused('متوقف شده'),

  done('انجام شده'),

  overdue('عقب افتاده'),

  doneLate('دیر انجام شده'),

  failed('شکست خورده'),

  cancelled('لغو شده'),

  scheduled('برنامه ریزی شده'),

  pending('در انتظار');

  /// Persian equivalent used for VM display.
  const TaskStatus(this._inPersian);
  final String _inPersian;

  /// Converts a string name (case-insensitive) to a [TaskStatus] enum value.
  /// Matches common variations like 'inprogress'.
  ///
  /// Throws a [FormatException] if the name does not match any status.
  static TaskStatus fromName(String name) {
    // Using lowercase for case-insensitive matching
    // We match against the raw enum name derived from toString(),
    // because the `name` getter now adds spaces ("In Progress").
    final lowerCaseName = name.toLowerCase().replaceAll(
      ' ',
      '',
    ); // Normalize input
    return TaskStatus.values.firstWhere(
      (e) => e.toString().split('.').last.toLowerCase() == lowerCaseName,
      orElse: () => throw FormatException('Invalid TaskStatus name: $name'),
    );
  }

  /// Retrieves either the English (Sentence Case) or Persian name using its index.
  /// Throws an exception if the index is invalid.
  static String fromIndex(int index, {bool usePersianName = false}) {
    if (index < 0 || index >= TaskStatus.values.length) {
      throw Exception('The TaskStatus index $index is not valid.');
    }
    final item = TaskStatus.values[index];
    return usePersianName ? item._inPersian : item.name;
  }

  /// Checks if the task is currently active (in progress or paused).
  bool get isRunning =>
      this == TaskStatus.inProgress || this == TaskStatus.paused;

  /// Checks if the task has reached a final state (completed or canceled).
  bool get isFinalized =>
      this == TaskStatus.done || this == TaskStatus.cancelled;

  /// Returns a user-friendly, sentence-cased string representation of the status in English.
  /// Example: `TaskStatus.inProgress.name` -> "In progress"
  String get name {
    // Corrected implementation: Get raw enum name and apply sentence case extension.
    return toString().split('.').last.toSentenceCase();
  }

  /// Returns the Persian name for VM display.
  String get nameInPersian => _inPersian;
}
