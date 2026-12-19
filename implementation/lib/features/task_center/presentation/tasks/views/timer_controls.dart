// Timer controls share the application-scoped workflow; they never own a timer
// counter, repository mutation sequence or persistence subscription themselves.
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';

import '../bloc/timer_cubit.dart';
import '../../activity/occurrence_activity_selection.dart';
import '../../activity/occurrence_activity_picker.dart';
import '../../activity/occurrence_activity_label.dart';
import '../../goals/goal_details.dart' show goalNumber;

/// Renders elapsed saved/live time without rounding through wall-clock labels.
/// [context] localizes digits for display and leaves persisted time untouched.
String formatTimerDuration(Duration value, {BuildContext? context}) {
  final clock =
      '${value.inHours.toString().padLeft(2, '0')}:${value.inMinutes.remainder(60).toString().padLeft(2, '0')}:${value.inSeconds.remainder(60).toString().padLeft(2, '0')}';
  return context == null ? clock : goalNumber(context, clock);
}

/// Resolves localized timer copy for hosts that request it.
String _timerText(
  BuildContext context,
  bool bilingual,
  String english,
  String persian,
) => bilingual && Localizations.maybeLocaleOf(context)?.languageCode == 'fa'
    ? persian
    : english;

/// Presents common timer recovery and command failures in the selected locale.
String _timerFailure(BuildContext context, bool bilingual, String message) {
  if (!bilingual ||
      Localizations.maybeLocaleOf(context)?.languageCode != 'fa') {
    return message;
  }
  return switch (message) {
    'Device clock changed. Resolve the clock review before continuing.' ||
    'Device clock changed. Resolve the saved clock review.' ||
    'Resolve the pending clock review before continuing.' ||
    'Resolve the clock review before closing this interval.' =>
      'ساعت دستگاه تغییر کرده است. پیش از ادامه، بررسی ساعت را انجام دهید.',
    'Unable to save clock evidence. Retry clock review without changing history.' ||
    'Unable to save clock evidence. Retry clock review.' =>
      'ذخیرهٔ اطلاعات ساعت ممکن نبود. بررسی ساعت را دوباره انجام دهید.',
    'Unable to recover timer state. Retry without resetting data.' => 'بازیابی وضعیت زمان‌سنج ممکن نبود. بدون پاک کردن داده‌ها دوباره تلاش کنید.',
    'Timer saved, but its state could not be refreshed. Retry loading it.' =>
      'زمان‌سنج ذخیره شد. برای دیدن وضعیت تازه، دوباره بارگیری کنید.',
    'The active timer changed. Review it and confirm switching again.' ||
    'The active session changed.' ||
    'The running segment changed. Review the current timer.' =>
      'زمان‌سنج فعال تغییر کرده است. وضعیت فعلی را بررسی کنید.',
    'The device clock is earlier than the previous timer end. Correct the clock before resuming.' => 'ساعت دستگاه پیش از پایان قبلی زمان‌سنج است. پیش از ادامه، ساعت را اصلاح کنید.',
    'Local profile changed.' ||
    'The local profile changed. Retry starting the timer.' ||
    'The local profile changed. Retry resuming the timer.' ||
    'The local profile changed. Retry switching timers.' =>
      'نمایهٔ محلی تغییر کرده است. زمان‌سنج را دوباره باز کنید.',
    'Unable to change the timer. Refresh its saved state before retrying.' ||
    'Local persistence failed.' =>
      'به‌روزرسانی زمان‌سنج ممکن نبود. وضعیت ذخیره‌شده را دوباره بارگیری کنید.',
    'The database is busy. Please retry.' =>
      'پایگاه داده مشغول است. دوباره تلاش کنید.',
    _ => message,
  };
}

