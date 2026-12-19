part of 'recovery_engine.dart';

/// Largest exact millisecond target representable by native Dart Duration.
const _maximumDurationTargetMillis =
    0x7fffffffffffffff ~/ Duration.microsecondsPerMillisecond;

/// Checks effective and original coordinates without using today's zone offsets,
/// clock, eligibility rules or a destination profile's command permissions.
Future<void> _validateSchedules(SqlStore sql) async {
  final revisions = await sql.select('SELECT * FROM schedule_revisions').get();
  for (final row in revisions) {
    final calendar = ScheduleCalendar.values.byName(
      row.read<String>('calendar_code'),
    );
    final anchor = _civil(row.read<String>('anchor_date'));
    // Migrated legacy definitions used loose civil selectors. Their opaque
    // occurrence evidence has no inferred slot, zone or effective civil day.
    if (row.read<String>('shape') != 'legacy') {
      anchor.dayNumber(calendar);
    }
    final end = row.readNullable<String>('inclusive_end_date');
    if (end != null) _civil(end).dayNumber(calendar);
    final zone = row.readNullable<String>('timezone_id');
    if (zone != null &&
        !isNamedScheduleZone(zone) &&
        row.read<String>('shape') != 'legacy') {
      _invalid();
    }
  }
  await _rejectRows(sql, '''
    SELECT 1 FROM schedules s
    LEFT JOIN schedule_revisions r ON r.schedule_id=s.id AND r.revision=s.current_revision
    LEFT JOIN schedule_segments g ON g.schedule_id=s.id AND g.revision=s.current_revision
    WHERE r.revision IS NULL OR (r.shape!='legacy' AND (g.active IS NOT 1 OR g.historical=1))
      OR s.current_revision!=(SELECT max(x.revision) FROM schedule_revisions x WHERE x.schedule_id=s.id)
  ''');
  // A reused origin has the same nominal sequence. Termination and projection
  // may legitimately change, so neither the time zone nor the end limit is
  // compared to the originating revision.
  await _rejectRows(sql, '''
    SELECT 1 FROM schedule_segments g
    JOIN schedule_revisions r USING(schedule_id,revision)
    JOIN schedule_revisions o ON o.schedule_id=g.schedule_id AND o.revision=g.origin_revision
    LEFT JOIN schedule_segments origin ON origin.schedule_id=g.schedule_id AND origin.revision=g.origin_revision
    WHERE origin.origin_revision IS NOT g.origin_revision
      OR r.calendar_code IS NOT o.calendar_code OR r.anchor_date IS NOT o.anchor_date
      OR r.frequency_code IS NOT o.frequency_code OR r.interval_count IS NOT o.interval_count
      OR r.interval_unit IS NOT o.interval_unit OR r.weekdays_mask IS NOT o.weekdays_mask
      OR r.invalid_date_policy IS NOT o.invalid_date_policy OR r.minute_of_day IS NOT o.minute_of_day
  ''');
  final segments = await sql.select('''
    SELECT g.*, r.shape, r.timezone_mode, o.calendar_code, o.shape AS origin_shape
    FROM schedule_segments g
    JOIN schedule_revisions r USING(schedule_id,revision)
    JOIN schedule_revisions o ON o.schedule_id=g.schedule_id AND o.revision=g.origin_revision
  ''').get();
  for (final row in segments) {
    final revision = row.read<int>('revision');
    final origin = row.read<int>('origin_revision');
    final prior = row.readNullable<int>('replaces_revision');
    final shape = row.read<String>('shape');
    final originShape = row.read<String>('origin_shape');
    final calendar = ScheduleCalendar.values.byName(
      row.read<String>('calendar_code'),
    );
    if (shape == 'legacy' ||
        originShape == 'legacy' ||
        origin > revision ||
        (prior != null && prior >= revision) ||
        (prior == null && origin != revision)) {
      _invalid();
    }
    final zone = row.readNullable<String>('historical_device_zone');
    if (zone != null &&
        (!isNamedScheduleZone(zone) ||
            row.read<String>('timezone_mode') != 'device')) {
      _invalid();
    }
    for (final name in ['lower_slot', 'upper_slot']) {
      final bound = row.readNullable<String>(name);
      if (bound != null) {
        // A whole-series freeze can store the lexical successor of the last
        // retained slot. Validate its coordinate while preserving the marker
        // on both segment boundaries. Occurrences must use the exact slot.
        final coordinate = bound.endsWith('~')
            ? bound.substring(0, bound.length - 1)
            : bound;
        _slot(coordinate, calendar, origin, originShape);
      }
    }
  }
  await _rejectRows(sql, '''
    SELECT 1 FROM (
      SELECT lower_slot, lag(upper_slot) OVER origin AS previous_upper,
        row_number() OVER origin AS position
      FROM schedule_segments WHERE active=1
      WINDOW origin AS (PARTITION BY schedule_id,origin_revision ORDER BY lower_slot,revision)
    ) WHERE position>1 AND
      (previous_upper IS NULL OR lower_slot IS NULL OR lower_slot<previous_upper)
  ''');
  final occurrences = await sql.select('''
    SELECT x.*, r.shape AS rule_shape, r.timezone_id AS rule_zone,
      r.frequency_code, r.interval_unit, r.anchor_date, r.minute_of_day AS rule_minute,
      r.end_minute AS rule_end, r.end_day_offset AS rule_end_day,
      o.calendar_code AS original_calendar, o.shape AS original_shape,
      o.invalid_date_policy AS origin_policy,
      g.origin_revision AS segment_origin,
      e.kind, e.version, e.replacement_date, e.replacement_calendar,
      e.minute_of_day AS replacement_minute, e.end_minute AS replacement_end,
      e.end_day_offset AS replacement_end_day,
      e.timezone_id AS replacement_zone
    FROM scheduled_occurrences x
    JOIN schedule_revisions r ON r.schedule_id=x.schedule_id AND r.revision=x.schedule_revision
    LEFT JOIN schedule_revisions o ON o.schedule_id=x.schedule_id AND o.revision=x.origin_revision
    LEFT JOIN schedule_segments g ON g.schedule_id=x.schedule_id AND g.revision=x.schedule_revision
    LEFT JOIN schedule_exceptions e ON e.schedule_id=x.schedule_id AND e.nominal_key=x.nominal_key
  ''').get();
  for (final row in occurrences) {
    final shape = row.read<String>('shape');
    final kind = row.readNullable<String>('kind');
    final version = row.readNullable<int>('version');
    if (version != null &&
        version <= row.read<int>('restored_exception_version')) {
      _invalid();
    }
    if (shape == 'legacy') {
      if (kind != null || row.read<String>('rule_shape') != 'legacy') {
        _invalid();
      }
      continue;
    }
    final origin = row.read<int>('origin_revision');
    final calendar = ScheduleCalendar.values.byName(
      row.read<String>('original_calendar'),
    );
    final original = _slot(
      row.read<String>('original_slot'),
      calendar,
      origin,
      row.read<String>('original_shape'),
    );
    if (row.read<String>('nominal_key') != original.key ||
        row.readNullable<int>('segment_origin') != origin) {
      _invalid();
    }
    final frequency = row.readNullable<String>('frequency_code');
    final unit = row.readNullable<String>('interval_unit');
    final subday =
        frequency == 'interval' && (unit == 'hours' || unit == 'minutes');
    final ruleMinute = row.readNullable<int>('rule_minute');
    if ((!subday && original.minuteOfDay != ruleMinute) ||
        (frequency == null &&
            original.date.coordinate != row.read<String>('anchor_date'))) {
      _invalid();
    }
    final civilDay = row.read<int>('civil_day');
    const gregorian = ScheduleCalendar.gregorian;
    if (civilDay < gregorian.firstDayNumber ||
        civilDay > gregorian.lastDayNumber) {
      _invalid();
    }
    final projected = row.readNullable<String>('resolved_timezone');
    if (projected != null && !isNamedScheduleZone(projected)) _invalid();
    if (kind == 'move') {
      final day = _civil(row.read<String>('replacement_date')).dayNumber(
        ScheduleCalendar.values.byName(
          row.read<String>('replacement_calendar'),
        ),
      );
      final minute = row.readNullable<int>('replacement_minute');
      final end = row.readNullable<int>('replacement_end');
      final expected = minute == null
          ? 'date'
          : end == null
          ? 'point'
          : 'range';
      final fixed = row.readNullable<String>('replacement_zone');
      if (shape != expected || (fixed != null && fixed != projected)) {
        _invalid();
      }
      _validatePlacement(
        row,
        day,
        civilDay,
        minute,
        end == null
            ? null
            : end +
                  row.read<int>('replacement_end_day') * Duration.minutesPerDay,
      );
    } else {
      final fixed = row.readNullable<String>('rule_zone');
      final day = original.date.dayNumber(
        calendar,
        clamp: row.readNullable<String>('origin_policy') == 'clamp',
      );
      if (shape != row.read<String>('rule_shape') ||
          (fixed != null && fixed != projected)) {
        _invalid();
      }
      final end = row.readNullable<int>('rule_end');
      // Sub-day recurrence translates both endpoints by the same nominal
      // interval. The end may carry into a second following civil day.
      _validatePlacement(
        row,
        day,
        civilDay,
        original.minuteOfDay,
        end == null
            ? null
            : end +
                  row.read<int>('rule_end_day') * Duration.minutesPerDay +
                  (subday ? original.minuteOfDay! - ruleMinute! : 0),
      );
    }
  }
}

