// Shows committed tasks and timer controls. Switching requires explicit confirmation;
// commands are delegated to workflow/repository owners.
//

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/core/di/init_dependencies.imports.dart' show sl;
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_editor.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';

import 'timer_controls.dart';

import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';

/// Shows committed tasks and timer controls. Switching requires explicit confirmation;
/// commands are delegated to workflow/repository owners.
class TasksView extends StatefulWidget {
  /// Creates TasksView from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  const TasksView({super.key});

  /// Creates the view-owned draft/controller lifecycle state.
  @override
  State<TasksView> createState() => _TasksViewState();
}

/// Internal tasks view state view lifecycle/draft state; resources are released on
/// disposal.
class _TasksViewState extends State<TasksView> {
  /// Retained tasks component of this tasks view state value.
  late final Stream<List<TaskEntity>> _tasks = sl<TaskEditor>().watchTasks();

  /// Composition-owned timer shared with target/history views; not disposed by this view.
  late final TimerCubit _timer = sl<TimerCubit>();

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const MainTabAppBar(title: 'Tasks'),
    body: BlocBuilder<TimerCubit, TimerState>(
      bloc: _timer,
      builder: (context, timer) => Column(
        children: [
          TimerOverview(timer: _timer),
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
                        .where((s) => s.session.target == target)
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
