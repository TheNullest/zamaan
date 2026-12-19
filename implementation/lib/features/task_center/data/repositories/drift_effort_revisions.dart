part of 'drift_work_insights_repository.dart';

/// Exact-target effort and append-only saves on the repository's connection.
extension on DriftWorkInsightsRepository {
  /// Resolves the mutually exclusive lifetime, civil day and occurrence scopes.
  String _effortScope(int? civilDay, String? occurrenceId) {
    if (civilDay != null) {
      if (occurrenceId != null) {
        throw ArgumentError('Choose one allocation scope.');
      }
      ScheduleCalendar.gregorian.dateFromDayNumber(civilDay);
      return 'day:$civilDay';
    }
    return occurrenceId == null ? 'lifetime' : 'occurrence:$occurrenceId';
  }

  /// Watches the latest save and closed effective actual in the same SQL read.
  /// Lifetime estimates with no revision can still come from v11/v12 data.
  Stream<WorkEffort> _effort(
    WorkTarget target,
    String owner,
    int? civilDay,
    String? occurrenceId,
  ) {
    final scope = _effortScope(civilDay, occurrenceId);
    final id = _estimateId(target);
    final day = civilDay == null
        ? null
        : ScheduleCalendar.gregorian.dateFromDayNumber(civilDay);
    final lo = day == null
        ? null
        : DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;
    final hi = day == null
        ? null
        : DateTime(day.year, day.month, day.day + 1).millisecondsSinceEpoch;
    return access.sql
        .select(
          '''
      WITH latest AS (
        SELECT revision,minutes FROM work_effort_revisions
        WHERE owner_id=? AND target_key=? AND scope_key=? ORDER BY revision DESC LIMIT 1
      )
      SELECT
        CASE WHEN ?='lifetime' THEN (
          SELECT minutes FROM work_effort_estimates WHERE id=? AND owner_id=?
        ) ELSE (SELECT minutes FROM latest) END AS minutes,
        coalesce((SELECT revision FROM latest),0) AS revision,
        (SELECT coalesce(sum(max(0,min(e.ended_at_ms,coalesce(?,e.ended_at_ms)) -
          max(e.started_at_ms,coalesce(?,e.started_at_ms)))),0)
          FROM effective_time_segments e JOIN time_sessions s
            ON s.id=e.session_id AND s.owner_id=e.owner_id
          WHERE s.owner_id=? AND s.task_id IS ? AND s.subtask_id IS ?
            AND e.ended_at_ms IS NOT NULL
            ${occurrenceId == null ? '' : 'AND s.occurrence_id=?'}
            ${day == null ? '' : 'AND e.started_at_ms<? AND e.ended_at_ms>?'}
        ) AS millis
      ''',
          [
            owner,
            id,
            scope,
            scope,
            id,
            owner,
            hi,
            lo,
            owner,
            ...access.columns(target),
            ?occurrenceId,
            if (day != null) ...[hi, lo],
          ],
          {
            'work_effort_estimates',
            'work_effort_revisions',
            'time_sessions',
            'time_segments',
            'time_corrections',
          },
        )
        .watch()
        .map((rows) {
          _requireOwner(owner, () => true);
          final row = rows.single;
          return (
            minutes: row.readNullable<int>('minutes'),
            revision: row.read<int>('revision'),
            actual: Duration(milliseconds: row.read<int>('millis')),
          );
        });
  }

  /// Stable revision ordering preserves audit identity even within one millisecond.
  Future<List<EffortRevision>> _estimateHistory(
    WorkTarget target,
    String owner,
    int? day,
    String? occurrence,
  ) async {
    _requireOwner(owner, () => true);
    final rows = await access.sql
        .select(
          '''
      SELECT revision,effective_at_ms,previous_minutes,minutes FROM work_effort_revisions
      WHERE owner_id=? AND target_key=? AND scope_key=? ORDER BY revision DESC LIMIT 25
    ''',
          [owner, _estimateId(target), _effortScope(day, occurrence)],
        )
        .get();
    _requireOwner(owner, () => true);
    return [
      for (final row in rows)
        (
          revision: row.read<int>('revision'),
          effectiveAt: access.instant(row.read<int>('effective_at_ms')),
          previousMinutes: row.readNullable<int>('previous_minutes'),
          minutes: row.readNullable<int>('minutes'),
        ),
    ];
  }

