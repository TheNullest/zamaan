part of 'drift_time_tracking_repository.dart';

/// Database-side report projections over the same effective scope as History.
extension on DriftTimeTrackingRepository {
  /// Combines whole-filter and exact-association totals without materializing
  /// time or audit records in Dart. Optional detail uses the same transaction.
  Future<TimeReport> _timeReport(
    TimeHistoryScope scope,
    String owner,
    bool organization,
    List<DateTime> days,
  ) async {
    RangeError.checkValueInInterval(days.length, 0, 31, 'days');
    final query = _historyScope(scope, owner);
    final lo = scope.window.start?.millisecondsSinceEpoch;
    final hi = scope.window.end?.millisecondsSinceEpoch;
    final prefix =
        '''
      WITH matching AS (${query.sql}),
      clipped AS (
        SELECT *,max(started_at_ms,coalesce(?,started_at_ms)) AS lo,
          min(ended_at_ms,coalesce(?,ended_at_ms)) AS hi
        FROM matching
      )
    ''';
    final args = [...query.args, lo, hi];
    // The highest end of any earlier interval is the union frontier. Count
    // only coverage to its right; a contained interval adds zero, even across
    // overlapping associations. Ranking includes a stable ID for ties.
    // Sum blocks of 256 millisecond intervals to keep SQLite integers exact
    // even across the full supported date range; combine blocks using BigInt.
    final rows = await access.sql
        .select(
          '''
      $prefix,
      partitions AS (
        SELECT *,0 AS grouped,NULL AS task,NULL AS child FROM clipped
        UNION ALL
        SELECT *,1,task_id,subtask_id FROM clipped WHERE hi IS NOT NULL
      ),
      ranked AS (
        SELECT *,max(hi) OVER (w ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS frontier,
          (row_number() OVER w - 1) / 256 AS batch
        FROM partitions
        WINDOW w AS (PARTITION BY grouped,task,child ORDER BY lo,id)
      ),
      totals AS (
        SELECT grouped,task,child,count(hi) AS closed,count(*)-count(hi) AS open,
          sum(CASE WHEN hi IS NOT NULL AND grouped=0 AND EXISTS(
            SELECT 1 FROM time_corrections c WHERE c.segment_id=ranked.id)
            THEN 1 ELSE 0 END) AS corrected,
          coalesce(sum(hi-lo),0) AS ms,
          coalesce(sum(max(0,hi-max(lo,coalesce(frontier,lo)))),0) AS unique_ms,
          coalesce(sum(CASE WHEN source='timer' THEN hi-lo ELSE 0 END),0) AS timer_ms,
          coalesce(sum(CASE WHEN source='manual' THEN hi-lo ELSE 0 END),0) AS manual_ms,
          max(started_at_ms) AS newest
        FROM ranked GROUP BY grouped,task,child,batch
      )
      SELECT totals.*,CASE WHEN task IS NOT NULL THEN t.title
        WHEN child IS NOT NULL THEN p.title || ' / ' || c.title
        ELSE 'Standalone' END AS label
      FROM totals
      LEFT JOIN tasks t ON t.id=task AND t.owner_id=?
      LEFT JOIN subtasks c ON c.id=child AND c.owner_id=?
      LEFT JOIN tasks p ON p.id=c.task_id AND p.owner_id=c.owner_id
      ORDER BY grouped,newest DESC,task,child
    ''',
          [...args, owner, owner],
        )
        .get();

    var closed = 0, open = 0, corrected = 0;
    var recorded = BigInt.zero, unique = BigInt.zero;
    var timer = BigInt.zero, manual = BigInt.zero;
    final groups = <WorkTarget?, ReportAssociation>{};
    for (final row in rows) {
      final amount = _reportMicros(row, 'ms');
      final union = _reportMicros(row, 'unique_ms');
      final count = row.read<int>('closed');
      if (row.read<int>('grouped') == 0) {
        closed += count;
        open += row.read<int>('open');
        corrected += row.read<int>('corrected');
        recorded += amount;
        unique += union;
        timer += _reportMicros(row, 'timer_ms');
        manual += _reportMicros(row, 'manual_ms');
        continue;
      }
      final target = switch ((
        row.readNullable<String>('task'),
        row.readNullable<String>('child'),
      )) {
        (final id?, _) => WorkTarget.task(id),
        (_, final id?) => WorkTarget.subtask(id),
        _ => null,
      };
      final prior = groups[target];
      groups[target] = (
        target: target,
        label: row.read<String>('label'),
        count: count + (prior?.count ?? 0),
        coverage: TimeCoverage.totals(
          amount + (prior?.coverage.recordedMicros ?? BigInt.zero),
          union + (prior?.coverage.uniqueMicros ?? BigInt.zero),
        ),
      );
    }
    return (
      closedCount: closed,
      openCount: open,
      correctedCount: corrected,
      coverage: TimeCoverage.totals(recorded, unique),
      timerMicros: timer,
      manualMicros: manual,
      groups: groups.values.toList(growable: false),
      organizations: organization
          ? await _reportOrganization(prefix, args)
          : const <ReportOrganization>[],
      daily: days.isEmpty
          ? const <DateTime, BigInt>{}
          : await _reportDaily(prefix, args, days),
    );
  }

