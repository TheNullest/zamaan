import 'package:zamaan/core/utils/typedef.dart';

import '../../task_center/domain/entities/schedule/recurrence_rule.dart';
import '../../task_center/domain/entities/schedule/schedule_definition.dart';
import '../../task_center/domain/entities/schedule/schedule_edit.dart';
import '../../task_center/domain/entities/work_target.dart';
import '../domain/reminder_intent.dart';
import '../domain/reminder_plan.dart';

/// Owned portable intent commands. Success means committed SQLite state.
abstract interface class ReminderRepository {
  /// Reads defaults for the observed exact [schedule] in the active profile.
  EResultFuture<List<ReminderDefinition>> defaults(ScheduleDefinition schedule);

  /// Replaces defaults for [schedule], comparing [expected] to avoid overwriting
  /// a concurrent edit. An empty [definitions] collection disables defaults.
  EResultFuture<void> replaceDefaults(
    ScheduleDefinition schedule,
    List<ReminderDefinition> definitions, {
    required List<ReminderDefinition> expected,
  });

  /// Reads the explicit mode for the exact observed [occurrence].
  EResultFuture<ReminderOverride> overrideFor(OccurrenceEditState occurrence);

  /// Replaces the observed [occurrence] override and verifies [expected] intent
  /// in the same transaction. An inherit [value] removes only the override.
  EResultFuture<void> replaceOverride(
    OccurrenceEditState occurrence,
    ReminderOverride value, {
    required ReminderOverride expected,
  });
}

/// A reminder configuration and its inheritance source read in one snapshot.
typedef OccurrenceReminderIntent = ({
  ReminderOverride override,
  List<ReminderDefinition> defaults,
});

/// Committed intent visible beside an exact calendar occurrence.
enum ReminderMarker {
  /// The occurrence uses configured schedule defaults.
  inherited,

  /// The occurrence has its own complete configuration.
  customized,

  /// The occurrence explicitly suppresses reminders.
  disabled,
}

/// Owned editor workflows in addition to the portable intent commands.
abstract interface class ReminderManagement implements ReminderRepository {
  /// Saves the rule and any explicit configuration change in one transaction.
  /// A null [definitions] preserves defaults, even after an unrelated edit;
  /// an empty list explicitly clears them. [expected] guards reminder changes.
  EResultFuture<ScheduleDefinition> saveSchedule({
    required String owner,
    required String id,
    required WorkTarget target,
    required ScheduleDefinition? original,
    required RecurrenceRule rule,
    required int civilToday,
    required List<ReminderDefinition>? definitions,
    required List<ReminderDefinition> expected,
  });

  /// Reads the explicit mode and inherited configuration for [occurrence].
  EResultFuture<OccurrenceReminderIntent> occurrenceIntent(
    OccurrenceEditState occurrence,
  );

  /// Watches configured intent for only the supplied [occurrenceIds] and
  /// [owner]. This presentation query cannot materialize occurrences.
  Stream<Map<String, ReminderMarker>> watchMarkers(
    String owner,
    List<String> occurrenceIds,
  );
}

/// Highest scheduling precision presently available to this installation.
enum ReminderCapability {
  /// Exact alarms and ordinary notifications are currently authorized.
  exact,

  /// Notifications are allowed and the platform supports inexact alarms.
  approximate,

  /// User or system settings block ordinary notifications.
  permissionBlocked,

  /// This target or packaging has no supported scheduling adapter.
  unsupported,
}

/// Precision of one request accepted by the gateway, independent of delivery.
enum ReminderPrecision {
  /// Requested exact Android scheduling.
  exact,

  /// Requested approximate scheduling which may be delayed by the OS.
  approximate,
}

/// A permission or capability change occurred during an exact platform call.
/// A caller may refresh capabilities and try an authorized fallback.
final class ExactReminderUnavailable implements Exception {
  /// Constructs the adapter's typed exact-alarm rejection.
  const ExactReminderUnavailable();
}

