import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/occurrence_goal_attribution.dart';
import '../../domain/entities/task_goal.dart';
import '../../domain/repositories/task_goal_repository.dart';
import '../../domain/repositories/time_tracking_repository.dart';
import '../goals/quantity_input.dart';
import '../goals/task_goals_cubit.dart';
import '../history/time_history_cubit.dart';
import '../history/views/history_view.dart';
import '../tasks/bloc/timer_cubit.dart';
import '../tasks/views/timer_controls.dart';
import 'occurrence_activity_selection.dart';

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
        appBar: AppBar(title: const Text('Occurrence activity')),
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
                  Text('Selected occurrence · ${selection.target.kind.name}'),
                  if (selection.error case final error?) Text(error),
                  if (!selection.allowNew)
                    const Text(
                      'New activity is unavailable. Saved history remains accessible.',
                    ),
                  const Divider(),
                  Text('Timer', style: Theme.of(context).textTheme.titleMedium),
                  TargetTimerControls(
                    timer: timer,
                    target: selection.target,
                    occurrenceId: selection.occurrence.id,
                    confirmSelection: selection.confirm,
                    selection: selection,
                    canAct: () => selection.current,
                    allowNew: selection.allowNew,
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
                        timer: timer,
                        readReference: selection.authority.reference,
                      ),
                    ),
                    icon: const Icon(Icons.history),
                    label: const Text('Add time / view time history'),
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
                        child: _QuantityActivity(
                          selection: selection,
                          goals: goals,
                          occurrenceGoals: occurrenceGoals,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.add_chart),
                    label: const Text(
                      'Record quantity / view quantity history',
                    ),
                  ),
                  const Text(
                    'Actual activity never completes the occurrence automatically.',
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
    builder: (_, content) => selection.current
        ? content!
        : Scaffold(
            appBar: AppBar(title: const Text('Activity unavailable')),
            body: const Center(
              child: Text('Profile changed. Close this activity route.'),
            ),
          ),
  );
}

/// Existing occurrence quantity goals and their exact retained activity.
/// Goal creation, editing and historical target reconciliation belong to 7.6-C.
final class _QuantityActivity extends StatelessWidget {
  /// Receives existing repositories; the parent owns TaskGoalsCubit disposal.
  const _QuantityActivity({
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

  /// Renders only existing occurrence-scoped quantity goals, without creating
  /// a competing target or progress counter.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Occurrence quantity')),
    body: BlocBuilder<TaskGoalsCubit, TaskGoalsState>(
      builder: (context, state) {
        final matching = state.goals.where(
          (g) =>
              g.scope == TaskGoalScope.occurrence &&
              g.value is QuantityGoalTarget,
        );
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(selection.label),
            if (state.loading) const LinearProgressIndicator(),
            if (state.error case final error?)
              Text(error, key: const ValueKey('goal-error')),
            if (selection.error case final error?) Text(error),
            TextButton(
              onPressed: state.saving
                  ? null
                  : context.read<TaskGoalsCubit>().load,
              child: const Text('Reload goals'),
            ),
            if (!state.loading && matching.isEmpty)
              const Text(
                'No existing occurrence quantity goal for this task or subtask.',
              ),
            for (final goal in matching)
              _QuantityCard(
                key: ValueKey(goal.id),
                selection: selection,
                goal: goal,
                units: state.units,
                saving: state.saving,
                goals: goals,
                occurrenceGoals: occurrenceGoals,
              ),
          ],
        );
      },
    ),
  );
}

/// A committed snapshot paired with an independently read quantity history.
/// The history is not used to compute attainment or progress.
typedef _QuantityObservation = ({
  OccurrenceGoalSnapshot snapshot,
  List<GoalProgressRecord> history,
});

/// One goal-specific subscription and one exact quantity input draft.
final class _QuantityCard extends StatefulWidget {
  /// Keys the draft by [goal] identity inside the fixed occurrence route.
  const _QuantityCard({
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
  State<_QuantityCard> createState() => _QuantityCardState();
}

/// Retains the draft until a committed command succeeds and keeps a stable
/// stream across unrelated widget rebuilds.
final class _QuantityCardState extends State<_QuantityCard> {
  /// Exact decimal input, shared by new quantity and explicit signed corrections.
  final _amount = TextEditingController();

  /// Snapshot invalidation drives history refresh; no reads occur in build.
  late final Stream<_QuantityObservation> _observations;

  /// Subscribes to the exact goal/slot. A history read failure is explicit.
  @override
  void initState() {
    super.initState();
    final goalId = widget.goal.id;
    final selection = widget.selection;
    final goals = widget.goals;
    final slotId = selection.occurrence.id;
    _observations = widget.occurrenceGoals
        .watchOccurrenceProgress(goalId, slotId)
        .asyncMap((snapshot) async {
          if (!selection.current) throw StateError('Selection revoked.');
          final result = await goals.history(goalId);
          if (!selection.current) throw StateError('Selection revoked.');
          return (
            snapshot: snapshot,
            history: result.fold<List<GoalProgressRecord>>(
              (_) => throw StateError('Quantity history unavailable.'),
              (rows) =>
                  rows.where((row) => row.occurrenceId == slotId).toList(),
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
  Widget build(BuildContext context) => StreamBuilder<_QuantityObservation>(
    stream: _observations,
    builder: (context, observation) {
      if (observation.hasError) {
        return const Text(
          'Quantity activity unavailable. Reopen this occurrence.',
        );
      }
      final value = observation.data;
      if (value == null) return const LinearProgressIndicator();
      final snapshot = value.snapshot;
      final progress = snapshot.progress;
      if (progress is! QuantityProgress) {
        return const Text('Quantity goal unavailable.');
      }
      final unit = widget.units
          .where((u) => u.id == progress.unitId)
          .firstOrNull;
      if (unit == null) return const Text('Quantity unit unavailable.');
      final cubit = context.read<TaskGoalsCubit>();
      final disabled = widget.saving || !widget.selection.current;
      final goal = snapshot.target;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Recorded: ${formatQuantity(progress.minorUnits, unit.decimalPlaces)} ${unit.label}',
          ),
          if (snapshot.attribution == OccurrenceGoalAttribution.unresolved)
            const Text(
              'Historical target unresolved. New quantity requires reconciliation in a later goal-management workflow.',
            ),
          if (goal != null)
            Text(
              '${snapshot.attribution == OccurrenceGoalAttribution.bound ? 'Retained' : 'Preview'} target revision ${goal.revision}',
            ),
          TextField(
            key: const ValueKey('occurrence-quantity-amount'),
            controller: _amount,
            enabled: !disabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'Amount (${unit.label})'),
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
            child: const Text('Record occurrence quantity'),
          ),
          const Divider(),
          const Text('Quantity history'),
          if (value.history.isEmpty) const Text('No recorded quantity yet.'),
          for (final record in value.history)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${formatQuantity(record.delta, unit.decimalPlaces)} ${unit.label} · Revision ${record.goalRevision}',
                    ),
                    Text(
                      'Recorded UTC: ${record.recordedAt.toUtc().toIso8601String()}',
                    ),
                    if (record.correctionOf case final original?)
                      Text('Correction of $original'),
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
                            child: const Text('Add correction amount'),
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
                            child: const Text('Subtract correction amount'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}
