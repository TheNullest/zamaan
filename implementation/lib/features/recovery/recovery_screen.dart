import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/presentation/tasks/bloc/timer_cubit.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import 'recovery_access.dart';
import 'recovery_cubit.dart';
import 'recovery_engine.dart';
import 'recovery_password_form.dart';
import 'recovery_text.dart';

/// Startup-owned scene. Its navigator outlives the profile router and each
/// workspace registry. The Cubit is closed by the owner after this route exits.
final class RecoveryScreen extends StatelessWidget {
  /// Injects the availability decision, optional [cubit] and a lookup for the
  /// current [timer] when a blocker is reported. [fresh] restricts entry actions.
  const RecoveryScreen({
    super.key,
    required this.access,
    required this.fresh,
    this.cubit,
    this.timer,
  });

  /// Availability already resolved by the app's composition root.
  final RecoveryAccess access;

  /// Entry from the empty-store onboarding screen.
  final bool fresh;

  /// Null when file recovery cannot be activated.
  final RecoveryCubit? cubit;

  /// Resolves only the active generation's ordinary timer workflow.
  final TimerCubit? Function()? timer;

  /// This scene never resolves services from the profile router.
  @override
  Widget build(BuildContext context) {
    final controller = cubit;
    return controller == null
        ? _scaffold(context, null)
        : BlocBuilder<RecoveryCubit, RecoveryViewState>(
            bloc: controller,
            builder: (context, _) => _scaffold(context, controller),
          );
  }

