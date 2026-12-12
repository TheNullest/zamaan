import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/task_goal.dart';
import '../activity/occurrence_activity_selection.dart';
import '../../domain/repositories/task_goal_repository.dart';
import 'quantity_input.dart';
import 'task_goals_cubit.dart';

/// Preserves millisecond precision even for short corrected intervals.
String elapsedLabel(Duration d) =>
    '${d.inMinutes}m ${d.inSeconds.remainder(60)}${d.inMilliseconds % 1000 == 0 ? '' : '.${(d.inMilliseconds % 1000).toString().padLeft(3, '0')}'}s';

/// Presents a retained or current amount using its fixed [unit] scale.
String targetLabel(GoalTarget value, QuantityUnit? unit) => switch (value) {
  DurationGoalTarget v => elapsedLabel(v.duration),
  QuantityGoalTarget v =>
    unit == null
        ? 'Unit unavailable'
        : '${formatQuantity(v.minorUnits, unit.decimalPlaces)} ${unit.label}',
};

/// Renders exact amounts supplied by the caller as a supplementary bar.
/// Occurrence verdicts come exclusively from the snapshot. Cumulative
/// comparisons use integer amounts before computing a display ratio.
Widget goalMeter(
  GoalTarget target,
  GoalProgressValue progress, {
  bool? occurrenceAttained,
}) {
  final (actual, limit) = switch ((target, progress)) {
    (DurationGoalTarget t, DurationProgress p) => (
      p.value.inMilliseconds,
      t.duration.inMilliseconds,
    ),
    (QuantityGoalTarget t, QuantityProgress p) when t.unitId == p.unitId => (
      p.minorUnits,
      t.minorUnits,
    ),
    _ => throw StateError('Incompatible goal and progress'),
  };
  final reached = occurrenceAttained ?? actual >= limit;
  // Truncate for display so a near miss never rounds up to 100%.
  final percent = BigInt.from(actual) * BigInt.from(100) ~/ BigInt.from(limit);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('${reached ? "Target reached" : "Below target"} · $percent%'),
      LinearProgressIndicator(value: (actual / limit).clamp(0, 1)),
    ],
  );
}

/// Inline two-step editor or historical chooser. The enclosing route removes
/// the entire review on profile revocation, including unsubmitted drafts.
class GoalDetails extends StatefulWidget {
  /// With [history], only an explicit retained choice can be confirmed.
  const GoalDetails({
    super.key,
    required this.goal,
    required this.unit,
    this.history,
  });

  /// Current definition for the exact target.
  final TaskGoal goal;

  /// Fixed scale for quantities, absent for durations.
  final QuantityUnit? unit;

  /// Exact historical context and observed actual amount for review.
  final ({
    OccurrenceActivitySelection selection,
    OccurrenceGoalRepository authority,
    String actual,
  })?
  history;

  /// Creates an isolated draft for this goal card.
  @override
  State<GoalDetails> createState() => _GoalDetailsState();
}

/// Owns the initial revision token, input and one lazy retained-history read.
class _GoalDetailsState extends State<GoalDetails> {
  /// Original definition frozen while editing, even if a competitor commits.
  late TaskGoal _base;

  /// Null until opened. Replacing the future disconnects obsolete reads.
  Future<List<TaskGoal>>? _rows;

  /// Amount survives validation and repository failures.
  final _draft = TextEditingController();

  /// Explicit selection only. No latest or date-based fallback.
  TaskGoal? _chosen;

  /// Validated proposed amount awaiting confirmation.
  GoalTarget? _proposal;

  /// Local validation feedback.
  String? _error;

  /// Captures the current immutable token and reloads retained definitions.
  void _load() {
    final cubit = context.read<TaskGoalsCubit>();
    setState(() {
      _base = widget.goal;
      _chosen = null;
      _proposal = null;
      _error = null;
      _rows = cubit.repository
          .revisions(_base.id)
          .then((result) => result.fold((f) => throw f, (rows) => rows));
    });
  }

