// Edits optional project/category and many tags in the task draft. Missing selections remain
// explicit until cleared; subtasks inherit context.
//
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/task_form/task_form_cubit.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';

import 'organization_cubit.dart';

/// Edits optional project/category and many tags in the task draft. Missing selections
/// remain explicit until cleared; subtasks inherit context.
class TaskAssignments extends StatelessWidget {
  /// Creates TaskAssignments from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [enabled]: Whether input is allowed; disabling does not modify the selection.
  const TaskAssignments({super.key, required this.task, required this.enabled});

  /// Retained task component of this task assignments value.
  final TaskEntity task;

  /// Whether input is allowed; disabling does not modify the selection.
  final bool enabled;

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<OrganizationCubit, OrganizationState>(
    builder: (context, state) {
      final theme = Theme.of(context);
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
                child: Text(_text(context, 'Retry assignments', 'تلاش دوباره')),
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
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    _text(context, 'Organization', 'سازمان‌دهی'),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ),
              TextButton(
                onPressed: enabled
                    ? () => context.push(RoutePaths.organization)
                    : null,
                child: Text(_text(context, 'Manage', 'مدیریت')),
              ),
            ],
          ),
          _single(context, 'project', task.projectId, [
            for (final p in state.projects) (id: p.id, title: p.title),
          ], form.assignProject),
          _single(context, 'category', task.categoryId, [
            for (final c in state.categories) (id: c.id, title: c.title),
          ], form.assignCategory),
          const SizedBox(height: 8),
          Text(_text(context, 'Tags', 'برچسب‌ها')),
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
                  label: Text(
                    _text(context, 'Unavailable tag', 'برچسب در دسترس نیست'),
                  ),
                  onDeleted: enabled ? () => form.assignTag(id, false) : null,
                ),
            ],
          ),
          if (state.tags.isEmpty)
            Text(
              _text(
                context,
                'No tags yet. Create one in Manage.',
                'هنوز برچسبی ثبت نشده است. در بخش مدیریت یکی ایجاد کنید.',
              ),
            ),
          const SizedBox(height: 8),
          Text(
            _text(
              context,
              "Subtasks inherit this task's project and category.",
              'زیرکارها پروژه و دستهٔ این کار را به ارث می‌برند.',
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    },
  );

  /// Renders an optional assignment, retaining an unavailable selection until explicitly
  /// cleared. [field] is the stable assignment key, independent of locale.
  Widget _single(
    BuildContext context,
    String field,
    String? selected,
    List<({String id, String title})> options,
    void Function(String?) assign,
  ) => Row(
    children: [
      SizedBox(
        width: 80,
        child: Text(
          field == 'project'
              ? _text(context, 'Project', 'پروژه')
              : _text(context, 'Category', 'دسته'),
        ),
      ),
      Expanded(
        child: DropdownButton<String>(
          key: ValueKey('assign-$field'),
          isExpanded: true,
          value: selected ?? '',
          items: [
            DropdownMenuItem(
              value: '',
              child: Text(
                _text(
                  context,
                  'No $field',
                  field == 'project' ? 'بدون پروژه' : 'بدون دسته',
                ),
              ),
            ),
            for (final option in options)
              DropdownMenuItem(value: option.id, child: Text(option.title)),
            if (selected != null && !options.any((o) => o.id == selected))
              DropdownMenuItem(
                value: selected,
                child: Text(
                  _text(
                    context,
                    'Unavailable $field',
                    field == 'project'
                        ? 'پروژه در دسترس نیست'
                        : 'دسته در دسترس نیست',
                  ),
                ),
              ),
          ],
          onChanged: enabled
              ? (value) => assign(value == '' ? null : value)
              : null,
        ),
      ),
    ],
  );

  /// Localizes labels without changing assignment keys or option values.
  String _text(BuildContext context, String english, String persian) =>
      Localizations.maybeLocaleOf(context)?.languageCode == 'fa'
      ? persian
      : english;
}