/// Starts only after confirming the exact active session displayed in the prompt.
/// A concurrent change while the dialog is open is rejected by the Cubit.
/// [occurrenceId] fixes the association; [confirmSelection] rechecks an
/// observed slot after any switch prompt. [selection] carries the token into
/// the atomic write; [canAct] guards profile revocation.
/// [bilingual] uses the dashboard's localized confirmation copy.
Future<void> requestTimerStart(
  BuildContext context,
  TimerCubit timer,
  WorkTarget target, {
  String? occurrenceId,
  Future<bool> Function()? confirmSelection,
  OccurrenceActivitySelection? selection,
  bool Function()? canAct,
  bool bilingual = false,
}) async {
  if (canAct?.call() == false) return;
  final previous = timer.state.active;
  if (previous != null &&
      (previous.target != target || previous.occurrenceId != occurrenceId)) {
    if (!await _confirmSwitch(
      context,
      _timerText(
        context,
        bilingual,
        'Pause the current timer and start the selected activity?',
        'زمان‌سنج فعلی متوقف شود و فعالیت انتخاب‌شده آغاز شود؟',
      ),
      bilingual,
    )) {
      return;
    }
    if (!context.mounted) return;
  }
  if (confirmSelection != null && !await confirmSelection()) return;
  if (!context.mounted || canAct?.call() == false) return;
  await timer.start(
    target,
    occurrenceId: occurrenceId,
    switchFromSessionId: previous?.id,
    selection: selection,
  );
}

/// Resumes an existing paused identity; switching never creates a replacement
/// session or loses its already-recorded intervals.
/// [bilingual] uses the dashboard's localized confirmation copy.
Future<void> requestTimerResume(
  BuildContext context,
  TimerCubit timer,
  String id, {
  bool Function()? canAct,
  bool bilingual = false,
}) async {
  if (canAct?.call() == false) return;
  final previous = timer.state.active;
  if (previous != null && previous.id != id) {
    if (!await _confirmSwitch(
      context,
      _timerText(
        context,
        bilingual,
        'Pause the current timer and resume the selected timer?',
        'زمان‌سنج فعلی متوقف شود و زمان‌سنج انتخاب‌شده ادامه یابد؟',
      ),
      bilingual,
    )) {
      return;
    }
    if (!context.mounted) return;
  }
  if (!context.mounted || canAct?.call() == false) return;
  await timer.resume(id, switchFromSessionId: previous?.id);
}

/// Obtains explicit UI confirmation; cancellation has no persistence side effect.
Future<bool> _confirmSwitch(
  BuildContext context,
  String message,
  bool bilingual,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(
          _timerText(dialog, bilingual, 'Switch timer?', 'تغییر زمان‌سنج؟'),
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(_timerText(dialog, bilingual, 'Cancel', 'انصراف')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(_timerText(dialog, bilingual, 'Switch', 'تغییر')),
          ),
        ],
      ),
    ) ??
    false;

/// Announces changes in recovery and command status without reading elapsed ticks.
/// Each message also stays visible beside the applicable timer controls.
Widget _timerStatusNotice(
  BuildContext context,
  TimerState state,
  bool bilingual,
) {
  final error = state.error;
  if (error == null && !state.clockIssue) return const SizedBox.shrink();
  return Semantics(
    liveRegion: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (error != null)
          Text(
            _timerFailure(context, bilingual, error),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (state.clockIssue)
          Text(
            _timerText(
              context,
              bilingual,
              'Device clock changed. Correct the device clock, then recheck. Saved time is unchanged.',
              'ساعت دستگاه تغییر کرده است. ساعت را اصلاح و دوباره بررسی کنید. زمان ثبت‌شده تغییر نکرده است.',
            ),
          ),
      ],
    ),
  );
}

/// Offers explicit revalidation of the original process anchor without replacing
/// its observation. A durable resolution may require review after restart.
Widget _clockRecheck(
  BuildContext context,
  TimerCubit timer,
  TimerState state,
  bool bilingual,
  bool Function()? canAct,
) => TextButton.icon(
  onPressed: !state.ready || state.busy || canAct?.call() == false
      ? null
      : () {
          if (canAct?.call() != false) timer.recheckClock();
        },
  icon: const Icon(Icons.refresh),
  label: Text(
    _timerText(
      context,
      bilingual,
      'Recheck device clock',
      'بررسی دوبارهٔ ساعت دستگاه',
    ),
  ),
);

/// Parses whole seconds, accepting ordinary, Persian and Arabic-Indic digits.
/// The result is a draft only; the transaction validates the exact interval.
int? _clockSeconds(String value) {
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  final normalized = value.trim().replaceAllMapped(RegExp('[۰-۹٠-٩]'), (match) {
    final digit = match[0]!;
    final index = persian.indexOf(digit);
    return (index >= 0 ? index : arabic.indexOf(digit)).toString();
  });
  if (!RegExp(r'^\d+$').hasMatch(normalized)) return null;
  return int.tryParse(normalized);
}

