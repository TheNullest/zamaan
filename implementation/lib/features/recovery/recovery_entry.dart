import 'package:material_ui/material_ui.dart';

import 'recovery_text.dart';

/// Opens the startup-owned scene from the current profiled or fresh context.
typedef OpenRecovery = void Function({required bool fresh});

/// Passes navigation intent into the routed tree without granting routes a
/// recovery engine, file capability or ownership of an in-flight operation.
final class RecoveryEntry extends InheritedWidget {
  /// Injects [open] into Settings and onboarding for the lifetime of [child].
  const RecoveryEntry({super.key, required this.open, required super.child});

  /// Startup-owned navigation action; captures no outgoing profile graph.
  final OpenRecovery open;

  /// Finds the current entry point if the app was composed by startup.
  static OpenRecovery? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RecoveryEntry>()?.open;

  /// Directs retained routes to a replacement callback if startup changes it.
  @override
  bool updateShouldNotify(RecoveryEntry oldWidget) => oldWidget.open != open;
}

/// Localized entry button reused by Settings and empty-store onboarding.
final class RecoveryEntryButton extends StatelessWidget {
  /// [fresh] selects the label and permits only restoration in the new scene.
  const RecoveryEntryButton({
    super.key,
    required this.fresh,
    this.enabled = true,
  });

  /// True when no profile exists in the visible workspace.
  final bool fresh;

  /// Prevents entry during an in-flight profile creation/save.
  final bool enabled;

  /// Keeps recovery navigation unavailable in standalone workspace widgets.
  @override
  Widget build(BuildContext context) {
    final open = RecoveryEntry.maybeOf(context);
    if (open == null) return const SizedBox.shrink();
    return OutlinedButton.icon(
      onPressed: enabled ? () => open(fresh: fresh) : null,
      icon: const Icon(Icons.settings_backup_restore),
      label: Text(
        (fresh ? RecoveryText.restore : RecoveryText.title).inContext(context),
      ),
    );
  }
}
