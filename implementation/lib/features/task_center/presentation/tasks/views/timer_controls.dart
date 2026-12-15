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

/// Renders elapsed saved/live time without rounding through wall-clock labels.
String formatTimerDuration(Duration value) =>
    '${value.inHours.toString().padLeft(2, '0')}:${value.inMinutes.remainder(60).toString().padLeft(2, '0')}:${value.inSeconds.remainder(60).toString().padLeft(2, '0')}';

/// Resolves localized timer copy for hosts that request it.
String _timerText(
  BuildContext context,
  bool bilingual,
  String english,
  String persian,
) => bilingual && Localizations.maybeLocaleOf(context)?.languageCode == 'fa'
    ? persian
    : english;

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

/// Offers a read-only clock recheck on both retained-timer surfaces.
/// Samples the existing process-local anchor without restarting observation;
/// it does not authorize an uncertain close or a historical correction.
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
          if (state.error != null)
            Text(
              state.error!,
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
          if (state.clockIssue)
            _clockRecheck(context, timer, state, bilingual, canAct),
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
                        '${state.clockIssue && snapshot.session.state == TimerSessionState.running ? _timerText(context, bilingual, 'Clock review required', 'بررسی ساعت لازم است') : formatTimerDuration(snapshot.session.state == TimerSessionState.running ? state.elapsed : snapshot.recorded)}',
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
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(state.error!),
            ),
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
            Text(
              _timerText(
                context,
                bilingual,
                'Device clock changed. Correct the device clock, then recheck. Saved time is unchanged.',
                'ساعت دستگاه تغییر کرده است. ساعت را اصلاح و دوباره بررسی کنید. زمان ثبت‌شده تغییر نکرده است.',
              ),
            ),
          if (state.clockIssue)
            _clockRecheck(context, timer, state, bilingual, canAct),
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