/// The exact observed open segment/event is captured before showing the dialog.
/// Neither dismissing the dialog nor entering a draft changes recorded time.
Future<void> _reviewClockInterval(
  BuildContext context,
  TimerCubit timer,
  TimerSnapshot snapshot,
  bool bilingual,
  bool Function()? canAct,
) async {
  final segmentId = snapshot.openSegmentId!;
  final eventId = snapshot.clockReviewId!;
  final start = snapshot.runningSince!;
  String secondsText = '';
  String explanation = '';
  final decision = await showDialog<({DateTime? end, String? reason})>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, update) {
        final seconds = _clockSeconds(secondsText);
        // Bound the conversion before multiplying to avoid integer overflow and
        // keep the confirmed end within the supported DateTime/backup range.
        final maxSeconds =
            (8640000000000000 - start.millisecondsSinceEpoch) ~/ 1000;
        final end = seconds == null || seconds <= 0 || seconds > maxSeconds
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                start.millisecondsSinceEpoch + seconds * 1000,
                isUtc: true,
              );
        return AlertDialog(
          title: Text(
            _timerText(
              context,
              bilingual,
              'Resolve uncertain interval',
              'رفع ابهام بازهٔ زمانی',
            ),
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _timerText(
                      context,
                      bilingual,
                      'Only this open interval is uncertain. Previously saved time will be preserved. Confirmed time is your estimate, not a verified clock measurement.',
                      'فقط بازهٔ باز فعلی نامطمئن است. زمان‌های قبلی حفظ می‌شوند. مدت تأییدشده برآورد شماست، نه اندازه‌گیری تأییدشدهٔ ساعت.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${_timerText(context, bilingual, 'Original start (UTC)', 'شروع اصلی (UTC)')}: ${start.toUtc().toIso8601String()}',
                  ),
                  Text(
                    '${_timerText(context, bilingual, 'Saved time', 'زمان ثبت‌شده')}: ${formatTimerDuration(snapshot.recorded, context: bilingual ? context : null)}',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('clock-confirmed-seconds'),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _timerText(
                        context,
                        bilingual,
                        'Confirmed duration (seconds)',
                        'مدت تأییدشده (ثانیه)',
                      ),
                    ),
                    onChanged: (value) => update(() => secondsText = value),
                  ),
                  TextField(
                    key: const ValueKey('clock-confirmed-reason'),
                    decoration: InputDecoration(
                      labelText: _timerText(
                        context,
                        bilingual,
                        'Reason',
                        'دلیل',
                      ),
                    ),
                    maxLines: 2,
                    onChanged: (value) => update(() => explanation = value),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(_timerText(context, bilingual, 'Cancel', 'انصراف')),
            ),
            TextButton(
              key: const ValueKey('clock-discard-interval'),
              onPressed: () => Navigator.pop(dialog, (end: null, reason: null)),
              child: Text(
                _timerText(
                  context,
                  bilingual,
                  'Stop without uncertain time',
                  'پایان بدون ثبت زمان نامطمئن',
                ),
              ),
            ),
            FilledButton(
              key: const ValueKey('clock-confirm-interval'),
              onPressed: end == null || explanation.trim().isEmpty
                  ? null
                  : () {
                      Navigator.pop(dialog, (
                        end: end,
                        reason: explanation.trim(),
                      ));
                    },
              child: Text(
                _timerText(
                  context,
                  bilingual,
                  'Confirm time and stop',
                  'تأیید زمان و پایان',
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
  if (decision == null || !context.mounted || canAct?.call() == false) return;
  await timer.resolveUncertainInterval(
    segmentId: segmentId,
    eventId: eventId,
    confirmedEnd: decision.end,
    reason: decision.reason,
  );
}

/// Exposes terminal recovery only for a durable pending incident belonging to
/// the exact currently displayed runner. Ordinary controls remain blocked.
Widget _clockResolution(
  BuildContext context,
  TimerCubit timer,
  TimerState state,
  bool bilingual,
  bool Function()? canAct,
) {
  final snapshot = state.timers
      .where((t) => t.session.state == TimerSessionState.running)
      .firstOrNull;
  if (snapshot == null ||
      snapshot.clockReviewId == null ||
      snapshot.openSegmentId == null) {
    return const SizedBox.shrink();
  }
  return TextButton.icon(
    key: const ValueKey('clock-resolve-interval'),
    onPressed: !state.ready || state.busy || canAct?.call() == false
        ? null
        : () =>
              _reviewClockInterval(context, timer, snapshot, bilingual, canAct),
    icon: const Icon(Icons.fact_check_outlined),
    label: Text(
      _timerText(
        context,
        bilingual,
        'Resolve uncertain interval',
        'رفع ابهام بازهٔ زمانی',
      ),
    ),
  );
}

/// Running/paused session actions shared by task/subtask and overview views.
class TimerSessionActions extends StatelessWidget {
  /// [overview] gives global controls distinct accessible labels where the same
  /// session also appears in a task row. [timer] is owned by composition.
  /// [bilingual] translates tooltips and switch prompts on the dashboard.
  const TimerSessionActions({
    super.key,
    required this.timer,
    required this.snapshot,
    this.overview = false,
    this.canAct,
    this.bilingual = false,
  });

  /// Shared authoritative workflow and transient display state.
  final TimerCubit timer;

  /// Persisted session to act on, identified explicitly for every command.
  final TimerSnapshot snapshot;

  /// Whether this control is shown in the cross-target retained-timer list.
  final bool overview;

  /// Whether this host supplies English and Persian timer copy.
  final bool bilingual;

  /// Rejects commands originating from a revoked occurrence/profile route.
  final bool Function()? canAct;

  /// Renders actions for the exact saved session; never changes association.
  @override
  Widget build(BuildContext context) {
    final state = timer.state;
    final disabled =
        !state.ready ||
        state.busy ||
        state.clockIssue ||
        canAct?.call() == false;
    final running = snapshot.session.state == TimerSessionState.running;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: _timerText(
            context,
            bilingual,
            overview
                ? (running ? 'Pause saved timer' : 'Resume saved timer')
                : (running ? 'Pause timer' : 'Resume timer'),
            running ? 'توقف موقت زمان‌سنج' : 'ادامهٔ زمان‌سنج',
          ),
          key: ValueKey(
            '${running ? 'pause' : 'resume'}-${snapshot.session.id}',
          ),
          onPressed: disabled
              ? null
              : () {
                  if (canAct?.call() == false) return;
                  if (running) {
                    timer.pause(snapshot.session.id);
                  } else {
                    requestTimerResume(
                      context,
                      timer,
                      snapshot.session.id,
                      canAct: canAct,
                      bilingual: bilingual,
                    );
                  }
                },
          icon: Icon(running ? Icons.pause : Icons.play_arrow),
        ),
        IconButton(
          tooltip: _timerText(
            context,
            bilingual,
            overview ? 'Stop saved timer' : 'Stop timer',
            'پایان زمان‌سنج',
          ),
          key: ValueKey(
            'stop-${overview ? 'overview-' : ''}${snapshot.session.id}',
          ),
          onPressed: disabled
              ? null
              : () {
                  if (canAct?.call() != false) timer.stop(snapshot.session.id);
                },
          icon: const Icon(Icons.stop),
        ),
      ],
    );
  }
}

