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

/// Starts only after confirming the exact active session displayed in the prompt.
/// A concurrent change while the dialog is open is rejected by the Cubit.
/// [occurrenceId] fixes the association; [confirmSelection] rechecks an
/// observed slot after any switch prompt. [selection] carries the token into
/// the atomic write; [canAct] guards profile revocation.
Future<void> requestTimerStart(
  BuildContext context,
  TimerCubit timer,
  WorkTarget target, {
  String? occurrenceId,
  Future<bool> Function()? confirmSelection,
  OccurrenceActivitySelection? selection,
  bool Function()? canAct,
}) async {
  if (canAct?.call() == false) return;
  final previous = timer.state.active;
  if (previous != null &&
      (previous.target != target || previous.occurrenceId != occurrenceId)) {
    if (!await _confirmSwitch(
      context,
      'Pause the current timer and start the selected activity?',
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
Future<void> requestTimerResume(
  BuildContext context,
  TimerCubit timer,
  String id, {
  bool Function()? canAct,
}) async {
  if (canAct?.call() == false) return;
  final previous = timer.state.active;
  if (previous != null && previous.id != id) {
    if (!await _confirmSwitch(
      context,
      'Pause the current timer and resume the selected timer?',
    )) {
      return;
    }
    if (!context.mounted) return;
  }
  if (!context.mounted || canAct?.call() == false) return;
  await timer.resume(id, switchFromSessionId: previous?.id);
}

/// Obtains explicit UI confirmation; cancellation has no persistence side effect.
Future<bool> _confirmSwitch(BuildContext context, String message) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Switch timer?'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Switch'),
          ),
        ],
      ),
    ) ??
    false;

/// Running/paused session actions shared by task/subtask and overview views.
class TimerSessionActions extends StatelessWidget {
  /// [overview] gives global controls distinct accessible labels where the same
  /// session also appears in a task row. [timer] is owned by composition.
  const TimerSessionActions({
    super.key,
    required this.timer,
    required this.snapshot,
    this.overview = false,
    this.canAct,
  });

  /// Shared authoritative workflow and transient display state.
  final TimerCubit timer;

  /// Persisted session to act on, identified explicitly for every command.
  final TimerSnapshot snapshot;

  /// Whether this control is shown in the cross-target retained-timer list.
  final bool overview;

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
          tooltip: overview
              ? (running ? 'Pause saved timer' : 'Resume saved timer')
              : (running ? 'Pause timer' : 'Resume timer'),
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
                    );
                  }
                },
          icon: Icon(running ? Icons.pause : Icons.play_arrow),
        ),
        IconButton(
          tooltip: overview ? 'Stop saved timer' : 'Stop timer',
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
              child: const Text('Reload timer state'),
            ),
          if (state.error != null)
            Text(
              state.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (state.clockIssue)
            const Text(
              'Device clock changed. Elapsed time needs review; no history has been adjusted.',
            ),
          if (occurrenceId == null && openOccurrence != null)
            TextButton.icon(
              onPressed: state.busy || canAct?.call() == false
                  ? null
                  : () => openOccurrence!(context, target),
              icon: const Icon(Icons.event_available),
              label: const Text('Select occurrence activity'),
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
                    ),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start timer'),
            ),
          for (final snapshot in matches)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${snapshot.session.state == TimerSessionState.running ? 'Running' : 'Paused'}: '
                        '${state.clockIssue && snapshot.session.state == TimerSessionState.running ? 'Clock review required' : formatTimerDuration(snapshot.session.state == TimerSessionState.running ? state.elapsed : snapshot.recorded)}',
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
  const TimerOverview({
    super.key,
    required this.timer,
    this.target,
    this.occurrenceId,
    this.canAct,
    this.readReference,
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
              child: const Text('Reload timer state'),
            ),
          if (state.clockIssue)
            const Text(
              'Device clock changed. Timer data is unchanged; clock recovery needs review.',
            ),
          if (snapshots.isNotEmpty)
            SizedBox(
              height: snapshots.length == 1 ? 76 : 152,
              child: ListView(
                children: [
                  for (final snapshot in snapshots)
                    ListTile(
                      key: ValueKey('retained-${snapshot.session.id}'),
                      dense: true,
                      title: Text(
                        '${snapshot.label} (${snapshot.session.state.name})',
                      ),
                      subtitle: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.clockIssue &&
                                    snapshot.session.state ==
                                        TimerSessionState.running
                                ? 'Clock review required'
                                : formatTimerDuration(
                                    snapshot.session.state ==
                                            TimerSessionState.running
                                        ? state.elapsed
                                        : snapshot.recorded,
                                  ),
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
