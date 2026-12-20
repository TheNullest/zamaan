import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import '../../activity/occurrence_activity_label.dart';
import '../../history/history_filters.dart';
import '../bloc/timer_cubit.dart';
import 'timer_controls.dart';

/// Makes retained timers reachable from workspace tabs that have no timer panel.
final class WorkspaceTimerStrip extends StatefulWidget {
  /// [timer] is the existing workspace-owned workflow. [identity] protects
  /// both the compact preview and the sheet from a profile change.
  const WorkspaceTimerStrip({
    required this.timer,
    required this.identity,
    this.readReference,
    super.key,
  });

  /// Shared timer observation and command authority.
  final TimerCubit timer;

  /// Provides the live selected profile and revocation notifications.
  final CurrentUserProvider identity;

  /// Optional lookup for a retained occurrence association.
  final OccurrenceReferenceReader? readReference;

  @override
  State<WorkspaceTimerStrip> createState() => _WorkspaceTimerStripState();
}

/// Captures a single profile lifetime for the timer shortcut and its sheet.
final class _WorkspaceTimerStripState extends State<WorkspaceTimerStrip> {
  /// Opening owner; returning to it after a change does not revive this strip.
  late final String _owner = widget.identity.userId;

  /// Shared notification lets the modal hide retained labels on profile loss.
  final _revoked = ValueNotifier(false);

  /// Profile listener outlives individual timer state emissions.
  late final StreamSubscription<Object?> _profiles;

  /// Whether this route may show or act on its retained sessions.
  bool get _owned =>
      mounted &&
      !_revoked.value &&
      _owner.isNotEmpty &&
      widget.identity.userId == _owner;

  /// Permanently revokes this strip after its opening profile departs.
  @override
  void initState() {
    super.initState();
    final owner = _owner;
    _profiles = widget.identity.userChanges.listen(
      (user) {
        if (user?.id != owner) _revoked.value = true;
      },
      onError: (Object _) => _revoked.value = true,
      onDone: () => _revoked.value = true,
    );
  }

  /// Tears down the identity guard without disposing the application timer.
  @override
  void dispose() {
    unawaited(_profiles.cancel());
    _revoked.dispose();
    super.dispose();
  }

  /// Opens existing pause, resume, switch, stop and clock-recovery controls.
  Future<void> _open(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (context) => ValueListenableBuilder<bool>(
      valueListenable: _revoked,
      builder: (context, _, _) => FractionallySizedBox(
        heightFactor: .68,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    historyText(context, 'Timers', 'زمان‌سنج‌ها'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: historyText(context, 'Close', 'بستن'),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (_owned)
              TimerOverview(
                timer: widget.timer,
                bilingual: true,
                prominent: true,
                readReference: widget.readReference,
                canAct: () => _owned,
              )
            else
              Text(
                historyText(
                  context,
                  'Timers unavailable.',
                  'زمان‌سنج‌ها در دسترس نیستند.',
                ),
              ),
          ],
        ),
      ),
    ),
  );

  /// Shows the live projection or retained count without maintaining a timer.
  /// The running label remains explicit when a retained duration is estimated.
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: _revoked,
    builder: (context, _, _) => BlocBuilder<TimerCubit, TimerState>(
      bloc: widget.timer,
      builder: (context, state) {
        if (!_owned || (state.timers.isEmpty && state.error == null)) {
          return const SizedBox.shrink();
        }
        final running = state.timers
            .where(
              (snapshot) => snapshot.session.state == TimerSessionState.running,
            )
            .firstOrNull;
        final status = state.clockIssue
            ? historyText(
                context,
                'Clock review required',
                'بررسی ساعت لازم است',
              )
            : state.error != null
            ? historyText(
                context,
                'Timer needs attention',
                'زمان‌سنج نیاز به بررسی دارد',
              )
            : running?.reconstructed == true
            ? historyText(
                context,
                'Running · estimated ${formatTimerDuration(state.elapsed, context: context)}',
                'در حال اجرا · برآورد ${formatTimerDuration(state.elapsed, context: context)}',
              )
            : running != null
            ? historyText(
                context,
                'Running · ${formatTimerDuration(state.elapsed, context: context)}',
                'در حال اجرا · ${formatTimerDuration(state.elapsed, context: context)}',
              )
            : historyText(
                context,
                '${state.timers.length} paused',
                '${MaterialLocalizations.of(context).formatDecimal(state.timers.length)} مکث‌شده',
              );
        return Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          child: ListTile(
            key: const ValueKey('workspace-timers'),
            dense: true,
            leading: Icon(
              state.clockIssue ? Icons.warning_amber : Icons.timer_outlined,
            ),
            title: Text(
              running?.label ?? historyText(context, 'Timers', 'زمان‌سنج‌ها'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              status,
              key: const ValueKey('workspace-timer-status'),
            ),
            trailing: Tooltip(
              message: historyText(
                context,
                'Open timers',
                'باز کردن زمان‌سنج‌ها',
              ),
              child: const Icon(Icons.expand_more),
            ),
            onTap: () => _open(context),
          ),
        );
      },
    ),
  );
}