/// Target-local controls for saved task/subtask forms. Paused sessions are kept
/// visible after navigation/restart; unsaved drafts never create orphan timers.
class TargetTimerControls extends StatelessWidget {
  /// Injects the shared workflow and exactly one persisted work [target].
  /// A non-null [occurrenceId] scopes the retained sessions and new starts.
  /// [bilingual] uses the task editor's localized timer controls.
  const TargetTimerControls({
    super.key,
    required this.timer,
    required this.target,
    this.occurrenceId,
    this.confirmSelection,
    this.selection,
    this.openOccurrence,
    this.readReference,
    this.canAct,
    this.allowNew = true,
    this.bilingual = false,
  });

  /// Composition-owned timer controller; this widget must not close it.
  final TimerCubit timer;

  /// Saved task/subtask association to render and start.
  final WorkTarget target;

  /// Explicit slot for this activity surface, or null for task-wide controls.
  final String? occurrenceId;

  /// Rechecks the selected occurrence before new timer creation.
  final Future<bool> Function()? confirmSelection;

  /// Original token and transaction gate for explicitly scoped starts.
  final OccurrenceActivitySelection? selection;

  /// Opens the same target-locked picker from a task/subtask timer surface.
  final OpenOccurrenceActivity? openOccurrence;

  /// Resolves retained labels from the exact stored association.
  final OccurrenceReferenceReader? readReference;

