import 'package:zamaan/core/error/exceptions/local_exception.dart';

import 'recurrence_rule.dart';
import 'schedule_definition.dart';

/// Stable reasons for rejecting an edit, independent of display text.
enum ScheduleEditError {
  /// Input, recurrence termination or temporal shape was invalid.
  invalid,

  /// The schedule or occurrence is not in the observed owner and target.
  notFound,

  /// A revision, exception, placement or protected state changed during editing.
  stale,

  /// The edit would change an elapsed, completed, retained or linked occurrence.
  protected,

  /// Original identity or the fate of history/overrides cannot be proved.
  ambiguous,

  /// A device identity, named zone or offset period is unavailable.
  timezone,

  /// The request exceeded a supported editing work bound.
  budget,
}

/// An actionable local rejection. Unclassified database failures still use
/// the shared local persistence failure contract.
final class ScheduleEditFailure extends LocalException {
  /// Stores a [reason], safe public [message], and optional conflicting
  /// [occurrenceId] for a future editor to identify without parsing prose.
  ScheduleEditFailure(this.reason, String message, {this.occurrenceId})
    : super(message: message, stackTrace: StackTrace.current);

  /// Machine-readable validation or conflict category.
  final ScheduleEditError reason;

  /// Owned conflicting occurrence, if known and safe to disclose.
  final String? occurrenceId;

  /// Includes the structured fields in equality as well as local diagnostics.
  @override
  List<Object?> get props => [...super.props, reason, occurrenceId];
}

/// Explicit edits of one logical occurrence, not execution transitions.
enum OccurrenceEditAction {
  /// Set or replace a durable destination for the original slot.
  move,

  /// Suppress the slot without altering recurrence count.
  skip,

  /// Remove an explicit move/skip and resolve the current base placement.
  restore,
}

/// One observed owned slot and its durable compare-and-swap token.
final class OccurrenceEditState {
  /// Captures the current [schedule], [occurrence], [version] and active
  /// [exception]. The version remains nonzero after a restoration.
  const OccurrenceEditState({
    required this.schedule,
    required this.occurrence,
    required this.version,
    required this.exception,
  });

  /// Observed current series token, not necessarily this slot's source revision.
  final ScheduleDefinition schedule;

  /// Stable original identity and currently persisted effective placement.
  final ScheduleOccurrence occurrence;

  /// Zero before any override; increments on move, skip and restoration.
  final int version;

  /// Active override only; null after restoration.
  final ScheduleException? exception;
}

/// Confirmable suffix replacement rooted at an observed original slot.
final class ScheduleSplitPreview {
  /// Binds [cut] to the exact [rule] to persist and the visible [suffixCount].
  /// An inherited/explicit inclusive end is carried by the rule itself.
  /// [confirmationToken] represents the affected state and planned changes
  /// observed by the read-only preview, not just the cut occurrence.
  const ScheduleSplitPreview({
    required this.cut,
    required this.rule,
    required this.suffixCount,
    required this.confirmationToken,
  });

  /// Observed revision, occurrence and exception token used for the cut.
  final OccurrenceEditState cut;

  /// Validated replacement, with termination expressed on its own anchor.
  final RecurrenceRule rule;

  /// Number of valid slots budgeted for the suffix if count-limited.
  final int? suffixCount;

  /// Opaque optimistic token for the planned suffix.
  final String confirmationToken;
}

/// Read-only, confirmable whole-series proposal. Counts describe stored row
/// actions, not the number of occurrences in an unbounded recurrence. The
/// opaque token detects stale plans; it is not an authorization credential.
final class ScheduleWholePreview {
  /// Captures the canonical observed [schedule], exact replacement [rule],
  /// explicit [civilToday] and historical zone, and the sampled clock and
  /// live zone. Only the repository can validate the resulting proposal.
  const ScheduleWholePreview({
    required this.schedule,
    required this.rule,
    required this.civilToday,
    required this.historicalDeviceZone,
    required this.liveDeviceZone,
    required this.sampledAtMs,
    required this.retainedCount,
    required this.retiringCount,
    required this.updatingCount,
    required this.confirmationToken,
  });

  /// Canonical current revision and owned target observed during preview.
  final ScheduleDefinition schedule;

  /// Exact replacement intent; whole-series counts retain their anchor.
  final RecurrenceRule rule;

  /// Caller-supplied absolute civil day, never advanced at confirmation.
  final int? civilToday;

  /// Explicit historical context, not a reconstruction of past device settings.
  final String? historicalDeviceZone;

  /// Named live projection context, if required by the plan.
  final String? liveDeviceZone;

  /// UTC epoch milliseconds of the planner's initial clock sample.
  final int sampledAtMs;

  /// Number of stored IDs for which the plan carries retention evidence.
  final int retainedCount;

  /// Number of obsolete, unprotected stored projections to retire.
  final int retiringCount;

  /// Number of stored projections to update, including provenance-only changes.
  final int updatingCount;

  /// Deterministic opaque fingerprint of this proposal and its bounded plan.
  final String confirmationToken;
}
