import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/task_form/task_form_cubit.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';

import 'organization_cubit.dart';

class TaskAssignments extends StatelessWidget {
  const TaskAssignments({super.key, required this.task, required this.enabled});
  final TaskEntity task;
  final bool enabled;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<OrganizationCubit, OrganizationState>(
        builder: (context, state) {
          if (state.loading) {
            return Column(
              children: [
                if (state.error == null)
                  const LinearProgressIndicator()
                else
                  Text(state.error!),
                if (state.error != null)
                  TextButton(
                    onPressed: context.read<OrganizationCubit>().load,
                    child: const Text('Retry assignments'),
                  ),
              ],
            );
          }
          final form = context.read<TaskFormCubit>();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Organization', style: TextStyle(fontSize: 18)),
                  ),
                  TextButton(
                    onPressed: enabled
                        ? () => context.push(RoutePaths.organization)
                        : null,
                    child: const Text('Manage'),
                  ),
                ],
              ),
              _single('Project', task.projectId, [
                for (final p in state.projects) (id: p.id, title: p.title),
              ], form.assignProject),
              _single('Category', task.categoryId, [
                for (final c in state.categories) (id: c.id, title: c.title),
              ], form.assignCategory),
              const Text('Tags'),
              Wrap(
                spacing: 8,
                children: [
                  for (final tag in state.tags)
                    FilterChip(
                      key: ValueKey('assign-tag-${tag.id}'),
                      label: Text(tag.title),
                      selected: task.fixedTagIds.contains(tag.id),
                      onSelected: enabled
                          ? (selected) => form.assignTag(tag.id, selected)
                          : null,
                    ),
                  // A deleted draft selection is retained until the user explicitly removes it.
                  for (final id in task.fixedTagIds.where(
                    (id) => !state.tags.any((t) => t.id == id),
                  ))
                    InputChip(
                      label: const Text('Unavailable tag'),
                      onDeleted: enabled
                          ? () => form.assignTag(id, false)
                          : null,
                    ),
                ],
              ),
              if (state.tags.isEmpty)
                const Text('No tags yet. Create one in Manage.'),
              const Text('Subtasks inherit this task\'s project and category.'),
            ],
          );
        },
      );

  Widget _single(
    String label,
    String? selected,
    List<({String id, String title})> options,
    void Function(String?) assign,
  ) => Row(
    children: [
      SizedBox(width: 80, child: Text(label)),
      Expanded(
        child: DropdownButton<String>(
          key: ValueKey('assign-${label.toLowerCase()}'),
          isExpanded: true,
          value: selected ?? '',
          items: [
            DropdownMenuItem(
              value: '',
              child: Text('No ${label.toLowerCase()}'),
            ),
            for (final option in options)
              DropdownMenuItem(value: option.id, child: Text(option.title)),
            if (selected != null && !options.any((o) => o.id == selected))
              DropdownMenuItem(
                value: selected,
                child: Text('Unavailable ${label.toLowerCase()}'),
              ),
          ],
          onChanged: enabled
              ? (value) => assign(value == '' ? null : value)
              : null,
        ),
      ),
    ],
  );
}
