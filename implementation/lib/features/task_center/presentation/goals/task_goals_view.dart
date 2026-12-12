// Edits scoped goals and quantity drafts. Duration progress is derived; attaining a goal
// never completes a task.
//
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';

import 'quantity_input.dart';
import 'goal_details.dart';
import 'task_goals_cubit.dart';
import '../activity/occurrence_activity_picker.dart';

/// Edits scoped goals and quantity drafts. Duration progress is derived; attaining a
/// goal never completes a task.
class TaskGoalsView extends StatelessWidget {
  /// Creates TaskGoalsView from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [createCubit]: Factory for a view-owned workflow disposed by its provider.
  const TaskGoalsView({
    super.key,
    required this.createCubit,
    this.openOccurrence,
  });

  /// Factory for a view-owned workflow disposed by its provider.
  final TaskGoalsCubit Function() createCubit;

  /// Opens the shared picker for existing per-occurrence activity.
  final OpenOccurrenceActivity? openOccurrence;

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createCubit(),
    child: _GoalsForm(openOccurrence: openOccurrence),
  );
}

/// Internal goals form view lifecycle/draft state; resources are released on disposal.
class _GoalsForm extends StatefulWidget {
  /// Creates _GoalsForm from its explicit dependencies and values.
  const _GoalsForm({this.openOccurrence});

  /// Target-locked activity navigation; goal management remains separate.
  final OpenOccurrenceActivity? openOccurrence;

  /// Creates the view-owned draft/controller lifecycle state.
  @override
  State<_GoalsForm> createState() => _GoalsFormState();
}

/// Internal goals form state view lifecycle/draft state; resources are released on
/// disposal.
class _GoalsFormState extends State<_GoalsForm> {
  /// Controller retaining the minutes text draft on failure; disposed with the editor.
  final _minutes = TextEditingController();

  /// Controller retaining the quantity text draft on failure; disposed with the editor.
  final _quantity = TextEditingController();

  /// Controller retaining the unit name text draft on failure; disposed with the editor.
  final _unitName = TextEditingController();

  /// Controller retaining the progress text draft on failure; disposed with the editor.
  final _progress = TextEditingController();

  /// Stable quantity-unit identity; precision belongs to that unit.
  String? _unitId;

  /// Decimal scale from zero through six for exact minor-unit quantities.
  int _decimalPlaces = 0;

  /// Independent scope drafts for creation only.
  TaskGoalScope _timeScope = TaskGoalScope.cumulative,
      _countScope = TaskGoalScope.cumulative;

  /// Wrap choices at large scales without truncating their meaning.
  Widget _scope(
    String kind,
    TaskGoalScope selected,
    bool busy,
    ValueChanged<TaskGoalScope> change,
  ) => Wrap(
    spacing: 8,
    children: [
      for (final scope in TaskGoalScope.values)
        ChoiceChip(
          key: ValueKey('$kind-${scope.name}'),
          label: Text(
            scope == TaskGoalScope.cumulative ? 'Cumulative' : 'Per occurrence',
          ),
          selected: selected == scope,
          onSelected: busy ? null : (_) => setState(() => change(scope)),
        ),
    ],
  );

