import 'package:flutter/widgets.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import '../../task_center/domain/services/schedule_temporal_resolver.dart';
import '../application/reminder_contracts.dart';
import '../application/reminder_cubit.dart';

/// App-owned dependencies for the existing schedule and occurrence routes.
final class ReminderScope extends InheritedWidget {
  /// Injects the portable store, platform worker, resolver and profile authority.
  const ReminderScope({
    super.key,
    required this.repository,
    required this.worker,
    required this.resolver,
    required this.identity,
    required super.child,
  });

  /// Owned portable configuration and editor transactions.
  final ReminderManagement repository;

  /// Application-owned device reconciliation and explicit permission actions.
  final ReminderCubit worker;

  /// Shares the planner's temporal authority for calculated previews.
  final ScheduleTemporalResolver resolver;

  /// Used to revoke route-local drafts on a profile transition.
  final CurrentUserProvider identity;

  /// Obtains the optional app scope and observes dependency replacement.
  static ReminderScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReminderScope>();

  /// Only dependency replacements require remounting editor workflows.
  @override
  bool updateShouldNotify(ReminderScope oldWidget) =>
      repository != oldWidget.repository ||
      worker != oldWidget.worker ||
      resolver != oldWidget.resolver ||
      identity != oldWidget.identity;
}