/// Rejects an effective day or UTC endpoint outside the existing scheduling
/// envelope. For a gap-shifted placement, the UTC endpoint still equals the
/// nominal wall coordinate minus the prior offset. This check needs neither
/// that historical offset nor the rules currently installed for the zone.
void _validatePlacement(
  QueryRow row,
  int day,
  int civilDay,
  int? minute,
  int? end,
) {
  if (minute == null) {
    if (day != civilDay) _invalid();
    return;
  }
  const dayMillis = Duration.millisecondsPerDay;
  const minuteMillis = Duration.millisecondsPerMinute;
  const offset = maximumScheduleOffsetMillis;
  final start = row.read<int>('start_ms');
  final nominalStart = day * dayMillis + minute * minuteMillis;
  final effectiveDayStart = civilDay * dayMillis;
  if ((start - nominalStart).abs() > offset ||
      start < effectiveDayStart - offset ||
      start >= effectiveDayStart + dayMillis + offset) {
    _invalid();
  }
  if (end != null &&
      (row.read<int>('end_ms') - (day * dayMillis + end * minuteMillis)).abs() >
          offset) {
    _invalid();
  }
}

/// Reads a canonical ISO-shaped civil coordinate without normalizing its day.
CivilDate _civil(String value) {
  if (!_civilPattern.hasMatch(value)) _invalid();
  final parts = value.split('-').map(int.parse).toList();
  return CivilDate(parts[0], parts[1], parts[2]);
}