  /// Blocks route exit through native file work, destructive work and storage
  /// verification. The graph underneath may disappear and republish meanwhile.
  Widget _scaffold(BuildContext context, RecoveryCubit? controller) {
    final locked = controller?.busy == true || controller?.unresolved == true;
    final step = controller?.state.step ?? RecoveryStep.overview;
    return PopScope(
      canPop: !locked,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: locked
              ? null
              : BackButton(onPressed: () => Navigator.of(context).maybePop()),
          title: Text(RecoveryText.title.inContext(context)),
        ),
        body: RecoveryBody(
          key: ValueKey(step),
          child: controller == null
              ? _overview(context, null)
              : _content(context, controller, step),
        ),
      ),
    );
  }

  /// Resolves only the active phase, so hidden password fields and stale
  /// destructive callbacks are disposed when the phase changes.
  Widget _content(
    BuildContext context,
    RecoveryCubit controller,
    RecoveryStep step,
  ) => switch (step) {
    RecoveryStep.overview => _overview(context, controller),
    RecoveryStep.exportPassword ||
    RecoveryStep.restorePassword ||
    RecoveryStep.safetyPassword => _password(context, controller, step),
    RecoveryStep.candidate => _candidate(context, controller),
    RecoveryStep.confirmation => _confirm(context, controller),
    RecoveryStep.outcome => _outcome(context, controller),
    _ => _progress(context, controller),
  };

  /// Keeps each action with its installation-wide scope and consequences.
  /// The startup-owned controller alone grants access to the existing flows;
  /// the fresh-store context never offers backup creation.
  Widget _overview(BuildContext context, RecoveryCubit? controller) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Heading(RecoveryText.overview),
      const SizedBox(height: ZamaanDesign.space),
      _Notice(
        icon: controller == null ? Icons.info_outline : Icons.science_outlined,
        message: RecoveryText.forAccess(access),
      ),
      const SizedBox(height: ZamaanDesign.gutter),
      _RecoveryColumns(
        first: EditorSection(
          title: RecoveryText.contents.inContext(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Paragraphs([RecoveryText.scope, RecoveryText.exclusions]),
              if (controller != null && !fresh) ...[
                const SizedBox(height: ZamaanDesign.space),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.icon(
                    onPressed: () => controller.begin(restore: false),
                    icon: const Icon(Icons.lock_outline),
                    label: Text(RecoveryText.export.inContext(context)),
                  ),
                ),
              ],
            ],
          ),
        ),
        second: EditorSection(
          title: RecoveryText.beforeRestore.inContext(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Paragraphs([
                fresh ? RecoveryText.freshIntro : RecoveryText.replacement,
              ]),
              if (controller != null) ...[
                const SizedBox(height: ZamaanDesign.space),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.icon(
                    onPressed: () => controller.begin(restore: true),
                    icon: const Icon(Icons.settings_backup_restore),
                    label: Text(RecoveryText.restore.inContext(context)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ],
  );

  /// Independent forms never retain or prefill the source archive password.
  Widget _password(
    BuildContext context,
    RecoveryCubit controller,
    RecoveryStep step,
  ) {
    final restoring = step == RecoveryStep.restorePassword;
    final safety = step == RecoveryStep.safetyPassword;
    return EditorSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Heading(
            restoring
                ? RecoveryText.restore
                : safety
                ? RecoveryText.safety
                : RecoveryText.export,
          ),
          const SizedBox(height: ZamaanDesign.space),
          _Paragraphs([
            if (safety) RecoveryText.safetyHelp,
            if (!restoring) RecoveryText.passwordHelp,
            if (!restoring) RecoveryText.newFile,
            if (restoring) RecoveryText.restorePasswordHelp,
            RecoveryText.exactPassword,
          ]),
          const SizedBox(height: ZamaanDesign.gutter),
          RecoveryPasswordForm(
            confirmation: !restoring,
            submitLabel: restoring
                ? RecoveryText.chooseFile
                : RecoveryText.continueAction,
            submit: controller.submitPassword,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: controller.leavePassword,
              child: Text(RecoveryText.back.inContext(context)),
            ),
          ),
        ],
      ),
    );
  }

  /// A native chooser or engine call still owns the request until it returns.
  Widget _progress(BuildContext context, RecoveryCubit controller) {
    final cancelling = controller.state.status == RecoveryStatus.cancelled;
    final label =
        (cancelling
                ? RecoveryText.cancelling
                : RecoveryText.forProgress(controller.state.step))
            .inContext(context);
    return EditorSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(label, style: Theme.of(context).textTheme.titleLarge),
          ),
          const SizedBox(height: ZamaanDesign.space),
          LinearProgressIndicator(semanticsLabel: label),
          if (controller.canCancel)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: controller.cancel,
                child: Text(RecoveryText.cancel.inContext(context)),
              ),
            ),
        ],
      ),
    );
  }

  /// Exposes only authenticated metadata and the counts in the exact review.
  Widget _candidate(BuildContext context, RecoveryCubit controller) {
    final archive = controller.candidate!;
    final review = controller.review;
    final status = controller.state.status;
    final needsSafetyWaiver = controller.mustResolveSafety;
    final material = MaterialLocalizations.of(context);
    final capture = archive.capturedAt;
    final source = archive.sourceProfile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(RecoveryText.checked),
        const SizedBox(height: ZamaanDesign.space),
        _RecoveryColumns(
          first: EditorSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Fact(
                  label: RecoveryText.capturedAt,
                  value: Text(
                    '${material.formatFullDate(capture)} · ${material.formatTimeOfDay(TimeOfDay.fromDateTime(capture))}',
                  ),
                ),
                _Fact(
                  label: RecoveryText.profiles,
                  value: Text(material.formatDecimal(archive.profiles.length)),
                ),
                _Fact(
                  label: RecoveryText.records,
                  value: Text(material.formatDecimal(archive.recordCount)),
                ),
                if (archive.unavailableZoneCount != 0) ...[
                  _Fact(
                    label: RecoveryText.zones,
                    value: Text(
                      material.formatDecimal(archive.unavailableZoneCount),
                    ),
                  ),
                  _Notice(
                    icon: Icons.warning_amber,
                    message: RecoveryText.zonesHelp,
                  ),
                ],
              ],
            ),
          ),
          second: EditorSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Fact(
                  label: RecoveryText.sourceProfile,
                  value: source != null
                      ? _ProfileName(archive: archive, id: source)
                      : Text(RecoveryText.noSelection.inContext(context)),
                ),
                if (controller.landing case final id?)
                  _Fact(
                    label: RecoveryText.landing,
                    value: _ProfileName(archive: archive, id: id),
                  ),
                OutlinedButton(
                  onPressed: () => _chooseProfile(context, controller, archive),
                  child: Text(RecoveryText.chooseProfile.inContext(context)),
                ),
                const SizedBox(height: 8),
                Text(RecoveryText.keepProfiles.inContext(context)),
                if (review != null) ...[
                  const SizedBox(height: ZamaanDesign.space),
                  _Fact(
                    label: RecoveryText.destination,
                    value: Text(
                      material.formatDecimal(review.destinationProfiles),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (status != null) ...[
          const SizedBox(height: ZamaanDesign.space),
          _status(context, controller, status),
        ],
        if (review != null) ...[
          const SizedBox(height: ZamaanDesign.space),
          if (!review.freshStore) _safety(context, controller),
          const SizedBox(height: ZamaanDesign.space),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton(
              onPressed: () =>
                  controller.confirmScope(withoutSafety: needsSafetyWaiver),
              child: Text(
                (needsSafetyWaiver
                        ? RecoveryText.waiveSafety
                        : RecoveryText.continueAction)
                    .inContext(context),
              ),
            ),
          ),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: controller.reset,
            child: Text(RecoveryText.options.inContext(context)),
          ),
        ),
      ],
    );
  }

  /// Picks a validated ID in a bounded, lazy list. Dismissal leaves the
  /// previous selection alone, and any late callback checks route liveness.
  Future<void> _chooseProfile(
    BuildContext context,
    RecoveryCubit controller,
    RecoveryCandidate archive,
  ) async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(RecoveryText.chooseProfile.inContext(context)),
        content: SizedBox(
          width: 440,
          height: 320,
          child: RadioGroup<String>(
            groupValue: controller.landing,
            onChanged: (id) => Navigator.pop(context, id),
            child: ListView.builder(
              itemCount: archive.profiles.length,
              itemBuilder: (_, index) => RadioListTile<String>(
                value: archive.profiles[index].id,
                title: _ProfileName.fromIndex(
                  archive: archive,
                  index: index,
                  compact: true,
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(RecoveryText.cancel.inContext(context)),
          ),
        ],
      ),
    );
    if (context.mounted &&
        chosen != null &&
        identical(controller.candidate, archive)) {
      controller.chooseLanding(chosen);
    }
  }

  /// Displays the actual safety publication result, independent of restoration.
  Widget _safety(BuildContext context, RecoveryCubit controller) =>
      EditorSection(
        title: RecoveryText.safety.inContext(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(RecoveryText.safetyHelp.inContext(context)),
            const SizedBox(height: 8),
            if (controller.safety case final status?)
              _Notice(
                icon:
                    status == RecoveryStatus.exported &&
                        !controller.safetyOutdated
                    ? Icons.check_circle_outline
                    : Icons.info_outline,
                message: controller.safetyOutdated
                    ? RecoveryText.safetyOutdated
                    : RecoveryText.forStatus(status),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: controller.beginSafety,
              icon: const Icon(Icons.lock_outline),
              label: Text(
                (controller.mustResolveSafety
                        ? RecoveryText.retry
                        : RecoveryText.export)
                    .inContext(context),
              ),
            ),
          ],
        ),
      );

  /// A separate scene step repeats the selected profile and consequence.
  /// Its submit closure captures precisely the engine review shown here.
  Widget _confirm(BuildContext context, RecoveryCubit controller) {
    final review = controller.review!;
    final action = review.freshStore
        ? RecoveryText.restoreFresh
        : RecoveryText.replace;
    final colors = Theme.of(context).colorScheme;
    return EditorSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Heading(action),
          const SizedBox(height: ZamaanDesign.space),
          _Notice(
            icon: review.freshStore ? Icons.info_outline : Icons.warning_amber,
            message: review.freshStore
                ? RecoveryText.freshHelp
                : RecoveryText.replaceHelp,
            warning: !review.freshStore,
          ),
          const SizedBox(height: ZamaanDesign.space),
          _Fact(
            label: RecoveryText.landing,
            value: _ProfileName(
              archive: review.candidate,
              id: review.landingProfile,
            ),
          ),
          _Fact(
            label: RecoveryText.destination,
            value: Text(
              MaterialLocalizations.of(context)
                  .formatDecimal(review.destinationProfiles),
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: controller.leaveConfirmation,
                child: Text(RecoveryText.back.inContext(context)),
              ),
              FilledButton(
                style: review.freshStore
                    ? null
                    : FilledButton.styleFrom(
                        backgroundColor: colors.error,
                        foregroundColor: colors.onError,
                      ),
                onPressed: () => controller.restore(review),
                child: Text(action.inContext(context)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Keeps data success, unknown acknowledgement and reminder status distinct.
  Widget _outcome(BuildContext context, RecoveryCubit controller) {
    final status = controller.state.status!;
    final success =
        status == RecoveryStatus.restored ||
        status == RecoveryStatus.restoredReminderPending;
    return EditorSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _status(context, controller, status),
          if (status == RecoveryStatus.restoredReminderPending) ...[
            const SizedBox(height: ZamaanDesign.space),
            _reminders(context, controller),
          ],
          if (controller.unresolved)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(
                onPressed: controller.resolveStorage,
                child: Text(RecoveryText.verifyStorage.inContext(context)),
              ),
            )
          else if (success || controller.resolvedWithoutReceipt)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(RecoveryText.openWorkspace.inContext(context)),
              ),
            )
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: controller.reset,
                child: Text(RecoveryText.options.inContext(context)),
              ),
            ),
        ],
      ),
    );
  }

  /// Common typed disposition with only safe, context-specific next actions.
  Widget _status(
    BuildContext context,
    RecoveryCubit controller,
    RecoveryStatus status,
  ) {
    if (status == RecoveryStatus.runningTimer && !controller.sourceTimer) {
      return _TimerBlocker(timer: timer?.call(), retry: controller.retryReview);
    }
    final message = controller.resolvedWithoutReceipt
        ? RecoveryText.resolved
        : controller.sourceTimer
        ? RecoveryText.sourceTimer
        : RecoveryText.forStatus(status);
    final success =
        status == RecoveryStatus.exported ||
        status == RecoveryStatus.restored ||
        status == RecoveryStatus.restoredReminderPending;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Notice(
          icon: success ? Icons.check_circle_outline : Icons.info_outline,
          message: message,
          warning:
              status == RecoveryStatus.outcomeUnknown && controller.unresolved,
        ),
        if (status == RecoveryStatus.storageUnavailable) ...[
          const SizedBox(height: 8),
          Text(RecoveryText.storageHelp.inContext(context)),
        ],
        if (controller.candidate != null &&
            (status == RecoveryStatus.destinationChanged ||
                status == RecoveryStatus.storageBusy ||
                status == RecoveryStatus.reminderCleanupBlocked ||
                status == RecoveryStatus.storageUnavailable))
          TextButton(
            onPressed: controller.retryReview,
            child: Text(RecoveryText.reviewAgain.inContext(context)),
          ),
      ],
    );
  }

  /// Retry cannot repeat replacement or change current permission policy.
  Widget _reminders(BuildContext context, RecoveryCubit controller) {
    final result = controller.reminderOutcome;
    final windows = defaultTargetPlatform == TargetPlatform.windows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          (result == RecoveryStatus.ready
                  ? RecoveryText.remindersReady
                  : windows
                  ? RecoveryText.windowsReminders
                  : RecoveryText.remindersPending)
              .inContext(context),
        ),
        if (result != null &&
            result != RecoveryStatus.ready &&
            result != RecoveryStatus.restoredReminderPending)
          Text(RecoveryText.forStatus(result).inContext(context)),
        if (result != RecoveryStatus.ready && !windows)
          TextButton(
            onPressed: controller.retryReminders,
            child: Text(RecoveryText.retryReminders.inContext(context)),
          ),
      ],
    );
  }
}

