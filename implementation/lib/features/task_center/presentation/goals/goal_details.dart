import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/task_goal.dart';
import '../activity/occurrence_activity_selection.dart';
import '../../domain/repositories/task_goal_repository.dart';
import 'quantity_input.dart';
import 'task_goals_cubit.dart';

/// Selects interface text using the actual application locale, not directionality.
String goalText(BuildContext context, String english, String persian) =>
    Localizations.localeOf(context).languageCode == 'fa' ? persian : english;

/// Localizes known goal validation/workflow messages without translating saved
/// text or guessing at an unknown failure. Unknown sanitized messages retain
/// their original meaning; localization never changes persistence results.
String goalErrorText(BuildContext context, String message) {
  if (Localizations.localeOf(context).languageCode != 'fa') return message;
  final precision = RegExp(
    r'^Enter a positive number with up to (\d+) decimal places\.$',
  ).firstMatch(message);
  if (precision != null) {
    return 'عددی مثبت با حداکثر ${precision[1]} رقم اعشار وارد کنید.';
  }
  return switch (message) {
    'The amount must be positive and within the supported range.' =>
      'مقدار باید مثبت و در محدودهٔ مجاز باشد.',
    'Invalid measurement unit.' => 'واحد اندازه‌گیری معتبر نیست.',
    'Duration exceeds the supported range.' =>
      'مدت زمان از محدودهٔ مجاز بیشتر است.',
    'Goal changed. Reload before editing.' =>
      'هدف تغییر کرده است. پیش از ویرایش دوباره بارگیری کنید.',
    'Goal changed. Reload before recording progress.' =>
      'هدف تغییر کرده است. پیش از ثبت پیشرفت دوباره بارگیری کنید.',
    'Reload the goal before recording progress.' =>
      'پیش از ثبت پیشرفت، هدف را دوباره بارگیری کنید.',
    'Reload the original quantity entry before correcting.' =>
      'پیش از اصلاح، رکورد اصلی مقدار را دوباره بارگیری کنید.',
    'Progress cannot become negative.' => 'پیشرفت نمی‌تواند منفی شود.',
    'The operation conflicts with existing records or relationships.' =>
      'عملیات با رکوردها یا ارتباط‌های موجود ناسازگار است.',
    'The database is busy. Please retry.' =>
      'پایگاه داده مشغول است. دوباره تلاش کنید.',
    'Local persistence failed.' => 'ذخیره‌سازی محلی ناموفق بود.',
    'Progress exceeds the supported integer range.' =>
      'پیشرفت از محدودهٔ عددی مجاز بیشتر است.',
    'Correction belongs to another progress scope.' =>
      'اصلاح به دامنهٔ پیشرفت دیگری تعلق دارد.',
    'Goal access changed. Reopen the goal.' =>
      'دسترسی به هدف تغییر کرده است. هدف را دوباره باز کنید.',
    'Reload the selected occurrence and goal.' =>
      'رخداد و هدف انتخاب‌شده را دوباره بارگیری کنید.',
    'Occurrence unavailable. Select it again.' =>
      'رخداد در دسترس نیست. دوباره آن را انتخاب کنید.',
    'The correction does not belong to this occurrence.' =>
      'اصلاح به این رخداد تعلق ندارد.',
    'Unable to load or save goals. Please retry.' =>
      'بارگیری یا ذخیرهٔ اهداف ممکن نیست. دوباره تلاش کنید.',
    _ => message,
  };
}

/// Localizes a canonical decimal string for display only. Do not feed localized
/// identifiers or user-authored labels through this function.
String goalNumber(BuildContext context, String canonical) {
  if (Localizations.localeOf(context).languageCode != 'fa') return canonical;
  return canonical.replaceAllMapped(RegExp(r'[0-9.]'), (match) {
    final character = match[0]!;
    return character == '.'
        ? '٫'
        : String.fromCharCode(0x06f0 + int.parse(character));
  });
}

/// Preserves millisecond precision even for short corrected intervals.
/// A supplied [context] localizes unit labels without changing the amount.
String elapsedLabel(Duration d, {BuildContext? context}) {
  final seconds =
      '${d.inSeconds.remainder(60)}${d.inMilliseconds % 1000 == 0 ? '' : '.${(d.inMilliseconds % 1000).toString().padLeft(3, '0')}'}';
  if (context != null && Localizations.localeOf(context).languageCode == 'fa') {
    return '${goalNumber(context, d.inMinutes.toString())} دقیقه ${goalNumber(context, seconds)} ثانیه';
  }
  return '${d.inMinutes}m ${seconds}s';
}

/// Presents a retained or current amount using its fixed [unit] scale.
/// A supplied [context] localizes display-only labels.
String targetLabel(
  GoalTarget value,
  QuantityUnit? unit, {
  BuildContext? context,
}) => switch (value) {
  DurationGoalTarget v => elapsedLabel(v.duration, context: context),
  QuantityGoalTarget v =>
    unit == null
        ? (context == null
              ? 'Unit unavailable'
              : goalText(context, 'Unit unavailable', 'واحد در دسترس نیست'))
        : '${context == null ? formatQuantity(v.minorUnits, unit.decimalPlaces) : goalNumber(context, formatQuantity(v.minorUnits, unit.decimalPlaces))} ${unit.label}',
};