/// Fixed-width date syntax used by the schedule persistence codec.
final _civilPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// Checks the persisted original slot syntax, preserving a clamped nominal day.
OriginalScheduleSlot _slot(
  String value,
  ScheduleCalendar calendar,
  int origin,
  String shape,
) {
  final parts = value.split('/');
  if (parts.length != 2) _invalid();
  final date = _civil(parts.first);
  final time = parts.last;
  final minute = time == 'date' ? null : int.tryParse(time);
  if ((minute == null) != (shape == 'date') ||
      (time != 'date' && minute == null)) {
    _invalid();
  }
  final result = OriginalScheduleSlot(
    originRevision: origin,
    calendar: calendar,
    date: date,
    minuteOfDay: minute,
  );
  date.dayNumber(calendar, clamp: true);
  if (result.coordinate != value) _invalid();
  return result;
}

/// Rejects invalid time and goal relationships while retaining recorded
/// overlaps, correction branches and unresolved pre-binding attribution.
Future<void> _validateActivity(SqlStore sql) async {
  await _checkTimers(sql);
  // The archive cannot assert an unresolved review or credit inconsistent with
  // the retained original end. A reasoned correction may change effective time,
  // but must not change the original end against which the resolution is checked.
  await _rejectRows(sql, """
    SELECT 1 FROM timer_clock_events c
    JOIN time_segments e ON e.id=c.segment_id
    JOIN time_sessions s ON s.id=e.session_id
    WHERE s.source!='timer' OR e.ended_at_ms IS NULL
      OR (c.kind='anomaly' AND c.resolution IS NULL)
      OR (c.resolution IN ('discarded','confirmed') AND (s.state!='stopped' OR c.credited_end_ms!=e.ended_at_ms))
      OR (c.resolution='discarded' AND c.credited_end_ms!=e.started_at_ms)
      OR (c.resolution='confirmed' AND c.credited_end_ms<=e.started_at_ms)
  """);
  // The v8 time window index has no session prefix. Aggregate once so a
  // dense archive cannot trigger a full segment scan for every session.
  await _rejectRows(sql, '''
    SELECT 1 FROM time_sessions t LEFT JOIN scheduled_occurrences o ON o.id=t.occurrence_id
    LEFT JOIN schedules s ON s.id=o.schedule_id
    LEFT JOIN (SELECT session_id, count(*) AS segment_count FROM time_segments GROUP BY session_id)
      segments ON segments.session_id=t.id
    WHERE segments.segment_count IS NULL
      OR (t.source='manual' AND (t.state!='stopped' OR segments.segment_count!=1))
      OR (t.occurrence_id IS NOT NULL AND
          (s.task_id IS NOT t.task_id OR s.subtask_id IS NOT t.subtask_id))
  ''');
  await _rejectRows(sql, '''
    SELECT 1 FROM time_corrections c JOIN time_segments e ON e.id=c.segment_id
    JOIN time_sessions s ON s.id=e.session_id
    WHERE s.state!='stopped' OR (c.revision>1 AND NOT EXISTS(
      SELECT 1 FROM time_corrections p WHERE p.segment_id=c.segment_id AND p.revision=c.revision-1))
  ''');
  await _rejectRows(sql, '''
    SELECT 1 FROM task_goals g LEFT JOIN goal_revisions r ON r.goal_id=g.id
    GROUP BY g.id
    HAVING g.current_revision IS NOT max(r.revision) OR g.current_revision!=count(r.revision)
      OR sum((g.kind='quantity') IS NOT (r.unit_id IS NOT NULL))>0
  ''');
  await _rejectRows(sql, '''
    SELECT 1 FROM goal_progress p JOIN task_goals g ON g.id=p.goal_id
    LEFT JOIN goal_progress old ON old.id=p.correction_of
    LEFT JOIN scheduled_occurrences o ON o.id=p.occurrence_id
    LEFT JOIN schedules s ON s.id=o.schedule_id
    WHERE g.kind!='quantity' OR (g.scope='occurrence') IS NOT (p.occurrence_id IS NOT NULL)
      OR (p.delta_value<0 AND p.correction_of IS NULL)
      OR (p.occurrence_id IS NOT NULL AND
          (s.task_id IS NOT g.task_id OR s.subtask_id IS NOT g.subtask_id))
      OR (p.correction_of IS NOT NULL AND (old.owner_id IS NOT p.owner_id
          OR old.goal_id IS NOT p.goal_id OR old.goal_revision IS NOT p.goal_revision
          OR old.occurrence_id IS NOT p.occurrence_id))
  ''');
  // SQLite accepts positive integer targets beyond what Dart Duration can
  // rehydrate in microseconds. Reject before such a history is installed.
  await _rejectRows(sql, '''
    SELECT 1 FROM goal_revisions r JOIN task_goals g ON g.id=r.goal_id
    WHERE g.kind='duration' AND r.target_value>$_maximumDurationTargetMillis
  ''');
  // Match the normal QuantityUnit reader's nonblank invariant, including
  // unreferenced units and whitespace that SQLite trim() does not recognize.
  final units = await sql.select('SELECT id,label FROM quantity_units').get();
  for (final unit in units) {
    if (unit.read<String>('id').isEmpty ||
        unit.read<String>('label').trim().isEmpty) {
      _invalid();
    }
  }
  final totals = await sql.select('''
    SELECT ${StoredQuantityTotal.columns} FROM goal_progress
    GROUP BY owner_id,goal_id,occurrence_id
  ''').get();
  for (final row in totals) {
    final total = StoredQuantityTotal.read(row);
    if (total.isNegative || !total.isValidInt) _invalid();
  }
  await _rejectRows(sql, '''
    SELECT 1 FROM occurrence_goal_bindings b JOIN task_goals g ON g.id=b.goal_id
    JOIN scheduled_occurrences o ON o.id=b.occurrence_id
    JOIN schedules s ON s.id=o.schedule_id
    WHERE g.scope!='occurrence' OR s.task_id IS NOT g.task_id OR s.subtask_id IS NOT g.subtask_id
      OR (g.kind='quantity' AND NOT EXISTS(
        SELECT 1 FROM goal_progress p WHERE p.owner_id=b.owner_id AND p.goal_id=b.goal_id
          AND p.occurrence_id=b.occurrence_id AND
          (b.binding_source='historicalAssignment' OR p.goal_revision=b.goal_revision)))
      OR (g.kind='duration' AND NOT EXISTS(
        SELECT 1 FROM time_sessions t WHERE t.owner_id=b.owner_id AND t.occurrence_id=b.occurrence_id))
  ''');
}