/// Responsive scrolling container shared by startup guidance and recovery.
final class RecoveryBody extends StatelessWidget {
  /// [child] may be wider than mobile, but its line length is bounded.
  const RecoveryBody({super.key, required this.child});

  /// The current scene phase.
  final Widget child;

  /// Handles large type, narrow viewports and an open software keyboard.
  @override
  Widget build(BuildContext context) => SafeArea(
    child: FocusTraversalGroup(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(ZamaanDesign.gutter),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: child,
          ),
        ),
      ),
    ),
  );
}

/// Two related panels read in logical order and stack for large text/mobile.
final class _RecoveryColumns extends StatelessWidget {
  /// [first] is visually leading in both left-to-right and right-to-left layouts.
  const _RecoveryColumns({required this.first, required this.second});

  /// First panel by reading order.
  final Widget first;

  /// Second panel by reading order.
  final Widget second;

  /// Keeps text and focus traversal order stable across the layout breakpoint.
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      if (constraints.maxWidth >= 740 && scale <= 1.35) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: ZamaanDesign.space),
            Expanded(child: second),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          first,
          const SizedBox(height: ZamaanDesign.space),
          second,
        ],
      );
    },
  );
}

/// Announces the main heading of each step to assistive technology.
final class _Heading extends StatelessWidget {
  /// The localized [label] is reused in visual and semantic presentation.
  const _Heading(this.label);

