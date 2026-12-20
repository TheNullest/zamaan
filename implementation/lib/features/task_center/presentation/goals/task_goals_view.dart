// Edits scoped goals and quantity drafts. Duration progress is derived; attaining a goal
// never completes a task.
//
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:zamaan/shared/presentation/navigation/route_paths.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import 'quantity_input.dart';
import 'goal_details.dart';
import 'cumulative_quantity_history.dart';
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

  /// Wraps scope choices and explains the currently selected comparison before
  /// creation. Scope remains owned by the independent duration/quantity draft.
  Widget _scope(
    String kind,
    TaskGoalScope selected,
    bool busy,
    ValueChanged<TaskGoalScope> change,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final scope in TaskGoalScope.values)
            ChoiceChip(
              key: ValueKey('$kind-${scope.name}'),
              label: Text(
                scope == TaskGoalScope.cumulative
                    ? goalText(context, 'Cumulative', 'تجمعی')
                    : goalText(context, 'Per occurrence', 'برای هر رخداد'),
              ),
              selected: selected == scope,
              onSelected: busy ? null : (_) => setState(() => change(scope)),
            ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        child: Text(
          selected == TaskGoalScope.cumulative
              ? goalText(
                  context,
                  'Compare the total for this work item with one target.',
                  'مجموع این کار یا زیرکار با یک هدف مقایسه می‌شود.',
                )
              : goalText(
                  context,
                  'Compare each scheduled occurrence with its own target.',
                  'هر رخداد زمان‌بندی‌شده با هدف خودش مقایسه می‌شود.',
                ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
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

  /// Renders a bounded, single-scroll adaptive workspace. The same view-owned
  /// controllers and revision widgets survive viewport changes.
  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<TaskGoalsCubit, TaskGoalsState>(
    builder: (context, state) {
      if (state.revoked) {
        return Scaffold(
          appBar: AppBar(),
          body: Center(
            child: Text(
              goalText(
                context,
                'Profile changed. Reopen goals.',
                'نمایه تغییر کرده است. اهداف را دوباره باز کنید.',
              ),
            ),
          ),
        );
      }
      final cubit = context.read<TaskGoalsCubit>();
      final selected =
          state.units.where((u) => u.id == _unitId).firstOrNull ??
          state.units.firstOrNull;
      return Scaffold(
        appBar: AppBar(
          title: Text(goalText(context, 'Goals', 'اهداف')),
          actions: [
            IconButton(
              tooltip: goalText(context, 'Refresh goals', 'تازه‌سازی اهداف'),
              onPressed: state.saving || state.loading ? null : cubit.load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: state.loading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: ZamaanDesign.editorWidth,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final scale =
                          MediaQuery.textScalerOf(context).scale(14) / 14;
                      final split =
                          constraints.maxWidth >=
                          ZamaanDesign.splitWidth * scale;
                      final hasCreation = state.goals.length < 2;
                      final contentWidth = (constraints.maxWidth - 32)
                          .clamp(0.0, ZamaanDesign.editorWidth)
                          .toDouble();
                      final twoColumns = split && hasCreation;
                      final panelWidth = twoColumns
                          ? (contentWidth - 24) / 2
                          : contentWidth;
                      final theme = Theme.of(context);
                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            EditorSection(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    goalText(
                                      context,
                                      'Goal workspace',
                                      'فضای اهداف',
                                    ),
                                    style: theme.textTheme.headlineSmall,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    goalText(
                                      context,
                                      '${state.goals.length} of 2 goals configured',
                                      '${state.goals.length} از ۲ هدف تنظیم شده',
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    goalText(
                                      context,
                                      'Progress accumulates across this task or subtask. Reaching a goal does not complete the task.',
                                      'پیشرفت تجمعی برای همین کار یا زیرکار محاسبه می‌شود. رسیدن به هدف، کار را تکمیل نمی‌کند.',
                                    ),
                                  ),
                                  Text(
                                    goalText(
                                      context,
                                      'Per occurrence compares each scheduled slot independently.',
                                      'هدف هر رخداد برای هر نوبت زمان‌بندی‌شده جداگانه بررسی می‌شود.',
                                    ),
                                  ),
                                  if (state.goals.any(
                                    (goal) => goal.value is DurationGoalTarget,
                                  ))
                                    TextButton.icon(
                                      key: const ValueKey(
                                        'goal-source-history',
                                      ),
                                      onPressed: state.saving
                                          ? null
                                          : () => context.push(
                                              RoutePaths.historyFor(
                                                cubit.target.kind.name,
                                                cubit.target.id,
                                              ),
                                            ),
                                      icon: const Icon(Icons.history),
                                      label: Text(
                                        goalText(
                                          context,
                                          'View recorded time',
                                          'مشاهدهٔ زمان ثبت‌شده',
                                        ),
                                      ),
                                    ),
                                  if (widget.openOccurrence != null) ...[
                                    const SizedBox(height: 8),
                                    FilledButton.tonalIcon(
                                      key: const ValueKey(
                                        'goals-select-occurrence',
                                      ),
                                      onPressed: state.saving
                                          ? null
                                          : () => widget.openOccurrence!(
                                              context,
                                              cubit.target,
                                            ),
                                      icon: const Icon(Icons.event_available),
                                      label: Text(
                                        goalText(
                                          context,
                                          'Select occurrence activity',
                                          'انتخاب فعالیت رخداد',
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (state.saving) const LinearProgressIndicator(),
                            if (state.error != null)
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  goalErrorText(context, state.error!),
                                  key: const ValueKey('goal-error'),
                                  style: TextStyle(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ),
                            // Both panels keep their position in this Flex across width changes.
                            // No Cubit, revision token or draft controller is recreated by resizing.
                            Flex(
                              key: const ValueKey('goals-responsive-layout'),
                              direction: twoColumns
                                  ? Axis.horizontal
                                  : Axis.vertical,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: panelWidth,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (state.goals.isEmpty)
                                        EditorSection(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Icon(
                                                Icons.flag_outlined,
                                                color:
                                                    theme.colorScheme.primary,
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                goalText(
                                                  context,
                                                  'No goals yet. Choose a scope for each target.',
                                                  'هنوز هدفی ندارید. برای هر هدف دامنه‌ای انتخاب کنید.',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      for (final goal in state.goals)
                                        _goalCard(context, state, goal),
                                    ],
                                  ),
                                ),
                                SizedBox(
                                  width: twoColumns ? 24 : 0,
                                  height: twoColumns ? 0 : 12,
                                ),
                                SizedBox(
                                  width: hasCreation ? panelWidth : 0,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (!state.goals.any(
                                        (g) => g.value is DurationGoalTarget,
                                      ))
                                        EditorSection(
                                          key: const ValueKey(
                                            'duration-creation-panel',
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Text(
                                                goalText(
                                                  context,
                                                  'Duration goal',
                                                  'هدف زمانی',
                                                ),
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium,
                                              ),
                                              const SizedBox(height: 8),
                                              _scope(
                                                'duration',
                                                _timeScope,
                                                state.saving,
                                                (v) => _timeScope = v,
                                              ),
                                              TextField(
                                                key: const ValueKey(
                                                  'duration-target',
                                                ),
                                                controller: _minutes,
                                                enabled: !state.saving,
                                                keyboardType:
                                                    TextInputType.number,
                                                decoration: InputDecoration(
                                                  labelText: goalText(
                                                    context,
                                                    'Duration target (whole minutes)',
                                                    'مدت هدف (دقیقهٔ کامل)',
                                                  ),
                                                ),
                                              ),
                                              FilledButton(
                                                onPressed: state.saving
                                                    ? null
                                                    : () =>
                                                          cubit.createDuration(
                                                            _minutes.text,
                                                            _timeScope,
                                                          ),
                                                child: Text(
                                                  goalText(
                                                    context,
                                                    'Add duration goal',
                                                    'افزودن هدف زمانی',
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),

                                      if (!state.goals.any(
                                            (g) =>
                                                g.value is DurationGoalTarget,
                                          ) &&
                                          !state.goals.any(
                                            (g) =>
                                                g.value is QuantityGoalTarget,
                                          ))
                                        const SizedBox(height: 12),
                                      if (!state.goals.any(
                                        (g) => g.value is QuantityGoalTarget,
                                      ))
                                        EditorSection(
                                          key: const ValueKey(
                                            'quantity-creation-panel',
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Text(
                                                goalText(
                                                  context,
                                                  'Quantity goal',
                                                  'هدف مقداری',
                                                ),
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium,
                                              ),
                                              const SizedBox(height: 8),
                                              _scope(
                                                'quantity',
                                                _countScope,
                                                state.saving,
                                                (v) => _countScope = v,
                                              ),
                                              if (state.units.isEmpty)
                                                Text(
                                                  goalText(
                                                    context,
                                                    'Create a unit to set a quantity target.',
                                                    'برای تعیین هدف مقداری، یک واحد بسازید.',
                                                  ),
                                                ),
                                              if (state.units.isNotEmpty) ...[
                                                DropdownButton<String>(
                                                  isExpanded: true,
                                                  itemHeight: null,
                                                  value: selected?.id,
                                                  items: state.units
                                                      .map(
                                                        (
                                                          unit,
                                                        ) => DropdownMenuItem(
                                                          value: unit.id,
                                                          child: Text(
                                                            goalText(
                                                              context,
                                                              '${unit.label} (${unit.decimalPlaces} decimals)',
                                                              '${unit.label} (${unit.decimalPlaces} رقم اعشار)',
                                                            ),
                                                          ),
                                                        ),
                                                      )
                                                      .toList(),
                                                  onChanged: state.saving
                                                      ? null
                                                      : (value) => setState(
                                                          () => _unitId = value,
                                                        ),
                                                ),
                                                TextField(
                                                  key: const ValueKey(
                                                    'quantity-target',
                                                  ),
                                                  controller: _quantity,
                                                  enabled: !state.saving,
                                                  keyboardType:
                                                      const TextInputType.numberWithOptions(
                                                        decimal: true,
                                                      ),
                                                  decoration: InputDecoration(
                                                    labelText: goalText(
                                                      context,
                                                      'Quantity target',
                                                      'مقدار هدف',
                                                    ),
                                                  ),
                                                ),
                                                FilledButton(
                                                  onPressed:
                                                      state.saving ||
                                                          selected == null
                                                      ? null
                                                      : () => cubit
                                                            .createQuantity(
                                                              _quantity.text,
                                                              selected,
                                                              _countScope,
                                                            ),
                                                  child: Text(
                                                    goalText(
                                                      context,
                                                      'Add quantity goal',
                                                      'افزودن هدف مقداری',
                                                    ),
                                                  ),
                                                ),
                                              ],
                                              // The section decoration would otherwise obscure ListTile ink.
                                              Material(
                                                type: MaterialType.transparency,
                                                child: ExpansionTile(
                                                  title: Text(
                                                    goalText(
                                                      context,
                                                      'Create a measurement unit',
                                                      'ساخت واحد اندازه‌گیری',
                                                    ),
                                                  ),
                                                  initiallyExpanded:
                                                      state.units.isEmpty,
                                                  children: [
                                                    TextField(
                                                      key: const ValueKey(
                                                        'unit-name',
                                                      ),
                                                      controller: _unitName,
                                                      enabled: !state.saving,
                                                      decoration:
                                                          InputDecoration(
                                                            labelText: goalText(
                                                              context,
                                                              'Unit name (e.g. pages, km)',
                                                              'نام واحد (مانند صفحه، کیلومتر)',
                                                            ),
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
                                                          child: Text(
                                                            goalText(
                                                              context,
                                                              '$i decimal places',
                                                              '$i رقم اعشار',
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      onChanged: state.saving
                                                          ? null
                                                          : (value) => setState(
                                                              () =>
                                                                  _decimalPlaces =
                                                                      value!,
                                                            ),
                                                    ),
                                                    TextButton(
                                                      onPressed: state.saving
                                                          ? null
                                                          : () async {
                                                              if (await cubit.createUnit(
                                                                    _unitName
                                                                        .text,
                                                                    _decimalPlaces,
                                                                  ) &&
                                                                  mounted) {
                                                                _unitName
                                                                    .clear();
                                                              }
                                                            },
                                                      child: Text(
                                                        goalText(
                                                          context,
                                                          'Save unit',
                                                          'ذخیرهٔ واحد',
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
      );
    },
  );

  /// Shows the current definition independently of historical bindings, with
  /// expandable cumulative quantity history and explicit audit corrections.
  /// The revision label follows the locale used for the current target.
  Widget _goalCard(BuildContext context, TaskGoalsState state, TaskGoal goal) {
    final value = state.progress[goal.id];
    final unit = goal.value is QuantityGoalTarget
        ? state.units
              .where((u) => u.id == (goal.value as QuantityGoalTarget).unitId)
              .firstOrNull
        : null;
    final amount = targetLabel(goal.value, unit, context: context);
    final label = goal.value is DurationGoalTarget
        ? goalText(context, 'Duration target: $amount', 'هدف زمانی: $amount')
        : goalText(context, 'Quantity target: $amount', 'هدف مقداری: $amount');
    return Card(
      key: ValueKey(goal.id),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ZamaanDesign.radius),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  goal.value is DurationGoalTarget
                      ? Icons.timer_outlined
                      : Icons.flag_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            Text(
              goalText(
                context,
                'Current revision ${goal.revision} · ${goal.scope == TaskGoalScope.cumulative ? "Cumulative" : "Per occurrence"}',
                'نسخهٔ فعلی ${goalNumber(context, goal.revision.toString())} · ${goal.scope == TaskGoalScope.cumulative ? "تجمعی" : "برای هر رخداد"}',
              ),
            ),

            if (goal.scope == TaskGoalScope.occurrence)
              Text(
                goalText(
                  context,
                  'Per-occurrence goal. Select a scheduled occurrence to record quantity or view its activity.',
                  'هدف هر رخداد. برای ثبت مقدار یا مشاهدهٔ فعالیت، یک رخداد زمان‌بندی‌شده را انتخاب کنید.',
                ),
              )
            else ...[
              Text(switch (value) {
                DurationProgress p => goalText(
                  context,
                  'Recorded time: ${elapsedLabel(p.value)}',
                  'زمان ثبت‌شده: ${elapsedLabel(p.value, context: context)}',
                ),
                QuantityProgress p =>
                  unit == null
                      ? goalText(
                          context,
                          'Unit unavailable',
                          'واحد در دسترس نیست',
                        )
                      : goalText(
                          context,
                          'Progress: ${formatQuantity(p.minorUnits, unit.decimalPlaces)} ${unit.label}',
                          'پیشرفت: ${goalNumber(context, formatQuantity(p.minorUnits, unit.decimalPlaces))} ${unit.label}',
                        ),
                _ => goalText(
                  context,
                  'Loading progress...',
                  'در حال بارگیری پیشرفت…',
                ),
              }),
              if (value != null) goalMeter(goal.value, value),
              if (goal.value is DurationGoalTarget)
                Text(
                  goalText(
                    context,
                    'Derived from saved time records. Running segments count when paused or stopped.',
                    'از زمان‌های ذخیره‌شده محاسبه می‌شود. زمان فعال پس از مکث یا توقف محاسبه می‌شود.',
                  ),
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
                    labelText: goalText(
                      context,
                      'Add progress (${unit.label})',
                      'افزودن پیشرفت (${unit.label})',
                    ),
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
                  child: Text(
                    goalText(context, 'Record progress', 'ثبت پیشرفت'),
                  ),
                ),
              ],
            ],
            if (goal.value is DurationGoalTarget || unit != null)
              GoalDetails(key: ValueKey(goal.id), goal: goal, unit: unit),
            if (goal.scope == TaskGoalScope.cumulative && unit != null)
              CumulativeQuantityHistory(
                key: ValueKey('cumulative-history-${goal.id}'),
                goal: goal,
                unit: unit,
                progress: value is QuantityProgress ? value : null,
              ),
          ],
        ),
      ),
    );
  }
}
