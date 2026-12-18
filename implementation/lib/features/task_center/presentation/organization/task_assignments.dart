// Edits optional project/category and many tags in the task draft. Missing selections remain
// explicit until cleared; subtasks inherit context.
//
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/task_form/task_form_cubit.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';

import '../tasks/bloc/task_form/task_form_state.dart';
import '../work_search.dart';
import 'organization_cubit.dart';
import 'organization_view.dart';

/// Edits optional project/category and many tags in the task draft. Missing selections
/// remain explicit until cleared; subtasks inherit context.
class TaskAssignments extends StatefulWidget {
  /// Creates TaskAssignments from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [enabled]: Whether input is allowed; disabling does not modify the selection.
  const TaskAssignments({super.key, required this.task, required this.enabled});

  /// Retained task component of this task assignments value.
  final TaskEntity task;

  /// Whether input is allowed; disabling does not modify the selection.
  final bool enabled;

  /// Retains the local tag search for this task editor.
  @override
  State<TaskAssignments> createState() => _TaskAssignmentsState();
}

/// Owns a tag search while assignments themselves stay in the task Cubit.
class _TaskAssignmentsState extends State<TaskAssignments> {
  /// Query words used to filter unselected tags.
  List<String> _terms = const [];

  /// Renders the live catalog and maintains the current draft selections.
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<OrganizationCubit, OrganizationState>(
    builder: (context, state) {
      final theme = Theme.of(context);
      final task = widget.task;
      final enabled = widget.enabled && !state.saving;
      if (state.revoked) {
        return Text(
          _text(
            context,
            'Organization unavailable.',
            'سازمان‌دهی در دسترس نیست.',
          ),
        );
      }
      if (state.loading) {
        return Column(
          children: [
            if (state.error == null)
              const LinearProgressIndicator()
            else
              Text(
                _text(
                  context,
                  state.error!,
                  'بارگیری گزینه‌های سازمان‌دهی ممکن نیست.',
                ),
              ),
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
              PopupMenuButton<OrganizationKind>(
                key: const ValueKey('create-task-assignment'),
                enabled: enabled,
                tooltip: _text(context, 'Create and assign', 'ایجاد و تخصیص'),
                icon: const Icon(Icons.add),
                onSelected: (kind) => _create(context, form, kind),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: OrganizationKind.project,
                    child: Text(_text(context, 'New project', 'پروژهٔ جدید')),
                  ),
                  PopupMenuItem(
                    value: OrganizationKind.category,
                    child: Text(_text(context, 'New category', 'دستهٔ جدید')),
                  ),
                  PopupMenuItem(
                    value: OrganizationKind.tag,
                    child: Text(_text(context, 'New tag', 'برچسب جدید')),
                  ),
                ],
              ),
              TextButton(
                onPressed: enabled
                    ? () => context.push(RoutePaths.organization)
                    : null,
                child: Text(_text(context, 'Manage', 'مدیریت')),
              ),
            ],
          ),
          _single(
            context,
            'project',
            task.projectId,
            [for (final p in state.projects) (id: p.id, title: p.title)],
            enabled,
            form.assignProject,
          ),
          _single(
            context,
            'category',
            task.categoryId,
            [for (final c in state.categories) (id: c.id, title: c.title)],
            enabled,
            form.assignCategory,
          ),
          const SizedBox(height: 8),
          Text(_text(context, 'Tags', 'برچسب‌ها')),
          if (state.tags.length > 6)
            TextField(
              key: const ValueKey('assignment-tag-search'),
              enabled: enabled,
              onChanged: (value) =>
                  setState(() => _terms = workSearchTerms(value)),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                labelText: _text(context, 'Search tags', 'جست‌وجوی برچسب‌ها'),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              for (final tag in state.tags)
                if (task.fixedTagIds.contains(tag.id) ||
                    state.tags.length <= 6 ||
                    matchesWorkSearch(_terms, [tag.title]))
                  FilterChip(
                    key: ValueKey('assign-tag-${tag.id}'),
                    label: Text(tag.title),
                    selected: task.fixedTagIds.contains(tag.id),
                    onSelected: enabled
                        ? (selected) {
                            if (!context.mounted) return;
                            final live = context
                                .read<OrganizationCubit>()
                                .state;
                            if (!live.revoked &&
                                (!selected ||
                                    live.tags.any(
                                      (item) => item.id == tag.id,
                                    ))) {
                              form.assignTag(tag.id, selected);
                            }
                          }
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
                'No tags yet. Use Create and assign to add one.',
                'هنوز برچسبی ثبت نشده است. از ایجاد و تخصیص استفاده کنید.',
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

  /// Persists the organization's record first, then assigns its returned ID
  /// to this exact task draft. The user still saves the task to commit membership.
  Future<void> _create(
    BuildContext context,
    TaskFormCubit form,
    OrganizationKind kind,
  ) async {
    if (!context.mounted || !widget.enabled) return;
    final catalog = context.read<OrganizationCubit>();
    final opening = form.state;
    if (opening is! TaskFormLoaded ||
        opening.isSaving ||
        catalog.state.revoked) {
      return;
    }
    await openOrganizationEditor(context, kind, (title, description) async {
      final id = await catalog.createRecord(kind, title, description);
      if (id == null) return false;
      if (context.mounted &&
          identical(form.state, opening) &&
          !catalog.state.revoked) {
        switch (kind) {
          case OrganizationKind.project:
            form.assignProject(id);
          case OrganizationKind.category:
            form.assignCategory(id);
          case OrganizationKind.tag:
            form.assignTag(id, true);
        }
      }
      return true;
    });
  }

  /// Renders an optional assignment, retaining an unavailable selection until explicitly
  /// cleared. [field] is the stable assignment key, independent of locale.
  Widget _single(
    BuildContext context,
    String field,
    String? selected,
    List<({String id, String title})> options,
    bool enabled,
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
              ? (value) {
                  if (!context.mounted || value == null) return;
                  final live = context.read<OrganizationCubit>().state;
                  if (live.revoked || live.saving) return;
                  final exists = field == 'project'
                      ? live.projects.any((item) => item.id == value)
                      : live.categories.any((item) => item.id == value);
                  // A menu opened before a catalog update can return an obsolete ID.
                  if (value.isEmpty || exists) {
                    assign(value.isEmpty ? null : value);
                  }
                }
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
