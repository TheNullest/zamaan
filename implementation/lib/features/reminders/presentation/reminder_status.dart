import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';

import '../application/reminder_contracts.dart';
import '../application/reminder_cubit.dart';
import 'reminder_text.dart';

/// Device-wide capability and active-profile reconciliation evidence.
/// This widget never initiates a permission prompt during a read or a save.
final class ReminderStatus extends StatefulWidget {
  /// Shares [worker] with app lifecycle reconciliation.
  const ReminderStatus({super.key, required this.worker});

  /// Owns the sole device reconciliation and permission workflow.
  final ReminderCubit worker;

  /// Retains one capability read per observed worker transition.
  @override
  State<ReminderStatus> createState() => _ReminderStatusState();
}

/// Tracks capability separately from aggregate reconciliation outcomes.
final class _ReminderStatusState extends State<ReminderStatus> {
  /// FutureBuilder discards earlier capability reads when refreshed.
  late Future<ReminderCapability> _capability = widget.worker.readCapability();

  /// Prevents overlapping actions while the native permission UI is open.
  bool _acting = false;

  /// Updates the read when a test host or app replaces the workflow.
  @override
  void didUpdateWidget(covariant ReminderStatus oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.worker != oldWidget.worker) {
      _capability = widget.worker.readCapability();
    }
  }

  /// Executes only explicit actions. The worker rechecks authority and results.
  Future<void> _act(Future<void> Function() action) async {
    if (!mounted || _acting) return;
    setState(() => _acting = true);
    try {
      await action();
    } finally {
      if (mounted) {
        setState(() {
          _acting = false;
          _capability = widget.worker.readCapability();
        });
      }
    }
  }

  /// Summarizes accepted requests without implying individual delivery.
  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<ReminderCubit, ReminderReport>(
    bloc: widget.worker,
    listener: (_, _) => setState(() {
      _capability = widget.worker.readCapability();
    }),
    builder: (context, report) => FutureBuilder<ReminderCapability>(
      future: _capability,
      builder: (context, snapshot) {
        final capability = snapshot.data;
        final status = switch (capability) {
          ReminderCapability.exact => ReminderText.exact,
          ReminderCapability.approximate => ReminderText.approximate,
          ReminderCapability.permissionBlocked => ReminderText.blocked,
          ReminderCapability.unsupported =>
            !kIsWeb && defaultTargetPlatform == TargetPlatform.windows
                ? ReminderText.windows
                : ReminderText.unsupported,
          null =>
            snapshot.hasError ? ReminderText.failed : ReminderText.pending,
        };
        final local = MaterialLocalizations.of(context);
        final supporting = Theme.of(context).textTheme.bodySmall;
        final advanced =
            DisplayModeScope.watch(context)?.mode == DisplayMode.advanced;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(),
            Text(
              ReminderText.device.of(context),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(status.of(context)),
            if (report.state == ReminderDeliveryState.pending &&
                status != ReminderText.pending)
              Text(ReminderText.pending.of(context)),
            if ((report.state == ReminderDeliveryState.failed ||
                    report.failures > 0) &&
                status != ReminderText.failed)
              Text(ReminderText.failed.of(context)),
            if (report.exact > 0)
              Text(
                '${ReminderText.exactRequests.of(context)} · ${local.formatDecimal(report.exact)}',
              ),
            if (report.approximate > 0)
              Text(
                '${ReminderText.approximateRequests.of(context)} · ${local.formatDecimal(report.approximate)}',
              ),
            if (report.outside > 0)
              Text(ReminderText.outsideRequests.of(context)),
            if (report.exact + report.approximate > 0)
              Text(ReminderText.deviceEvidence.of(context)),
            Wrap(
              spacing: 8,
              children: [
                if (capability == ReminderCapability.permissionBlocked)
                  TextButton(
                    onPressed: _acting
                        ? null
                        : () => _act(widget.worker.requestPermission),
                    child: Text(ReminderText.allow.of(context)),
                  ),
                if (capability == ReminderCapability.permissionBlocked &&
                    widget.worker.canOpenSettings)
                  TextButton(
                    onPressed: _acting
                        ? null
                        : () => _act(
                            () =>
                                widget.worker.requestPermission(settings: true),
                          ),
                    child: Text(ReminderText.settings.of(context)),
                  ),
                if (capability == ReminderCapability.approximate)
                  TextButton(
                    onPressed: _acting
                        ? null
                        : () => _act(
                            () => widget.worker.requestPermission(exact: true),
                          ),
                    child: Text(ReminderText.allowExact.of(context)),
                  ),
                if (snapshot.hasError ||
                    report.failures > 0 ||
                    report.state == ReminderDeliveryState.failed)
                  TextButton(
                    onPressed: _acting
                        ? null
                        : () => _act(widget.worker.refresh),
                    child: Text(ReminderText.retry.of(context)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(ReminderText.limits.of(context), style: supporting),
            const SizedBox(height: 4),
            Text(ReminderText.closed.of(context), style: supporting),
            if (advanced) ...[
              const SizedBox(height: 4),
              Text(ReminderText.refresh.of(context), style: supporting),
            ],
          ],
        );
      },
    ),
  );
}
