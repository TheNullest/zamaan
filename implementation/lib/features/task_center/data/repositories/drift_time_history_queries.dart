part of 'drift_time_tracking_repository.dart';

/// Interactive history query implementation sharing the repository connection.
extension on DriftTimeTrackingRepository {
  /// Owner-scoped invalidation with a constant-size observation payload.
  /// Keep page totals and their audit rows in the same committed snapshot.
  Stream<T> _watchHistoryRead<T>(Future<T> Function(String) read) {
    final owner = access.owner;
    return access.sql
        .select('SELECT 1', [], {
          'time_sessions',
          'time_segments',
          'time_corrections',
          'timer_clock_events',
          'time_organization_attributions',
          'tasks',
          'subtasks',
        })
        .watch()
        .asyncMap(
          (_) => access.sql.transaction(() async {
            _requireHistoryOwner(owner);
            final result = await read(owner);
            _requireHistoryOwner(owner);
            return result;
          }),
        );
  }

  /// Rejects a queued read or publication after the originating owner leaves.
  void _requireHistoryOwner(String owner) {
    if (access.identity.userId != owner) {
      throw StateError('Local profile changed.');
    }
  }

  /// Generates the bound, owner-scoped effective rows for both workspaces.
  /// Open and zero-credit records retain the domain window's visibility rules.
  ({String sql, List<Object?> args}) _historyScope(
    TimeHistoryScope scope,
    String owner,
  ) {
    final from = scope.window.start?.millisecondsSinceEpoch;
    final until = scope.window.end?.millisecondsSinceEpoch;
    final filter = [
      's.owner_id=?',
      if (from != null && until != null && until <= from) '0',
      if (scope.target != null) 's.task_id IS ? AND s.subtask_id IS ?',
      if (scope.standalone) 's.task_id IS NULL AND s.subtask_id IS NULL',
      if (scope.occurrenceId != null) 's.occurrence_id=?',
      if (until != null) 'e.started_at_ms<?',
      if (from != null)
        '(e.ended_at_ms>? OR (e.ended_at_ms=e.started_at_ms AND e.started_at_ms>=?) '
            'OR (e.ended_at_ms IS NULL AND (e.started_at_ms>=? OR ?>=?)))',
    ];
    return (
      sql:
          """
      SELECT e.id,e.started_at_ms,e.ended_at_ms,s.task_id,s.subtask_id,s.source
      FROM time_sessions s
      JOIN effective_time_segments e ON e.session_id=s.id AND e.owner_id=s.owner_id
      WHERE ${filter.join(' AND ')}
      """,
      args: [
        owner,
        if (scope.target case final target?) ...access.columns(target),
        ?scope.occurrenceId,
        ?until,
        if (from != null) ...[
          from,
          from,
          from,
          scope.now.millisecondsSinceEpoch,
          from,
        ],
      ],
    );
  }

  /// Latest immutable revision, only for the report projection.
  String _latestRevision(String table) =>
      'AND c.revision=(SELECT max(r.revision) FROM $table r WHERE r.segment_id=c.segment_id)';