  /// Revokes actions after a profile transition, including dialog completion.
  final bool Function()? canAct;

  /// Whether this surface permits new activity; retained sessions stay usable.
  final bool allowNew;

  /// Enables English and Persian labels for the task editor.
  final bool bilingual;

  /// Shows saved sessions and the exact association available for a new start.
  @override
  Widget build(BuildContext context) => BlocBuilder<TimerCubit, TimerState>(
    bloc: timer,
    builder: (context, state) {
      final matches = state.timers
          .where(
            (t) =>
                t.session.target == target &&
                (occurrenceId == null ||
                    t.session.occurrenceId == occurrenceId),
          )
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (state.busy) const LinearProgressIndicator(),
          if (!state.ready)
            TextButton(
              onPressed: state.busy ? null : timer.refresh,
              child: Text(
                _timerText(
                  context,
                  bilingual,
                  'Reload timer state',
                  'بارگیری دوبارهٔ وضعیت زمان‌سنج',
                ),
              ),
            ),
          _timerStatusNotice(context, state, bilingual),
          if (state.clockIssue)
            _clockRecheck(context, timer, state, bilingual, canAct),
          if (state.clockIssue && matches.any((t) => t.clockReviewId != null))
            _clockResolution(context, timer, state, bilingual, canAct),
          if (occurrenceId == null && openOccurrence != null)
            TextButton.icon(
              onPressed: state.busy || canAct?.call() == false
                  ? null
                  : () => openOccurrence!(context, target),
              icon: const Icon(Icons.event_available),
              label: Text(
                _timerText(
                  context,
                  bilingual,
                  'Select occurrence activity',
                  'انتخاب فعالیت رخداد',
                ),
              ),
            ),
          if (allowNew &&
              !matches.any((t) => t.session.occurrenceId == occurrenceId))
            TextButton.icon(
              key: ValueKey('start-${target.kind.name}-${target.id}'),
              onPressed:
                  !state.ready ||
                      state.busy ||
                      state.clockIssue ||
                      canAct?.call() == false
                  ? null
                  : () => requestTimerStart(
                      context,
                      timer,
                      target,
                      occurrenceId: occurrenceId,
                      confirmSelection: confirmSelection,
                      selection: selection,
                      canAct: canAct,
                      bilingual: bilingual,
                    ),
              icon: const Icon(Icons.play_arrow),
              label: Text(
                _timerText(context, bilingual, 'Start timer', 'شروع زمان‌سنج'),
              ),
            ),
          for (final snapshot in matches)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${snapshot.session.state == TimerSessionState.running ? _timerText(context, bilingual, 'Running', 'فعال') : _timerText(context, bilingual, 'Paused', 'متوقف‌شده')}: '
                        '${state.clockIssue && snapshot.session.state == TimerSessionState.running ? _timerText(context, bilingual, 'Clock review required', 'بررسی ساعت لازم است') : formatTimerDuration(snapshot.session.state == TimerSessionState.running ? state.elapsed : snapshot.recorded, context: bilingual ? context : null)}',
                      ),
                      if (snapshot.reconstructed &&
                          snapshot.session.state == TimerSessionState.running)
                        Text(
                          _timerText(
                            context,
                            bilingual,
                            'Includes reconstructed wall-clock time',
                            'شامل زمان بازسازی‌شده از ساعت دستگاه',
                          ),
                        ),
                      if (snapshot.session.occurrenceId case final id?)
                        if (selection != null)
                          Text(selection!.label)
                        else
                          OccurrenceActivityLabel(
                            target: target,
                            occurrenceId: id,
                            readReference: readReference,
                          ),
                    ],
                  ),
                ),
                TimerSessionActions(
                  timer: timer,
                  snapshot: snapshot,
                  canAct: canAct,
                  bilingual: bilingual,
                ),
              ],
            ),
        ],
      );
    },
  );
}

/// Cross-target access to every retained timer, including paused subtasks whose
/// task form is no longer open. Bounded height preserves access to the main view.
class TimerOverview extends StatelessWidget {
  /// Injects a composition-owned controller and optional target filter.
  /// [bilingual] enables English and Persian labels; [prominent] gives the
  /// History workspace a larger elapsed display without changing commands.
  const TimerOverview({
    super.key,
    required this.timer,
    this.target,
    this.occurrenceId,
    this.canAct,
    this.readReference,
    this.bilingual = false,
    this.prominent = false,
  });

