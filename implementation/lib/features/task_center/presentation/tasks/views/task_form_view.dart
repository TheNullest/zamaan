// Binds task drafts to their Cubit and separate reactive organization choices.
// Goals, history and schedules require saved record identities.
//
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/task_form/task_form_cubit.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/task_form/task_form_state.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_section.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_cubit.dart';
import 'package:zamaan/features/task_center/presentation/organization/task_assignments.dart';

import '../bloc/timer_cubit.dart';
import 'timer_controls.dart';
import '../../activity/occurrence_activity_picker.dart';
import '../../activity/occurrence_activity_label.dart';

/// Binds task drafts to their Cubit and separate reactive organization choices.
/// Goals, history and schedules require saved record identities.
class TaskFormView extends StatelessWidget {
  /// Creates TaskFormView from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [taskId]: Stable task/parent identity; one subtask has one parent.
  /// [createCubit]: Factory for a view-owned workflow disposed by its provider.
  /// [createOrganizationCubit]: Factory for observed choices separate from the task draft.
  /// [openGoals]: Optional navigation callback for saved target goals.
  /// [openHistory]: Optional navigation callback for saved target history.
  /// [schedules]: Schedule contract for separately persisted saved targets.
  const TaskFormView({
    super.key,
    this.taskId,
    required this.createCubit,
    required this.createOrganizationCubit,
    this.openGoals,
    this.openHistory,
    this.schedules,
    this.timer,
    this.openOccurrence,
    this.readReference,
  });

  /// Stable task/parent identity; one subtask has one parent.
  final String? taskId;

  /// Factory for a view-owned workflow disposed by its provider.
  final TaskFormCubit Function(String?) createCubit;

  /// Factory for observed choices separate from the task draft.
  final OrganizationCubit Function() createOrganizationCubit;

  /// Optional navigation callback for saved target goals.
  final void Function(WorkTarget)? openGoals;

  /// Optional navigation callback for saved target history.
  final void Function(WorkTarget)? openHistory;

  /// Optional schedule contract; new/unsaved targets do not expose its actions.
  final ScheduleRepository? schedules;

  /// Composition-owned timer shared with list/history views; null for hosts
  /// that do not render timer controls. This form must not close it.
  final TimerCubit? timer;

  /// Opens exact saved task/subtask occurrence activity without saving drafts.
  final OpenOccurrenceActivity? openOccurrence;