  /// Dismisses a review only after a committed write or explicit close.
  void _close() {
    setState(() {
      _rows = null;
      _draft.clear();
    });
  }

  /// Validates without mutation so the exact normalized amount can be reviewed.
  void _review() {
    try {
      final value = context.read<TaskGoalsCubit>().replacement(
        _base,
        _draft.text,
      );
      setState(() {
        _proposal = value;
        _error = null;
      });
    } on ArgumentError catch (e) {
      setState(() => _error = e.message.toString());
    }
  }

  /// Delegates persistence to the route Cubit and retains failed input.
  Future<void> _confirm() async {
    final cubit = context.read<TaskGoalsCubit>();
    final history = widget.history;
    final saved = history == null
        ? await cubit.revise(_base, _draft.text)
        : await cubit.assign(history.selection, history.authority, _chosen!);
    if (mounted && saved) _close();
  }

  /// Releases the amount controller with its owning card.
  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  /// Keeps review and confirm adjacent to the exact goal and occurrence.
  @override
  Widget build(BuildContext context) {
    final state = context.watch<TaskGoalsCubit>().state;
    final history = widget.history;
    final busy = state.saving || state.loading;
    if (_rows == null) {
      return TextButton(
        onPressed: busy ? null : _load,
        child: Text(
          history == null
              ? 'Target history & edit'
              : 'Choose historical target',
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        const Text(
          'Retained targets',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const Text(
          'New revisions change the current target. Bound occurrences keep their assigned revision.',
        ),
        FutureBuilder<List<TaskGoal>>(
          future: _rows,
          builder: (context, result) {
            if (result.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (result.hasError || result.data!.isEmpty) {
              return TextButton(
                onPressed: busy ? null : _load,
                child: const Text('History unavailable. Retry'),
              );
            }
            if (_base != widget.goal || result.data!.last != _base) {
              return TextButton(
                onPressed: busy ? null : _load,
                child: const Text('Goal changed. Reload before editing.'),
              );
            }
            final pending = _proposal ?? _chosen?.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final row in result.data!.reversed)
                  Builder(
                    builder: (_) {
                      final label =
                          'Revision ${row.revision}${row == _base ? " (current)" : ""} · ${targetLabel(row.value, widget.unit)}';
                      return history == null
                          ? Text(label)
                          : OutlinedButton(
                              onPressed: busy
                                  ? null
                                  : () => setState(() => _chosen = row),
                              child: Text(label),
                            );
                    },
                  ),
                if (history == null && pending == null) ...[
                  TextField(
                    controller: _draft,
                    enabled: !busy,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: widget.unit != null,
                    ),
                    decoration: InputDecoration(
                      labelText:
                          'New target (${widget.unit?.label ?? "whole minutes"})',
                      errorText: _error,
                      errorMaxLines: 4,
                    ),
                  ),
                  FilledButton(
                    onPressed: busy ? null : _review,
                    child: const Text('Review revision'),
                  ),
                ],
                if (pending != null) ...[
                  Text(
                    history == null
                        ? 'Create revision ${_base.revision + 1} for ${targetLabel(pending, widget.unit)}?'
                        : '${history.selection.label}\nOccurrence ${history.selection.occurrence.id}\n${_base.value.kind.name} · ${history.actual}\nPermanently assign revision ${_chosen!.revision} · ${targetLabel(pending, widget.unit)}? This cannot be replaced.',
                  ),
                  if (state.error case final message?)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: busy ? null : _confirm,
                    child: Text(
                      history == null
                          ? 'Confirm revision'
                          : 'Confirm assignment',
                    ),
                  ),
                  if (history == null)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() => _proposal = null),
                      child: const Text('Change amount'),
                    ),
                ],
              ],
            );
          },
        ),
        TextButton(
          onPressed: busy ? null : _close,
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