  /// Shared workflow; this view owns no subscriptions outside BlocBuilder.
  final TimerCubit timer;

  /// Optional exact target; omitted shows all running/paused sessions.
  final WorkTarget? target;

  /// Optional exact occurrence filter; never matches by activity date.
  final String? occurrenceId;

  /// Profile-lifecycle guard for a scoped history route.
  final bool Function()? canAct;

  /// Historical reference reader for already linked retained sessions.
  final OccurrenceReferenceReader? readReference;

  /// Whether this host uses the dashboard's localized timer presentation.
  final bool bilingual;

  /// Opt-in larger flat history tiles; other existing hosts retain their layout.
  final bool prominent;

  /// Shows retained sessions and their persisted associations.
  @override
  Widget build(BuildContext context) => BlocBuilder<TimerCubit, TimerState>(
    bloc: timer,
    builder: (context, state) {
      final snapshots = state.timers
          .where(
            (s) =>
                (target == null || s.session.target == target) &&
                (occurrenceId == null ||
                    s.session.occurrenceId == occurrenceId),
          )
          .toList();
      final theme = Theme.of(context);
      // More vertical room for the elapsed display and scaled labels. The
      // retained list stays scrollable when multiple sessions are paused.
      final tileHeight = prominent
          ? 100.0 +
                (MediaQuery.textScalerOf(context).scale(14) - 14)
                        .clamp(0, 60)
                        .toDouble() *
                    2
          : 76.0;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (state.busy) const LinearProgressIndicator(),
          _timerStatusNotice(context, state, bilingual),
          if (!state.ready)
            TextButton(
              onPressed: state.busy ? null : timer.refresh,
              child: Text(
                _timerText(
                  context,
                  bilingual,
                  'Reload timer state',
                  'بارگیری دوبارهٔ وضعیت زمان‌سنج',
                ),
              ),
            ),
          if (state.clockIssue)
            _clockRecheck(context, timer, state, bilingual, canAct),
          if (state.clockIssue && snapshots.any((t) => t.clockReviewId != null))
            _clockResolution(context, timer, state, bilingual, canAct),
          if (snapshots.any(
            (t) =>
                t.reconstructed && t.session.state == TimerSessionState.running,
          ))
            Text(
              _timerText(
                context,
                bilingual,
                'Running estimate includes reconstructed wall-clock time',
                'برآورد زمان‌سنج فعال شامل زمان بازسازی‌شده از ساعت دستگاه است',
              ),
            ),
          if (snapshots.isNotEmpty)
            SizedBox(
              height: tileHeight * (snapshots.length == 1 ? 1 : 2),
              child: ListView(
                primary: prominent ? false : null,
                children: [
                  for (final snapshot in snapshots)
                    ListTile(
                      key: ValueKey('retained-${snapshot.session.id}'),
                      dense: !prominent,
                      tileColor: prominent ? theme.colorScheme.surface : null,
                      shape: prominent
                          ? RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: theme.colorScheme.outlineVariant,
                              ),
                            )
                          : null,
                      title: Text(
                        '${snapshot.label} (${_timerText(context, bilingual, snapshot.session.state.name, snapshot.session.state == TimerSessionState.running ? 'فعال' : 'متوقف‌شده')})',
                        maxLines: prominent ? 2 : null,
                        overflow: prominent ? TextOverflow.ellipsis : null,
                      ),
                      subtitle: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.clockIssue &&
                                    snapshot.session.state ==
                                        TimerSessionState.running
                                ? _timerText(
                                    context,
                                    bilingual,
                                    'Clock review required',
                                    'بررسی ساعت لازم است',
                                  )
                                : formatTimerDuration(
                                    snapshot.session.state ==
                                            TimerSessionState.running
                                        ? state.elapsed
                                        : snapshot.recorded,
                                    context: bilingual ? context : null,
                                  ),
                            style: prominent
                                ? theme.textTheme.titleLarge
                                : null,
                          ),
                          if (snapshot.session.occurrenceId case final id?)
                            OccurrenceActivityLabel(
                              target: snapshot.session.target,
                              occurrenceId: id,
                              readReference: readReference,
                              maxLines: 2,
                            ),
                        ],
                      ),
                      trailing: TimerSessionActions(
                        timer: timer,
                        snapshot: snapshot,
                        overview: true,
                        canAct: canAct,
                        bilingual: bilingual,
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
