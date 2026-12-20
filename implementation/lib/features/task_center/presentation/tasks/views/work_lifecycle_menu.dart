import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/domain/enums/task_status.dart';

import '../../../domain/entities/time_session.dart';
import '../../../domain/entities/work_target.dart';
import '../../../domain/repositories/task/work_lifecycle_repository.dart';
import '../bloc/timer_cubit.dart';
import 'dashboard_agenda.dart';
import 'timer_controls.dart';

/// Offers the applicable explicit lifecycle actions for one saved work item.
class WorkLifecycleMenu extends StatelessWidget {
  /// [owner] and [current] pin writes to the view that initiated the review.
  /// [onChanged] can reload a clean editor after the transaction commits.
  /// [labeled] exposes the action name next to the icon in saved editors.
  const WorkLifecycleMenu({
    required this.repository,
    required this.timer,
    required this.target,
    required this.owner,
    required this.title,
    required this.status,
    this.archived = false,
    this.enabled = true,
    this.labeled = false,
    this.current,
    this.onChanged,
    super.key,
  });

  /// The single lifecycle consequence and mutation authority.
  final WorkLifecycleRepository repository;

  /// Shared controller for explicit, clock-guarded timer resolution.
  final TimerCubit timer;

  /// Exact saved task or subtask.
  final WorkTarget target;

  /// Owner captured by the originating view.
  final String owner;

  /// Bookkeeping title shown in the confirmation.
  final String title;

  /// Observed completion/cancellation status, used for menu affordances.
  final TaskStatus status;

  /// Whether this exact work item is in the archive.
  final bool archived;

  /// False while the originating editor contains uncommitted changes.
  final bool enabled;

  /// Whether this host has space for a visible lifecycle action label.
  final bool labeled;

  /// Additional guard supplied by the editor's lifecycle.
  final bool Function()? current;

  /// Called after a successful independent lifecycle mutation.
  final VoidCallback? onChanged;

  /// Shows applicable commands and exposes why review is disabled in editors.
  @override
  Widget build(BuildContext context) {
    final actions = [
      if (archived)
        WorkLifecycleAction.unarchive
      else ...[
        if (status == TaskStatus.cancelled)
          WorkLifecycleAction.reopen
        else if (!status.isCompleted)
          WorkLifecycleAction.cancel,
        WorkLifecycleAction.archive,
      ],
    ];
    if (actions.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<WorkLifecycleAction>(
      key: ValueKey(('work-lifecycle', target)),
      enabled: enabled,
      tooltip: enabled
          ? dashboardText(context, 'Lifecycle actions', 'اقدام‌های وضعیت کار')
          : dashboardText(
              context,
              'Save your edits first',
              'ابتدا تغییرات را ذخیره کنید',
            ),
      itemBuilder: (context) => [
        for (final action in actions)
          PopupMenuItem(
            value: action,
            child: Text(_label(context, action, target)),
          ),
      ],
      onSelected: (action) async {
        if (!context.mounted || current?.call() == false) return;
        final messenger = ScaffoldMessenger.of(context);
        // The dashboard row can leave the viewport while its dialog is open.
        // Capture the route, not the lazily built list item's element.
        final route = ModalRoute.of(context);
        final result = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => BlocProvider(
            create: (_) => _ReviewCubit(
              repository,
              target,
              owner,
              action,
              () => route?.isActive != false && current?.call() != false,
            )..load(),
            child: _ReviewDialog(
              target: target,
              title: title,
              action: action,
              timer: timer,
            ),
          ),
        );
        if (result == true && route?.isActive != false) {
          onChanged?.call();
          if (messenger.mounted) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  dashboardText(
                    messenger.context,
                    'Work updated.',
                    'وضعیت کار به‌روزرسانی شد.',
                  ),
                ),
              ),
            );
          }
        }
      },
      child: labeled
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Icon(Icons.more_vert, size: 20),
                  Text(
                    enabled
                        ? dashboardText(
                            context,
                            'Work actions',
                            'اقدام‌های وضعیت کار',
                          )
                        : dashboardText(
                            context,
                            'Save edits to use work actions',
                            'برای اقدام‌های وضعیت، تغییرات را ذخیره کنید',
                          ),
                  ),
                ],
              ),
            )
          : null,
    );
  }
}

