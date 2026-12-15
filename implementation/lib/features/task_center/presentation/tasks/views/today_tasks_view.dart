// Dashboard for the existing Tasks branch. Reads committed summaries and
// delegates every edit, occurrence action and timer command to its owner.
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zamaan/features/task_center/domain/entities/deadline.dart';
import 'package:zamaan/features/task_center/domain/repositories/deadline_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_editor.dart';
import 'package:zamaan/shared/domain/enums/task_status.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/home/widgets/settings_action_scope.dart';
import 'package:zamaan/shared/presentation/home/widgets/task_creation_scope.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

import '../../activity/occurrence_activity_label.dart';
import '../../activity/occurrence_activity_picker.dart';
import '../../calendar/calendar_cubit.dart';
import '../bloc/timer_cubit.dart';
import 'dashboard_agenda.dart';
import 'timer_controls.dart';
import 'deadline_section.dart';

/// Presents the task workspace, its schedule preview and retained timers.
class TasksView extends StatefulWidget {
  /// [tasks] and [timer] belong to the route's captured workspace.
  /// [createCalendar] supplies the preview's bounded calendar worker.
  /// [openOccurrence] and [readReference] retain the existing activity routes.
  const TasksView({
    required this.tasks,
    required this.timer,
    super.key,
    this.createCalendar,
    this.deadlines,
    this.openOccurrence,
    this.readReference,
  });

  /// Committed task stream from the originating workspace.
  final TaskEditor tasks;

  /// Composition-owned timer shared with target and history views.
  final TimerCubit timer;

  /// Optional agenda factory for hosts with calendar services.
  final CalendarCubit Function()? createCalendar;

  /// Optional committed deadline authority for one shared list subscription.
  final DeadlineRepository? deadlines;

  /// Opens the activity picker constrained to the exact saved task.
  final OpenOccurrenceActivity? openOccurrence;

  /// Resolves linked retained timer labels through the shared activity reader.
  final OccurrenceReferenceReader? readReference;

  /// Keeps the task subscription stable through rebuilds and display changes.
  @override
  State<TasksView> createState() => _TasksViewState();
}

/// Owns the dashboard's stream binding. The views share one scroll viewport
/// so text scale and mobile stacking never trap the task list behind a panel.
class _TasksViewState extends State<TasksView> {
  /// Stream bound once to the workspace that constructed this branch.
  late final Stream<List<TaskEntity>> _tasks = widget.tasks.watchTasks();

  /// One selected-owner query, retained across rebuilds (not one per task).
  late final Stream<Map<WorkTarget, DeadlineValue>>? _deadlines = widget
      .deadlines
      ?.watchSelected();

  /// Presentation-only tick updates overdue labels when the dashboard is mounted.
  Timer? _deadlineRefresh;

