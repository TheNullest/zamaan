// Binds task drafts to their Cubit and separate reactive organization choices.
// Goals, history and schedules require saved record identities.
//
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/shared/domain/enums/task_status.dart';
import 'package:zamaan/shared/domain/enums/priority.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/task_form/task_form_cubit.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/task_form/task_form_state.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/deadline_repository.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/features/task_center/domain/repositories/schedule_repository.dart';
import 'package:zamaan/features/task_center/presentation/scheduling/schedule_section.dart';
import 'package:zamaan/features/task_center/presentation/organization/organization_cubit.dart';
import 'package:zamaan/features/task_center/presentation/organization/task_assignments.dart';

import '../bloc/timer_cubit.dart';
import 'timer_controls.dart';
import 'deadline_section.dart';
import 'work_lifecycle_menu.dart';
import 'work_effort_panel.dart';

import 'package:zamaan/features/task_center/domain/repositories/task/work_lifecycle_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/work_insights_repository.dart';

import '../../activity/occurrence_activity_picker.dart';
import '../../activity/occurrence_activity_label.dart';

/// Finds the first alphabetic character, skipping leading numbers and symbols.
final _draftLetter = RegExp(r'\p{Letter}', unicode: true);

/// Recognizes the right-to-left scripts used in task text.
final _rightToLeftLetter = RegExp(
  r'[\p{Script=Arabic}\p{Script=Hebrew}]',
  unicode: true,
);