/// Localized labels for the explicit lifecycle commands.
String _label(
  BuildContext context,
  WorkLifecycleAction action,
  WorkTarget target,
) => switch (action) {
  WorkLifecycleAction.cancel => dashboardText(
    context,
    'Cancel work',
    'لغو کار',
  ),
  WorkLifecycleAction.reopen => dashboardText(
    context,
    'Reopen cancelled work',
    'بازگشایی کار لغوشده',
  ),
  WorkLifecycleAction.archive => dashboardText(
    context,
    target.kind == WorkTargetKind.task ? 'Archive task' : 'Archive subtask',
    target.kind == WorkTargetKind.task ? 'بایگانی کار' : 'بایگانی زیرکار',
  ),
  WorkLifecycleAction.unarchive => dashboardText(
    context,
    target.kind == WorkTargetKind.task ? 'Unarchive task' : 'Restore subtask',
    target.kind == WorkTargetKind.task
        ? 'خروج کار از بایگانی'
        : 'بازگرداندن زیرکار',
  ),
};

/// Dialog state includes only transient review and commit status.
typedef _ReviewState = ({
  WorkLifecycleReview? review,
  bool busy,
  bool failed,
  bool saved,
});

/// Re-reads consequences after explicit resolution and before authorizing a write.
class _ReviewCubit extends Cubit<_ReviewState> {
  /// Retains only the exact initiating command and route guard.
  _ReviewCubit(
    this.repository,
    this.target,
    this.owner,
    this.action,
    this.current,
  ) : super((review: null, busy: false, failed: false, saved: false));

  /// Transactional lifecycle authority.
  final WorkLifecycleRepository repository;

  /// Saved target presented to the user.
  final WorkTarget target;

  /// Initiating profile.
  final String owner;

  /// Chosen transition.
  final WorkLifecycleAction action;

  /// Whether the originating view can still authorize this action.
  final bool Function() current;

  /// Reloads the exact consequences, including any remaining paused timers.
  Future<void> load() async {
    if (state.busy) return;
    emit((review: null, busy: true, failed: false, saved: false));
    final result = await repository.review(target);
    if (isClosed) return;
    final review = result.fold<WorkLifecycleReview?>(
      (_) => null,
      (review) => review.owner == owner && current() ? review : null,
    );
    emit((review: review, busy: false, failed: review == null, saved: false));
  }

  /// Applies the displayed review once or reports a stale or failed action.
  Future<void> confirm() async {
    final review = state.review;
    if (state.busy || review == null || review.timers != 0) return;
    emit((review: review, busy: true, failed: false, saved: false));
    final result = await repository.change(
      target,
      action,
      review,
      current: () => !isClosed && current(),
    );
    if (isClosed) return;
    final saved = result.fold((_) => false, (_) => true);
    emit((review: null, busy: false, failed: !saved, saved: saved));
  }
}

/// Bilingual, scrollable confirmation with ordinary stop and clock controls.
class _ReviewDialog extends StatelessWidget {
  /// Shows normal shared timer actions for [target] without closing the timer.
  const _ReviewDialog({
    required this.target,
    required this.title,
    required this.action,
    required this.timer,
  });

  /// Only sessions for this exact task or subtask block the command.
  final WorkTarget target;

  /// Title from the initiating workspace.
  final String title;

  /// The explicit change requested by the user.
  final WorkLifecycleAction action;

  /// Existing controller, including paused and occurrence-linked sessions.
  final TimerCubit timer;

