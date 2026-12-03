// Timer controls share the application-scoped workflow; they never own a timer
// counter, repository mutation sequence or persistence subscription themselves.
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';

import '../bloc/timer_cubit.dart';

/// Renders elapsed saved/live time without rounding through wall-clock labels.
String formatTimerDuration(Duration value) =>
    '${value.inHours.toString().padLeft(2, '0')}:${value.inMinutes.remainder(60).toString().padLeft(2, '0')}:${value.inSeconds.remainder(60).toString().padLeft(2, '0')}';

/// Starts only after confirming the exact active session displayed in the prompt.
/// A concurrent change while the dialog is open is rejected by the Cubit.
Future<void> requestTimerStart(
  BuildContext context,
  TimerCubit timer,
  WorkTarget target,
) async {
  final previous = timer.state.active;
  if (previous != null && previous.target != target) {
    if (!await _confirmSwitch(
      context,
      'Pause the current timer and start this task or subtask?',
    )) {
      return;
    }
    if (!context.mounted) return;
  }
  await timer.start(target, switchFromSessionId: previous?.id);
}

/// Resumes an existing paused identity; switching never creates a replacement
/// session or loses its already-recorded intervals.
Future<void> requestTimerResume(
  BuildContext context,
  TimerCubit timer,
  String id,
) async {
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
  });

  /// Shared authoritative workflow and transient display state.
  final TimerCubit timer;

  /// Persisted session to act on, identified explicitly for every command.
  final TimerSnapshot snapshot;

  /// Whether this control is shown in the cross-target retained-timer list.
  final bool overview;
  @override
  Widget build(BuildContext context) {
    final state = timer.state;
    final disabled = !state.ready || state.busy || state.clockIssue;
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
              : () => running
                    ? timer.pause(snapshot.session.id)
                    : requestTimerResume(context, timer, snapshot.session.id),
          icon: Icon(running ? Icons.pause : Icons.play_arrow),
        ),
        IconButton(
          tooltip: overview ? 'Stop saved timer' : 'Stop timer',
          key: ValueKey(
            'stop-${overview ? 'overview-' : ''}${snapshot.session.id}',
          ),
          onPressed: disabled ? null : () => timer.stop(snapshot.session.id),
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
  const TargetTimerControls({
    super.key,
    required this.timer,
    required this.target,
  });

  /// Composition-owned timer controller; this widget must not close it.
  final TimerCubit timer;

  /// Saved task/subtask association to render and start.
  final WorkTarget target;
  @override
  Widget build(BuildContext context) => BlocBuilder<TimerCubit, TimerState>(
    bloc: timer,
    builder: (context, state) {
      final matches = state.timers
          .where((t) => t.session.target == target)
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
          if (matches.isEmpty)
            TextButton.icon(
              key: ValueKey('start-${target.kind.name}-${target.id}'),
              onPressed: !state.ready || state.busy || state.clockIssue
                  ? null
                  : () => requestTimerStart(context, timer, target),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start timer'),
            ),
          for (final snapshot in matches)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${snapshot.session.state == TimerSessionState.running ? 'Running' : 'Paused'}: '
                    '${state.clockIssue && snapshot.session.state == TimerSessionState.running ? 'Clock review required' : formatTimerDuration(snapshot.session.state == TimerSessionState.running ? state.elapsed : snapshot.recorded)}',
                  ),
                ),
                TimerSessionActions(timer: timer, snapshot: snapshot),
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
  const TimerOverview({super.key, required this.timer, this.target});

  /// Shared workflow; this view owns no subscriptions outside BlocBuilder.
  final TimerCubit timer;

  /// Optional exact target; omitted shows all running/paused sessions.
  final WorkTarget? target;
  @override
  Widget build(BuildContext context) => BlocBuilder<TimerCubit, TimerState>(
    bloc: timer,
    builder: (context, state) {
      final snapshots = state.timers
          .where((s) => target == null || s.session.target == target)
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
                      subtitle: Text(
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
                      trailing: TimerSessionActions(
                        timer: timer,
                        snapshot: snapshot,
                        overview: true,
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
