import 'package:material_ui/material_ui.dart';

/// Shares the shell's actual creation-action ownership with its retained pages.
/// Standalone page hosts fall back to their own contextual action.
class TaskCreationScope extends InheritedWidget {
  /// [shellOwnsAction] is presentation-only and does not change task routing.
  const TaskCreationScope({
    super.key,
    required this.shellOwnsAction,
    required super.child,
  });

  /// Whether this layout provides the global task creation control.
  final bool shellOwnsAction;

  /// Rebuilds consumers when a responsive transition changes action ownership.
  static bool shellOwns(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<TaskCreationScope>()
          ?.shellOwnsAction ??
      false;

  /// Navigation branch state remains in the same child; only ownership changes.
  @override
  bool updateShouldNotify(TaskCreationScope oldWidget) =>
      shellOwnsAction != oldWidget.shellOwnsAction;
}