  /// Renders the reviewed effects and disables confirm until timers are resolved.
  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<_ReviewCubit, _ReviewState>(
    listener: (context, state) {
      if (state.saved) Navigator.of(context).pop(true);
    },
    builder: (context, state) {
      final cubit = context.read<_ReviewCubit>();
      final review = state.review;
      final format = MaterialLocalizations.of(context).formatDecimal;
      final restoring =
          action == WorkLifecycleAction.reopen ||
          action == WorkLifecycleAction.unarchive;
      return PopScope(
        canPop: !state.busy,
        child: AlertDialog(
          scrollable: true,
          title: Text(_label(context, action, target)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (state.busy) const LinearProgressIndicator(),
              if (state.failed)
                Text(
                  dashboardText(
                    context,
                    'The action could not be saved or the work changed. Review it again.',
                    'ذخیرهٔ اقدام ممکن نبود یا کار تغییر کرده است. دوباره بررسی کنید.',
                  ),
                ),
              if (review != null) ...[
                Text(
                  dashboardText(
                    context,
                    'Recorded activity, time and goals are retained.',
                    'فعالیت ثبت‌شده، زمان و هدف‌ها حفظ می‌شوند.',
                  ),
                ),
                const SizedBox(height: 8),
                if (restoring)
                  Text(
                    dashboardText(
                      context,
                      'Create a new schedule to resume scheduled work. Previous schedules and reminders stay retired.',
                      'برای ادامهٔ کار زمان‌بندی‌شده، برنامه‌ای جدید بسازید. برنامه‌ها و یادآورهای قبلی متوقف می‌مانند.',
                    ),
                  )
                else
                  Text(
                    dashboardText(
                      context,
                      '${format(review.schedules)} schedules and their future reminders will stop. To schedule this work again after restoring it, create a new schedule.',
                      '${format(review.schedules)} برنامه و یادآورهای آیندهٔ آن‌ها متوقف می‌شوند. پس از بازگرداندن کار، برای زمان‌بندی دوباره برنامه‌ای جدید بسازید.',
                    ),
                  ),
                if (review.independentlyScheduledChildren > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      dashboardText(
                        context,
                        '${format(review.independentlyScheduledChildren)} independently scheduled subtasks will continue with their own timers, schedules and reminders.',
                        '${format(review.independentlyScheduledChildren)} زیرکار مستقل با زمان‌سنج، برنامه و یادآور خود ادامه می‌یابند.',
                      ),
                    ),
                  ),
                if (target.kind == WorkTargetKind.task &&
                    review.independentlyScheduledChildren == 0)
                  Text(
                    dashboardText(
                      context,
                      'Subtasks keep their own lifecycle and timers.',
                      'زیرکارها وضعیت و زمان‌سنج‌های خود را حفظ می‌کنند.',
                    ),
                  ),
                if (review.timers > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    dashboardText(
                      context,
                      'Stop each running or paused timer, then review again.',
                      'هر زمان‌سنج فعال یا مکث‌شده را پایان دهید، سپس دوباره بررسی کنید.',
                    ),
                  ),
                  BlocBuilder<TimerCubit, TimerState>(
                    bloc: timer,
                    builder: (context, timerState) => Column(
                      children: [
                        for (final snapshot in timerState.timers)
                          if (snapshot.session.target == target &&
                              snapshot.session.state !=
                                  TimerSessionState.stopped)
                            TimerSessionActions(
                              timer: timer,
                              snapshot: snapshot,
                              bilingual: true,
                            ),
                        if (timerState.error != null)
                          Text(
                            dashboardText(
                              context,
                              'Resolve the timer in the timer controls before continuing.',
                              'پیش از ادامه، وضعیت زمان‌سنج را در کنترل‌های آن بررسی کنید.',
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: state.busy ? null : () => Navigator.of(context).pop(),
              child: Text(dashboardText(context, 'Close', 'بستن')),
            ),
            if (state.failed || (review?.timers ?? 0) > 0)
              OutlinedButton(
                onPressed: state.busy ? null : cubit.load,
                child: Text(
                  dashboardText(context, 'Review again', 'بررسی دوباره'),
                ),
              ),
            if (review != null)
              FilledButton(
                onPressed: state.busy || review.timers != 0
                    ? null
                    : cubit.confirm,
                child: Text(_label(context, action, target)),
              ),
          ],
        ),
      );
    },
  );
}
