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

/// Persists timer transitions, manual intervals and correction audits in short
/// transactions. Overlap warnings do not finalize aggregate reporting policy.
class DriftTimeTrackingRepository implements TimeTrackingRepository {
  /// Creates DriftTimeTrackingRepository from its explicit dependencies and values.
  ///
  /// [access]: Injected ownership checks, clock and SQL mechanics.
  DriftTimeTrackingRepository(this.access);

  /// Injected ownership checks, clock and SQL mechanics.
  final WorkRecordAccess access;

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

  /// Starts an associated timer/open segment or replays a matching existing identity
  /// within the transition transaction.
  Future<TimeSession> _start(
    String id,
    WorkTarget target,
    String? occurrence,
    int now,
  ) async {
    if (id.isEmpty) throw ArgumentError('Session ID is required.');
    final previous = await access.sql.select(
      'SELECT * FROM time_sessions WHERE id=? AND owner_id=?',
      [id, access.owner],
    ).getSingleOrNull();
    if (previous != null) {
      if (access.target(previous) != target ||
          previous.readNullable<String>('occurrence_id') != occurrence) {
        throw StateError('Session identity is already used.');
      }
      return _session(previous);
    }
    await access.validateTarget(target);
    await access.validateOccurrence(target, occurrence);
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
    return _session(await _row(id));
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

  /// Resumes a paused session with an open segment; uniqueness prevents competing running
  /// timers.
  @override
  EResultFuture<void> resume(String id) => access.sql.attempt(
    () => access.sql.transaction(() async {
      final row = await _row(id);
      if (row.read<String>('state') == 'running') return;
      if (row.read<String>('state') != 'paused') {
        throw StateError('Only a paused session can resume.');
      }
      await access.sql.write(
        "UPDATE time_sessions SET state='running' WHERE id=? AND owner_id=?",
        [id, access.owner],
        {'time_sessions'},
      );
      await access.sql.write(
        'INSERT INTO time_segments VALUES (?,?,?,?,NULL)',
        [const Uuid().v4(), access.owner, id, access.now],
        {'time_segments'},
      );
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
      if (currentSessionId == newSessionId) {
        throw ArgumentError('Switching requires a new session identity.');
      }
      final next = await access.sql.select(
        'SELECT * FROM time_sessions WHERE id=? AND owner_id=?',
        [newSessionId, access.owner],
      ).getSingleOrNull();
      if (next != null) {
        if (access.target(next) != target ||
            next.readNullable<String>('occurrence_id') != occurrenceId) {
          throw StateError('Session identity is already used.');
        }
        return _session(next);
      }
      final old = await _row(currentSessionId);
      if (old.read<String>('state') != 'running') {
        throw StateError('The active session changed.');
      }
      // Read the clock once: the old close and new start must share one boundary
      // so explicit switching neither duplicates nor drops time between segments.
      final boundary = access.now;
      await _pause(currentSessionId, boundary);
      return _start(newSessionId, target, occurrenceId, boundary);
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
      if (until.millisecondsSinceEpoch <= from.millisecondsSinceEpoch ||
          sessionId.isEmpty) {
        throw ArgumentError('A positive interval and session ID are required.');
      }
      if (target == null) {
        if (occurrenceId != null) {
          throw ArgumentError(
            'Standalone entries cannot belong to an occurrence.',
          );
        }
      } else {
        await access.validateTarget(target);
        await access.validateOccurrence(target, occurrenceId);
      }
      final overlaps = await _overlaps(
        from.millisecondsSinceEpoch,
        until.millisecondsSinceEpoch,
      );
      await access.sql.write(
        "INSERT INTO time_sessions VALUES (?,?,?,?,?,'stopped','manual',?)",
        [
          sessionId,
          access.owner,
          ...target == null ? [null, null] : access.columns(target),
          occurrenceId,
          access.now,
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
