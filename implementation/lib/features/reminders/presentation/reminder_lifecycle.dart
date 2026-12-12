import 'dart:async';

import 'package:flutter/widgets.dart';

import '../application/reminder_cubit.dart';

/// Mounts reconciliation only after local startup completes. The composition
/// root owns the Cubit; this widget owns platform lifecycle and foreground ticks.
final class ReminderLifecycle extends StatefulWidget {
  /// Injects the application [cubit] and routed [child].
  const ReminderLifecycle({
    super.key,
    required this.cubit,
    required this.child,
  });

  /// Shared workflow used by startup, resume and contextual reminder controls.
  final ReminderCubit cubit;

  /// Application surface using the same profile and storage.
  final Widget child;

  /// Creates the widget-owned foreground and lifecycle subscriptions.
  @override
  State<ReminderLifecycle> createState() => _ReminderLifecycleState();
}

/// Owns the platform listener and rolling foreground replenishment timer.
final class _ReminderLifecycleState extends State<ReminderLifecycle> {
  /// Receives transitions before the widget and platform hooks are disposed.
  late final AppLifecycleListener _lifecycle;

  /// Active only while foregrounded. No closed-app background worker is used.
  Timer? _timer;

  /// Starts initial recovery and registers resume and background transitions.
  @override
  void initState() {
    super.initState();
    widget.cubit.start();
    _lifecycle = AppLifecycleListener(onStateChange: _changed);
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _startTimer();
    }
  }

  /// Refreshes the authoritative zone and permission snapshot on resume.
  void _changed(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.cubit.refresh());
      _startTimer();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  /// Restarts the bounded foreground interval without installing duplicate timers.
  void _startTimer() {
    _timer ??= Timer.periodic(const Duration(minutes: 15), (_) {
      unawaited(widget.cubit.replenish());
    });
  }

  /// Removes framework callbacks before storage and the app-owned Cubit close.
  @override
  void dispose() {
    _lifecycle.dispose();
    _timer?.cancel();
    super.dispose();
  }

  /// Preserves the existing routed child and its presentation configuration.
  @override
  Widget build(BuildContext context) => widget.child;
}