  /// Owner-scoped reference lookup for already linked retained timers.
  final OccurrenceReferenceReader? readReference;

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => createCubit(taskId)),
      BlocProvider(create: (_) => createOrganizationCubit()),
    ],
    child: BlocConsumer<TaskFormCubit, TaskFormState>(
      listener: (context, state) {
        if (state is TaskFormSuccess) {
          context.pop();
        }
      },
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(taskId == null ? 'New task' : 'Edit task')),
        // Timer and organization controls must not move the primary save action
        // beyond a lazy viewport. The same awaited editor command is retained.
        bottomNavigationBar: state is TaskFormLoaded
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton(
                    onPressed: state.isSaving
                        ? null
                        : context.read<TaskFormCubit>().saveTask,
                    child: Text(state.isSaving ? 'Saving…' : 'Save task'),
                  ),
                ),
              )
            : null,
        body: switch (state) {
          TaskFormLoaded s => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                key: const ValueKey('task-title'),
                initialValue: s.task.title,
                enabled: !s.isSaving,
                decoration: const InputDecoration(labelText: 'Title'),
                onChanged: context.read<TaskFormCubit>().updateTitle,
              ),
              TextFormField(
                initialValue: s.task.description,
                enabled: !s.isSaving,
                decoration: const InputDecoration(labelText: 'Description'),
                onChanged: context.read<TaskFormCubit>().updateDescription,
              ),
              const SizedBox(height: 16),
              if (!s.task.isNew && timer != null)
                TargetTimerControls(
                  timer: timer!,
                  target: WorkTarget.task(s.task.id),
                  openOccurrence: s.isSaving ? null : openOccurrence,
                  readReference: readReference,
                ),
              if (!s.task.isNew && openHistory != null)
                TextButton.icon(
                  onPressed: s.isSaving
                      ? null
                      : () => openHistory!(WorkTarget.task(s.task.id)),
                  icon: const Icon(Icons.history),
                  label: const Text('Task time history'),
                ),
              TaskAssignments(task: s.task, enabled: !s.isSaving),
              const SizedBox(height: 16),
              if (!s.task.isNew && openGoals != null)
                TextButton.icon(
                  onPressed: s.isSaving
                      ? null
                      : () => openGoals!(WorkTarget.task(s.task.id)),
                  icon: const Icon(Icons.flag_outlined),
                  label: const Text('Task goals'),
                ),
              if (!s.task.isNew && schedules != null) ...[
                const SizedBox(height: 12),
                ScheduleSection(
                  key: ValueKey('schedule-task-${s.task.id}'),
                  target: WorkTarget.task(s.task.id),
                  repository: schedules!,
                  enabled: !s.isSaving,
                ),
              ],
              for (var i = 0; i < s.subtasks.length; i++) ...[
                Row(
                  key: ValueKey(s.subtasks[i].id),
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: s.subtasks[i].title,
                        enabled: !s.isSaving,
                        decoration: const InputDecoration(
                          labelText: 'Subtask title',
                        ),
                        onChanged: (v) =>
                            context.read<TaskFormCubit>().updateSubtask(i, v),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Subtask timer',
                      onPressed:
                          s.isSaving || s.subtasks[i].isNew || timer == null
                          ? null
                          : () => showDialog<void>(
                              context: context,
                              builder: (dialog) => AlertDialog(
                                title: Text(s.subtasks[i].title),
                                scrollable: true,
                                content: TargetTimerControls(
                                  timer: timer!,
                                  target: WorkTarget.subtask(s.subtasks[i].id),
                                  openOccurrence: openOccurrence,
                                  readReference: readReference,
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(dialog),
                                    child: const Text('Close'),
                                  ),
                                ],
                              ),
                            ),
                      icon: const Icon(Icons.timer_outlined),
                    ),
                    IconButton(
                      tooltip: 'Subtask time history',
                      onPressed:
                          s.isSaving ||
                              s.subtasks[i].isNew ||
                              openHistory == null
                          ? null
                          : () => openHistory!(
                              WorkTarget.subtask(s.subtasks[i].id),
                            ),
                      icon: const Icon(Icons.history),
                    ),
                    IconButton(
                      tooltip: 'Subtask goals',
                      onPressed:
                          s.isSaving || s.subtasks[i].isNew || openGoals == null
                          ? null
                          : () => openGoals!(
                              WorkTarget.subtask(s.subtasks[i].id),
                            ),
                      icon: const Icon(Icons.flag_outlined),
                    ),
                    IconButton(
                      tooltip: 'Remove subtask',
                      onPressed: s.isSaving
                          ? null
                          : () =>
                                context.read<TaskFormCubit>().removeSubtask(i),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                  ],
                ),
                if (!s.subtasks[i].isNew && schedules != null)
                  Padding(
                    key: ValueKey('schedule-subtask-${s.subtasks[i].id}'),
                    padding: const EdgeInsetsDirectional.only(
                      start: 12,
                      bottom: 8,
                    ),
                    child: ScheduleSection(
                      target: WorkTarget.subtask(s.subtasks[i].id),
                      repository: schedules!,
                      enabled: !s.isSaving,
                    ),
                  ),
              ],
              TextButton(
                onPressed: s.isSaving
                    ? null
                    : context.read<TaskFormCubit>().addSubtask,
                child: const Text('Add subtask'),
              ),
              if (s.error != null)
                Text(
                  s.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
          TaskFormError e => Center(child: Text(e.message)),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    ),
  );
}