/// Checks the same versioned reminder intent and shape rules as write commands.
/// Defaults use the current definition, overrides use their effective placement.
Future<Set<String>> _validateReminders(SqlStore sql) async {
  final zones = <String>{};
  final defaults = await sql.select('''
    SELECT m.configuration,r.shape FROM reminder_schedule_settings m
    JOIN schedules s ON s.id=m.schedule_id
    JOIN schedule_revisions r ON r.schedule_id=s.id AND r.revision=s.current_revision
  ''').get();
  for (final row in defaults) {
    final definitions = _definitions(row);
    zones.addAll(definitions.map((definition) => definition.zone).nonNulls);
    if (definitions.isEmpty) _invalid();
    ReminderSettingsSql.checkShape(
      definitions,
      ScheduleShape.values.byName(row.read<String>('shape')),
    );
  }
  final overrides = await sql.select('''
    SELECT m.mode,m.configuration,o.shape FROM reminder_occurrence_settings m
    JOIN scheduled_occurrences o ON o.id=m.occurrence_id
  ''').get();
  for (final row in overrides) {
    final definitions = _definitions(row);
    zones.addAll(definitions.map((definition) => definition.zone).nonNulls);
    final intent = ReminderOverride(
      ReminderOverrideMode.values.byName(row.read<String>('mode')),
      definitions,
    );
    ReminderSettingsSql.checkShape(
      intent.definitions,
      ScheduleShape.values.byName(row.read<String>('shape')),
    );
  }
  return zones;
}

