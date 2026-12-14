// Typed task status vocabulary/labels. Declaring a value does not execute a workflow or
// establish ordinal persistence.
//
import 'package:zamaan/core/utils/domain_text.dart';

/// Represents the different statuses a task can have, with Persian translations.

enum TaskStatus {
  /// Task work is in progress; this alone does not start a timer.
  inProgress('در حال اجرا'),

  /// Timer has no open segment and can resume explicitly.
  paused('متوقف شده'),

  /// Explicit completion, independent of goal progress.
  done('انجام شده'),

  /// Explicit overdue status; does not decide missed-occurrence policy.
  overdue('عقب افتاده'),

  /// Done late variant of TaskStatus.
  doneLate('دیر انجام شده'),

  /// Failed variant of TaskStatus.
  failed('شکست خورده'),

  /// Cancelled variant of TaskStatus.
  cancelled('لغو شده'),

  /// Scheduled variant of TaskStatus.
  scheduled('برنامه ریزی شده'),

  /// Pending variant of TaskStatus.
  pending('در انتظار');

  /// Persian equivalent used for VM display.
  const TaskStatus(this._inPersian);

  /// Retained Persian display label for this enum value.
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

  /// Both retained completion variants represent explicitly completed work.
  bool get isCompleted =>
      this == TaskStatus.done || this == TaskStatus.doneLate;

  /// Ordinary open states may be completed explicitly. Legacy failed and
  /// cancelled states are not silently converted into a new lifecycle policy.
  bool get canComplete =>
      !isCompleted && this != TaskStatus.cancelled && this != TaskStatus.failed;

  /// Completed and cancelled states are terminal under the existing vocabulary.
  /// Explicit reopening of a completed task returns it to pending.
  bool get isFinalized => isCompleted || this == TaskStatus.cancelled;

  /// Returns a user-friendly, sentence-cased string representation of the status in English.
  /// Example: `TaskStatus.inProgress.name` -> "In progress"
  String get name {
    // Corrected implementation: Get raw enum name and apply sentence case extension.
    return toString().split('.').last.toSentenceCase();
  }

  /// Returns the Persian name for VM display.
  String get nameInPersian => _inPersian;
}
