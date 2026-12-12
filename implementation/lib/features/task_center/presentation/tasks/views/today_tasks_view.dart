// Shows committed tasks and timer controls. Switching requires explicit confirmation;
// commands are delegated to workflow/repository owners.
//

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_editor.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';

import 'timer_controls.dart';
import '../../activity/occurrence_activity_picker.dart';
import '../../activity/occurrence_activity_label.dart';

import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';

/// Shows committed tasks and timer controls. Switching requires explicit confirmation;
/// commands are delegated to workflow/repository owners.
class TasksView extends StatefulWidget {
  /// Creates TasksView from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [tasks] and [timer] belong to the route's captured workspace.
  const TasksView({
    required this.tasks,
    required this.timer,
    super.key,
    this.openOccurrence,
    this.readReference,
  });

  /// Committed task stream from the originating workspace.
  final TaskEditor tasks;

  /// Shared timer bound to the same route generation as [tasks].
  final TimerCubit timer;

  /// Opens a picker constrained to the exact task in the committed list.
  final OpenOccurrenceActivity? openOccurrence;

  /// Retained occurrence metadata reader shared with history and timer views.
  final OccurrenceReferenceReader? readReference;

  /// Creates the view-owned draft/controller lifecycle state.
  @override
  State<TasksView> createState() => _TasksViewState();
}

/// Internal tasks view state view lifecycle/draft state; resources are released on
/// disposal.
class _TasksViewState extends State<TasksView> {
  /// Retained tasks component of this tasks view state value.
  late final Stream<List<TaskEntity>> _tasks = widget.tasks.watchTasks();

  /// Composition-owned timer shared with target/history views; not disposed by this view.
  late final TimerCubit _timer = widget.timer;

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const MainTabAppBar(title: 'Tasks'),
    body: BlocBuilder<TimerCubit, TimerState>(
      bloc: _timer,
      builder: (context, timer) => Column(
        children: [
          TimerOverview(timer: _timer, readReference: widget.readReference),
          Expanded(
            child: StreamBuilder<List<TaskEntity>>(
              stream: _tasks,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load local tasks.'),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.data!.isEmpty) {
                  return const Center(
                    child: Text('No tasks yet. Add your first task.'),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 120),
                  itemCount: snapshot.data!.length,
                  itemBuilder: (context, index) {
                    final task = snapshot.data![index];
                    final target = WorkTarget.task(task.id);
                    final matches = timer.timers
                        // The row's ordinary timer controls are task-only.
                        // Linked timers remain reachable in the retained overview.
                        .where(
                          (s) =>
                              s.session.target == target &&
                              s.session.occurrenceId == null,
                        )
                        .toList();
                    final current =
                        matches
                            .where(
                              (s) =>
                                  s.session.state == TimerSessionState.running,
                            )
                            .firstOrNull ??
                        matches.firstOrNull;
                    final active =
                        current?.session.state == TimerSessionState.running;
                    return ListTile(
                      title: Text(task.title),
                      subtitle: Text(
                        active ? 'Timer running' : task.formattedSpentTime,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (current != null)
                            TimerSessionActions(
                              timer: _timer,
                              snapshot: current,
                            )
                          else
                            IconButton(
                              tooltip: 'Start timer',
                              onPressed:
                                  !timer.ready || timer.busy || timer.clockIssue
                                  ? null
                                  : () => requestTimerStart(
                                      context,
                                      _timer,
                                      target,
                                    ),
                              icon: const Icon(Icons.play_arrow),
                            ),
                          if (widget.openOccurrence != null)
                            IconButton(
                              key: ValueKey((
                                'task-occurrence-activity',
                                task.id,
                              )),
                              tooltip: 'Select occurrence activity',
                              onPressed: timer.busy
                                  ? null
                                  : () =>
                                        widget.openOccurrence!(context, target),
                              icon: const Icon(Icons.event_available),
                            ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () =>
                          context.push(RoutePaths.taskFormEdit(task.id)),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