/// Reuses normal reminder semantics and rejects noncanonical hidden fields.
List<ReminderDefinition> _definitions(QueryRow row) {
  final raw = row.read<String>('configuration');
  final definitions = ReminderSettingsSql.decode(raw);
  if (ReminderSettingsSql.encode(definitions) != raw) _invalid();
  return definitions;
}

/// Adds a bounded existence probe to an invariant query.
Future<void> _rejectRows(SqlStore sql, String query) async {
  if ((await sql.select('$query LIMIT 1').get()).isNotEmpty) _invalid();
}

/// Reports all graph validation failures through a closed sanitized code.
Never _invalid() => throw const _Rejected(RecoveryStatus.invalidBackup);

/// Staging evidence required for replacement and safe capability review.
typedef _ValidatedDataset = ({
  List<List<int>?> dependencyIndices,
  int unavailableZoneCount,
});

/// Checks availability in the packaged named-rule adapter. No zone offset is
/// used to judge any stored placement, and opaque older names remain portable.
Future<int> _unavailableZones(SqlStore sql, Set<String> reminderZones) async {
  final rows = await sql.select('''
    SELECT timezone_id AS zone FROM schedule_revisions WHERE timezone_id IS NOT NULL
    UNION SELECT timezone_id FROM schedule_exceptions WHERE timezone_id IS NOT NULL
    UNION SELECT resolved_timezone FROM scheduled_occurrences WHERE resolved_timezone IS NOT NULL
    UNION SELECT historical_device_zone FROM schedule_segments WHERE historical_device_zone IS NOT NULL
    UNION SELECT timezone_id FROM work_deadlines WHERE timezone_id IS NOT NULL
  ''').get();
  final ids = {
    ...reminderZones,
    for (final row in rows) row.read<String>('zone'),
  };
  const zones = IanaScheduleTimezones();
  return ids.where((id) => zones.lookup(id) == null).length;
}

/// Validates every retained deadline with the same pure domain invariant used
/// by ordinary reads. Unknown named zones are counted separately, not reprojected.
Future<void> _validateDeadlines(SqlStore sql) async {
  for (final row in await sql.select('SELECT * FROM work_deadlines').get()) {
    DeadlineValue(
      DeadlineIntent(
        row.read<int>('civil_day'),
        minuteOfDay: row.readNullable<int>('minute_of_day'),
        timezoneId: row.readNullable<String>('timezone_id'),
      ),
      dueMs: row.readNullable<int>('due_ms'),
    );
  }
}

