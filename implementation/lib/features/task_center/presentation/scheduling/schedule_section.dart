import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import '../../../reminders/presentation/reminder_scope.dart';
import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/entities/work_target.dart';
import '../../domain/repositories/schedule_repository.dart';
import 'schedule_text.dart';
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

  /// Keeps Add schedule above the reactive rows so stream updates cannot move
  /// its hit target while the user is revealing it in the parent scroll view.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final persian = Localizations.maybeLocaleOf(context)?.languageCode == 'fa';
    final child = widget.target.kind == WorkTargetKind.subtask;
    return EditorSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Semantics(
                header: true,
                child: Text(
                  child
                      ? (persian ? 'برنامه‌های زیرکار' : 'Subtask schedules')
                      : (persian ? 'برنامه‌های کار' : 'Task schedules'),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              OutlinedButton.icon(
                key: ValueKey(('add-schedule', widget.target)),
                onPressed: widget.enabled ? () => _open() : null,
                icon: const Icon(Icons.add, size: 20),
                label: Text(persian ? 'افزودن برنامه' : 'Add schedule'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<ScheduleDefinition>>(
            stream: _definitions,
            builder: (context, snapshot) {
              final records = snapshot.data;
              final muted = theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              );
              if (snapshot.hasError) {
                return Text(
                  persian
                      ? 'بارگیری برنامه‌ها ممکن نیست.'
                      : 'Could not load schedules.',
                );
              }
              if (records == null) return const LinearProgressIndicator();
              if (records.isEmpty) {
                return Text(
                  persian ? 'هنوز برنامه‌ای ثبت نشده است' : 'No schedules yet',
                  style: muted,
                );
              }
              // Legacy definitions remain visible and read-only; the existing
              // editor receives a captured version only for structured rules.
              return Column(
                children: [
                  for (final schedule in records)
                    ListTile(
                      key: ValueKey(schedule.id),
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event_outlined, size: 20),
                      title: Text(scheduleRuleLabel(context, schedule.rule)),
                      subtitle: Text(
                        schedule.lifecycleRetired
                            ? (persian
                                  ? 'متوقف‌شده · فقط خواندنی'
                                  : 'Retired · Read-only')
                            : schedule.rule.time.shape == ScheduleShape.legacy
                            ? (persian
                                  ? 'برنامهٔ قدیمی · فقط خواندنی'
                                  : 'Legacy schedule · Read-only')
                            : (persian ? 'نسخهٔ ' : 'Revision ') +
                                  MaterialLocalizations.of(context)
                                      .formatDecimal(schedule.revision),
                      ),
                      trailing:
                          schedule.lifecycleRetired ||
                              schedule.rule.time.shape == ScheduleShape.legacy
                          ? const Icon(Icons.lock_outline)
                          : IconButton(
                              tooltip: persian
                                  ? 'ویرایش برنامه'
                                  : 'Edit schedule',
                              onPressed: widget.enabled
                                  ? () => _open(schedule)
                                  : null,
                              icon: const Icon(Icons.edit_outlined),
                            ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