  /// Releases owned controllers/subscriptions before discarding this presentation owner.
  @override
  void dispose() {
    _minutes.dispose();
    _quantity.dispose();
    _unitName.dispose();
    _progress.dispose();
    super.dispose();
  }

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<TaskGoalsCubit, TaskGoalsState>(
    builder: (context, state) {
      if (state.revoked) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text("Profile changed. Reopen goals.")),
        );
      }
      final cubit = context.read<TaskGoalsCubit>();
      final selected =
          state.units.where((u) => u.id == _unitId).firstOrNull ??
          state.units.firstOrNull;
      return Scaffold(
        appBar: AppBar(
          title: const Text('Goals'),
          actions: [
            IconButton(
              tooltip: 'Refresh goals',
              onPressed: state.saving || state.loading ? null : cubit.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: state.loading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.openOccurrence != null)
                          FilledButton.tonalIcon(
                            key: const ValueKey('goals-select-occurrence'),
                            onPressed: state.saving
                                ? null
                                : () => widget.openOccurrence!(
                                    context,
                                    cubit.target,
                                  ),
                            icon: const Icon(Icons.event_available),
                            label: const Text('Select occurrence activity'),
                          ),
                        const Text(
                          'Cumulative goals',
                          style: TextStyle(fontSize: 20),
                        ),
                        const Text(
                          'Progress accumulates across this task or subtask. '
                          'Reaching a goal does not complete the task.',
                        ),
                        const Text(
                          'Per occurrence compares each scheduled slot independently.',
                        ),
                        if (state.goals.isEmpty)
                          const Text(
                            'No goals yet. Choose a scope for each target.',
                          ),
                        if (state.saving) const LinearProgressIndicator(),
                        if (state.error != null)
                          Text(
                            state.error!,
                            key: const ValueKey('goal-error'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        for (final goal in state.goals)
                          _goalCard(context, state, goal),
                        if (!state.goals.any(
                          (g) => g.value is DurationGoalTarget,
                        )) ...[
                          const SizedBox(height: 16),
                          const Text(
                            'Duration goal',
                            style: TextStyle(fontSize: 18),
                          ),
                          _scope(
                            'duration',
                            _timeScope,
                            state.saving,
                            (v) => _timeScope = v,
                          ),
                          TextField(
                            key: const ValueKey('duration-target'),
                            controller: _minutes,
                            enabled: !state.saving,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Duration target (whole minutes)',
                            ),
                          ),
                          FilledButton(
                            onPressed: state.saving
                                ? null
                                : () => cubit.createDuration(
                                    _minutes.text,
                                    _timeScope,
                                  ),
                            child: const Text('Add duration goal'),
                          ),
                        ],
                        if (!state.goals.any(
                          (g) => g.value is QuantityGoalTarget,
                        )) ...[
                          const SizedBox(height: 16),
                          const Text(
                            'Quantity goal',
                            style: TextStyle(fontSize: 18),
                          ),
                          _scope(
                            'quantity',
                            _countScope,
                            state.saving,
                            (v) => _countScope = v,
                          ),
                          if (state.units.isEmpty)
                            const Text(
                              'Create a unit to set a quantity target.',
                            ),
                          if (state.units.isNotEmpty) ...[
                            DropdownButton<String>(
                              isExpanded: true,
                              itemHeight: null,
                              value: selected?.id,
                              items: state.units
                                  .map(
                                    (unit) => DropdownMenuItem(
                                      value: unit.id,
                                      child: Text(
                                        '${unit.label} (${unit.decimalPlaces} decimals)',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: state.saving
                                  ? null
                                  : (value) => setState(() => _unitId = value),
                            ),
                            TextField(
                              key: const ValueKey('quantity-target'),
                              controller: _quantity,
                              enabled: !state.saving,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Quantity target',
                              ),
                            ),
                            FilledButton(
                              onPressed: state.saving || selected == null
                                  ? null
                                  : () => cubit.createQuantity(
                                      _quantity.text,
                                      selected,
                                      _countScope,
                                    ),
                              child: const Text('Add quantity goal'),
                            ),
                          ],
                          ExpansionTile(
                            title: const Text('Create a measurement unit'),
                            initiallyExpanded: state.units.isEmpty,
                            children: [
                              TextField(
                                key: const ValueKey('unit-name'),
                                controller: _unitName,
                                enabled: !state.saving,
                                decoration: const InputDecoration(
                                  labelText: 'Unit name (e.g. pages, km)',
                                ),
                              ),
                              DropdownButton<int>(
                                isExpanded: true,
                                itemHeight: null,
                                value: _decimalPlaces,
                                items: List.generate(
                                  7,
                                  (i) => DropdownMenuItem(
                                    value: i,
                                    child: Text('$i decimal places'),
                                  ),
                                ),
                                onChanged: state.saving
                                    ? null
                                    : (value) => setState(
                                        () => _decimalPlaces = value!,
                                      ),
                              ),
                              TextButton(
                                onPressed: state.saving
                                    ? null
                                    : () async {
                                        if (await cubit.createUnit(
                                              _unitName.text,
                                              _decimalPlaces,
                                            ) &&
                                            mounted) {
                                          _unitName.clear();
                                        }
                                      },
                                child: const Text('Save unit'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
      );
    },
  );

  /// Shows the current definition independently of historical bindings.
  Widget _goalCard(BuildContext context, TaskGoalsState state, TaskGoal goal) {
    final value = state.progress[goal.id];
    final unit = goal.value is QuantityGoalTarget
        ? state.units
              .where((u) => u.id == (goal.value as QuantityGoalTarget).unitId)
              .firstOrNull
        : null;
    final label =
        '${goal.value is DurationGoalTarget ? "Duration" : "Quantity"} target: ${targetLabel(goal.value, unit)}';
    return Card(
      key: ValueKey(goal.id),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleMedium),
            Text(
              'Current revision ${goal.revision} · ${goal.scope == TaskGoalScope.cumulative ? "Cumulative" : "Per occurrence"}',
            ),
            if (goal.value is DurationGoalTarget || unit != null)
              GoalDetails(key: ValueKey(goal.id), goal: goal, unit: unit),
            if (goal.scope == TaskGoalScope.occurrence)
              const Text(
                'Per-occurrence goal. Select a scheduled occurrence to record quantity or view its activity.',
              )
            else ...[
              Text(switch (value) {
                DurationProgress p => 'Recorded time: ${elapsedLabel(p.value)}',
                QuantityProgress p =>
                  unit == null
                      ? 'Unit unavailable'
                      : 'Progress: ${formatQuantity(p.minorUnits, unit.decimalPlaces)} ${unit.label}',
                _ => 'Loading progress...',
              }),
              if (value != null) goalMeter(goal.value, value),
              if (goal.value is DurationGoalTarget)
                const Text(
                  'Derived from saved time records. Running segments count when paused or stopped.',
                ),
              if (unit != null) ...[
                TextField(
                  key: const ValueKey('quantity-progress'),
                  controller: _progress,
                  enabled: !state.saving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Add progress (${unit.label})',
                  ),
                ),
                FilledButton(
                  onPressed: state.saving
                      ? null
                      : () async {
                          if (await context.read<TaskGoalsCubit>().record(
                                goal,
                                _progress.text,
                                unit,
                              ) &&
                              mounted) {
                            _progress.clear();
                          }
                        },
                  child: const Text('Record progress'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