/// Rejects organization revisions that could not come from history or would
/// fail when decoded in History and Reports. A correction can legitimately
/// be the first retained row when the legacy original is unknown.
Future<void> _validateWorkAttribution(SqlStore sql) async {
  final rows = await sql.select('''
    SELECT a.*,s.task_id,s.subtask_id,s.state,e.ended_at_ms
    FROM time_organization_attributions a
    JOIN time_segments e ON e.id=a.segment_id
    JOIN time_sessions s ON s.id=e.session_id AND s.owner_id=e.owner_id
    ORDER BY a.segment_id,a.revision
    ''').get();
  String? previousSegment;
  int? previousRevision;
  for (final row in rows) {
    final segment = row.read<String>('segment_id');
    final revision = row.read<int>('revision');
    final tags = jsonDecode(row.read<String>('tags_json')) as List<Object?>;
    final reason = row.readNullable<String>('reason');
    if ((row.readNullable<String>('task_id') == null &&
            row.readNullable<String>('subtask_id') == null) ||
        (revision > 0 &&
            (reason == null ||
                reason.trim().isEmpty ||
                reason.length > 500 ||
                row.readNullable<int>('ended_at_ms') == null ||
                row.read<String>('state') != 'stopped')) ||
        (segment == previousSegment
            ? revision != previousRevision! + 1
            : revision != 0 && revision != 1)) {
      _invalid();
    }
    String? lastTag;
    for (final pair in tags) {
      if (pair is! List<Object?> ||
          pair.length != 2 ||
          pair[0] is! String ||
          pair[1] is! String) {
        _invalid();
      }
      final id = pair[0] as String;
      if (id.isEmpty || (lastTag != null && id.compareTo(lastTag) <= 0)) {
        _invalid();
      }
      lastTag = id;
    }
    previousSegment = segment;
    previousRevision = revision;
  }
}

/// Checks the retained effort chains and lifetime projection before replacement.
Future<void> _validateEffort(SqlStore sql) async {
  const calendar = ScheduleCalendar.gregorian;
  final invalid = await sql
      .select(
        '''
    WITH revisions AS (
      SELECT r.*,
        row_number() OVER effort AS position,
        lag(minutes) OVER effort AS prior,
        lag(effective_at_ms) OVER effort AS prior_stamp,
        lead(revision) OVER effort AS next
      FROM work_effort_revisions r
      WINDOW effort AS (PARTITION BY owner_id,target_key,scope_key ORDER BY revision)
    )
    SELECT 1 FROM revisions r
    LEFT JOIN scheduled_occurrences o ON o.id=r.occurrence_id AND o.owner_id=r.owner_id
    LEFT JOIN schedules s ON s.id=o.schedule_id AND s.owner_id=o.owner_id
    LEFT JOIN work_effort_estimates e ON e.id=r.target_key AND e.owner_id=r.owner_id
    WHERE revision != position
      OR (position>1 AND (previous_minutes IS NOT prior OR effective_at_ms<prior_stamp))
      OR (position=1 AND scope_key!='lifetime' AND previous_minutes IS NOT NULL)
      OR (scope_key='lifetime' AND next IS NULL AND r.minutes IS NOT e.minutes)
      OR (r.civil_day IS NOT NULL AND r.civil_day NOT BETWEEN ? AND ?)
      OR (occurrence_id IS NOT NULL AND
        (o.retained IS NOT 1 OR r.task_id IS NOT s.task_id OR r.subtask_id IS NOT s.subtask_id))
    LIMIT 1
  ''',
        [calendar.firstDayNumber, calendar.lastDayNumber],
      )
      .getSingleOrNull();
  if (invalid != null) _invalid();
}

/// Validates the complete archive using the current SQLite schema and FKs.
/// Re-reading from SQLite also verifies canonical key ordering and exact values.
Future<_ValidatedDataset> _validate(_Dataset data) async {
  if (data.profiles.isEmpty) throw const _Rejected(RecoveryStatus.noProfiles);
  final dependencies = data.dependencyIndices();
  final order = data.ordered(dependencies);
  final database = ZamaanDatabase(recoveryMemoryDatabase());
  final sql = SqlStore(database);
  try {
    await database.initialize();
    await verifyRecoverySchema(sql);
    final unavailable = await sql.transaction(() async {
      await _insert(sql, order, data.selection);
      await _verifyForeignKeys(sql);
      await _validateSchedules(sql);
      await _validateActivity(sql);
      await _validateDeadlines(sql);
      await _validateWorkAttribution(sql);
      await _validateEffort(sql);
      final reminderZones = await _validateReminders(sql);
      final readBack = await _capture(sql, 0);
      if (!data.sameData(readBack, selection: data.selection)) _invalid();
      return _unavailableZones(sql, reminderZones);
    });
    return (dependencyIndices: dependencies, unavailableZoneCount: unavailable);
  } on _Rejected {
    rethrow;
  } catch (_) {
    _invalid();
  } finally {
    await database.close();
  }
}
