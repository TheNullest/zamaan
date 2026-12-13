import 'package:material_ui/material_ui.dart';

/// The shell's responsive Settings-action ownership, independent of task
/// creation, display density, and the selected branch.
final class SettingsActionScope extends InheritedWidget {
  /// [shellOwnsAction] is true for both rail and sidebar layouts.
  const SettingsActionScope({
    super.key,
    required this.shellOwnsAction,
    required super.child,
  });

  /// Whether a side navigation Settings control is available.
  final bool shellOwnsAction;

  /// Standalone pages and compact shells retain their toolbar shortcut.
  static bool shellOwns(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SettingsActionScope>()
          ?.shellOwnsAction ??
      false;

  /// Notifies retained pages when a shell breakpoint changes action ownership.
  @override
  bool updateShouldNotify(SettingsActionScope oldWidget) =>
      shellOwnsAction != oldWidget.shellOwnsAction;
}