  /// Sums only currently explicit allocations. Cleared days do not count as zero.
  Stream<PeriodPlan> _periodPlan(
    WorkTarget target,
    String owner,
    int first,
    int last,
  ) => access.sql
      .select(
        '''
        WITH ranked AS (
          SELECT minutes,row_number() OVER (PARTITION BY scope_key ORDER BY revision DESC) AS position
          FROM work_effort_revisions WHERE owner_id=? AND target_key=? AND civil_day BETWEEN ? AND ?
        )
        SELECT sum(minutes) AS minutes,count(minutes) AS allocated FROM ranked WHERE position=1
      ''',
        [owner, _estimateId(target), first, last],
        {'work_effort_revisions'},
      )
      .watch()
      .map((rows) {
        _requireOwner(owner, () => true);
        return (
          minutes: rows.single.readNullable<int>('minutes'),
          allocatedDays: rows.single.read<int>('allocated'),
        );
      });

  /// Validates scope and optimistic concurrency in the same transaction as the
  /// new revision, retained occurrence marker and lifetime projection.
  EResultFuture<void> _saveEstimate(
    WorkTarget target,
    String owner,
    int? expected,
    int? minutes,
    int? expectedRevision,
    int? day,
    String? occurrence,
    bool Function() current,
  ) => access.sql.attempt(
    () => access.sql.transaction(() async {
      _requireOwner(owner, current);
      if (minutes != null && (minutes < 1 || minutes > 525600)) {
        throw ArgumentError('The estimate must be 1–525600 minutes.');
      }
      final scope = _effortScope(day, occurrence);
      await access.validateTarget(target);
      await access.validateNewOccurrence(target, occurrence);
      final id = _estimateId(target);
      final latest = await access.sql
          .select(
            '''
      SELECT revision,minutes,effective_at_ms FROM work_effort_revisions
      WHERE owner_id=? AND target_key=? AND scope_key=? ORDER BY revision DESC LIMIT 1
    ''',
            [owner, id, scope],
          )
          .getSingleOrNull();
      final revision = latest?.read<int>('revision') ?? 0;
      final previous = scope == 'lifetime' && latest == null
          ? (await access.sql.select(
              'SELECT minutes FROM work_effort_estimates WHERE id=? AND owner_id=?',
              [id, owner],
            ).getSingleOrNull())?.read<int>('minutes')
          : latest?.readNullable<int>('minutes');
      if (previous != expected ||
          (expectedRevision != null && revision != expectedRevision)) {
        throw StateError('The estimate changed. Review it again.');
      }
      _requireOwner(owner, current);
      if (minutes == previous) return;
      final now = access.now;
      if (latest != null && now < latest.read<int>('effective_at_ms')) {
        throw StateError(
          'The clock is earlier than the previous estimate save.',
        );
      }
      await access.sql.write(
        '''
      INSERT INTO work_effort_revisions(owner_id,target_key,task_id,subtask_id,
        scope_key,civil_day,occurrence_id,revision,effective_at_ms,previous_minutes,minutes)
      VALUES(?,?,?,?,?,?,?,?,?,?,?)
    ''',
        [
          owner,
          id,
          ...access.columns(target),
          scope,
          day,
          occurrence,
          revision + 1,
          now,
          previous,
          minutes,
        ],
        {'work_effort_revisions'},
      );
      // A planned slot is historical evidence even before it receives time.
      // Preserve the stable occurrence association across later schedule edits.
      if (occurrence != null) {
        await access.sql.write(
          'UPDATE scheduled_occurrences SET retained=1 WHERE id=? AND owner_id=?',
          [occurrence, owner],
          {'scheduled_occurrences'},
        );
      }
      if (scope == 'lifetime') {
        if (minutes == null) {
          await access.sql.write(
            'DELETE FROM work_effort_estimates WHERE id=? AND owner_id=?',
            [id, owner],
            {'work_effort_estimates'},
          );
        } else {
          await access.sql.write(
            '''
          INSERT INTO work_effort_estimates(id,owner_id,task_id,subtask_id,minutes)
          VALUES(?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET minutes=excluded.minutes
          WHERE owner_id=excluded.owner_id
        ''',
            [id, owner, ...access.columns(target), minutes],
            {'work_effort_estimates'},
          );
        }
      }
      _requireOwner(owner, current);
    }),
  );
}
