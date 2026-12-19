import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/occurrence_goal_attribution.dart';
import '../../domain/entities/task_goal.dart';
import '../../domain/repositories/task_goal_repository.dart';
import '../../domain/repositories/time_tracking_repository.dart';
import '../../domain/repositories/task/work_insights_repository.dart';
import '../goals/quantity_input.dart';
import '../goals/goal_details.dart';
import '../goals/task_goals_cubit.dart';
import '../history/time_history_cubit.dart';
import '../history/views/history_view.dart';
import '../tasks/bloc/timer_cubit.dart';
import '../tasks/views/timer_controls.dart';
import '../tasks/views/work_effort_panel.dart';
import 'occurrence_activity_selection.dart';

/// Translates the stale selection message while retaining its English detail.
String _selectionErrorText(BuildContext context, String error) => goalText(
  context,
  error,
  'رخداد تغییر کرده یا در دسترس نیست. دوباره آن را انتخاب کنید.',
);

/// The selected occurrence is the explicit association for every new command.
/// The application-owned timer and existing repositories remain authoritative.
final class OccurrenceActivityPage extends StatelessWidget {
  /// Injects the route's [selection] and existing application dependencies.
  const OccurrenceActivityPage({
    super.key,
    required this.selection,
    required this.timer,
    required this.time,
    required this.goals,
    required this.occurrenceGoals,
    this.insights,
  });

  /// Parent-route-owned selection, shared by children without transferring ownership.
  final OccurrenceActivitySelection selection;

  /// Composition-owned timer controller; this route never closes it.
  final TimerCubit timer;

  /// Existing persistence authority for manual records and corrections.
  final TimeTrackingRepository time;

  /// Existing goal/unit and quantity history authority.
  final TaskGoalRepository goals;

  /// Existing authoritative historical snapshot contract.
  final OccurrenceGoalRepository occurrenceGoals;

  /// Same audit and historical correction authority as the main History tab.
  final WorkInsightsRepository? insights;

