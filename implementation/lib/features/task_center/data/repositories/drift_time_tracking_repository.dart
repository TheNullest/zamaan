// Persists timer transitions, manual intervals and correction audits in short transactions.
// Overlap warnings do not finalize aggregate reporting policy.
//
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:zamaan/core/utils/typedef.dart';

import '../../domain/entities/work_target.dart';
import '../../domain/entities/time_session.dart';
import '../../domain/entities/time_accounting.dart';
import '../../domain/repositories/time_history_queries.dart';
import '../../domain/repositories/time_tracking_repository.dart';
import 'work_record_access.dart';
import 'drift_work_insights_repository.dart';
import '../../domain/entities/time_organization_attribution.dart';
import 'occurrence_goal_binding_store.dart';

part 'drift_time_history_queries.dart';
part 'drift_time_report.dart';

/// Carries a rejected clock sample out of a rolled-back transition so its
/// evidence can be committed separately without committing the rejected work.
final class _ClockFault implements Exception {
  /// Pins the original profile and exact open-segment observation.
  const _ClockFault(this.owner, this.event);

  /// Owner whose original segment was inspected inside the transaction.
  final String owner;

  /// Observation to persist after rolling back the rejected transition.
  final TimerClockEvent event;
}

/// Persists timer transitions, manual intervals and correction audits in short
/// transactions. Overlap warnings do not finalize aggregate reporting policy.
class DriftTimeTrackingRepository
    implements TimeTrackingRepository, TimeHistoryQueries {
  /// Creates DriftTimeTrackingRepository from its explicit dependencies and values.
  ///
  /// [access]: Injected ownership checks, clock and SQL mechanics.
  DriftTimeTrackingRepository(this.access);

  /// Injected ownership checks, clock and SQL mechanics.
  final WorkRecordAccess access;

  /// Shared first-activity attribution on the same connection/transaction.
  OccurrenceGoalBindingStore get _bindings =>
      OccurrenceGoalBindingStore(access);

  /// Maps an associated timer row into a pure domain session.
  TimeSession _session(QueryRow r) => TimeSession(
    id: r.read<String>('id'),
    target: access.target(r),
    state: TimerSessionState.values.byName(r.read<String>('state')),
    createdAt: access.instant(r.read<int>('created_at_ms')),
    occurrenceId: r.readNullable<String>('occurrence_id'),
  );

  /// Loads a session by identity/owner, rejecting missing or foreign records.
  Future<QueryRow> _row(String id) async {
    final row = await access.sql.select(
      'SELECT * FROM time_sessions WHERE id=? AND owner_id=?',
      [id, access.owner],
    ).getSingleOrNull();
    if (row == null) throw StateError('Time session not found.');
    return row;
  }

  /// Captures organization whenever the timer opens a separately auditable
  /// interval. Pausing and resuming can straddle an organization change.
  Future<void> _openAttributedSegment(
    String sessionId,
    WorkTarget target,
    String owner,
    int startedAt,
  ) async {
    final segmentId = const Uuid().v4();
    await access.sql.write(
      'INSERT INTO time_segments VALUES (?,?,?,?,NULL)',
      [segmentId, owner, sessionId, startedAt],
      {'time_segments'},
    );
    await DriftWorkInsightsRepository(access)
        .captureOrganization(segmentId, target, owner, startedAt);
  }

  /// Starts an associated timer/open segment or replays a matching existing identity.
  /// First duration target binding commits within the same transition transaction.
  Future<TimeSession> _start(
    String id,
    WorkTarget target,
    String? occurrence,
    int now,
  ) async {
    final owner = access.owner;
    if (id.isEmpty) throw ArgumentError('Session ID is required.');
    final previous = await access.sql.select(
      'SELECT * FROM time_sessions WHERE id=? AND owner_id=?',
      [id, access.owner],
    ).getSingleOrNull();
    if (previous != null) {
      if (previous.read<String>('source') != 'timer' ||
          access.target(previous) != target ||
          previous.readNullable<String>('occurrence_id') != occurrence) {
        throw StateError('Session identity is already used.');
      }
      return _session(previous);
    }
    await access.validateExecutableTarget(target);
    await access.validateNewOccurrence(target, occurrence);
    await _bindings.bindDuration(target, occurrence, now);
    if (owner != access.owner) {
      throw StateError('The local profile changed. Retry starting the timer.');
    }
    await access.sql.write(
      "INSERT INTO time_sessions VALUES (?,?,?,?,?,'running','timer',?)",
      [id, access.owner, ...access.columns(target), occurrence, now],
      {'time_sessions'},
    );
    await _openAttributedSegment(id, target, owner, now);
    final session = _session(await _row(id));
    if (owner != access.owner) {
      throw StateError('The local profile changed. Retry starting the timer.');
    }
    return session;
  }

  /// Loads the exact owned original open interval, including its durable blocker.
  Future<QueryRow> _openSegment(String id, String owner) async {
    final row = await access.sql.select(
      "SELECT e.*, (SELECT c.id FROM timer_clock_events c WHERE c.segment_id=e.id "
      "AND c.kind='anomaly' AND c.resolution IS NULL) AS review_id "
      "FROM time_segments e JOIN time_sessions s ON s.id=e.session_id AND s.owner_id=e.owner_id "
      "WHERE e.session_id=? AND e.owner_id=? AND e.ended_at_ms IS NULL "
      "AND s.source='timer' AND s.state='running'",
      [id, owner],
    ).getSingleOrNull();
    if (row == null) throw StateError('Running session has no open segment.');
    return row;
  }

  /// Selects one checked UTC boundary before touching either side of a switch.
  /// A UI guard is sampled synchronously here, not before waiting for SQLite.
  /// Direct callers still reject impossible boundaries and durable review blockers.
  Future<int> _checkedBoundary(String id, TimerClockGuard? guard) async {
    final owner = access.owner;
    final open = await _openSegment(id, owner);
    if (owner != access.owner) throw StateError('Local profile changed.');
    if (open.readNullable<String>('review_id') != null) {
      throw StateError('Resolve the pending clock review before continuing.');
    }
    final segmentId = open.read<String>('id');
    final sample = guard?.call();
    if (sample != null && sample.segmentId != segmentId) {
      throw StateError(
        'The running segment changed. Review the current timer.',
      );
    }
    final observed = sample?.observedAt ?? access.clock();
    final now = observed.toUtc().millisecondsSinceEpoch;
    if (now < open.read<int>('started_at_ms') || sample?.consistent == false) {
      throw _ClockFault(
        owner,
        TimerClockEvent(
          id: sample?.anomalyId ?? const Uuid().v4(),
          segmentId: segmentId,
          kind: TimerClockEventKind.anomaly,
          observedAt: observed,
          expectedAt: sample?.expectedAt,
        ),
      );
    }
    return now;
  }

  /// Runs one ordinary transition. If its boundary check fails, the whole
  /// transition rolls back before attempting to save the detected observation.
  /// The second transaction rechecks the exact owner/open segment; it cannot
  /// modify another runner even when a competing command wins the race.
  EResultFuture<T> _attemptTransition<T>(Future<T> Function() action) =>
      access.sql.attempt(() async {
        try {
          return await access.sql.transaction(action);
        } on _ClockFault catch (fault) {
          await access.sql.transaction(
            () => _recordClockEvent(fault.event, fault.owner),
          );
          throw StateError(
            'Device clock changed. Resolve the saved clock review.',
          );
        }
      });

  /// Closes the running segment at the already checked single UTC boundary.
  /// A durable blocker cannot be bypassed by a direct repository caller.
  Future<void> _closeSegment(String id, int now) async {
    final open = await _openSegment(id, access.owner);
    if (open.readNullable<String>('review_id') != null ||
        now < open.read<int>('started_at_ms')) {
      throw StateError(
        'Resolve the clock review before closing this interval.',
      );
    }
    await access.sql.write(
      'UPDATE time_segments SET ended_at_ms=? WHERE session_id=? AND owner_id=? AND ended_at_ms IS NULL',
      [now, id, access.owner],
      {'time_segments'},
    );
  }

  /// Closes the open segment and pauses its session at one boundary; repeated pause is
  /// harmless.
  Future<void> _pause(String id, int now) async {
    final row = await _row(id);
    final state = row.read<String>('state');
    if (state == 'paused') return;
    if (state != 'running') throw StateError('The session is stopped.');
    await _closeSegment(id, now);
    await access.sql.write(
      "UPDATE time_sessions SET state='paused' WHERE id=? AND owner_id=?",
      [id, access.owner],
      {'time_sessions'},
    );
  }

  /// Starts an associated timer; competing running sessions fail. Manual entries do not
  /// occupy the active timer slot.
  @override
  EResultFuture<TimeSession> start({
    required String sessionId,
    required WorkTarget target,
    String? occurrenceId,
  }) => access.sql.attempt(
    () => access.sql.transaction(
      () => _start(sessionId, target, occurrenceId, access.now),
    ),
  );

  /// Atomically closes the segment and pauses the timer; stopped sessions are rejected.
  @override
  EResultFuture<void> pause(String id, {TimerClockGuard? clockGuard}) =>
      _attemptTransition(() async {
        final row = await _row(id);
        if (row.read<String>('state') == 'paused') return;
        await _pause(id, await _checkedBoundary(id, clockGuard));
      });

  /// Verifies the original segment fence for a paused timer before a resume.
  /// Existing overlaps are retained as history; only a new interval whose start
  /// is at or after every previous end is eligible. A malformed paused session
  /// with missing/open segments cannot be repaired by an ordinary resume.
  Future<void> _validateResumeBoundary(
    String id,
    String owner,
    int boundary,
  ) async {
    final history = await access.sql.select(
      'SELECT count(*) AS segment_count, count(ended_at_ms) AS closed_count, '
      'max(ended_at_ms) AS latest_end FROM time_segments '
      'WHERE session_id=? AND owner_id=?',
      [id, owner],
    ).getSingle();
    final count = history.read<int>('segment_count');
    final latestEnd = history.readNullable<int>('latest_end');
    if (count == 0 ||
        count != history.read<int>('closed_count') ||
        latestEnd == null) {
      throw StateError(
        'The paused timer has inconsistent segments. No data has been changed.',
      );
    }
    if (boundary < latestEnd) {
      throw StateError(
        'The device clock is earlier than the previous timer end. Correct the clock before resuming.',
      );
    }
  }

  /// Resumes a paused timer and optionally pauses an explicitly identified
  /// active timer in the same transaction. Both segment boundaries use one
  /// clock reading. The retained original end is an inclusive lower fence.
  /// Conflicts/failures roll back the entire transition.
  @override
  EResultFuture<void> resume(
    String id, {
    String? switchingFromSessionId,
    TimerClockGuard? clockGuard,
  }) => _attemptTransition(() async {
    final owner = access.owner;
    final row = await _row(id);
    if (row.read<String>('source') != 'timer') {
      throw StateError('Only timer sessions can resume.');
    }
    QueryRow? switchingFrom;
    if (switchingFromSessionId != null) {
      if (switchingFromSessionId == id) {
        throw ArgumentError('Switching requires a different timer.');
      }
      switchingFrom = await _row(switchingFromSessionId);
      if (switchingFrom.read<String>('source') != 'timer') {
        throw StateError('Only timer sessions can switch.');
      }
    }
    if (row.read<String>('state') == 'running') return;
    if (row.read<String>('state') != 'paused') {
      throw StateError('Only a paused session can resume.');
    }
    await access.validateExecutableTarget(access.target(row));
    await access.validateNewOccurrence(
      access.target(row),
      row.readNullable<String>('occurrence_id'),
    );
    final boundary = switchingFromSessionId == null
        ? access.now
        : await _checkedBoundary(switchingFromSessionId, clockGuard);
    // Validate before touching the other runner. The same transaction and
    // clock sample protect both sides of a confirmed switch.
    await _validateResumeBoundary(id, owner, boundary);
    if (owner != access.owner) {
      throw StateError('The local profile changed. Retry resuming the timer.');
    }
    if (switchingFrom != null) {
      if (switchingFrom.read<String>('state') != 'running') {
        throw StateError('The active session changed.');
      }
      await _pause(switchingFromSessionId!, boundary);
    }
    if (owner != access.owner) {
      throw StateError('The local profile changed. Retry resuming the timer.');
    }
    await access.sql.write(
      "UPDATE time_sessions SET state='running' WHERE id=? AND owner_id=?",
      [id, owner],
      {'time_sessions'},
    );
    await _openAttributedSegment(id, access.target(row), owner, boundary);
    if (owner != access.owner) {
      throw StateError('The local profile changed. Retry resuming the timer.');
    }
  });

  /// Atomically closes a running segment and stops its session; already-stopped sessions
  /// add no time.
  @override
  EResultFuture<void> stop(String id, {TimerClockGuard? clockGuard}) =>
      _attemptTransition(() async {
        final row = await _row(id);
        if (row.read<String>('state') == 'stopped') return;
        if (row.read<String>('state') == 'running') {
          await _closeSegment(id, await _checkedBoundary(id, clockGuard));
        }
        await access.sql.write(
          "UPDATE time_sessions SET state='stopped' WHERE id=? AND owner_id=?",
          [id, access.owner],
          {'time_sessions'},
        );
      });

  /// Atomically pauses the explicitly identified timer and starts the requested target at
  /// the same clock boundary. Failure preserves the original active timer.
  @override
  EResultFuture<TimeSession> switchTo({
    required String currentSessionId,
    required String newSessionId,
    required WorkTarget target,
    String? occurrenceId,
    TimerClockGuard? clockGuard,
  }) => _attemptTransition(() async {
    final owner = access.owner;
    if (currentSessionId == newSessionId) {
      throw ArgumentError('Switching requires a new session identity.');
    }
    // Validate the old identity even on an idempotent retry; a foreign or
    // manual session must never be accepted as the switch source.
    final old = await _row(currentSessionId);
    if (old.read<String>('source') != 'timer') {
      throw StateError('Only timer sessions can switch.');
    }
    final next = await access.sql.select(
      'SELECT * FROM time_sessions WHERE id=? AND owner_id=?',
      [newSessionId, access.owner],
    ).getSingleOrNull();
    if (next != null) {
      if (next.read<String>('source') != 'timer' ||
          next.read<String>('state') != 'running' ||
          access.target(next) != target ||
          next.readNullable<String>('occurrence_id') != occurrenceId) {
        throw StateError('Session identity is already used.');
      }
      return _session(next);
    }
    if (old.read<String>('state') != 'running') {
      throw StateError('The active session changed.');
    }
    // Read the clock once: the old close and new start must share one boundary
    // so explicit switching neither duplicates nor drops time between segments.
    final boundary = await _checkedBoundary(currentSessionId, clockGuard);
    await _pause(currentSessionId, boundary);
    if (owner != access.owner) {
      throw StateError('The local profile changed. Retry switching timers.');
    }
    final session = await _start(newSessionId, target, occurrenceId, boundary);
    if (owner != access.owner) {
      throw StateError('The local profile changed. Retry switching timers.');
    }
    return session;
  });

  /// Reads an owned, exact open original segment for an evidence write or resolution.
  Future<QueryRow> _reviewSegment(String segmentId, String owner) async {
    final segment = await access.sql.select(
      "SELECT e.* FROM time_segments e JOIN time_sessions s ON s.id=e.session_id "
      "AND s.owner_id=e.owner_id WHERE e.id=? AND e.owner_id=? "
      "AND e.ended_at_ms IS NULL AND s.state='running' AND s.source='timer'",
      [segmentId, owner],
    ).getSingleOrNull();
    if (segment == null || owner != access.owner) {
      throw StateError(
        'The original running segment changed. Review the current timer.',
      );
    }
    return segment;
  }

  /// Inserts an immutable observation after checking the exact active owner/segment.
  /// The uniqueness rules preserve the first unresolved incident and first restart
  /// provenance even if a ticker, command failure and read retry race.
  Future<String> _recordClockEvent(TimerClockEvent event, String owner) async {
    await _reviewSegment(event.segmentId, owner);
    if (event.id.isEmpty ||
        event.resolution != null ||
        event.resolvedAt != null ||
        event.creditedEnd != null ||
        event.reason != null ||
        (event.kind == TimerClockEventKind.reconstructed &&
            event.expectedAt != null)) {
      throw ArgumentError('Invalid clock observation.');
    }
    final prior = await access.sql.select(
      "SELECT id FROM timer_clock_events WHERE segment_id=? AND kind=? "
      "AND (?='reconstructed' OR resolution IS NULL)",
      [event.segmentId, event.kind.name, event.kind.name],
    ).getSingleOrNull();
    if (prior != null) return prior.read<String>('id');
    if (owner != access.owner) throw StateError('Local profile changed.');
    await access.sql.write(
      'INSERT INTO timer_clock_events VALUES(?,?,?,?,?,NULL,NULL,NULL,NULL)',
      [
        event.id,
        event.segmentId,
        event.kind.name,
        event.observedAt.toUtc().millisecondsSinceEpoch,
        event.expectedAt?.toUtc().millisecondsSinceEpoch,
      ],
      {'timer_clock_events'},
    );
    if (owner != access.owner) throw StateError('Local profile changed.');
    return event.id;
  }

  /// Persists the observation without committing any elapsed time.
  @override
  EResultFuture<String> recordClockEvent(TimerClockEvent event) =>
      access.sql.attempt(() {
        final owner = access.owner;
        return access.sql.transaction(() => _recordClockEvent(event, owner));
      });

  /// Resolves only the displayed pending event, keeping all earlier originals and
  /// corrections. A terminal decision closes and stops the exact session atomically.
  @override
  EResultFuture<void> resolveClockEvent({
    required String eventId,
    required String segmentId,
    required TimerClockResolution resolution,
    DateTime? confirmedEnd,
    String? reason,
    TimerClockGuard? clockGuard,
  }) => access.sql.attempt(
    () => access.sql.transaction(() async {
      final owner = access.owner;
      final segment = await _reviewSegment(segmentId, owner);
      final pending = await access.sql.select(
        "SELECT id FROM timer_clock_events WHERE id=? AND segment_id=? "
        "AND kind='anomaly' AND resolution IS NULL",
        [eventId, segmentId],
      ).getSingleOrNull();
      if (pending == null) {
        throw StateError('The clock review changed. Review again.');
      }
      final start = segment.read<int>('started_at_ms');
      final sessionId = segment.read<String>('session_id');
      int? end;
      String? explanation;
      if (resolution == TimerClockResolution.revalidated) {
        final sample = clockGuard?.call();
        if (sample == null ||
            sample.segmentId != segmentId ||
            !sample.consistent ||
            sample.observedAt.toUtc().millisecondsSinceEpoch < start ||
            confirmedEnd != null ||
            reason != null) {
          throw StateError('The original clock anchor cannot be revalidated.');
        }
      } else if (resolution == TimerClockResolution.discarded) {
        if (confirmedEnd != null || reason != null) {
          throw ArgumentError('Unexpected recovery input.');
        }
        end = start;
      } else {
        end = confirmedEnd?.toUtc().millisecondsSinceEpoch;
        explanation = reason?.trim();
        if (end == null ||
            end <= start ||
            explanation == null ||
            explanation.isEmpty) {
          throw ArgumentError(
            'Confirm a positive interval and supply a reason.',
          );
        }
        // Do not turn a legacy reversed original segment into additional positive
        // overlapping work. Zero-credit closure and ordinary correction stay available.
        final earlier = await access.sql.select(
          'SELECT max(ended_at_ms) AS latest FROM time_segments WHERE owner_id=? '
          'AND session_id=? AND id!=?',
          [owner, sessionId, segmentId],
        ).getSingle();
        if ((earlier.readNullable<int>('latest') ?? start) > start) {
          throw StateError(
            'Previous original segments overlap this start. Close without credit and review History.',
          );
        }
      }
      if (owner != access.owner) throw StateError('Local profile changed.');
      if (end != null) {
        if (await access.sql.write(
              'UPDATE time_segments SET ended_at_ms=? WHERE id=? AND owner_id=? AND ended_at_ms IS NULL',
              [end, segmentId, owner],
              {'time_segments'},
            ) !=
            1) {
          throw StateError('The running segment changed.');
        }
        if (await access.sql.write(
              "UPDATE time_sessions SET state='stopped' WHERE id=? AND owner_id=? AND state='running'",
              [sessionId, owner],
              {'time_sessions'},
            ) !=
            1) {
          throw StateError('The running session changed.');
        }
      }
      if (await access.sql.write(
            'UPDATE timer_clock_events SET resolution=?,resolved_at_ms=?,credited_end_ms=?,reason=? '
            'WHERE id=? AND segment_id=? AND resolution IS NULL',
            [resolution.name, access.now, end, explanation, eventId, segmentId],
            {'timer_clock_events'},
          ) !=
          1) {
        throw StateError('The clock review changed.');
      }
      if (owner != access.owner) throw StateError('Local profile changed.');
    }),
  );

  /// Observes the sole running session or null; paused/manual sessions are not active
  /// timers.
  @override
  Stream<TimeSession?> watchActive() => access.sql
      .select(
        "SELECT * FROM time_sessions WHERE owner_id=? AND state='running'",
        [access.owner],
        {'time_sessions'},
      )
      .watch()
      .map((rows) => rows.isEmpty ? null : _session(rows.single));

  /// One query supplies both observed and post-command timer snapshots.
  Selectable<QueryRow> _timerRows(String owner) => access.sql.select(
    '''SELECT s.*,
      coalesce(t.title,p.title || ' / ' || c.title) AS label,
      coalesce(sum(CASE WHEN e.ended_at_ms IS NOT NULL
        THEN e.ended_at_ms-e.started_at_ms ELSE 0 END),0) AS recorded_ms,
      sum(CASE WHEN e.id IS NOT NULL AND e.ended_at_ms IS NULL THEN 1 ELSE 0 END) AS open_count,
      max(CASE WHEN e.ended_at_ms IS NULL THEN e.started_at_ms END) AS open_start,
      max(CASE WHEN e.ended_at_ms IS NULL THEN e.id END) AS open_id,
      (SELECT c.id FROM timer_clock_events c JOIN time_segments x ON x.id=c.segment_id
       WHERE x.session_id=s.id AND x.owner_id=s.owner_id AND x.ended_at_ms IS NULL
       AND c.kind='anomaly' AND c.resolution IS NULL) AS review_id,
      EXISTS(SELECT 1 FROM timer_clock_events c JOIN time_segments x ON x.id=c.segment_id
       WHERE x.session_id=s.id AND x.owner_id=s.owner_id AND x.ended_at_ms IS NULL
       AND c.kind='reconstructed') AS reconstructed
      FROM time_sessions s
      LEFT JOIN effective_time_segments e ON e.session_id=s.id AND e.owner_id=s.owner_id
      LEFT JOIN tasks t ON t.id=s.task_id AND t.owner_id=s.owner_id
      LEFT JOIN subtasks c ON c.id=s.subtask_id AND c.owner_id=s.owner_id
      LEFT JOIN tasks p ON p.id=c.task_id AND p.owner_id=c.owner_id
      WHERE s.owner_id=? AND s.source='timer' AND s.state!='stopped'
      GROUP BY s.id ORDER BY s.created_at_ms,s.id''',
    [owner],
    {
      'time_sessions',
      'time_segments',
      'time_corrections',
      'timer_clock_events',
      'tasks',
      'subtasks',
    },
  );

  /// Rehydrates a consistent query result and fails rather than repairing an
  /// inconsistent running/open-segment relationship during a read.
  List<TimerSnapshot> _timerValues(List<QueryRow> rows, String owner) {
    if (owner != access.owner) throw StateError('Local profile changed.');
    return rows.map((row) {
      final session = _session(row);
      if (row.read<int>('open_count') !=
          (session.state == TimerSessionState.running ? 1 : 0)) {
        throw StateError(
          'Timer segment state is inconsistent. No data has been changed.',
        );
      }
      final start = row.readNullable<int>('open_start');
      return TimerSnapshot(
        session: session,
        label: row.read<String>('label'),
        recorded: Duration(milliseconds: row.read<int>('recorded_ms')),
        runningSince: start == null ? null : access.instant(start),
        openSegmentId: row.readNullable<String>('open_id'),
        clockReviewId: row.readNullable<String>('review_id'),
        reconstructed: row.read<int>('reconstructed') == 1,
      );
    }).toList();
  }

  /// Observes all owned running/paused timers after committed query changes.
  @override
  Stream<List<TimerSnapshot>> watchTimers() {
    final owner = access.owner;
    return _timerRows(owner).watch().map((rows) => _timerValues(rows, owner));
  }

  /// Reads current persisted state before unlocking an awaited UI command.
  @override
  EResultFuture<List<TimerSnapshot>> timers() => access.sql.attempt(() async {
    final owner = access.owner;
    return _timerValues(await _timerRows(owner).get(), owner);
  });

  /// Observes original segments and their ordered audits in one read transaction.
  /// Null [target] includes standalone entries; a task does not aggregate its
  /// subtasks. Restrict every result set before materializing rows in Dart.
  @override
  Stream<List<TimeHistoryEntry>> watchHistory({WorkTarget? target}) {
    final owner = access.owner;
    // All scoped queries use the same fixed SQL predicate and bound parameters.
    // Avoid a variable-length IN list, which would hit SQLite parameter limits
    // for large profiles. Target IDs never become SQL syntax.
    final predicate = target == null
        ? 's.owner_id=?'
        : 's.owner_id=? AND s.task_id IS ? AND s.subtask_id IS ?';
    final args = <Object?>[
      owner,
      if (target != null) ...access.columns(target),
    ];
    // A global audit already knows the segment owner. Join the session only
    // when restricting an audit to one target, preserving the global plan.
    final auditJoin = target == null
        ? ''
        : 'JOIN time_sessions s ON s.id=e.session_id AND s.owner_id=e.owner_id ';
    final auditPredicate = target == null ? 'e.owner_id=?' : predicate;
    return access.sql
        .select('SELECT s.id FROM time_sessions s WHERE $predicate', args, {
          'time_sessions',
          'time_segments',
          'time_corrections',
          'timer_clock_events',
          'time_organization_attributions',
          'tasks',
          'subtasks',
        })
        .watch()
        .asyncMap((_) async {
          if (owner != access.identity.userId) {
            throw StateError('Local profile changed.');
          }
          final entries = await access.sql.transaction(() async {
            // The connection may have queued this snapshot behind another
            // operation. Reject an intervening profile change before reading.
            if (owner != access.identity.userId) {
              throw StateError('Local profile changed.');
            }
            return _readHistory(
              predicate: predicate,
              args: args,
              auditJoin: auditJoin,
              auditPredicate: auditPredicate,
            );
          });
          // Do not publish a completed read for a different selected owner.
          if (owner != access.identity.userId) {
            throw StateError('Local profile changed.');
          }
          return entries;
        });
  }

  /// Reads all four query projections in the caller's read transaction.
  /// Scoped modes select audit rows using the same effective segment IDs.
  Future<List<TimeHistoryEntry>> _readHistory({
    required String predicate,
    required List<Object?> args,
    required String auditJoin,
    required String auditPredicate,
    String prefix = '',
    String order = 'e.started_at_ms DESC,e.id',
    bool report = false,
  }) async {
    final rows = await access.sql.select('''
          $prefix
          SELECT e.*,s.task_id,s.subtask_id,s.occurrence_id,s.state,s.source,
          CASE WHEN s.task_id IS NOT NULL THEN t.title
            WHEN s.subtask_id IS NOT NULL THEN p.title || ' / ' || c.title
            ELSE 'Standalone' END AS target_label
          FROM time_segments e JOIN time_sessions s ON s.id=e.session_id AND s.owner_id=e.owner_id
          LEFT JOIN tasks t ON t.id=s.task_id AND t.owner_id=s.owner_id
          LEFT JOIN subtasks c ON c.id=s.subtask_id AND c.owner_id=s.owner_id
          LEFT JOIN tasks p ON p.id=c.task_id AND p.owner_id=c.owner_id
          WHERE $predicate
          ORDER BY $order
        ''', args).get();
    final revisions = await access.sql.select('''
          $prefix
          SELECT c.* FROM time_corrections c JOIN time_segments e ON e.id=c.segment_id
          $auditJoin
          WHERE $auditPredicate ${report ? _latestRevision("time_corrections") : ""}
          ORDER BY c.segment_id,c.revision
        ''', args).get();
    final evidence = report
        ? <QueryRow>[]
        : await access.sql
              .select(
                '$prefix SELECT c.* FROM timer_clock_events c JOIN time_segments e ON e.id=c.segment_id '
                '$auditJoin'
                'WHERE $auditPredicate ORDER BY c.segment_id,c.observed_at_ms,c.id',
                args,
              )
              .get();
    final attributionRows = await access.sql.select('''
              $prefix
              SELECT c.* FROM time_organization_attributions c
              JOIN time_segments e ON e.id=c.segment_id $auditJoin
              WHERE $auditPredicate ${report ? _latestRevision("time_organization_attributions") : ""}
              ORDER BY c.segment_id,c.revision
              ''', args).get();
    final insights = DriftWorkInsightsRepository(access);
    final byAttribution = <String, List<TimeOrganizationAttribution>>{};
    for (final row in attributionRows) {
      (byAttribution[row.read<String>('segment_id')] ??= []).add(
        insights.organization(row),
      );
    }
    final byEvidence = <String, List<TimerClockEvent>>{};
    for (final row in evidence) {
      final segmentId = row.read<String>('segment_id');
      final resolution = row.readNullable<String>('resolution');

      /// Converts nullable evidence instants without guessing missing values.
      DateTime? instant(String column) {
        final ms = row.readNullable<int>(column);
        return ms == null ? null : access.instant(ms);
      }

      (byEvidence[segmentId] ??= []).add(
        TimerClockEvent(
          id: row.read<String>('id'),
          segmentId: segmentId,
          kind: TimerClockEventKind.values.byName(row.read<String>('kind')),
          observedAt: access.instant(row.read<int>('observed_at_ms')),
          expectedAt: instant('expected_at_ms'),
          resolution: resolution == null
              ? null
              : TimerClockResolution.values.byName(resolution),
          resolvedAt: instant('resolved_at_ms'),
          creditedEnd: instant('credited_end_ms'),
          reason: row.readNullable<String>('reason'),
        ),
      );
    }
    // Group the ordered audit rows once, then attach them to original
    // segments inside this read transaction to avoid mixed-revision snapshots.
    final bySegment = <String, List<TimeCorrection>>{};
    for (final r in revisions) {
      (bySegment[r.read<String>('segment_id')] ??= []).add(
        TimeCorrection(
          revision: r.read<int>('revision'),
          startsAt: access.instant(r.read<int>('started_at_ms')),
          endsAt: access.instant(r.read<int>('ended_at_ms')),
          reason: r.read<String>('reason'),
          createdAt: access.instant(r.read<int>('created_at_ms')),
        ),
      );
    }
    return rows
        .map(
          (r) => TimeHistoryEntry(
            original: TimeSegment(
              id: r.read<String>('id'),
              sessionId: r.read<String>('session_id'),
              startsAt: access.instant(r.read<int>('started_at_ms')),
              endsAt: r.readNullable<int>('ended_at_ms') == null
                  ? null
                  : access.instant(r.read<int>('ended_at_ms')),
            ),
            source: TimeRecordSource.values.byName(r.read<String>('source')),
            state: TimerSessionState.values.byName(r.read<String>('state')),
            target:
                r.readNullable<String>('task_id') == null &&
                    r.readNullable<String>('subtask_id') == null
                ? null
                : access.target(r),
            targetLabel: r.read<String>('target_label'),
            occurrenceId: r.readNullable<String>('occurrence_id'),
            corrections: bySegment[r.read<String>('id')] ?? [],
            clockEvents: byEvidence[r.read<String>('id')] ?? [],
            organizationHistory: byAttribution[r.read<String>('id')] ?? [],
          ),
        )
        .toList();
  }

  /// Current owner used by retained History workflows.
  @override
  String get historyOwner => access.identity.userId;

  /// Profile transitions revoke already rendered History pages.
  @override
  Stream<String> get historyOwners =>
      access.identity.userChanges.map((user) => user?.id ?? '');

  /// Watches the requested History page and the full filter's accounting.
  @override
  Stream<TimeHistoryPage> watchHistoryPage(TimeHistoryScope scope, int page) =>
      _watchHistoryPage(scope, page);

  /// Observes period-scoped interval projections for Reports.
  @override
  Stream<List<TimeHistoryEntry>> watchReportHistory(TimeHistoryScope scope) =>
      _watchReportHistory(scope);

  /// Observes clipped report totals and optional detail in one read snapshot.
  @override
  Stream<TimeReport> watchTimeReport(
    TimeHistoryScope scope, {
    bool organization = false,
    List<DateTime> days = const [],
  }) => _watchHistoryRead(
    (owner) => _timeReport(scope, owner, organization, days),
  );

  /// Loads filter options independently of the visible page or report period.
  @override
  Future<List<TimeHistoryAssociation>> historyAssociations({
    bool includeEffort = false,
  }) => _historyAssociations(includeEffort);

  /// Reads retained owner-scoped history using the segment/progress representation in the
  /// return type.
  @override
  EResultFuture<List<TimeSegment>> history(WorkTarget target) =>
      access.sql.attempt(
        () async =>
            (await access.sql
                    .select(
                      '''SELECT e.* FROM effective_time_segments e JOIN time_sessions s ON s.id=e.session_id
    WHERE s.owner_id=? AND s.task_id IS ? AND s.subtask_id IS ? ORDER BY e.started_at_ms,e.id''',
                      [access.owner, ...access.columns(target)],
                    )
                    .get())
                .map(
                  (r) => TimeSegment(
                    id: r.read<String>('id'),
                    sessionId: r.read<String>('session_id'),
                    startsAt: access.instant(r.read<int>('started_at_ms')),
                    endsAt: r.readNullable<int>('ended_at_ms') == null
                        ? null
                        : access.instant(r.read<int>('ended_at_ms')),
                  ),
                )
                .toList(),
      );

  /// Sums closed effective target/scope intervals arithmetically. This is not a finalized
  /// profile-wide overlap-reporting policy.
  @override
  EResultFuture<Duration> recordedDuration(
    WorkTarget target, {
    String? occurrenceId,
  }) => access.sql.attempt(() async {
    await access.validateOccurrence(target, occurrenceId);
    final row = await access.sql
        .select(
          '''SELECT coalesce(sum(e.ended_at_ms-e.started_at_ms),0) AS total FROM effective_time_segments e JOIN time_sessions s ON s.id=e.session_id
      WHERE s.owner_id=? AND s.task_id IS ? AND s.subtask_id IS ? AND (? IS NULL OR s.occurrence_id=?) AND e.ended_at_ms IS NOT NULL''',
          [access.owner, ...access.columns(target), occurrenceId, occurrenceId],
        )
        .getSingle();
    return Duration(milliseconds: row.read<int>('total'));
  });

  /// Finds intersecting half-open effective intervals; adjacent boundaries do
  /// not overlap and open segments end at the current clock for this check.
  /// [owner] is captured before admission by the enclosing history write.
  Future<List<String>> _overlaps(
    String owner,
    int from,
    int until, {
    String? excluding,
  }) async => (await access.sql.select(
    'SELECT id FROM effective_time_segments WHERE owner_id=? AND started_at_ms<? AND coalesce(ended_at_ms,?)>? AND (? IS NULL OR id!=?) ORDER BY id',
    [owner, until, access.now, from, excluding, excluding],
  ).get()).map((r) => r.read<String>('id')).toList();

  /// Captures the selected owner before SQLite admits the transaction.
  /// A queued write cannot silently bind to a different profile; the final
  /// check is inside the transaction so a changed selection rolls back writes.
  /// This checks owner identity, not a general away-and-back generation token.
  EResultFuture<T> _historyWrite<T>(Future<T> Function(String owner) write) =>
      access.sql.attempt(() {
        final owner = access.owner;
        return access.sql.transaction(() async {
          if (owner != access.identity.userId) {
            throw StateError('Local profile changed. Reopen time history.');
          }
          final result = await write(owner);
          if (owner != access.identity.userId) {
            throw StateError('Local profile changed. Reopen time history.');
          }
          return result;
        });
      });

  /// Atomically creates a stopped manual session/positive interval under the
  /// originally selected owner. Null target is standalone and cannot reference
  /// an occurrence. Overlaps remain and are returned as warnings.
  @override
  EResultFuture<ManualTimeResult> recordManual({
    required String sessionId,
    WorkTarget? target,
    required DateTime from,
    required DateTime until,
    String? occurrenceId,
  }) => _historyWrite((owner) async {
    if (until.millisecondsSinceEpoch <= from.millisecondsSinceEpoch ||
        sessionId.isEmpty) {
      throw ArgumentError('A positive interval and session ID are required.');
    }
    final now = access.now;
    if (target == null) {
      if (occurrenceId != null) {
        throw ArgumentError(
          'Standalone entries cannot belong to an occurrence.',
        );
      }
    } else {
      await access.validateTarget(target);
      // A manual entry may document a past closed interval after retirement.
      // An interval extending into the future still requires executable work.
      if (until.millisecondsSinceEpoch > now) {
        await access.validateExecutableTarget(target);
      }
      await access.validateNewOccurrence(target, occurrenceId);
      await _bindings.bindDuration(target, occurrenceId, now);
    }
    final overlaps = await _overlaps(
      owner,
      from.millisecondsSinceEpoch,
      until.millisecondsSinceEpoch,
    );
    if (owner != access.identity.userId) {
      throw StateError('The local profile changed. Reopen time history.');
    }
    await access.sql.write(
      "INSERT INTO time_sessions VALUES (?,?,?,?,?,'stopped','manual',?)",
      [
        sessionId,
        owner,
        ...target == null ? [null, null] : access.columns(target),
        occurrenceId,
        now,
      ],
      {'time_sessions'},
    );
    await access.sql.write(
      'INSERT INTO time_segments VALUES (?,?,?,?,?)',
      [
        const Uuid().v4(),
        owner,
        sessionId,
        from.millisecondsSinceEpoch,
        until.millisecondsSinceEpoch,
      ],
      {'time_segments'},
    );
    return ManualTimeResult(sessionId, overlaps);
  });

  /// Appends a reasoned correction without replacing the original segment.
  /// Requires a stopped session of the originally selected owner; the expected
  /// revision rejects stale editors. Returns retained-overlap warnings.
  @override
  EResultFuture<ManualTimeResult> correct({
    required String segmentId,
    required DateTime from,
    required DateTime until,
    required String reason,
    int? expectedRevision,
  }) => _historyWrite((owner) async {
    if (until.millisecondsSinceEpoch <= from.millisecondsSinceEpoch ||
        reason.trim().isEmpty) {
      throw ArgumentError(
        'A positive interval and correction reason are required.',
      );
    }
    final row = await access.sql.select(
      'SELECT s.session_id,t.state FROM time_segments s JOIN time_sessions t ON t.id=s.session_id WHERE s.id=? AND s.owner_id=?',
      [segmentId, owner],
    ).getSingleOrNull();
    if (row == null || row.read<String>('state') != 'stopped') {
      throw StateError('Stop the session before correcting its history.');
    }
    final overlaps = await _overlaps(
      owner,
      from.millisecondsSinceEpoch,
      until.millisecondsSinceEpoch,
      excluding: segmentId,
    );
    final revision = (await access.sql.select(
      'SELECT coalesce(max(revision),0)+1 AS next FROM time_corrections WHERE segment_id=?',
      [segmentId],
    ).getSingle()).read<int>('next');
    // Compare inside the same write transaction as the append. A stale
    // editor cannot silently replace the effective interval chosen elsewhere.
    if (expectedRevision != null && revision != expectedRevision + 1) {
      throw StateError(
        'This record changed. Reopen it before adding a correction.',
      );
    }
    await access.sql.write(
      'INSERT INTO time_corrections VALUES (?,?,?,?,?,?)',
      [
        segmentId,
        revision,
        from.millisecondsSinceEpoch,
        until.millisecondsSinceEpoch,
        reason.trim(),
        access.now,
      ],
      {'time_corrections'},
    );
    return ManualTimeResult(row.read<String>('session_id'), overlaps);
  });
}
