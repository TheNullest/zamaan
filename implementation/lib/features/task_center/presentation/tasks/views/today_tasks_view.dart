// Shows committed tasks and timer controls. Switching requires explicit confirmation;
// commands are delegated to workflow/repository owners.
//
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/core/di/init_dependencies.imports.dart' show sl;
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_editor.dart';
import 'package:zamaan/features/task_center/domain/repositories/time_tracking_repository.dart';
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

  /// Retained timer component of this tasks view state value.
  late final TimerCubit _timer = TimerCubit(sl<TimeTrackingRepository>());

  /// Releases owned controllers/subscriptions before discarding this presentation owner.
  @override
  void dispose() {
    unawaited(_timer.close());
    super.dispose();
  }

  /// Starts the selected task timer or requests an explicit switch; task completion is
  /// unaffected.
  Future<void> _toggle(TaskEntity task) async {
    final target = WorkTarget.task(task.id);
    if (_timer.state.active?.target == target) {
      await _timer.stop();
      return;
    }
    var confirmed = false;
    if (_timer.state.active != null) {
      confirmed =
          await showDialog<bool>(
            context: context,
            builder: (dialog) => AlertDialog(
              title: const Text('Switch timer?'),
              content: const Text(
                'Pause the current timer and start this task?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: const Text('Switch'),
                ),
              ],
            ),
          ) ??
          false;
      if (!confirmed || !mounted) return;
    }
    await _timer.start(target, switchConfirmed: confirmed);
  }

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const MainTabAppBar(title: 'Tasks'),
    body: BlocBuilder<TimerCubit, TimerState>(
      bloc: _timer,
      builder: (context, timer) => Column(
        children: [
          if (timer.error != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                timer.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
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
                    final active =
                        timer.active?.target == WorkTarget.task(task.id);
                    return ListTile(
                      title: Text(task.title),
                      subtitle: Text(
                        active ? 'Timer running' : task.formattedSpentTime,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: active ? 'Stop timer' : 'Start timer',
                            onPressed: timer.busy ? null : () => _toggle(task),
                            icon: Icon(active ? Icons.stop : Icons.play_arrow),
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