  /// Opens a child surface only while the captured profile remains current.
  void _open(BuildContext context, Widget child) {
    if (!selection.current) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _SelectionGuard(selection: selection, child: child),
      ),
    );
  }

  /// Displays the selected slot with responsive, scrolling activity controls.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: selection,
    builder: (context, _) => _SelectionGuard(
      selection: selection,
      child: Scaffold(
        appBar: AppBar(
          title: Text(goalText(context, 'Occurrence activity', 'فعالیت رخداد')),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    selection.label,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    goalText(
                      context,
                      'Selected occurrence · ${selection.target.kind.name}',
                      selection.target.kind.name == 'task'
                          ? 'رخداد انتخاب‌شده · کار'
                          : 'رخداد انتخاب‌شده · زیرکار',
                    ),
                  ),
                  if (selection.error case final error?)
                    Text(_selectionErrorText(context, error)),
                  if (!selection.allowNew)
                    Text(
                      goalText(
                        context,
                        'New activity is unavailable. Saved history remains accessible.',
                        'فعالیت جدید در دسترس نیست. تاریخچهٔ ذخیره‌شده همچنان قابل مشاهده است.',
                      ),
                    ),
                  const Divider(),
                  Text(
                    goalText(context, 'Timer', 'زمان‌سنج'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  TargetTimerControls(
                    timer: timer,
                    target: selection.target,
                    occurrenceId: selection.occurrence.id,
                    confirmSelection: selection.confirm,
                    selection: selection,
                    canAct: () => selection.current,
                    allowNew: selection.allowNew,
                    bilingual: true,
                  ),
                  if (insights case final repository?)
                    WorkEffortPanel(
                      key: ValueKey(selection.occurrence.id),
                      repository: repository,
                      owner: selection.schedule.ownerId,
                      target: selection.target,
                      occurrence: selection,
                    ),
                  const Divider(),
                  FilledButton.icon(
                    key: const ValueKey('occurrence-time-history'),
                    onPressed: () => _open(
                      context,
                      HistoryView(
                        createCubit: () => TimeHistoryCubit(
                          repository: time,
                          target: selection.target,
                          selection: selection,
                        ),
                        loadTargets: () async => [],
                        insights: insights,
                        historyOwner: selection.schedule.ownerId,
                        timer: timer,
                        readReference: selection.authority.reference,
                      ),
                    ),
                    icon: const Icon(Icons.history),
                    label: Text(
                      goalText(
                        context,
                        'Add time / view time history',
                        'ثبت زمان / مشاهدهٔ تاریخچهٔ زمان',
                      ),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    key: const ValueKey('occurrence-quantity-activity'),
                    onPressed: () => _open(
                      context,
                      BlocProvider(
                        create: (_) => TaskGoalsCubit(
                          repository: goals,
                          target: selection.target,
                        ),
                        child: _OccurrenceGoalActivity(
                          selection: selection,
                          goals: goals,
                          occurrenceGoals: occurrenceGoals,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.add_chart),
                    label: Text(
                      goalText(
                        context,
                        'View goals, reconcile targets & record quantity',
                        'مشاهدهٔ اهداف، تعیین هدف تاریخی و ثبت مقدار',
                      ),
                    ),
                  ),
                  Text(
                    goalText(
                      context,
                      'Actual activity never completes the occurrence automatically.',
                      'فعالیت واقعی هرگز رخداد را به‌طور خودکار تکمیل نمی‌کند.',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Hides the complete old-profile subtree, including its subscriptions, after
/// revocation. Returning to the original profile does not revive this route.
final class _SelectionGuard extends StatelessWidget {
  /// Retains [child] only while [selection] belongs to the active profile.
  const _SelectionGuard({required this.selection, required this.child});

  /// Shared profile-lifecycle guard owned by the parent route.
  final OccurrenceActivitySelection selection;

  /// Scoped activity surface whose resources are disposed on revocation.
  final Widget child;

  /// Replaces rather than overlays old-profile data after a transition.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: selection,
    child: child,
    builder: (context, content) => selection.current
        ? content!
        : Scaffold(
            appBar: AppBar(
              title: Text(
                goalText(
                  context,
                  'Activity unavailable',
                  'فعالیت در دسترس نیست',
                ),
              ),
            ),
            body: Center(
              child: Text(
                goalText(
                  context,
                  'Profile changed. Close this activity route.',
                  'نمایه تغییر کرده است. این صفحهٔ فعالیت را ببندید.',
                ),
              ),
            ),
          ),
  );
}

/// Both goal kinds share the same exact occurrence context.
final class _OccurrenceGoalActivity extends StatelessWidget {
  /// Receives existing repositories; the parent owns TaskGoalsCubit disposal.
  const _OccurrenceGoalActivity({
    required this.selection,
    required this.goals,
    required this.occurrenceGoals,
  });

  /// Explicit activity association.
  final OccurrenceActivitySelection selection;

  /// Source of immutable quantity history.
  final TaskGoalRepository goals;

  /// Source of committed S8 snapshots.
  final OccurrenceGoalRepository occurrenceGoals;

  /// Renders existing occurrence-scoped goals, without creating
  /// a competing target or progress counter.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(goalText(context, 'Occurrence goals', 'اهداف رخداد')),
    ),
    body: BlocBuilder<TaskGoalsCubit, TaskGoalsState>(
      builder: (context, state) {
        final matching = state.goals.where(
          (g) =>
              g.scope == TaskGoalScope.occurrence &&
              g.ownerId == selection.schedule.ownerId &&
              g.target == selection.target,
        );
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(selection.label),
                  Text(
                    goalText(
                      context,
                      'Occurrence ${selection.occurrence.id}',
                      'رخداد ${selection.occurrence.id}',
                    ),
                  ),
                  if (state.loading || state.saving)
                    const LinearProgressIndicator(),
                  if (state.error case final error?)
                    Text(
                      goalErrorText(context, error),
                      key: const ValueKey('goal-error'),
                    ),
                  if (selection.error case final error?)
                    Text(_selectionErrorText(context, error)),
                  TextButton(
                    onPressed: state.saving
                        ? null
                        : context.read<TaskGoalsCubit>().load,
                    child: Text(
                      goalText(
                        context,
                        'Reload goals',
                        'بارگیری دوبارهٔ اهداف',
                      ),
                    ),
                  ),
                  if (!state.loading && matching.isEmpty)
                    Text(
                      goalText(
                        context,
                        'Create per-occurrence goals from the saved task or subtask.',
                        'اهداف هر رخداد را در کار یا زیرکار ذخیره‌شده ایجاد کنید.',
                      ),
                    ),
                  if (!state.loading &&
                      !matching.any((g) => g.value is QuantityGoalTarget))
                    Text(
                      goalText(
                        context,
                        'No existing occurrence quantity goal for this task or subtask.',
                        'برای این کار یا زیرکار هدف مقداری رخداد وجود ندارد.',
                      ),
                    ),
                  for (final goal in matching)
                    Card(
                      key: ValueKey(goal.id),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: _OccurrenceGoalCard(
                          key: ValueKey(goal.id),
                          selection: selection,
                          goal: goal,
                          units: state.units,
                          saving: state.saving || state.loading,
                          goals: goals,
                          occurrenceGoals: occurrenceGoals,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// A committed snapshot paired with an independently read quantity history.
/// The history is not used to compute attainment or progress.
typedef _OccurrenceGoalObservation = ({
  OccurrenceGoalSnapshot snapshot,
  CumulativeQuantityPage history,
});

/// One goal-specific subscription and an optional quantity draft.
final class _OccurrenceGoalCard extends StatefulWidget {
  /// Keys the draft by [goal] identity inside the fixed occurrence route.
  const _OccurrenceGoalCard({
    super.key,
    required this.selection,
    required this.goal,
    required this.units,
    required this.saving,
    required this.goals,
    required this.occurrenceGoals,
  });

  /// Fixed selected slot.
  final OccurrenceActivitySelection selection;

  /// Current owned goal identity; historical snapshots choose the write revision.
  final TaskGoal goal;

  /// Owned unit definitions with exact decimal precision.
  final List<QuantityUnit> units;

  /// Command busy flag shared with the existing Cubit.
  final bool saving;

  /// Existing history repository.
  final TaskGoalRepository goals;

  /// Existing historical snapshot repository.
  final OccurrenceGoalRepository occurrenceGoals;

  /// Creates the local draft and stable stream subscription owner.
  @override
  State<_OccurrenceGoalCard> createState() => _OccurrenceGoalCardState();
}

/// Retains the draft until a committed command succeeds and keeps a stable
/// stream across unrelated widget rebuilds.
final class _OccurrenceGoalCardState extends State<_OccurrenceGoalCard> {
  /// Exact decimal input, shared by new quantity and explicit signed corrections.
  final _amount = TextEditingController();

  /// Snapshot invalidation drives history refresh; no reads occur in build.
  late Stream<_OccurrenceGoalObservation> _observations;

  /// Cursor stack for this goal and occurrence. Only the current page is read.
  final _cursors = <GoalProgressRecord>[];

  /// Changes the audited page without clearing the staged quantity input.
  void _page(GoalProgressRecord? older) => setState(() {
    if (older == null) {
      _cursors.removeLast();
    } else {
      _cursors.add(older);
    }
    _observe();
  });

  /// Subscribes to the exact goal/slot. A history read failure is explicit.
  @override
  void initState() {
    super.initState();
    _observe();
  }

  /// Replace only the subscription on retry so quantity input survives.
  void _observe() {
    final goalId = widget.goal.id;
    final selection = widget.selection;
    final goals = widget.goals;
    final slotId = selection.occurrence.id;
    final before = _cursors.lastOrNull;
    _observations = widget.occurrenceGoals
        .watchOccurrenceProgress(goalId, slotId)
        .asyncMap((snapshot) async {
          if (!selection.current) throw StateError('Selection revoked.');
          if (snapshot.goalId != goalId || snapshot.occurrenceId != slotId) {
            throw StateError('Occurrence changed.');
          }
          if (snapshot.progress is DurationProgress) {
            return (
              snapshot: snapshot,
              history: (rows: <GoalProgressRecord>[], hasOlder: false),
            );
          }
          final result = await goals.occurrenceHistoryPage(
            goalId,
            slotId,
            before: before,
          );
          if (!selection.current) throw StateError('Selection revoked.');
          return (
            snapshot: snapshot,
            history: result.fold<CumulativeQuantityPage>(
              (_) => throw StateError('Quantity history unavailable.'),
              (page) => page,
            ),
          );
        });
  }

  /// Releases the local input; StreamBuilder cancels its own subscription.
  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  /// Clears only the exact submitted draft after successful persistence.
  Future<void> _submit(Future<bool> Function(String) action) async {
    if (!widget.selection.current || widget.saving) return;
    final draft = _amount.text;
    if (await action(draft) && mounted && _amount.text == draft) {
      _amount.clear();
    }
  }

  /// Renders authoritative progress and audit records. A bound snapshot uses
  /// its retained revision; unresolved history cannot record new quantity.
  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<_OccurrenceGoalObservation>(
    key: ValueKey(_cursors.lastOrNull?.id),
    stream: _observations,
    builder: (context, observation) {
      if (observation.hasError) {
        return TextButton(
          onPressed: widget.saving ? null : () => setState(_observe),
          child: Text(
            goalText(
              context,
              'Goal unavailable. Retry',
              'هدف در دسترس نیست. دوباره تلاش کنید',
            ),
          ),
        );
      }
      final value = observation.data;
      if (value == null) return const LinearProgressIndicator();
      final snapshot = value.snapshot;
      final progress = snapshot.progress;
      final unit = progress is QuantityProgress
          ? widget.units.where((u) => u.id == progress.unitId).firstOrNull
          : null;
      if (progress is QuantityProgress && unit == null) {
        return Text(
          goalText(
            context,
            'Quantity unit unavailable.',
            'واحد مقدار در دسترس نیست.',
          ),
        );
      }
      final actual = switch (progress) {
        DurationProgress p => goalText(
          context,
          'Saved time: ${elapsedLabel(p.value)}',
          'زمان ذخیره‌شده: ${elapsedLabel(p.value, context: context)}',
        ),
        QuantityProgress p => goalText(
          context,
          'Recorded: ${formatQuantity(p.minorUnits, unit!.decimalPlaces)} ${unit.label}',
          'ثبت‌شده: ${goalNumber(context, formatQuantity(p.minorUnits, unit.decimalPlaces))} ${unit.label}',
        ),
      };
      final cubit = context.read<TaskGoalsCubit>();
      final disabled = widget.saving || !widget.selection.current;
      final goal = snapshot.target;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            progress is DurationProgress
                ? goalText(
                    context,
                    'Duration · Per occurrence',
                    'زمانی · برای هر رخداد',
                  )
                : goalText(
                    context,
                    'Quantity · Per occurrence',
                    'مقداری · برای هر رخداد',
                  ),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(actual),
          if (progress is DurationProgress)
            Text(
              goalText(
                context,
                'Only saved intervals count. Running time is excluded.',
                'فقط بازه‌های ذخیره‌شده محاسبه می‌شوند. زمان فعال محاسبه نمی‌شود.',
              ),
            ),
          if (snapshot.attribution == OccurrenceGoalAttribution.unresolved) ...[
            Text(
              goalText(
                context,
                'Historical target unresolved. Attainment unknown.',
                'هدف تاریخی تعیین نشده است. تحقق هدف نامشخص است.',
              ),
            ),
            if (progress is QuantityProgress)
              Text(
                goalText(
                  context,
                  'Choose a target before recording new quantity. Corrections remain available.',
                  'پیش از ثبت مقدار جدید هدف را انتخاب کنید. اصلاح رکوردها همچنان ممکن است.',
                ),
              ),
            GoalDetails(
              goal: widget.goal,
              unit: unit,
              history: (
                selection: widget.selection,
                authority: widget.occurrenceGoals,
                actual: actual,
              ),
            ),
          ],
          if (goal != null) ...[
            Text(
              snapshot.attribution == OccurrenceGoalAttribution.bound
                  ? goalText(
                      context,
                      'Retained target revision ${goal.revision}',
                      'نسخهٔ ثبت‌شدهٔ هدف ${goal.revision}',
                    )
                  : goalText(
                      context,
                      'Preview target revision ${goal.revision}',
                      'پیش‌نمایش نسخهٔ هدف ${goal.revision}',
                    ),
            ),
            Text(targetLabel(goal.value, unit, context: context)),
            if (snapshot.binding != null)
              Text(
                snapshot.binding!.source ==
                        OccurrenceGoalBindingSource.historicalAssignment
                    ? goalText(
                        context,
                        'Bound by historical assignment',
                        'اختصاص‌یافته با تعیین هدف تاریخی',
                      )
                    : goalText(
                        context,
                        'Bound by first activity',
                        'اختصاص‌یافته با اولین فعالیت',
                      ),
              ),
            goalMeter(
              goal.value,
              progress,
              occurrenceAttained: snapshot.attained!,
            ),
          ],
          if (unit != null) ...[
            TextField(
              key: const ValueKey('occurrence-quantity-amount'),
              controller: _amount,
              enabled: !disabled,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: goalText(
                  context,
                  'Amount (${unit.label})',
                  'مقدار (${unit.label})',
                ),
              ),
            ),
            FilledButton(
              onPressed: disabled || !widget.selection.allowNew || goal == null
                  ? null
                  : () => _submit(
                      (amount) => cubit.recordOccurrence(
                        widget.selection,
                        snapshot,
                        amount,
                        unit,
                      ),
                    ),
              child: Text(
                goalText(
                  context,
                  'Record occurrence quantity',
                  'ثبت مقدار رخداد',
                ),
              ),
            ),
            const Divider(),
            Text(goalText(context, 'Quantity history', 'تاریخچهٔ مقدار')),
            if (value.history.rows.isEmpty)
              Text(
                goalText(
                  context,
                  'No recorded quantity yet.',
                  'هنوز مقداری ثبت نشده است.',
                ),
              ),
            for (final record in value.history.rows)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        goalText(
                          context,
                          '${formatQuantity(record.delta, unit.decimalPlaces)} ${unit.label} · Revision ${record.goalRevision}',
                          '${goalNumber(context, formatQuantity(record.delta, unit.decimalPlaces))} ${unit.label} · نسخهٔ ${record.goalRevision}',
                        ),
                      ),
                      Text(
                        goalText(
                          context,
                          'Recorded UTC: ${record.recordedAt.toUtc().toIso8601String()}',
                          'ثبت‌شده به وقت UTC: ${record.recordedAt.toUtc().toIso8601String()}',
                        ),
                      ),
                      if (record.correctionOf case final original?)
                        Text(
                          goalText(
                            context,
                            'Correction of $original',
                            'اصلاح رکورد $original',
                          ),
                        ),
                      if (record.correctionOf == null)
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: disabled
                                  ? null
                                  : () => _submit(
                                      (amount) => cubit.correctOccurrence(
                                        widget.selection,
                                        record,
                                        amount,
                                        unit,
                                        subtract: false,
                                      ),
                                    ),
                              child: Text(
                                goalText(
                                  context,
                                  'Add correction amount',
                                  'افزودن مقدار اصلاح',
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: disabled
                                  ? null
                                  : () => _submit(
                                      (amount) => cubit.correctOccurrence(
                                        widget.selection,
                                        record,
                                        amount,
                                        unit,
                                        subtract: true,
                                      ),
                                    ),
                              child: Text(
                                goalText(
                                  context,
                                  'Subtract correction amount',
                                  'کاستن مقدار اصلاح',
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            if (_cursors.isNotEmpty || value.history.hasOlder)
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: disabled || _cursors.isEmpty
                        ? null
                        : () => _page(null),
                    child: Text(goalText(context, 'Newer', 'جدیدتر')),
                  ),
                  TextButton(
                    onPressed: disabled || !value.history.hasOlder
                        ? null
                        : () => _page(value.history.rows.last),
                    child: Text(goalText(context, 'Older', 'قدیمی‌تر')),
                  ),
                ],
              ),
          ],
        ],
      );
    },
  );
}