  /// Uses effective historical organization identities, with the most recent
  /// segment's retained labels. An absent attribution is its own bucket.
  Future<List<ReportOrganization>> _reportOrganization(
    String prefix,
    List<Object?> args,
  ) async {
    final rows = await access.sql.select('''
      $prefix,
      attributed AS (
        SELECT c.*,a.revision,a.captured_at_ms,a.project_id,a.project_title,
          a.category_id,a.category_title,a.tags_json,a.reason,
          c.task_id IS NULL AND c.subtask_id IS NULL AS standalone,
          (SELECT json_group_array(json_extract(value,'\$[0]'))
           FROM json_each(a.tags_json)) AS tag_ids
        FROM clipped c LEFT JOIN time_organization_attributions a
          ON a.segment_id=c.id AND a.revision=(
            SELECT max(r.revision) FROM time_organization_attributions r WHERE r.segment_id=c.id)
        WHERE c.hi IS NOT NULL
      ),
      ranked AS (
        SELECT *,dense_rank() OVER (ORDER BY standalone,revision IS NULL,project_id,category_id,tag_ids) AS bucket,
          row_number() OVER (
            PARTITION BY standalone,revision IS NULL,project_id,category_id,tag_ids
            ORDER BY started_at_ms DESC,id
          ) AS position
        FROM attributed
      ),
      totals AS (
        SELECT bucket,sum(hi-lo) AS ms FROM ranked GROUP BY bucket,(position-1)/256
      )
      SELECT h.*,t.ms FROM totals t
      JOIN ranked h ON h.bucket=t.bucket AND h.position=1
    ''', args).get();
    final groups = <int, ReportOrganization>{};
    final insights = DriftWorkInsightsRepository(access);
    for (final row in rows) {
      final bucket = row.read<int>('bucket');
      final prior = groups[bucket];
      groups[bucket] = (
        standalone: row.read<int>('standalone') != 0,
        organization:
            prior?.organization ??
            (row.readNullable<int>('revision') == null
                ? null
                : insights.organization(row)),
        micros: (prior?.micros ?? BigInt.zero) + _reportMicros(row, 'ms'),
      );
    }
    return groups.values.toList()..sort((a, b) => b.micros.compareTo(a.micros));
  }

  /// Clips against actual local midnights, including short and long DST days.
  Future<Map<DateTime, BigInt>> _reportDaily(
    String prefix,
    List<Object?> args,
    List<DateTime> days,
  ) async {
    final rows = await access.sql
        .select(
          '''
      $prefix, days(day,begin,end) AS (VALUES ${List.filled(days.length, '(?,?,?)').join(',')}),
      amounts AS (
        SELECT day,min(hi,end)-max(lo,begin) AS ms,
          (row_number() OVER (PARTITION BY day)-1)/256 AS batch
        FROM days JOIN clipped ON lo<end AND hi>begin AND hi>lo
      )
      SELECT day,sum(ms) AS ms FROM amounts GROUP BY day,batch
    ''',
          [
            ...args,
            for (final (index, day) in days.indexed) ...[
              index,
              day.millisecondsSinceEpoch,
              DateTime(day.year, day.month, day.day + 1).millisecondsSinceEpoch,
            ],
          ],
        )
        .get();
    final totals = <DateTime, BigInt>{};
    for (final row in rows) {
      final day = days[row.read<int>('day')];
      totals.update(
        day,
        (value) => value + _reportMicros(row, 'ms'),
        ifAbsent: () => _reportMicros(row, 'ms'),
      );
    }
    return totals;
  }

  /// Converts an exact SQLite millisecond subtotal to accounting microseconds.
  BigInt _reportMicros(QueryRow row, String column) =>
      BigInt.from(row.read<int>(column)) * BigInt.from(1000);
}