  /// Copy for the current phase.
  final RecoveryText label;

  /// Uses the app's type scale and semantic heading role.
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      label.inContext(context),
      style: Theme.of(context).textTheme.headlineSmall,
    ),
  );
}

/// Short paragraphs with explicit separation and natural translated wrapping.
final class _Paragraphs extends StatelessWidget {
  /// [labels] are read in their provided order.
  const _Paragraphs(this.labels);

  /// Approved explanatory copy.
  final List<RecoveryText> labels;

  /// Preserves reading order without using fixed text heights.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [for (final label in labels) Text(label.inContext(context))],
  );
}

/// Brief status/guidance with a visual icon and matching live semantic message.
final class _Notice extends StatelessWidget {
  /// [warning] uses the theme's destructive/error colors.
  const _Notice({
    required this.icon,
    required this.message,
    this.warning = false,
  });

  /// Decorative icon that supplements the text.
  final IconData icon;

  /// User-facing status or instruction.
  final RecoveryText message;

  /// Whether this message warns about destructive or unresolved storage.
  final bool warning;

  /// Keeps long translated text flexible and excludes the icon from semantics.
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = warning ? colors.onErrorContainer : colors.onSurface;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: warning ? colors.errorContainer : colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(ZamaanDesign.radius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Icon(icon, color: foreground)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message.inContext(context),
                  style: TextStyle(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Related metadata label and value, kept as one accessible group.
final class _Fact extends StatelessWidget {
  /// [value] renders a localized scalar or an isolated profile name.
  const _Fact({required this.label, required this.value});

  /// Context for the metadata value.
  final RecoveryText label;

  /// Value shown on its own line for narrow and bidirectional layouts.
  final Widget value;

  /// Uses the layout direction for both columns without interpolating names.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label.inContext(context),
            style: Theme.of(context).textTheme.labelLarge,
          ),
          value,
        ],
      ),
    ),
  );
}