  /// Computes exact clipped totals in bounded integer sums per batch. Batch
  /// results are reduced using BigInt, including multi-century retained data.
  Stream<TimeHistoryPage> _watchHistoryPage(TimeHistoryScope scope, int page) {
    if (page < 0) throw ArgumentError.value(page, 'page');
    const size = 25;
    return _watchHistoryRead((owner) async {
      final query = _historyScope(scope, owner);
      final lo = scope.window.start?.millisecondsSinceEpoch;
      final hi = scope.window.end?.millisecondsSinceEpoch;
      final countRows = await access.sql
          .select(
            """
        WITH matching AS (${query.sql}),
          amounts AS (
            SELECT ended_at_ms,
              max(0,min(ended_at_ms,coalesce(?,ended_at_ms)) -
                max(started_at_ms,coalesce(?,started_at_ms))) AS ms,
              (row_number() OVER () - 1) / 256 AS batch
            FROM matching
          )
        SELECT count(*) AS count,count(ended_at_ms) AS closed,
          coalesce(sum(ms),0) AS ms FROM amounts GROUP BY batch
        """,
            [...query.args, hi, lo],
          )
          .get();
      var count = 0;
      var closed = 0;
      var micros = BigInt.zero;
      for (final row in countRows) {
        count += row.read<int>('count');
        closed += row.read<int>('closed');
        micros += BigInt.from(row.read<int>('ms')) * BigInt.from(1000);
      }
      final last = count == 0 ? 0 : (count - 1) ~/ size;
      final selected = page > last ? last : page;
      final keys = await access.sql.select(
        'SELECT id FROM (${query.sql}) ORDER BY started_at_ms DESC,id LIMIT ? OFFSET ?',
        [...query.args, size, selected * size],
      ).get();
      final ids = keys.map((row) => row.read<String>('id')).toList();
      final entries = ids.isEmpty
          ? <TimeHistoryEntry>[]
          : await _readHistory(
              predicate: 'e.id IN (${List.filled(ids.length, '?').join(',')})',
              args: ids,
              auditJoin: '',
              auditPredicate:
                  'e.id IN (${List.filled(ids.length, '?').join(',')})',
            );
      // Read audit rows by indexed stable IDs, then apply the effective SQL
      // ordering (a correction can move a record ahead of another record).
      final byId = {for (final entry in entries) entry.original.id: entry};
      return (
        entries: [for (final id in ids) byId[id]!],
        page: selected,
        pageSize: size,
        count: count,
        closedCount: closed,
        recordedMicros: micros,
      );
    });
  }

  /// Pushes period and association filtering into SQLite and omits old
  /// revisions and clock evidence from this accounting-only read.
  Stream<List<TimeHistoryEntry>> _watchReportHistory(TimeHistoryScope scope) =>
      _watchHistoryRead((owner) {
        final query = _historyScope(scope, owner);
        return _readHistory(
          prefix: 'WITH matching AS (${query.sql})',
          predicate: 'e.id IN (SELECT id FROM matching)',
          args: query.args,
          auditJoin: '',
          auditPredicate: 'e.id IN (SELECT id FROM matching)',
          report: true,
        );
      });

  /// One indexed existence check per saved work item keeps filter choices
  /// independent of the number of segments, revisions or selected dates.
  Future<List<TimeHistoryAssociation>> _historyAssociations(
    bool includeEffort,
  ) async {
    final owner = access.owner;
    // Include plan-only targets in Reports while keeping History choices
    // limited to associations with actual records.
    String effort(String alias, String kind) => includeEffort
        ? " OR EXISTS(SELECT 1 FROM work_effort_estimates e WHERE e.owner_id=$alias.owner_id AND e.id='$kind:' || $alias.id)"
              " OR EXISTS(SELECT 1 FROM work_effort_revisions r WHERE r.owner_id=$alias.owner_id AND r.target_key='$kind:' || $alias.id AND r.civil_day IS NOT NULL AND r.minutes IS NOT NULL AND NOT EXISTS(SELECT 1 FROM work_effort_revisions later WHERE later.owner_id=r.owner_id AND later.target_key=r.target_key AND later.scope_key=r.scope_key AND later.revision>r.revision))"
        : '';
    final rows = await access.sql
        .select(
          """
      SELECT t.id AS task_id,NULL AS subtask_id,t.title AS label
      FROM tasks t WHERE t.owner_id=? AND (EXISTS(
        SELECT 1 FROM time_sessions s JOIN time_segments e ON e.session_id=s.id AND e.owner_id=s.owner_id
        WHERE s.task_id=t.id AND s.owner_id=t.owner_id)${effort('t', 'task')})
      UNION ALL
      SELECT NULL,c.id,p.title || ' / ' || c.title
      FROM subtasks c JOIN tasks p ON p.id=c.task_id AND p.owner_id=c.owner_id
      WHERE c.owner_id=? AND (EXISTS(
        SELECT 1 FROM time_sessions s JOIN time_segments e ON e.session_id=s.id AND e.owner_id=s.owner_id
        WHERE s.subtask_id=c.id AND s.owner_id=c.owner_id)${effort('c', 'subtask')})
      ORDER BY label,task_id,subtask_id
      """,
          [owner, owner],
        )
        .get();
    _requireHistoryOwner(owner);
    return [
      for (final row in rows)
        (target: access.target(row), label: row.read<String>('label')),
    ];
  }
}
