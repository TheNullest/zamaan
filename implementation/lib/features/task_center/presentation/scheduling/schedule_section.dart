import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import '../../../reminders/presentation/reminder_scope.dart';
import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/entities/work_target.dart';
import '../../domain/repositories/schedule_repository.dart';
import 'schedule_draft.dart';
import 'schedule_editor.dart';
import 'schedule_editor_cubit.dart';

/// Reactive schedule definitions for exactly one saved task or subtask.
class ScheduleSection extends StatefulWidget {
  /// [repository] observes and modifies only the given [target]. [enabled]
  /// disables editor navigation while the host is saving its own task draft.
  const ScheduleSection({
    super.key,
    required this.repository,
    required this.target,
    this.enabled = true,
  });

  /// Injected schedule contract; shared across display modes.
  final ScheduleRepository repository;

  /// Exact saved record represented by this section.
  final WorkTarget target;

  /// Whether opening a new editor is currently allowed.
  final bool enabled;

  /// Owns the subscription identity and route-launch guard.
  @override
  State<ScheduleSection> createState() => _ScheduleSectionState();
}

/// Retains one query across parent and preference rebuilds.
class _ScheduleSectionState extends State<ScheduleSection> {
  /// StreamBuilder manages cancellation; do not reconstruct this in build.
  late Stream<List<ScheduleDefinition>> _definitions = _watch();

  /// Prevents double clicks from stacking editors during route transitions.
  bool _editorOpen = false;

  /// Rebinds only when the owning work record or repository changes.
  @override
  void didUpdateWidget(covariant ScheduleSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.target != oldWidget.target ||
        widget.repository != oldWidget.repository) {
      _definitions = _watch();
    }
  }

  /// Watches the currently supplied repository and target.
  Stream<List<ScheduleDefinition>> _watch() =>
      widget.repository.watchForTarget(widget.target);

  /// Gives the editor a fixed revision snapshot, independent of later stream
  /// updates. The route owns its Cubit and obtains composed reminder commands
  /// for the same profile and target.
  Future<void> _open([ScheduleDefinition? definition]) async {
    if (_editorOpen || !widget.enabled) return;
    _editorOpen = true;
    final target = widget.target;
    final repository = widget.repository;
    final reminders = ReminderScope.maybeOf(context);
    final clock = reminders?.worker.clock ?? DateTime.now;
    final owner = reminders?.identity.userId;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => ScheduleEditorCubit(
              target: target,
              repository: repository,
              original: definition,
              clock: clock,
              reminders: reminders?.repository,
              identity: reminders?.identity,
              expectedOwner: owner,
            ),
            child: ScheduleEditor(today: clock()),
          ),
        ),
      );
    } finally {
      _editorOpen = false;
    }
  }

  /// Shows each committed rule with a separate edit action; legacy schedules
  /// without trustworthy original slots are visible but read-only.
  @override
  Widget build(BuildContext context) => EditorSection(
    title: widget.target.kind == WorkTargetKind.task
        ? 'Task schedules'
        : 'Subtask schedules',
    child: StreamBuilder<List<ScheduleDefinition>>(
      stream: _definitions,
      builder: (context, snapshot) {
        final records = snapshot.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (snapshot.hasError)
              const Text('Could not load schedules.')
            else if (records == null)
              const LinearProgressIndicator()
            else if (records.isEmpty)
              const Text('No schedules yet')
            else
              for (final schedule in records)
                ListTile(
                  key: ValueKey(schedule.id),
                  contentPadding: EdgeInsets.zero,
                  title: Text(describeSchedule(schedule.rule)),
                  subtitle: Text(
                    schedule.rule.time.shape == ScheduleShape.legacy
                        ? 'Legacy schedule · Read-only'
                        : 'Revision ${schedule.revision}',
                  ),
                  trailing: schedule.rule.time.shape == ScheduleShape.legacy
                      ? const Icon(Icons.lock_outline)
                      : IconButton(
                          tooltip: 'Edit schedule',
                          onPressed: widget.enabled
                              ? () => _open(schedule)
                              : null,
                          icon: const Icon(Icons.edit_outlined),
                        ),
                ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: widget.enabled ? () => _open() : null,
                icon: const Icon(Icons.add),
                label: const Text('Add schedule'),
              ),
            ),
          ],
        );
      },
    ),
  );
}