/// Chooses the paragraph base direction from the first letter in a draft.
/// A blank or number-only draft follows the interface until text is entered.
TextDirection _draftDirection(BuildContext context, String? draft) {
  final firstLetter = _draftLetter.firstMatch(draft ?? '')?.group(0);
  if (firstLetter == null) return Directionality.of(context);
  return _rightToLeftLetter.hasMatch(firstLetter)
      ? TextDirection.rtl
      : TextDirection.ltr;
}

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
    this.lifecycle,
    this.insights,
    this.deadlines,
    this.deadlineIdentity,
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

  /// Separate lifecycle authority for clean saved task drafts.
  final WorkLifecycleRepository? lifecycle;

  /// Exact-target estimate and effort query.
  final WorkInsightsRepository? insights;

  /// Optional schedule contract; new/unsaved targets do not expose its actions.
  final ScheduleRepository? schedules;

  /// Optional independent deadline commands, injected by production routing.
  final DeadlineRepository? deadlines;

  /// Profile scope for the separately saved deadline controls.
  final CurrentUserProvider? deadlineIdentity;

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
        appBar: AppBar(
          title: Text(
            taskId == null
                ? _editorText(context, 'New task', 'کار جدید')
                : _editorText(context, 'Edit task', 'ویرایش کار'),
          ),
        ),
        body: switch (state) {
          TaskFormLoaded draft => _editor(context, draft),
          TaskFormError e => Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _editorText(
                  context,
                  e.message,
                  'بارگیری کار ممکن نیست. کار را دوباره باز کنید.',
                ),
              ),
            ),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    ),
  );

  /// Reserves actual layout space for Save. Scroll-to-reveal uses the same
  /// bounded viewport the user sees, even with a short window or open keyboard.
  Widget _editor(BuildContext context, TaskFormLoaded draft) {
    final theme = Theme.of(context);
    final form = context.read<TaskFormCubit>();
    final active = draft.subtasks.where((child) => !child.archived).toList();
    final archived = draft.subtasks.length - active.length;
    final completed = active.where((child) => child.status.isCompleted).length;
    final format = MaterialLocalizations.of(context).formatDecimal;
    return SafeArea(
      top: false,
      child: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1188),
                child: ListView(
                  key: const PageStorageKey('task-editor-scroll'),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _overview(context, draft),
                    const SizedBox(height: 24),
                    Semantics(
                      header: true,
                      child: Text(
                        _editorText(context, 'Subtasks', 'زیرکارها'),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (active.isNotEmpty) ...[
                      Text(
                        _editorText(
                          context,
                          '${format(completed)} of ${format(active.length)} complete',
                          '${format(completed)} از ${format(active.length)} زیرکار تکمیل شده',
                        ),
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: completed / active.length,
                        semanticsLabel: _editorText(
                          context,
                          'Subtask completion',
                          'تکمیل زیرکارها',
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (active.isEmpty)
                      EditorSection(
                        child: Text(
                          _editorText(
                            context,
                            'No active subtasks.',
                            'زیرکار فعالی وجود ندارد.',
                          ),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    for (var index = 0; index < draft.subtasks.length; index++)
                      if (!draft.subtasks[index].archived)
                        _responsiveSubtask(draft, index),
                    if (archived > 0)
                      // A radio panel keeps disclosure state out of the parent
                      // scroll storage used by nested editors.
                      ExpansionPanelList.radio(
                        children: [
                          ExpansionPanelRadio(
                            value: 'archived-subtasks',
                            canTapOnHeader: true,
                            headerBuilder: (context, _) => ListTile(
                              title: Text(
                                _editorText(
                                  context,
                                  'Archived subtasks (${format(archived)})',
                                  'زیرکارهای بایگانی‌شده (${format(archived)})',
                                ),
                              ),
                            ),
                            body: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (
                                  var index = 0;
                                  index < draft.subtasks.length;
                                  index++
                                )
                                  if (draft.subtasks[index].archived)
                                    _responsiveSubtask(draft, index),
                              ],
                            ),
                          ),
                        ],
                      ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: draft.isSaving ? null : form.addSubtask,
                        icon: const Icon(Icons.add),
                        label: Text(
                          _editorText(context, 'Add subtask', 'افزودن زیرکار'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              border: Border(
                top: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
            ),
            child: Center(
              heightFactor: 1,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1188),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (draft.error case final error?)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _editorText(context, error, _persianSaveError(error)),
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.icon(
                        onPressed: draft.isSaving ? null : form.saveTask,
                        icon: const Icon(Icons.check),
                        label: Text(
                          draft.isSaving
                              ? _editorText(context, 'Saving…', 'در حال ذخیره…')
                              : _editorText(context, 'Save task', 'ذخیرهٔ کار'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Places task details and tools beside organization and schedules when
  /// space allows. Resizing changes widths without moving fields to new parents.
  /// New tasks start at the title. Simple creation collapses organization
  /// choices while the workflow retains the draft and its assignments. Saved
  /// task planning starts open in the wide or Advanced editor.
  Widget _overview(BuildContext context, TaskFormLoaded draft) {
    final theme = Theme.of(context);
    final task = draft.task;
    final target = WorkTarget.task(task.id);
    final canExecute =
        !task.archived && task.taskStatus != TaskStatus.cancelled;
    final form = context.read<TaskFormCubit>();
    final saved = !task.isNew;
    final advanced =
        DisplayModeScope.watch(context)?.mode == DisplayMode.advanced;
    final status = _EditorStatus(
      status: task.taskStatus,
      archived: task.archived,
      priority: advanced && saved
          ? _editorText(
              context,
              task.priority.name,
              task.priority.nameInPersian,
            )
          : null,
    );
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 16.0;
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        // Match the dashboard's 780 dp entry point after the editor insets.
        final wide = box.maxWidth >= 748 * scale;
        final mainWidth = wide ? (box.maxWidth - gap) * .56 : box.maxWidth;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            SizedBox(
              width: mainWidth,
              child: EditorSection(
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
                            saved
                                ? _editorText(
                                    context,
                                    'Task details',
                                    'جزئیات کار',
                                  )
                                : _editorText(
                                    context,
                                    'Essentials',
                                    'اطلاعات اصلی',
                                  ),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (saved) status,
                      ],
                    ),
                    if (saved &&
                        !task.archived &&
                        (task.taskStatus.isCompleted ||
                            task.taskStatus.canComplete))
                      _CompletionDraftAction(
                        key: const ValueKey('task-completion-draft'),
                        status: task.taskStatus,
                        enabled: !draft.isSaving,
                        onPressed: form.toggleTaskCompletion,
                      ),
                    if (saved)
                      Text(
                        _editorText(
                          context,
                          'Completion changes only the selected status. Timers, schedules and goals are unchanged.',
                          'تکمیل فقط وضعیت انتخاب‌شده را تغییر می‌دهد؛ زمان‌سنج‌ها، برنامه‌ها و هدف‌ها بدون تغییر می‌مانند.',
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const ValueKey('task-title'),
                      initialValue: task.title,
                      autofocus: !saved,
                      forceErrorText: _titleError(
                        context,
                        draft,
                        task.isTitleValid,
                      ),
                      enabled: !draft.isSaving,
                      textInputAction: TextInputAction.next,
                      textDirection: _draftDirection(context, task.title),
                      decoration: InputDecoration(
                        labelText: _editorText(context, 'Title', 'عنوان'),
                      ),
                      onChanged: form.updateTitle,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: task.description,
                      enabled: !draft.isSaving,
                      textDirection: _draftDirection(context, task.description),
                      minLines: 2,
                      maxLines: 5,
                      decoration: InputDecoration(
                        labelText: _editorText(
                          context,
                          'Description',
                          'توضیحات',
                        ),
                      ),
                      onChanged: form.updateDescription,
                    ),
                    if (advanced) ...[
                      const SizedBox(height: 12),
                      _priority(
                        context,
                        task.priority,
                        !draft.isSaving,
                        form.updatePriority,
                      ),
                    ],
                    if (saved) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        children: [
                          if (openGoals != null)
                            TextButton.icon(
                              onPressed: draft.isSaving
                                  ? null
                                  : () => openGoals!(target),
                              icon: const Icon(Icons.flag_outlined),
                              label: Text(
                                _editorText(
                                  context,
                                  'Task goals',
                                  'هدف‌های کار',
                                ),
                              ),
                            ),
                          if (openHistory != null)
                            TextButton.icon(
                              onPressed: draft.isSaving
                                  ? null
                                  : () => openHistory!(target),
                              icon: const Icon(Icons.history),
                              label: Text(
                                _editorText(
                                  context,
                                  'Task time history',
                                  'تاریخچهٔ زمان کار',
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (lifecycle case final commands? when timer != null)
                        WorkLifecycleMenu(
                          repository: commands,
                          timer: timer!,
                          target: target,
                          owner: task.userId,
                          title: task.title,
                          status: task.taskStatus,
                          archived: task.archived,
                          labeled: true,
                          enabled: form.canReviewLifecycle,
                          current: () => form.canReviewLifecycle,
                          onChanged: () => form.load(task.id),
                        ),
                      if (timer != null && canExecute) ...[
                        const Divider(),
                        TargetTimerControls(
                          timer: timer!,
                          target: target,
                          bilingual: true,
                          openOccurrence: draft.isSaving
                              ? null
                              : openOccurrence,
                          readReference: readReference,
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            SizedBox(
              width: wide ? box.maxWidth - gap - mainWidth : box.maxWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (saved && _hasPlanningTools) ...[
                    EditorSection(
                      child: _planning(
                        context,
                        target: target,
                        owner: task.userId,
                        expanded: wide || advanced,
                        canEdit: !draft.isSaving && !task.archived,
                        canSchedule: !draft.isSaving && canExecute,
                      ),
                    ),
                    const SizedBox(height: gap),
                  ],
                  if (saved || advanced)
                    EditorSection(
                      child: TaskAssignments(
                        key: const ValueKey('task-assignments'),
                        task: task,
                        enabled: !draft.isSaving,
                      ),
                    )
                  else
                    EditorSection(
                      child: ExpansionTile(
                        key: const PageStorageKey('new-task-organization'),
                        tilePadding: EdgeInsets.zero,
                        maintainState: true,
                        leading: const Icon(Icons.folder_outlined),
                        title: Text(
                          _editorText(
                            context,
                            'Organize task',
                            'سازمان‌دهی کار',
                          ),
                        ),
                        children: [
                          TaskAssignments(
                            key: const ValueKey('task-assignments'),
                            task: task,
                            enabled: !draft.isSaving,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// Uses real available width for a child's initial disclosure, independently
  /// of the viewport dimensions reported by the host.
  Widget _responsiveSubtask(TaskFormLoaded draft, int index) => LayoutBuilder(
    key: ValueKey(draft.subtasks[index].id),
    builder: (context, box) => _subtaskCard(
      context,
      draft,
      index,
      wide:
          box.maxWidth >=
          ZamaanDesign.splitWidth * MediaQuery.textScalerOf(context).scale(1),
    ),
  );

  /// Keeps each child's title, status and actions in one keyed card. Schedule
  /// navigation uses the saved child identity and leaves the parent draft open.
  /// Archived cards show their retained records and allow explicit restoration.
  /// Planning tools have independent disclosure and retain exact child scope.
  Widget _subtaskCard(
    BuildContext context,
    TaskFormLoaded draft,
    int index, {
    required bool wide,
  }) {
    final child = draft.subtasks[index];
    final recordedMinutes = child.totalSpentTime?.inMinutes ?? 0;
    final minutes = MaterialLocalizations.of(context)
        .formatDecimal(recordedMinutes);
    final target = WorkTarget.subtask(child.id);
    final form = context.read<TaskFormCubit>();
    final theme = Theme.of(context);
    final canOpen = !draft.isSaving && !child.isNew;
    final canEdit = !draft.isSaving && !child.archived;
    final advanced =
        DisplayModeScope.watch(context)?.mode == DisplayMode.advanced;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: EditorSection(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.subdirectory_arrow_right,
                  color: theme.colorScheme.secondary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    child.isNew
                        ? _editorText(context, 'New subtask', 'زیرکار جدید')
                        : _editorText(context, 'Subtask', 'زیرکار'),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  key: ValueKey(('remove-subtask', child.id)),
                  tooltip: _editorText(context, 'Remove subtask', 'حذف زیرکار'),
                  onPressed: !canEdit
                      ? null
                      : () => child.isNew
                            ? form.removeConfirmedSubtask(child)
                            : _confirmSubtaskRemoval(context, child),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            ),
            TextFormField(
              key: ValueKey(('subtask-title', child.id)),
              initialValue: child.title,
              forceErrorText: _titleError(
                context,
                draft,
                form.isSubtaskTitleValidForSave(child),
              ),
              enabled: canEdit,
              textDirection: _draftDirection(context, child.title),
              textInputAction: advanced
                  ? TextInputAction.next
                  : TextInputAction.done,
              decoration: InputDecoration(
                labelText: _editorText(
                  context,
                  'Subtask title',
                  'عنوان زیرکار',
                ),
              ),
              onChanged: (value) => form.updateSubtask(index, value),
            ),
            if (advanced) ...[
              const SizedBox(height: 8),
              TextFormField(
                key: ValueKey(('subtask-description', child.id)),
                initialValue: child.description,
                enabled: canEdit,
                textDirection: _draftDirection(context, child.description),
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: _editorText(
                    context,
                    'Subtask notes',
                    'یادداشت زیرکار',
                  ),
                ),
                onChanged: (value) =>
                    form.updateSubtaskDescription(index, value),
              ),
              const SizedBox(height: 8),
              _priority(
                context,
                child.priority,
                canEdit,
                (value) => form.updateSubtaskPriority(index, value),
              ),
            ],
            if (recordedMinutes > 0)
              Text(
                _editorText(
                  context,
                  'Recorded time: $minutes min',
                  'زمان ثبت‌شده: $minutes دقیقه',
                ),
              ),
            if (!child.isNew) ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _EditorStatus(
                  status: child.status,
                  archived: child.archived,
                  priority: advanced
                      ? _editorText(
                          context,
                          child.priority.name,
                          child.priority.nameInPersian,
                        )
                      : null,
                ),
              ),
              if (!child.archived &&
                  (child.status.isCompleted || child.status.canComplete))
                _CompletionDraftAction(
                  key: ValueKey('subtask-completion-${child.id}'),
                  status: child.status,
                  enabled: canOpen,
                  onPressed: () => form.toggleSubtaskCompletion(index),
                ),
              Wrap(
                spacing: 4,
                children: [
                  if (lifecycle case final commands? when timer != null)
                    WorkLifecycleMenu(
                      repository: commands,
                      timer: timer!,
                      target: target,
                      owner: child.userId,
                      title: child.title,
                      status: child.status,
                      archived: child.archived,
                      labeled: true,
                      enabled: form.canReviewLifecycle,
                      current: () => form.canReviewLifecycle,
                      onChanged: () => form.load(child.taskId),
                    ),
                  if (timer != null &&
                      !child.archived &&
                      child.status != TaskStatus.cancelled)
                    Tooltip(
                      message: _editorText(
                        context,
                        'Subtask timer',
                        'زمان‌سنج زیرکار',
                      ),
                      child: TextButton.icon(
                        onPressed: canOpen
                            ? () => _openSubtaskTimer(context, child, target)
                            : null,
                        icon: const Icon(Icons.timer_outlined),
                        label: Text(_editorText(context, 'Timer', 'زمان‌سنج')),
                      ),
                    ),
                  if (openHistory != null)
                    Tooltip(
                      message: _editorText(
                        context,
                        'Subtask time history',
                        'تاریخچهٔ زمان زیرکار',
                      ),
                      child: TextButton.icon(
                        onPressed: canOpen ? () => openHistory!(target) : null,
                        icon: const Icon(Icons.history),
                        label: Text(
                          _editorText(context, 'Time history', 'تاریخچهٔ زمان'),
                        ),
                      ),
                    ),
                  if (openGoals != null)
                    Tooltip(
                      message: _editorText(
                        context,
                        'Subtask goals',
                        'هدف‌های زیرکار',
                      ),
                      child: TextButton.icon(
                        onPressed: canOpen ? () => openGoals!(target) : null,
                        icon: const Icon(Icons.flag_outlined),
                        label: Text(_editorText(context, 'Goals', 'هدف‌ها')),
                      ),
                    ),
                ],
              ),
              if (_hasPlanningTools)
                _planning(
                  context,
                  target: target,
                  owner: child.userId,
                  expanded: advanced || wide,
                  canEdit: canOpen && !child.archived,
                  canSchedule:
                      canOpen &&
                      !child.archived &&
                      child.status != TaskStatus.cancelled,
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// Whether this host supplies any independently persisted planning tools.
  bool get _hasPlanningTools =>
      (deadlines != null && deadlineIdentity != null) ||
      schedules != null ||
      insights != null;

  /// Groups the already checked deadline, schedule/reminder and effort
  /// workflows under the exact saved target. Maintaining state preserves
  /// inline form input when the disclosure is collapsed.
  Widget _planning(
    BuildContext context, {
    required WorkTarget target,
    required String owner,
    required bool expanded,
    required bool canEdit,
    required bool canSchedule,
  }) {
    final subtask = target.kind == WorkTargetKind.subtask;
    return ExpansionTile(
      key: PageStorageKey(('work-planning', target)),
      tilePadding: EdgeInsets.zero,
      maintainState: true,
      initiallyExpanded: expanded,
      leading: const Icon(Icons.event_note_outlined),
      title: Text(
        subtask
            ? _editorText(context, 'Subtask planning', 'برنامه‌ریزی زیرکار')
            : _editorText(context, 'Task planning', 'برنامه‌ریزی کار'),
      ),
      subtitle: Text(
        _editorText(
          context,
          'Schedules, reminders, deadline and effort',
          'زمان‌بندی، یادآورها، مهلت و تلاش',
        ),
      ),
      children: [
        if (schedules case final repository?)
          ScheduleSection(
            key: ValueKey('schedule-${target.kind.name}-${target.id}'),
            target: target,
            repository: repository,
            enabled: canSchedule,
          ),
        if (deadlines != null && deadlineIdentity != null)
          DeadlineSection(
            key: ValueKey(('deadline', target)),
            target: target,
            repository: deadlines!,
            identity: deadlineIdentity!,
            enabled: canEdit,
          ),
        if (insights case final repository?)
          WorkEffortPanel(
            key: ValueKey(target),
            repository: repository,
            owner: owner,
            target: target,
            editable: canEdit,
          ),
      ],
    );
  }

  /// Edits priority on the current draft. Simple mode can hide the control
  /// while the task or subtask retains its selected value.
  Widget _priority(
    BuildContext context,
    Priority priority,
    bool enabled,
    ValueChanged<Priority> update,
  ) => InputDecorator(
    decoration: InputDecoration(
      labelText: _editorText(context, 'Priority', 'اولویت'),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<Priority>(
        isDense: true,
        isExpanded: true,
        value: priority,
        items: [
          for (final item in Priority.values)
            DropdownMenuItem(
              value: item,
              child: Text(_editorText(context, item.name, item.nameInPersian)),
            ),
        ],
        onChanged: enabled
            ? (value) {
                if (value != null) update(value);
              }
            : null,
      ),
    ),
  );

  /// Confirms removal of the exact saved child. The modal hides its title if
  /// the draft loses ownership. Checked Save applies storage restrictions.
  Future<void> _confirmSubtaskRemoval(
    BuildContext context,
    SubtaskEntity child,
  ) async {
    final form = context.read<TaskFormCubit>();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => BlocBuilder<TaskFormCubit, TaskFormState>(
        bloc: form,
        builder: (context, state) {
          final current =
              state is TaskFormLoaded &&
              !state.isSaving &&
              state.subtasks.any((item) => identical(item, child));
          return AlertDialog(
            scrollable: true,
            title: Text(
              _editorText(context, 'Remove subtask?', 'زیرکار حذف شود؟'),
            ),
            content: Text(
              current
                  ? _editorText(
                      context,
                      'Remove “${child.title}” when you save? Linked records can prevent removal.',
                      '«${child.title}» هنگام ذخیره حذف شود؟ سوابق مرتبط ممکن است مانع حذف شوند.',
                    )
                  : _editorText(
                      context,
                      'This subtask is unavailable.',
                      'این زیرکار در دسترس نیست.',
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(_editorText(context, 'Close', 'بستن')),
              ),
              if (current)
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(_editorText(context, 'Remove', 'حذف')),
                ),
            ],
          );
        },
      ),
    );
    if (accepted == true && context.mounted) form.removeConfirmedSubtask(child);
  }

  /// Opens the existing timer controls for one saved child without saving
  /// the parent form or creating a second timer workflow.
  Future<void> _openSubtaskTimer(
    BuildContext context,
    SubtaskEntity child,
    WorkTarget target,
  ) {
    final form = context.read<TaskFormCubit>();
    return showDialog<void>(
      context: context,
      builder: (_) => BlocBuilder<TaskFormCubit, TaskFormState>(
        bloc: form,
        builder: (dialog, state) {
          final current =
              state is TaskFormLoaded &&
              state.subtasks.any(
                (item) => item.id == child.id && item.userId == child.userId,
              );
          return AlertDialog(
            title: Text(
              current
                  ? child.title
                  : _editorText(
                      dialog,
                      'Subtask unavailable',
                      'زیرکار در دسترس نیست',
                    ),
            ),
            scrollable: true,
            content: current
                ? TargetTimerControls(
                    timer: timer!,
                    target: target,
                    bilingual: true,
                    openOccurrence: openOccurrence,
                    readReference: readReference,
                  )
                : null,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(_editorText(dialog, 'Close', 'بستن')),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Selects editor copy using locale independently of direction or theme.
String _editorText(BuildContext context, String english, String persian) =>
    Localizations.maybeLocaleOf(context)?.languageCode == 'fa'
    ? persian
    : english;

/// Keeps recovery guidance visible in Persian while the draft remains open.
String _persianSaveError(String error) => switch (error) {
  'A removed subtask still has a schedule, goal, or time history. Reopen the task to keep it.' => 'زیرکار حذف‌شده برنامه، هدف یا تاریخچهٔ زمان دارد. برای حفظ آن کار را دوباره باز کنید.',
  invalidWorkTitleMessage =>
    'برای کار و هر زیرکار عنوانی بین ۱ تا ۱۰۰ نویسه وارد کنید.',
  'Task or subtasks changed. Reopen the task before saving.' =>
    'کار یا زیرکارها تغییر کرده‌اند. کار را دوباره باز کنید.',
  _ =>
    'ذخیره انجام نشد. ورودی‌ها و سوابق مرتبط را بررسی کنید و دوباره تلاش کنید.',
};

/// Marks only invalid titles after the workflow rejects a save.
String? _titleError(BuildContext context, TaskFormLoaded draft, bool valid) =>
    !valid && draft.error == invalidWorkTitleMessage
    ? _editorText(context, 'Use 1–100 characters.', '۱ تا ۱۰۰ نویسه وارد کنید.')
    : null;

/// Explicit, bilingual draft completion action. Save is the only persistence
/// boundary, and this action never stops timers or changes schedules or goals.
final class _CompletionDraftAction extends StatelessWidget {
  /// Shows the opposite lifecycle action for this exact task or child draft.
  const _CompletionDraftAction({
    super.key,
    required this.status,
    required this.enabled,
    required this.onPressed,
  });

  /// Current draft state (not necessarily committed yet).
  final TaskStatus status;

  /// Disabled while the shared editor is saving.
  final bool enabled;

  /// Updates only the selected draft through its owning Cubit.
  final VoidCallback onPressed;

  /// Makes the Save boundary explicit without adding a separate mutation.
  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: TextButton.icon(
      onPressed: enabled ? onPressed : null,
      icon: Icon(status.isCompleted ? Icons.undo : Icons.task_alt),
      label: Text(
        status.isCompleted
            ? _editorText(
                context,
                'Reopen (save to apply)',
                'بازگشایی (با ذخیره اعمال می‌شود)',
              )
            : _editorText(
                context,
                'Complete (save to apply)',
                'تکمیل (با ذخیره اعمال می‌شود)',
              ),
      ),
    ),
  );
}

/// Read-only status marker for a task or one of its child records.
class _EditorStatus extends StatelessWidget {
  /// [status] reflects the current workflow record. [priority] is optional
  /// Advanced-mode context and never changes completion.
  const _EditorStatus({
    required this.status,
    required this.archived,
    this.priority,
  });

  /// Stored lifecycle state.
  final TaskStatus status;

  /// Archive membership is independent of the retained execution status.
  final bool archived;

  /// Optional localized priority label.
  final String? priority;

  /// Pairs completion state with a visible label and archive membership.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final complete = status.isCompleted;
    final english = switch (status) {
      TaskStatus.inProgress => 'In progress',
      TaskStatus.doneLate => 'Done late',
      _ => status.name,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(
              complete ? Icons.task_alt : Icons.circle_outlined,
              size: 16,
              color: theme.colorScheme.secondary,
            ),
            Text(
              [
                _editorText(context, english, status.nameInPersian),
                if (archived) _editorText(context, 'Archived', 'بایگانی‌شده'),
                ?priority,
              ].join(' · '),
              style: theme.textTheme.labelMedium,
            ),
          ],
        ),
      ),
    );
  }
}