/// Narrow per-device scheduling contract. List and mutation acknowledgements
/// describe adapter state only, with no delivery or impression claims.
abstract interface class ReminderGateway {
  /// Returns current permission and capability without displaying a prompt.
  Future<ReminderCapability> capability();

  /// Requests ordinary notification permission after an explicit user action.
  Future<void> requestNotifications();

  /// Requests exact scheduling permission after an explicit user action.
  Future<void> requestExactAlarms();

  /// Lists this engine's known pending device IDs and request fingerprints.
  /// An unsupported adapter may return empty only if it can establish that
  /// this installation has no native delivery state on that runtime.
  Future<Map<int, String>> pending();

  /// Installs or replaces one [id] at [instant], tagged with [fingerprint].
  /// Retrying the same ID replaces any previous request. Throws on failure.
  Future<void> schedule(
    int id,
    DateTime instant,
    ReminderPrecision precision,
    String fingerprint,
  );

  /// Cancels pending work for one [id]; a repeated cancellation is safe.
  Future<void> cancel(int id);
}

/// Optional route to system settings when a notification prompt cannot grant
/// access, for example after permanent denial or a disabled channel.
abstract interface class ReminderSettingsGateway {
  /// Opens app notification settings after an explicit user action.
  Future<void> openNotificationSettings();
}

/// Visible result categories for permission, scheduling and capacity feedback.
enum ReminderDeliveryState {
  /// An exact request has been accepted by the adapter.
  exactRequested,

  /// An approximate request has been accepted by the adapter.
  approximateRequested,

  /// Ordinary notification permission currently blocks delivery.
  permissionBlocked,

  /// The current target cannot install notifications.
  unsupported,

  /// A refresh or reconciliation pass is outstanding.
  pending,

  /// No current request fits the scheduling window or available capacity.
  outsideWindow,

  /// The platform or planning failed; portable intent remains recoverable.
  failed,
}

/// Last completed pass or current outstanding state for later UI localization.
typedef ReminderReport = ({
  ReminderDeliveryState state,
  int exact,
  int approximate,
  int outside,
  int failures,
});

/// One local mapping. A fingerprint is retained before an external call so
/// process death cannot hide an uncertain side effect.
typedef ReminderDeviceRecord = ({
  int id,
  ReminderKey key,
  String fingerprint,
  bool acknowledged,
});

/// Bounded desired set and operational planning outcomes for one profile.
/// `budgetLimited` means no global priority set could be established. The
/// worker may retain verified existing effects but cannot install a partial set.
typedef ReminderPlan = ({
  List<DesiredReminder> desired,
  int outside,
  int failures,
  bool budgetLimited,
});

/// Reconciliation persistence and committed schedule authority.
abstract interface class ReminderReconciliationStore {
  /// Emits true for input changes that need authoritative materialization and
  /// false for placement-only commits; neither includes journal writes.
  Stream<bool> get changes;

  /// Plans future requests for [owner] using one [now] and [until] boundary.
  /// [materialize] refreshes committed placements through scheduling first.
  Future<ReminderPlan> plan(
    String owner,
    DateTime now,
    DateTime until, {
    required bool materialize,
  });

  /// Revalidates [request] against active identity, revision and effective facts.
  Future<bool> isCurrent(DesiredReminder request);

  /// Checks whether an installed request still matches the authorized
  /// occurrence and instant when its OS delivery may be delayed.
  Future<bool> isStillAuthorized(ReminderDeviceRecord record);

  /// Reads operation records that may still have installed side effects.
  Future<List<ReminderDeviceRecord>> deviceRecords();

  /// Durably records a possible platform effect and returns a stable device ID.
  Future<int> reserve(ReminderKey key, String fingerprint);

  /// Marks a successful platform acknowledgement for [id] and [fingerprint].
  Future<void> acknowledge(int id, String fingerprint);

  /// Records a possible interrupted cancellation before the external call.
  /// A later pass must reapply an uncertain ID if it has become desired again.
  Future<void> markCancellationPending(int id);

  /// Clears the possible effect after confirmed cancellation of [id].
  Future<void> clear(int id);
}