/// Displays a validated user-supplied name in a separate bidi paragraph.
final class _ProfileName extends StatelessWidget {
  /// Resolves [id] in the authenticated [archive].
  _ProfileName({required RecoveryCandidate archive, required String id})
    : this.fromIndex(
        archive: archive,
        index: archive.profiles.indexWhere((profile) => profile.id == id),
      );

  /// The profile at this exact authenticated [index]. [compact] keeps the
  /// radio control reachable for very long names. Review shows the full name.
  _ProfileName.fromIndex({
    required RecoveryCandidate archive,
    required int index,
    this.compact = false,
  }) : _name = archive.profiles[index].displayName,
       _number = index + 1;

  /// Original display value, never parsed as navigation or control input.
  final String _name;

  /// Human-readable position distinguishes equal names in the selection list.
  final int _number;

  /// Limits profile selection row height without changing its semantic label.
  final bool compact;

  /// Removes embedded bidi controls from the display only. FSI/PDI isolate the
  /// name's natural direction from its numbered label and adjacent fields.
  static final _bidiControls = RegExp(
    r'[\u061c\u200e\u200f\u202a-\u202e\u2066-\u2069]',
  );

  /// Wraps long names without truncating the archive's authoritative data.
  @override
  Widget build(BuildContext context) {
    final safeName = _name.replaceAll(_bidiControls, '');
    final name = safeName.trim().isEmpty
        ? RecoveryText.unnamed.inContext(context)
        : safeName;
    final index = MaterialLocalizations.of(context).formatDecimal(_number);
    final label = '$index · \u2068$name\u2069';
    return Text(
      label,
      semanticsLabel: label,
      maxLines: compact ? 3 : null,
      overflow: compact ? TextOverflow.ellipsis : null,
    );
  }
}

