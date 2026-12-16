import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/task_goal.dart';
import '../../domain/repositories/task_goal_repository.dart';
import 'goal_details.dart';
import 'quantity_input.dart';
import 'task_goals_cubit.dart';

/// Lazy read-only audit view and explicit signed correction editor for one
/// cumulative quantity goal. The route Cubit owns writes and progress; this
/// widget never calculates an alternative authoritative total.
final class CumulativeQuantityHistory extends StatefulWidget {
  /// [goal] identifies the current cumulative definition, [unit] supplies the
  /// fixed scale, and [progress] signals committed observation changes.
  const CumulativeQuantityHistory({
    super.key,
    required this.goal,
    required this.unit,
    required this.progress,
  });

  /// Current goal identity and revision; old records preserve their revision.
  final TaskGoal goal;

  /// Owned unit definition used for exact input and display.
  final QuantityUnit unit;

  /// Observed repository progress; null while its stream reconnects.
  final QuantityProgress? progress;

  /// Owns the lazy read and correction draft, not the repository.
  @override
  State<CumulativeQuantityHistory> createState() =>
      _CumulativeQuantityHistoryState();
}

/// Keeps the chosen original, amount and explicit sign across failed writes.
/// Replacing the future disconnects obsolete history reads from the view.
final class _CumulativeQuantityHistoryState
    extends State<CumulativeQuantityHistory> {
  /// Null until the user opens history.
  Future<CumulativeQuantityPage>? _history;

  /// Exclusive cursor for this page; null represents the newest page.
  GoalProgressRecord? _before;

  /// Previous page cursors; only one bounded page of audit rows is rendered.
  final _newerPages = <GoalProgressRecord?>[];

  /// Retained exact original selected for correction.
  GoalProgressRecord? _original;

  /// Null until the user explicitly chooses an additive or subtractive entry.
  bool? _subtract;

  /// User-entered positive magnitude, retained on failure.
  final _amount = TextEditingController();

  /// Prevents double submission before the next busy frame.
  bool _submitting = false;

  /// Reads one bounded page from the repository. No local total is calculated.
  Future<CumulativeQuantityPage> _read() async {
    final cubit = context.read<TaskGoalsCubit>();
    final result = await cubit.repository.cumulativeHistoryPage(
      widget.goal.id,
      before: _before,
    );
    return result.fold<CumulativeQuantityPage>(
      (_) => throw StateError('Quantity history unavailable.'),
      (page) => page,
    );
  }

  /// Resets navigation without modifying any committed record or goal total.
  void _resetPage() {
    _before = null;
    _newerPages.clear();
  }

  /// Advances using the last visible immutable row, retaining the prior cursor.
  void _older(GoalProgressRecord last) {
    setState(() {
      _newerPages.add(_before);
      _before = last;
      _history = _read();
    });
  }

  /// Returns to the preceding newer page, without using unstable SQL offsets.
  void _newer() {
    if (_newerPages.isEmpty) {
      return;
    }
    setState(() {
      _before = _newerPages.removeLast();
      _history = _read();
    });
  }

  /// Starts or refreshes the lazy read and publishes the Future synchronously.
  /// setState's callback must return void, not the Future assigned to the field.
  void _reload() {
    final history = _read();
    setState(() {
      _history = history;
    });
  }

  /// Refreshes an already open history when a committed observation changes.
  /// QuantityProgress objects are newly observed even when their net value is
  /// unchanged, so a net-zero batch need not hide its audit records.
  @override
  void didUpdateWidget(covariant CumulativeQuantityHistory oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.goal.id != widget.goal.id) {
      // A replacement goal must never inherit the old correction or cursor.
      _clearDraft();
      _resetPage();
      _history = null;
    }
    if (_history != null &&
        (oldWidget.goal != widget.goal ||
            !identical(oldWidget.progress, widget.progress))) {
      _history = _read();
    }
  }

  /// Clears the selected draft only on explicit cancellation or committed save.
  void _clearDraft() {
    _original = null;
    _subtract = null;
    _amount.clear();
  }

  /// Submits the exact displayed original and selected sign through the Cubit.
  /// A failed transaction keeps the draft; a successful one refreshes history.
  Future<void> _submit(GoalProgressRecord original, bool subtract) async {
    if (_submitting) return;
    final cubit = context.read<TaskGoalsCubit>();
    final draft = _amount.text;
    setState(() => _submitting = true);
    try {
      final saved = await cubit.correctCumulative(
        widget.goal,
        original,
        draft,
        widget.unit,
        subtract: subtract,
      );
      if (mounted && saved) {
        setState(() {
          _clearDraft();
          // A correction is appended; return to the newest page to show it.
          _resetPage();
          _history = _read();
        });
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  /// Disposes the correction controller with this route-owned widget.
  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  /// Builds bilingual, wrapping audit rows. Existing original IDs and UTC
  /// instants remain legible and are never localized as numeric amounts.
  @override
  Widget build(BuildContext context) {
    final state = context.watch<TaskGoalsCubit>().state;
    final busy = state.saving || state.loading || _submitting;
    if (_history == null) {
      return TextButton.icon(
        key: const ValueKey('open-cumulative-quantity-history'),
        onPressed: busy ? null : _reload,
        icon: const Icon(Icons.history),
        label: Text(
          goalText(
            context,
            'Quantity history & corrections',
            'تاریخچه و اصلاح مقادیر',
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        Text(
          goalText(
            context,
            'Cumulative quantity history',
            'تاریخچهٔ مقدار تجمعی',
          ),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          goalText(
            context,
            'Corrections append a signed amount; original entries and target revisions are retained.',
            'اصلاح، مقداری با علامت ثبت می‌کند؛ رکوردهای اصلی و نسخه‌های هدف حفظ می‌شوند.',
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: busy ? null : _reload,
              child: Text(
                goalText(context, 'Refresh history', 'تازه‌سازی تاریخچه'),
              ),
            ),
            TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                      _clearDraft();
                      _resetPage();
                      _history = null;
                    }),
              child: Text(goalText(context, 'Close history', 'بستن تاریخچه')),
            ),
          ],
        ),
        FutureBuilder<CumulativeQuantityPage>(
          future: _history,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return Text(
                goalText(
                  context,
                  'Quantity history unavailable. Refresh to retry.',
                  'تاریخچهٔ مقدار در دسترس نیست. برای تلاش دوباره تازه‌سازی کنید.',
                ),
              );
            }
            final page = snapshot.data!;
            final rows = page.rows;
            if (rows.isEmpty && _newerPages.isEmpty) {
              return Text(
                goalText(
                  context,
                  'No recorded quantity yet.',
                  'هنوز مقداری ثبت نشده است.',
                ),
              );
            }
            final original = _original;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    TextButton(
                      key: const ValueKey('quantity-history-newer'),
                      onPressed: busy || original != null || _newerPages.isEmpty
                          ? null
                          : _newer,
                      child: Text(
                        goalText(context, 'Newer entries', 'رکوردهای جدیدتر'),
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('quantity-history-older'),
                      onPressed:
                          busy ||
                              original != null ||
                              !page.hasOlder ||
                              rows.isEmpty
                          ? null
                          : () => _older(rows.last),
                      child: Text(
                        goalText(context, 'Older entries', 'رکوردهای قدیمی‌تر'),
                      ),
                    ),
                    Text(
                      goalText(
                        context,
                        'Page ${_newerPages.length + 1}',
                        'صفحهٔ ${goalNumber(context, (_newerPages.length + 1).toString())}',
                      ),
                    ),
                  ],
                ),
                if (original != null && !rows.contains(original))
                  TextButton(
                    onPressed: busy ? null : () => setState(_clearDraft),
                    child: Text(
                      goalText(
                        context,
                        'Selected entry is outside this page. Cancel correction to browse again.',
                        'رکورد انتخاب‌شده خارج از این صفحه است. برای مرور دوباره، اصلاح را لغو کنید.',
                      ),
                    ),
                  ),
                for (final row in rows) _row(context, row, busy),
              ],
            );
          },
        ),
      ],
    );
  }

  /// Displays the signed value, revision and original identity. Only original
  /// positive entries offer a correction action; a correction never targets a
  /// different goal or rewrites the original quantity.
  Widget _row(BuildContext context, GoalProgressRecord row, bool busy) {
    final amount = goalNumber(
      context,
      formatQuantity(row.delta, widget.unit.decimalPlaces),
    );
    final signed = row.delta > 0 ? '+$amount' : amount;
    return Card(
      key: ValueKey('cumulative-quantity-row-${row.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$signed ${widget.unit.label}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(
              goalText(
                context,
                'Revision ${row.goalRevision}',
                'نسخهٔ ${row.goalRevision}',
              ),
            ),
            Text(
              row.recordedAt.toUtc().toIso8601String(),
              textDirection: TextDirection.ltr,
            ),
            if (row.correctionOf case final id?)
              Text(goalText(context, 'Correction of $id', 'اصلاح رکورد $id'))
            else ...[
              Text(
                goalText(
                  context,
                  'Original: ${row.id}',
                  'رکورد اصلی: ${row.id}',
                ),
              ),
              if (_original == row)
                _editor(context, row, busy)
              else
                TextButton(
                  key: ValueKey('correct-cumulative-${row.id}'),
                  onPressed: busy || _original != null || row.delta <= 0
                      ? null
                      : () => setState(() => _original = row),
                  child: Text(
                    goalText(context, 'Correct entry', 'اصلاح رکورد'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// Requires an explicit sign and amount for the selected original. No new
  /// activity is created by merely editing, selecting or dismissing the draft.
  Widget _editor(BuildContext context, GoalProgressRecord original, bool busy) {
    final subtract = _subtract;
    final error = context.watch<TaskGoalsCubit>().state.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('cumulative-correction-amount'),
          controller: _amount,
          enabled: !busy,
          keyboardType: TextInputType.numberWithOptions(
            decimal: widget.unit.decimalPlaces > 0,
          ),
          decoration: InputDecoration(
            labelText: goalText(context, 'Correction amount', 'مقدار اصلاح'),
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              key: const ValueKey('cumulative-correction-add'),
              label: Text(goalText(context, 'Add', 'افزودن')),
              selected: subtract == false,
              onSelected: busy
                  ? null
                  : (_) => setState(() => _subtract = false),
            ),
            ChoiceChip(
              key: const ValueKey('cumulative-correction-subtract'),
              label: Text(goalText(context, 'Subtract', 'کاستن')),
              selected: subtract == true,
              onSelected: busy ? null : (_) => setState(() => _subtract = true),
            ),
          ],
        ),
        if (error != null)
          Text(
            goalErrorText(context, error),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        FilledButton(
          key: const ValueKey('save-cumulative-correction'),
          onPressed: busy || subtract == null
              ? null
              : () => _submit(original, subtract),
          child: Text(goalText(context, 'Save correction', 'ذخیرهٔ اصلاح')),
        ),
        TextButton(
          onPressed: busy ? null : () => setState(_clearDraft),
          child: Text(goalText(context, 'Cancel', 'انصراف')),
        ),
      ],
    );
  }
}
