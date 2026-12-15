// Persists timer transitions, manual intervals and correction audits in short transactions.
// Overlap warnings do not finalize aggregate reporting policy.
//
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:zamaan/core/utils/typedef.dart';

import '../../domain/entities/work_target.dart';
import '../../domain/entities/time_session.dart';
import '../../domain/repositories/time_tracking_repository.dart';
import 'work_record_access.dart';
import 'occurrence_goal_binding_store.dart';

/// Persists timer transitions, manual intervals and correction audits in short
/// transactions. Overlap warnings do not finalize aggregate reporting policy.
class DriftTimeTrackingRepository implements TimeTrackingRepository {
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
    await access.validateTarget(target);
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
    await access.sql.write(
      'INSERT INTO time_segments VALUES (?,?,?,?,NULL)',
      [const Uuid().v4(), access.owner, id, now],
      {'time_segments'},
    );
    final session = _session(await _row(id));
    if (owner != access.owner) {
      throw StateError('The local profile changed. Retry starting the timer.');
    }
    return session;
  }

  /// Closes the running segment at the boundary; clock reversal fails before changing
  /// data.
  Future<void> _closeSegment(String id, int now) async {
    final open = await access.sql.select(
      'SELECT started_at_ms FROM time_segments WHERE session_id=? AND owner_id=? AND ended_at_ms IS NULL',
      [id, access.owner],
    ).getSingleOrNull();
    if (open == null) throw StateError('Running session has no open segment.');
    if (now < open.read<int>('started_at_ms')) {
      throw StateError(
        'The device clock moved backwards. Review the active session before stopping it.',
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
  EResultFuture<void> pause(String id) => access.sql.attempt(
    () => access.sql.transaction(() => _pause(id, access.now)),
  );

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
  }) => access.sql.attempt(
    () => access.sql.transaction(() async {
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
      final boundary = access.now;
      // Validate before touching the other runner. The same transaction and
      // clock sample protect both sides of a confirmed switch.
      await _validateResumeBoundary(id, owner, boundary);
      if (owner != access.owner) {
        throw StateError(
          'The local profile changed. Retry resuming the timer.',
        );
      }
      if (switchingFrom != null) {
        if (switchingFrom.read<String>('state') != 'running') {
          throw StateError('The active session changed.');
        }
        await _pause(switchingFromSessionId!, boundary);
      }
      if (owner != access.owner) {
        throw StateError(
          'The local profile changed. Retry resuming the timer.',
        );
      }
      await access.sql.write(
        "UPDATE time_sessions SET state='running' WHERE id=? AND owner_id=?",
        [id, owner],
        {'time_sessions'},
      );
      await access.sql.write(
        'INSERT INTO time_segments VALUES (?,?,?,?,NULL)',
        [const Uuid().v4(), owner, id, boundary],
        {'time_segments'},
      );
      if (owner != access.owner) {
        throw StateError(
          'The local profile changed. Retry resuming the timer.',
        );
      }
    }),
  );

  /// Atomically closes a running segment and stops its session; already-stopped sessions
  /// add no time.
  @override
  EResultFuture<void> stop(String id) => access.sql.attempt(
    () => access.sql.transaction(() async {
      final row = await _row(id);
      if (row.read<String>('state') == 'stopped') return;
      if (row.read<String>('state') == 'running') {
        await _closeSegment(id, access.now);
      }
      await access.sql.write(
        "UPDATE time_sessions SET state='stopped' WHERE id=? AND owner_id=?",
        [id, access.owner],
        {'time_sessions'},
      );
    }),
  );

  /// Atomically pauses the explicitly identified timer and starts the requested target at
  /// the same clock boundary. Failure preserves the original active timer.
  @override
  EResultFuture<TimeSession> switchTo({
    required String currentSessionId,
    required String newSessionId,
    required WorkTarget target,
    String? occurrenceId,
  }) => access.sql.attempt(
    () => access.sql.transaction(() async {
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
      final boundary = access.now;
      await _pause(currentSessionId, boundary);
      if (owner != access.owner) {
        throw StateError('The local profile changed. Retry switching timers.');
      }
      final session = await _start(
        newSessionId,
        target,
        occurrenceId,
        boundary,
      );
      if (owner != access.owner) {
        throw StateError('The local profile changed. Retry switching timers.');
      }
      return session;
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
      max(CASE WHEN e.ended_at_ms IS NULL THEN e.id END) AS open_id
      FROM time_sessions s
      LEFT JOIN effective_time_segments e ON e.session_id=s.id AND e.owner_id=s.owner_id
      LEFT JOIN tasks t ON t.id=s.task_id AND t.owner_id=s.owner_id
      LEFT JOIN subtasks c ON c.id=s.subtask_id AND c.owner_id=s.owner_id
      LEFT JOIN tasks p ON p.id=c.task_id AND p.owner_id=c.owner_id
      WHERE s.owner_id=? AND s.source='timer' AND s.state!='stopped'
      GROUP BY s.id ORDER BY s.created_at_ms,s.id''',
    [owner],
    {'time_sessions', 'time_segments', 'time_corrections', 'tasks', 'subtasks'},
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

  /// Observes original segments and ordered correction audits in a read transaction. No
  /// target includes standalone entries; task filters do not aggregate child history.
  @override
  Stream<List<TimeHistoryEntry>> watchHistory({WorkTarget? target}) {
    final owner = access.owner;
    return access.sql
        .select(
          'SELECT id FROM time_sessions WHERE owner_id=?',
          [owner],
          {
            'time_sessions',
            'time_segments',
            'time_corrections',
            'tasks',
            'subtasks',
          },
        )
        .watch()
        .asyncMap((_) {
          if (owner != access.owner) throw StateError('Local profile changed.');
          return access.sql.transaction(() async {
            final rows = await access.sql
                .select(
                  '''
          SELECT e.*,s.task_id,s.subtask_id,s.occurrence_id,s.state,s.source,
          CASE WHEN s.task_id IS NOT NULL THEN t.title
            WHEN s.subtask_id IS NOT NULL THEN p.title || ' / ' || c.title
            ELSE 'Standalone' END AS target_label
          FROM time_segments e JOIN time_sessions s ON s.id=e.session_id
          LEFT JOIN tasks t ON t.id=s.task_id AND t.owner_id=s.owner_id
          LEFT JOIN subtasks c ON c.id=s.subtask_id AND c.owner_id=s.owner_id
          LEFT JOIN tasks p ON p.id=c.task_id AND p.owner_id=c.owner_id
          WHERE s.owner_id=? AND (?=1 OR (s.task_id IS ? AND s.subtask_id IS ?))
          ORDER BY e.started_at_ms DESC,e.id
        ''',
                  [
                    owner,
                    target == null ? 1 : 0,
                    ...target == null ? [null, null] : access.columns(target),
                  ],
                )
                .get();
            final revisions = await access.sql
                .select(
                  '''
          SELECT c.* FROM time_corrections c JOIN time_segments e ON e.id=c.segment_id
          WHERE e.owner_id=? ORDER BY c.segment_id,c.revision
        ''',
                  [owner],
                )
                .get();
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
                    source: TimeRecordSource.values.byName(
                      r.read<String>('source'),
                    ),
                    state: TimerSessionState.values.byName(
                      r.read<String>('state'),
                    ),
                    target:
                        r.readNullable<String>('task_id') == null &&
                            r.readNullable<String>('subtask_id') == null
                        ? null
                        : access.target(r),
                    targetLabel: r.read<String>('target_label'),
                    occurrenceId: r.readNullable<String>('occurrence_id'),
                    corrections: bySegment[r.read<String>('id')] ?? [],
                  ),
                )
                .toList();
          });
        });
  }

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

  /// Finds intersecting owner-scoped half-open effective intervals; adjacent boundaries do
  /// not overlap and open segments end at the current clock for this check.
  Future<List<String>> _overlaps(
    int from,
    int until, {
    String? excluding,
  }) async => (await access.sql.select(
    'SELECT id FROM effective_time_segments WHERE owner_id=? AND started_at_ms<? AND coalesce(ended_at_ms,?)>? AND (? IS NULL OR id!=?) ORDER BY id',
    [access.owner, until, access.now, from, excluding, excluding],
  ).get()).map((r) => r.read<String>('id')).toList();

  /// Atomically creates a stopped manual session/positive interval. Null target is
  /// standalone and cannot reference an occurrence. Overlaps remain and are returned as
  /// warnings.
  @override
  EResultFuture<ManualTimeResult> recordManual({
    required String sessionId,
    WorkTarget? target,
    required DateTime from,
    required DateTime until,
    String? occurrenceId,
  }) => access.sql.attempt(
    () => access.sql.transaction(() async {
      final owner = access.owner;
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
        await access.validateNewOccurrence(target, occurrenceId);
        await _bindings.bindDuration(target, occurrenceId, now);
      }
      final overlaps = await _overlaps(
        from.millisecondsSinceEpoch,
        until.millisecondsSinceEpoch,
      );
      if (owner != access.owner) {
        throw StateError('The local profile changed. Retry recording time.');
      }
      await access.sql.write(
        "INSERT INTO time_sessions VALUES (?,?,?,?,?,'stopped','manual',?)",
        [
          sessionId,
          access.owner,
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
          access.owner,
          sessionId,
          from.millisecondsSinceEpoch,
          until.millisecondsSinceEpoch,
        ],
        {'time_segments'},
      );
      if (owner != access.owner) {
        throw StateError('The local profile changed. Retry recording time.');
      }
      return ManualTimeResult(sessionId, overlaps);
    }),
  );

  /// Appends a reasoned correction without replacing the original segment. Requires a
  /// stopped owned session; expectedRevision rejects stale editors. Returns
  /// retained-overlap warnings.
  @override
  EResultFuture<ManualTimeResult> correct({
    required String segmentId,
    required DateTime from,
    required DateTime until,
    required String reason,
    int? expectedRevision,
  }) => access.sql.attempt(
    () => access.sql.transaction(() async {
      if (until.millisecondsSinceEpoch <= from.millisecondsSinceEpoch ||
          reason.trim().isEmpty) {
        throw ArgumentError(
          'A positive interval and correction reason are required.',
        );
      }
      final row = await access.sql.select(
        'SELECT s.session_id,t.state FROM time_segments s JOIN time_sessions t ON t.id=s.session_id WHERE s.id=? AND s.owner_id=?',
        [segmentId, access.owner],
      ).getSingleOrNull();
      if (row == null || row.read<String>('state') != 'stopped') {
        throw StateError('Stop the session before correcting its history.');
      }
      final overlaps = await _overlaps(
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
    }),
  );
}