/// Runs only explicit pause/stop through the current ordinary TimerCubit.
final class _TimerBlocker extends StatefulWidget {
  /// [timer] is null when the normal controls are unavailable for this profile.
  /// [retry] becomes available after a persisted ordinary timer action.
  const _TimerBlocker({required this.timer, required this.retry});

  /// Current generation's timer workflow, with ordinary profile authority.
  final TimerCubit? timer;

  /// Requests another engine attempt after a successfully resolved timer.
  final VoidCallback retry;

  /// Tracks whether the user resolved the blocker from this view.
  @override
  State<_TimerBlocker> createState() => _TimerBlockerState();
}

/// Retains no timer IDs beyond the ordinary command invocation.
final class _TimerBlockerState extends State<_TimerBlocker> {
  /// Persists an explicit timer action before enabling retry.
  bool _resolved = false;

  /// Tracks the command even before the timer emits its busy state.
  bool _working = false;

  /// Executes the existing persisted workflow for the exact visible [id].
  Future<void> _resolve(String id, {required bool stop}) async {
    final timer = widget.timer;
    if (_working || timer == null || timer.state.active?.id != id) return;
    setState(() => _working = true);
    final saved = await (stop ? timer.stop(id) : timer.pause(id));
    if (mounted) {
      setState(() {
        _working = false;
        _resolved = saved;
      });
    }
  }

  /// Explains unavailable/clock-blocked states instead of altering time.
  @override
  Widget build(BuildContext context) {
    final timer = widget.timer;
    return timer == null
        ? _controls(context, null)
        : BlocBuilder<TimerCubit, TimerState>(
            bloc: timer,
            buildWhen: (previous, current) =>
                previous.active?.id != current.active?.id ||
                previous.ready != current.ready ||
                previous.busy != current.busy ||
                previous.clockIssue != current.clockIssue ||
                previous.error != current.error,
            builder: _controls,
          );
  }

  /// Rendered from the current persisted timer observation, with no synthetic
  /// elapsed value or alternate stop/pause path.
  Widget _controls(BuildContext context, TimerState? state) {
    final active = state?.active;
    final canAct = active != null && state!.ready && !state.clockIssue;
    return EditorSection(
      title: RecoveryText.timerHeading.inContext(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(RecoveryText.timerBlocked.inContext(context)),
          const SizedBox(height: 8),
          if (canAct)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _working || state.busy
                      ? null
                      : () => _resolve(active.id, stop: false),
                  icon: const Icon(Icons.pause),
                  label: Text(RecoveryText.pause.inContext(context)),
                ),
                OutlinedButton.icon(
                  onPressed: _working || state.busy
                      ? null
                      : () => _resolve(active.id, stop: true),
                  icon: const Icon(Icons.stop),
                  label: Text(RecoveryText.stop.inContext(context)),
                ),
              ],
            )
          else if (_resolved &&
              state?.ready == true &&
              state?.busy == false) ...[
            Text(RecoveryText.timerResolved.inContext(context)),
            TextButton(
              onPressed: _working ? null : widget.retry,
              child: Text(RecoveryText.retry.inContext(context)),
            ),
          ] else
            Text(RecoveryText.timerInaccessible.inContext(context)),
        ],
      ),
    );
  }
}