/// Renders exact amounts supplied by the caller as a supplementary bar.
/// Occurrence verdicts come exclusively from the snapshot. Cumulative
/// comparisons use integer amounts before computing a display ratio. The
/// visible verdict remains readable independently of the bar and its color.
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
  // Flutter progress semantics accept only 0–100%. The adjacent text still
  // exposes the exact attainment percentage, including overachievement.
  final meterPercent = percent < BigInt.zero
      ? BigInt.zero
      : percent > BigInt.from(100)
      ? BigInt.from(100)
      : percent;
  return Builder(
    builder: (context) {
      final theme = Theme.of(context);
      final verdict = reached
          ? goalText(context, 'Target reached', 'هدف محقق شد')
          : goalText(context, 'Below target', 'کمتر از هدف');
      final label = '$verdict · ${goalNumber(context, percent.toString())}%';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  reached ? Icons.check_circle_outline : Icons.flag_outlined,
                  size: 18,
                  color: theme.colorScheme.secondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: (actual / limit).clamp(0, 1),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            semanticsLabel: verdict,
            // Flutter parses range semantics as canonical numeric values.
            // Localize the visible label, not this machine-readable percent.
            semanticsValue: '$meterPercent%',
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
          ),
        ],
      );
    },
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
              ? goalText(
                  context,
                  'Target history & edit',
                  'تاریخچه و ویرایش هدف',
                )
              : goalText(
                  context,
                  'Choose historical target',
                  'انتخاب هدف تاریخی',
                ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        Text(
          goalText(context, 'Retained targets', 'هدف‌های ثبت‌شده'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Text(
          goalText(
            context,
            'New revisions change the current target. Bound occurrences keep their assigned revision.',
            'نسخه‌های جدید هدف فعلی را تغییر می‌دهند. رخدادهای مرتبط نسخهٔ اختصاص‌یافته را حفظ می‌کنند.',
          ),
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
                child: Text(
                  goalText(
                    context,
                    'History unavailable. Retry',
                    'تاریخچه در دسترس نیست. تلاش دوباره',
                  ),
                ),
              );
            }
            if (_base != widget.goal || result.data!.last != _base) {
              return TextButton(
                onPressed: busy ? null : _load,
                child: Text(
                  goalText(
                    context,
                    'Goal changed. Reload before editing.',
                    'هدف تغییر کرده است. پیش از ویرایش دوباره بارگیری کنید.',
                  ),
                ),
              );
            }
            final pending = _proposal ?? _chosen?.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final row in result.data!.reversed)
                  Builder(
                    builder: (_) {
                      final label = goalText(
                        context,
                        'Revision ${row.revision}${row == _base ? " (current)" : ""} · ${targetLabel(row.value, widget.unit)}',
                        'نسخهٔ ${row.revision}${row == _base ? " (فعلی)" : ""} · ${targetLabel(row.value, widget.unit, context: context)}',
                      );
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
                      labelText: goalText(
                        context,
                        'New target (${widget.unit?.label ?? "whole minutes"})',
                        'هدف جدید (${widget.unit?.label ?? "دقیقهٔ کامل"})',
                      ),
                      errorText: _error == null
                          ? null
                          : goalErrorText(context, _error!),
                      errorMaxLines: 4,
                    ),
                  ),
                  FilledButton(
                    onPressed: busy ? null : _review,
                    child: Text(
                      goalText(context, 'Review revision', 'بازبینی نسخه'),
                    ),
                  ),
                ],
                if (pending != null) ...[
                  if (history == null)
                    Text(
                      goalText(
                        context,
                        'Current target · ${targetLabel(_base.value, widget.unit, context: context)}',
                        'هدف فعلی · ${targetLabel(_base.value, widget.unit, context: context)}',
                      ),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  Text(
                    history == null
                        ? goalText(
                            context,
                            'Create revision ${_base.revision + 1} for ${targetLabel(pending, widget.unit)}?',
                            'نسخهٔ ${_base.revision + 1} با هدف ${targetLabel(pending, widget.unit, context: context)} ایجاد شود؟',
                          )
                        : goalText(
                            context,
                            '${history.selection.label}\nOccurrence ${history.selection.occurrence.id}\n${_base.value.kind.name} · ${history.actual}\nPermanently assign revision ${_chosen!.revision} · ${targetLabel(pending, widget.unit)}? This cannot be replaced.',
                            '${history.selection.label}\nرخداد ${history.selection.occurrence.id}\n${history.actual}\nنسخهٔ ${_chosen!.revision} · ${targetLabel(pending, widget.unit, context: context)} به‌طور دائمی اختصاص یابد؟ قابل جایگزینی نیست.',
                          ),
                  ),
                  if (state.error case final message?)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        goalErrorText(context, message),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: busy ? null : _confirm,
                    child: Text(
                      history == null
                          ? goalText(context, 'Confirm revision', 'تأیید نسخه')
                          : goalText(
                              context,
                              'Confirm assignment',
                              'تأیید اختصاص',
                            ),
                    ),
                  ),
                  if (history == null)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() => _proposal = null),
                      child: Text(
                        goalText(context, 'Change amount', 'تغییر مقدار'),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
        TextButton(
          onPressed: busy ? null : _close,
          child: Text(goalText(context, 'Cancel', 'انصراف')),
        ),
      ],
    );
  }
}