  /// Starts a low-frequency clock only for hosts with deadline services.
  @override
  void initState() {
    super.initState();
    if (widget.deadlines != null) {
      _deadlineRefresh = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  /// Releases the presentation clock; StreamBuilder owns its subscription.
  @override
  void dispose() {
    _deadlineRefresh?.cancel();
    super.dispose();
  }

  /// Renders the dashboard using the current theme, locale and display mode.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final advanced =
        DisplayModeScope.watch(context)?.mode == DisplayMode.advanced;
    // The indexed router retains branch state. Only the visible dashboard
    // starts schedule materialization; returning creates a fresh preview.
    final createCalendar = TickerMode.valuesOf(context).enabled
        ? widget.createCalendar
        : null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        toolbarHeight:
            kToolbarHeight + MediaQuery.textScalerOf(context).scale(18),
        title: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1220),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    dashboardText(context, 'Dashboard', 'داشبورد'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!SettingsActionScope.shellOwns(context))
                  IconButton(
                    key: const ValueKey('dashboard-settings'),
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: dashboardText(context, 'Settings', 'تنظیمات'),
                    onPressed: () => context.push(RoutePaths.settings),
                  ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1220),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final viewport = constraints.maxWidth;
                final inset = viewport < 600 ? 16.0 : 24.0;
                final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                final split = viewport >= 780 * scale.clamp(1.0, 1.5);
                return StreamBuilder<List<TaskEntity>>(
                  stream: _tasks,
                  builder: (context, snapshot) =>
                      BlocBuilder<TimerCubit, TimerState>(
                        bloc: widget.timer,
                        builder: (context, timer) {
                          final tasks = snapshot.hasError
                              ? null
                              : snapshot.data;
                          final taskList = _taskList(
                            context,
                            snapshot,
                            timer,
                            advanced,
                          );
                          final secondary = Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (createCalendar != null)
                                DashboardAgenda(createCalendar: createCalendar),
                              if (split || !_timerIdle(timer)) ...[
                                if (createCalendar != null)
                                  const SizedBox(height: 16),
                                _timePanel(context, timer),
                              ],
                            ],
                          );
                          return CustomScrollView(
                            key: const PageStorageKey('tasks-dashboard-scroll'),
                            slivers: [
                              SliverPadding(
                                padding: EdgeInsets.fromLTRB(
                                  inset,
                                  4,
                                  inset,
                                  24,
                                ),
                                sliver: SliverToBoxAdapter(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _dashboardActions(context),
                                      if (tasks != null) ...[
                                        const SizedBox(height: 16),
                                        _summary(
                                          context,
                                          tasks,
                                          viewport - 2 * inset >= 330 * scale,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              if (split)
                                SliverPadding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: inset,
                                  ),
                                  sliver: SliverCrossAxisGroup(
                                    slivers: [
                                      SliverCrossAxisExpanded(
                                        flex: 3,
                                        sliver: taskList,
                                      ),
                                      SliverCrossAxisExpanded(
                                        flex: 2,
                                        sliver: SliverPadding(
                                          padding:
                                              const EdgeInsetsDirectional.only(
                                                start: 20,
                                              ),
                                          sliver: SliverToBoxAdapter(
                                            child: secondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else ...[
                                // On phones, keep the bounded plan visible before
                                // the potentially long task list.
                                SliverPadding(
                                  padding: EdgeInsets.fromLTRB(
                                    inset,
                                    0,
                                    inset,
                                    20,
                                  ),
                                  sliver: SliverToBoxAdapter(child: secondary),
                                ),
                                SliverPadding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: inset,
                                  ),
                                  sliver: taskList,
                                ),
                              ],
                              const SliverToBoxAdapter(
                                child: SizedBox(height: 28),
                              ),
                            ],
                          );
                        },
                      ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Opens existing routes. Creation is shown only when the shell does not
  /// already own that action; the history shortcut remains available.
  Widget _dashboardActions(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      if (!TaskCreationScope.shellOwns(context))
        FloatingActionButton.extended(
          key: const ValueKey('dashboard-new-task'),
          heroTag: null,
          elevation: 0,
          focusElevation: 0,
          hoverElevation: 0,
          highlightElevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Theme.of(context).colorScheme.onPrimary,
          onPressed: () => context.push(RoutePaths.taskForm),
          icon: const Icon(Icons.add),
          label: Text(dashboardText(context, 'New task', 'کار جدید')),
        ),
      OutlinedButton.icon(
        onPressed: () => context.go(RoutePaths.history),
        icon: const Icon(Icons.history, size: 20),
        label: Text(dashboardText(context, 'Time history', 'تاریخچهٔ زمان')),
      ),
    ],
  );

  /// Summarizes one committed task snapshot. Completion uses explicit status;
  /// logged time is the saved task total and excludes the live timer counter.
  Widget _summary(
    BuildContext context,
    List<TaskEntity> tasks,
    bool horizontal,
  ) {
    final local = MaterialLocalizations.of(context);
    final visible = tasks.where((task) => !task.archived).toList();
    final open = visible.where((task) => task.isActive).length;
    final completed = visible
        .where((task) => task.taskStatus.isCompleted)
        .length;
    final logged = tasks.fold(
      Duration.zero,
      (total, task) => total + task.totalSpentTime,
    );
    final metrics = [
      _DashboardMetric(
        icon: Icons.checklist_rounded,
        label: dashboardText(context, 'Open tasks', 'کارهای باز'),
        value: local.formatDecimal(open),
      ),
      _DashboardMetric(
        icon: Icons.task_alt_rounded,
        label: dashboardText(context, 'Completed', 'انجام‌شده'),
        value: local.formatDecimal(completed),
        progress: visible.isEmpty ? 0 : completed / visible.length,
        progressLabel: dashboardText(
          context,
          '${local.formatDecimal(completed)} of ${local.formatDecimal(visible.length)} tasks',
          '${local.formatDecimal(completed)} از ${local.formatDecimal(visible.length)} کار',
        ),
      ),
      _DashboardMetric(
        icon: Icons.timelapse_rounded,
        label: dashboardText(
          context,
          'Task time logged',
          'زمان ثبت‌شدهٔ کارها',
        ),
        value: _duration(context, logged),
      ),
    ];
    // One column at high text scale leaves room for complete translated labels.
    return horizontal
        ? IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < metrics.length; index++) ...[
                  if (index > 0) const SizedBox(width: 8),
                  Expanded(child: metrics[index]),
                ],
              ],
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < metrics.length; index++) ...[
                if (index > 0) const SizedBox(height: 8),
                metrics[index],
              ],
            ],
          );
  }

  /// Uses localized digits and units for accumulated task time.
  String _duration(BuildContext context, Duration duration) {
    final local = MaterialLocalizations.of(context);
    final hours = local.formatDecimal(duration.inHours);
    final minutes = local.formatDecimal(duration.inMinutes.remainder(60));
    return dashboardText(
      context,
      '${hours}h ${minutes}m',
      '$hours س $minutes د',
    );
  }

  /// Preserves all committed tasks and their editor routes in repository order.
  /// The single sliver stays lazy even when the desktop preview is present.
  Widget _taskList(
    BuildContext context,
    AsyncSnapshot<List<TaskEntity>> snapshot,
    TimerState timer,
    bool advanced,
  ) => StreamBuilder<Map<WorkTarget, DeadlineValue>>(
    stream: _deadlines,
    builder: (context, deadlines) => _taskListWithDeadlines(
      context,
      snapshot,
      timer,
      advanced,
      deadlines.hasError ? const {} : deadlines.data ?? const {},
      deadlines.hasError,
    ),
  );

  /// Uses the single committed deadline snapshot, reporting a failed load
  /// rather than interpreting it as evidence that no deadlines exist.
  Widget _taskListWithDeadlines(
    BuildContext context,
    AsyncSnapshot<List<TaskEntity>> snapshot,
    TimerState timer,
    bool advanced,
    Map<WorkTarget, DeadlineValue> deadlines,
    bool deadlineError,
  ) {
    final tasks = snapshot.data;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(
              header: true,
              child: Text(
                dashboardText(context, 'All tasks', 'همهٔ کارها'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
        ),
        if (deadlineError)
          SliverToBoxAdapter(
            child: Text(
              deadlineText(
                context,
                'Deadline information unavailable.',
                'اطلاعات مهلت در دسترس نیست.',
              ),
            ),
          ),
        if (snapshot.hasError || tasks == null || tasks.isEmpty)
          SliverToBoxAdapter(
            child: EditorSection(
              child: snapshot.hasError
                  ? Text(
                      dashboardText(
                        context,
                        'Unable to load local tasks.',
                        'بارگیری کارهای محلی ممکن نیست.',
                      ),
                    )
                  : tasks == null
                  ? const LinearProgressIndicator()
                  : Text(
                      dashboardText(
                        context,
                        'No tasks yet. Add your first task.',
                        'هنوز کاری ثبت نشده است. نخستین کار را اضافه کنید.',
                      ),
                    ),
            ),
          )
        else
          SliverList.builder(
            itemCount: tasks.length,
            itemBuilder: (context, index) => _taskRow(
              context,
              tasks[index],
              timer,
              advanced,
              deadlines[WorkTarget.task(tasks[index].id)],
            ),
          ),
      ],
    );
  }

  /// Keeps ordinary controls task-only. Linked sessions remain accessible in
  /// the retained timer overview and through the existing occurrence picker.
  /// The status badge remains informational while the row opens the task editor.
  Widget _taskRow(
    BuildContext context,
    TaskEntity task,
    TimerState timer,
    bool advanced,
    DeadlineValue? deadline,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final target = WorkTarget.task(task.id);
    final matches = timer.timers.where(
      (snapshot) =>
          snapshot.session.target == target &&
          snapshot.session.occurrenceId == null,
    );
    final current =
        matches
            .where(
              (snapshot) => snapshot.session.state == TimerSessionState.running,
            )
            .firstOrNull ??
        matches.firstOrNull;
    final active = current?.session.state == TimerSessionState.running;
    final completed = task.taskStatus.isCompleted;
    final status = switch (task.taskStatus) {
      TaskStatus.inProgress => 'In progress',
      TaskStatus.doneLate => 'Done late',
      _ => task.taskStatus.name,
    };
    final details = [
      if (!active) _duration(context, task.totalSpentTime),
      dashboardText(context, status, task.taskStatus.nameInPersian),
      if (advanced)
        dashboardText(context, task.priority.name, task.priority.nameInPersian),
    ];

    return Padding(
      key: ValueKey(('dashboard-task', task.id)),
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ZamaanDesign.radius),
          side: BorderSide(color: colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final stacked =
                constraints.maxWidth < (current == null ? 290 : 340) * scale;
            final label = InkWell(
              onTap: () => context.push(RoutePaths.taskFormEdit(task.id)),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 6, 12),
                child: Row(
                  children: [
                    Icon(
                      active
                          ? Icons.timer_outlined
                          : completed
                          ? Icons.check_circle_outline
                          : Icons.circle_outlined,
                      color: active || completed
                          ? colors.secondary
                          : colors.onSurfaceVariant,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          if (deadline != null)
                            Text(
                              '${deadlineText(context, 'Deadline', 'مهلت')}: ${deadlineLabel(context, deadline)}${deadline.isOverdueAt(widget.deadlines!.now()) ? ' · ${deadlineText(context, 'Overdue', 'مهلت گذشته')}' : ''}',
                              key: ValueKey(('dashboard-deadline', task.id)),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color:
                                    deadline.isOverdueAt(
                                      widget.deadlines!.now(),
                                    )
                                    ? colors.error
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                          if (active)
                            Text(
                              dashboardText(
                                context,
                                'Timer running',
                                'زمان‌سنج فعال است',
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.secondary,
                              ),
                            ),
                          if (!active || advanced)
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                child: Text(
                                  details.join(' · '),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right, size: 18),
                  ],
                ),
              ),
            );
            final actions = Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (current != null)
                  TimerSessionActions(
                    timer: widget.timer,
                    snapshot: current,
                    bilingual: true,
                  )
                else
                  IconButton(
                    tooltip: dashboardText(
                      context,
                      'Start timer',
                      'شروع زمان‌سنج',
                    ),
                    onPressed: !timer.ready || timer.busy || timer.clockIssue
                        ? null
                        : () => requestTimerStart(
                            context,
                            widget.timer,
                            target,
                            bilingual: true,
                          ),
                    icon: const Icon(Icons.play_arrow_rounded),
                  ),
                if (widget.openOccurrence != null)
                  IconButton(
                    key: ValueKey(('task-occurrence-activity', task.id)),
                    tooltip: dashboardText(
                      context,
                      'Select occurrence activity',
                      'انتخاب فعالیت نوبت',
                    ),
                    onPressed: timer.busy
                        ? null
                        : () => widget.openOccurrence!(context, target),
                    icon: const Icon(Icons.event_available_outlined, size: 20),
                  ),
              ],
            );
            return stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      label,
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: actions,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: label),
                      actions,
                    ],
                  );
          },
        ),
      ),
    );
  }

  /// Mobile can omit the idle panel while retaining any actionable state.
  bool _timerIdle(TimerState timer) =>
      timer.ready &&
      !timer.busy &&
      !timer.clockIssue &&
      timer.error == null &&
      timer.timers.isEmpty;

  /// Embeds the shared saved-session controls with a useful idle state.
  Widget _timePanel(BuildContext context, TimerState timer) => EditorSection(
    title: dashboardText(context, 'Timers', 'زمان‌سنج‌ها'),
    child: _timerIdle(timer)
        ? Text(
            dashboardText(
              context,
              'No active or paused timers.',
              'زمان‌سنج فعال یا متوقف‌شده‌ای وجود ندارد.',
            ),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        : TimerOverview(
            timer: widget.timer,
            readReference: widget.readReference,
            bilingual: true,
          ),
  );
}

/// Compact, themed summary card with an optional saved-completion indicator.
class _DashboardMetric extends StatelessWidget {
  /// Displays [value] with [label] and an identifying [icon].
  /// [progress] and [progressLabel] describe the same completion measure.
  const _DashboardMetric({
    required this.icon,
    required this.label,
    required this.value,
    this.progress,
    this.progressLabel,
  });

  /// Supports recognition of the metric alongside its text label.
  final IconData icon;

  /// Name of the committed measure.
  final String label;

  /// Localized count or duration.
  final String value;

  /// Explicitly completed fraction of the displayed task population.
  final double? progress;

  /// Accessible count behind the fraction.
  final String? progressLabel;

  /// Renders a flat surface using the current light or dark theme.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(ZamaanDesign.radius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 19, color: colors.secondary),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (progress case final fraction?) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: fraction,
                semanticsLabel: progressLabel,
                borderRadius: BorderRadius.circular(4),
                minHeight: 4,
                color: colors.secondary,
                backgroundColor: colors.outlineVariant,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
