import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/reminders/data/reminder_settings_sql.dart';

import '../../domain/entities/work_target.dart';
import '../../domain/entities/schedule/materialization_window.dart';
import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/entities/schedule/schedule_edit.dart';
import '../../domain/repositories/schedule_repository.dart';
import '../../domain/services/recurrence_engine.dart';
import '../../domain/services/schedule_temporal_resolver.dart';
import '../../domain/services/schedule_timezone.dart';
import '../timezone/iana_schedule_timezones.dart';
import 'work_record_access.dart';

part 'drift_occurrence_materialization.dart';
part 'drift_schedule_editing.dart';

/// Drift adapter for owned schedule commands and committed queries. General
/// expansion and platform lookups stay outside write transactions; a bounded
/// synchronous check with offline rules validates nominal starts at decision.
class DriftScheduleRepository
    implements
        ScheduleRepository,
        OccurrenceLifecycleRepository,
        HistoricalOccurrenceSuppressionRepository {
  /// Injects [access] for SQLite, ownership and the clock. Its civil components
  /// verify the caller's floating-date context. [timezones] defaults to bundled
  /// offline rules. Without `deviceZone`, fixed/floating requests
  /// still work, but any required device capture fails explicitly.
  DriftScheduleRepository(
    this.access, {
    ScheduleTimezoneDatabase? timezones,
    this._deviceZone,
  }) : _timezones = timezones ?? const IanaScheduleTimezones();

  /// Shared data access, profile selection and clock.
  final WorkRecordAccess access;

  /// Offset data for pre-transaction projection.
  final ScheduleTimezoneDatabase _timezones;

  /// Device-zone discovery, called only when an editable candidate requires it.
  final DeviceScheduleZoneProvider? _deviceZone;

  /// SQL connection owned by the composition root.
  SqlStore get _sql => access.sql;

  /// Reads the current owned [scheduleIds] selected by bounded reminder intent
  /// discovery. Reuses the same immutable revision decoding as the calendar.
  Future<List<ScheduleDefinition>> reminderSchedules(
    String owner,
    List<String> scheduleIds,
  ) async {
    if (scheduleIds.isEmpty || owner != access.owner) return const [];
    final parameters = List.filled(scheduleIds.length, '?').join(',');
    final rows = await _sql.select(
      '$_definitions WHERE s.owner_id=? AND r.revision=s.current_revision '
      'AND s.id IN ($parameters) AND (${WorkRecordAccess.executableTarget('s')}) '
      'AND NOT EXISTS(SELECT 1 FROM schedule_lifecycle_cutoffs cut WHERE cut.schedule_id=s.id) '
      'ORDER BY s.id',
      [owner, ...scheduleIds],
    ).get();
    return rows.map(_definition).toList(growable: false);
  }

  /// Decodes a sortable civil coordinate without applying a timezone.
  CivilDate _date(String value) {
    final parts = value.split('-').map(int.parse).toList();
    return CivilDate(parts[0], parts[1], parts[2]);
  }

  /// Reads timing intent; a missing minute is a floating date, not midnight.
  ScheduleTime _time(QueryRow row, {bool legacy = false}) {
    final minute = row.readNullable<int>('minute_of_day');
    if (minute == null) return const ScheduleTime.date();
    final mode = ScheduleZoneMode.values.byName(
      row.read<String>('timezone_mode'),
    );
    final zone = row.readNullable<String>('timezone_id');
    if (legacy) return ScheduleTime.fromLegacy(minute, mode, zone);
    final end = row.readNullable<int>('end_minute');
    return end == null
        ? ScheduleTime.point(minute, mode, timezoneId: zone)
        : ScheduleTime.range(
            minuteOfDay: minute,
            endMinute: end,
            endsNextDay: row.read<int>('end_day_offset') == 1,
            zoneMode: mode,
            timezoneId: zone,
          );
  }

  /// Binds wall timing consistently for revisions and exception destinations.
  List<Object?> _timing(ScheduleTime? time) => [
    time?.minuteOfDay,
    time?.endMinute,
    time?.endsNextDay == null ? null : (time!.endsNextDay! ? 1 : 0),
    time?.zoneMode?.name,
    time?.timezoneId,
  ];

  /// Rehydrates legacy rows without imposing v4 validation on stored selectors.
  ScheduleDefinition _definition(QueryRow row) {
    final calendar = ScheduleCalendar.values.byName(
      row.read<String>('calendar_code'),
    );
    final anchor = _date(row.read<String>('anchor_date'));
    final frequency = row.readNullable<String>('frequency_code');
    final legacy = row.read<String>('shape') == ScheduleShape.legacy.name;
    final time = _time(row, legacy: legacy);
    final end = row.readNullable<String>('inclusive_end_date');
    final unit = row.readNullable<String>('interval_unit');
    final intervalUnit = unit == null
        ? null
        : RecurrenceStepUnit.values.byName(unit);
    final mask = row.read<int>('weekdays_mask');
    final weekdays = {
      for (var day = 1; day <= 7; day++)
        if (mask & (1 << (day - 1)) != 0) day,
    };
    final count = row.readNullable<int>('occurrence_limit');
    final rule = switch ((legacy, frequency)) {
      (true, final String family) => RecurrenceRule.fromLegacy(
        calendar: calendar,
        anchor: anchor,
        time: time,
        frequency: RecurrenceFrequency.values.byName(family),
        interval: row.read<int>('interval_count'),
        invalidDatePolicy: InvalidDatePolicy.values.byName(
          row.read<String>('invalid_date_policy'),
        ),
        weekdays: weekdays,
        occurrenceLimit: count,
        intervalUnit: intervalUnit,
      ),
      (false, final String family) => RecurrenceRule(
        calendar: calendar,
        anchor: anchor,
        time: time,
        frequency: RecurrenceFrequency.values.byName(family),
        interval: row.read<int>('interval_count'),
        invalidDatePolicy: InvalidDatePolicy.values.byName(
          row.read<String>('invalid_date_policy'),
        ),
        weekdays: weekdays,
        occurrenceLimit: count,
        inclusiveEndDate: end == null ? null : _date(end),
        intervalUnit: intervalUnit,
      ),
      (_, null) => RecurrenceRule.once(
        calendar: calendar,
        anchor: anchor,
        time: time,
      ),
    };
    return ScheduleDefinition(
      id: row.read<String>('id'),
      lifecycleRetired: row.data['lifecycle_retired'] == 1,
      ownerId: row.read<String>('owner_id'),
      target: access.target(row),
      revision: row.read<int>('revision'),
      rule: rule,
    );
  }

  /// Rule snapshot, stable owner, and current lifecycle metadata used by
  /// schedule editors and selected occurrence activity routes.
  static final _definitions =
      '''
    SELECT s.id,s.task_id,s.subtask_id,s.current_revision,r.*,
      (NOT (${WorkRecordAccess.executableTarget('s')}) OR
        (${WorkRecordAccess.hasLifecycleCutoff('s')})) AS lifecycle_retired
    FROM schedules s JOIN schedule_revisions r ON r.schedule_id=s.id AND r.owner_id=s.owner_id''';

  /// Loads the exact owned revision and optionally checks the current pointer
  /// using canonical target data, never just the caller's claimed target.
  Future<ScheduleDefinition> _checked(
    String owner,
    ScheduleDefinition observed, {
    bool current = false,
  }) async {
    final row = await _sql.select(
      '$_definitions WHERE s.id=? AND s.owner_id=? AND r.revision=?',
      [observed.id, owner, observed.revision],
    ).getSingleOrNull();
    if (row == null ||
        observed.ownerId != owner ||
        access.target(row) != observed.target) {
      throw ScheduleEditFailure(
        ScheduleEditError.notFound,
        'Schedule not found for this profile and target.',
      );
    }
    if (current && row.read<int>('current_revision') != observed.revision) {
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'Schedule changed. Reload before editing.',
      );
    }
    return _definition(row);
  }

  /// Inserts an immutable revision; callers own the schedule edit transaction.
  /// Writes [definition] with the edit's temporal decision stamp [decidedAt].
  /// New schedules without preflight use the creation clock.
  Future<void> _insertRevision(
    ScheduleDefinition definition, {
    int? decidedAt,
  }) async {
    final rule = definition.rule;
    if (rule.time.shape == ScheduleShape.legacy) {
      throw ArgumentError('Legacy schedules require reconciliation.');
    }
    await _sql.write(
      '''INSERT INTO schedule_revisions(schedule_id,owner_id,revision,calendar_code,
        frequency_code,interval_count,interval_unit,anchor_date,shape,minute_of_day,
        end_minute,end_day_offset,timezone_mode,timezone_id,weekdays_mask,
        invalid_date_policy,occurrence_limit,inclusive_end_date,created_at_ms)
        VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)''',
      [
        definition.id,
        definition.ownerId,
        definition.revision,
        rule.calendar.name,
        rule.frequency?.name,
        rule.interval,
        rule.intervalUnit?.name,
        rule.anchor.coordinate,
        rule.time.shape.name,
        ..._timing(rule.time),
        rule.weekdays.fold<int>(0, (mask, day) => mask | (1 << (day - 1))),
        rule.invalidDatePolicy?.name,
        rule.occurrenceLimit,
        rule.inclusiveEndDate?.coordinate,
        decidedAt ?? access.now,
      ],
      {'schedule_revisions'},
    );
  }

  /// Appends an effective segment whose revision and origin already exist.
  Future<void> _insertSegment(ScheduleSegment segment) async {
    final definition = segment.definition;
    await _sql.write(
      '''INSERT INTO schedule_segments(schedule_id,revision,owner_id,origin_revision,
        replaces_revision,lower_slot,upper_slot,active) VALUES (?,?,?,?,?,?,?,1)''',
      [
        definition.id,
        definition.revision,
        definition.ownerId,
        segment.originRevision,
        segment.replacesRevision,
        segment.lowerSlot,
        segment.upperSlot,
      ],
      {'schedule_segments'},
    );
  }

  /// Reads current effective segments in cut order for [scheduleId] and
  /// [owner]. Materialization passes a [limit] including its overflow sentinel;
  /// other callers can read the entire active timeline. Inactive lineage stays
  /// persisted but is not returned.
  Future<List<ScheduleSegment>> _segments(
    String owner,
    String scheduleId, {
    int? limit,
  }) async =>
      (await _sql
              .select(
                '''SELECT d.*,g.origin_revision,g.replaces_revision,g.lower_slot,g.upper_slot,
          g.historical,g.historical_device_zone
          FROM ($_definitions) d JOIN schedule_segments g
          ON g.schedule_id=d.id AND g.revision=d.revision AND g.owner_id=d.owner_id
          WHERE d.id=? AND d.owner_id=? AND g.active=1 ORDER BY g.revision
          ${limit == null ? '' : 'LIMIT ?'}''',
                [scheduleId, owner, ?limit],
              )
              .get())
          .map(
            (row) => ScheduleSegment(
              definition: _definition(row),
              originRevision: row.read<int>('origin_revision'),
              replacesRevision: row.readNullable<int>('replaces_revision'),
              lowerSlot: row.readNullable<String>('lower_slot'),
              upperSlot: row.readNullable<String>('upper_slot'),
              historical: row.read<int>('historical') == 1,
              historicalDeviceZone: row.readNullable<String>(
                'historical_device_zone',
              ),
            ),
          )
          .toList();

  /// Creates the stable schedule, first rule and unbounded segment together.
  /// [expectedOwner] fences an editor to its opening profile. [writeReminders]
  /// adds only local reminder writes and must throw to roll back on failure.
  @override
  EResultFuture<ScheduleDefinition> create({
    required String id,
    required WorkTarget target,
    required RecurrenceRule rule,
    String? expectedOwner,
    Future<void> Function(ScheduleDefinition)? writeReminders,
  }) => _sql.attempt(() async {
    final owner = access.owner;
    return _sql.transaction(() async {
      if (expectedOwner != null) {
        if (owner != expectedOwner) throw StateError('The profile changed.');
        _expectEditOwner(owner);
      }
      await access.validateExecutableTarget(target);
      if (id.isEmpty) throw ArgumentError('A schedule requires an ID.');
      // The target FK checks existence and owner. Any failed child constraint
      // rolls back the initial schedule row.
      await _sql.write(
        'INSERT INTO schedules(id,owner_id,task_id,subtask_id,current_revision) VALUES (?,?,?,?,1)',
        [id, owner, ...access.columns(target)],
        {'schedules'},
      );
      final definition = ScheduleDefinition(
        id: id,
        ownerId: owner,
        target: target,
        rule: rule,
        revision: 1,
      );
      await _insertRevision(definition);
      await _insertSegment(
        ScheduleSegment(definition: definition, originRevision: 1),
      );
      await writeReminders?.call(definition);
      return definition;
    });
  });

  /// Replaces editable segments; unsafe historical correspondence is rejected.
  /// An explicit [writeReminders] validates and writes replacement defaults in
  /// the revision transaction after the final segment shapes are known.
  @override
  EResultFuture<ScheduleDefinition> revise(
    ScheduleDefinition schedule,
    RecurrenceRule rule, {
    int? civilToday,
    String? historicalDeviceZone,
    Future<void> Function(ScheduleDefinition)? writeReminders,
  }) => _revise(
    schedule,
    rule,
    civilToday: civilToday,
    historicalDeviceZone: historicalDeviceZone,
    writeReminders: writeReminders,
  );

  /// Cuts at the original slot, even if an exception moved its placement.
  @override
  EResultFuture<ScheduleDefinition> reviseFrom(
    ScheduleDefinition schedule,
    String occurrenceId,
    RecurrenceRule rule, {
    int? civilToday,
  }) => _revise(
    schedule,
    rule,
    occurrenceId: occurrenceId,
    civilToday: civilToday,
  );

  /// Reads the owned slot and its active exception/tombstone version together.
  @override
  EResultFuture<OccurrenceEditState> occurrenceForEdit(
    ScheduleDefinition schedule,
    String occurrenceId,
  ) => _editAttempt(() async {
    final owner = access.owner;
    final current = await _checked(owner, schedule, current: true);
    final state = _editState(
      current,
      await _loadOccurrence(owner, occurrenceId),
    );
    _expectEditOwner(owner);
    return state;
  });

  /// Reuses scheduling's eligibility guard for exact reminder override writes.
  /// The calling reminder transaction has already checked the observed token.
  /// Read skip status from the committed row, which can still be planned.
  Future<void> checkReminderEdit(OccurrenceEditState observed) async {
    final item = observed.occurrence;
    final row = await _loadOccurrence(observed.schedule.ownerId, item.id);
    if (row.readNullable<String>('exception_kind') == 'skip') {
      throw StateError('The skipped occurrence is read-only.');
    }
    final now = access.clock();
    final day = CivilDate(
      now.year,
      now.month,
      now.day,
    ).dayNumber(ScheduleCalendar.gregorian);
    _expectEditable(
      row,
      item,
      _editTime(
        day,
        floating: item.placement.shape == ScheduleShape.date,
        sample: now,
      ),
    );
  }

  /// Resolves and commits one [action] with the [observed] comparison tokens.
  @override
  EResultFuture<OccurrenceEditState> editOccurrence(
    OccurrenceEditState observed,
    OccurrenceEditAction action, {
    ScheduleDestination? destination,
    int? civilToday,
  }) => _applyOccurrenceEdit(observed, action, destination, civilToday);

  /// Computes the suffix termination before the edit is confirmed.
  @override
  EResultFuture<ScheduleSplitPreview> previewSplit(
    ScheduleDefinition schedule,
    String occurrenceId,
    RecurrenceRule replacement, {
    bool inheritTermination = true,
    int? civilToday,
  }) => _previewFuture(
    schedule,
    occurrenceId,
    replacement,
    inheritTermination,
    civilToday,
  );

  /// Rechecks the confirmed [preview] and commits its new effective suffix.
  @override
  EResultFuture<ScheduleDefinition> editFuture(
    ScheduleSplitPreview preview, {
    int? civilToday,
  }) => _revise(
    preview.cut.schedule,
    preview.rule,
    occurrenceId: preview.cut.occurrence.id,
    observedCut: preview.cut,
    confirmationToken: preview.confirmationToken,
    civilToday: civilToday,
    reconcile: true,
  );

  /// Validates [rule] and reconciles equivalent editable rows at publication.
  @override
  EResultFuture<ScheduleDefinition> editAll(
    ScheduleDefinition schedule,
    RecurrenceRule rule, {
    int? civilToday,
    String? historicalDeviceZone,
  }) => _revise(
    schedule,
    rule,
    civilToday: civilToday,
    reconcile: true,
    historicalDeviceZone: historicalDeviceZone,
  );

  /// Exposes the existing whole-series planner without a write transaction.
  @override
  EResultFuture<ScheduleWholePreview> previewAll(
    ScheduleDefinition schedule,
    RecurrenceRule replacement, {
    int? civilToday,
    String? historicalDeviceZone,
  }) => _previewWhole(schedule, replacement, civilToday, historicalDeviceZone);

  /// Uses the captured rule, day and historical zone; the shared transaction
  /// accepts only a matching whole-series plan and the current revision.
  @override
  EResultFuture<ScheduleDefinition> editAllConfirmed(
    ScheduleWholePreview preview, {
    int? civilToday,
  }) => _applySeriesEdit(
    preview.schedule,
    preview.rule,
    null,
    null,
    null,
    civilToday ?? preview.civilToday,
    true,
    preview.historicalDeviceZone,
    wholePreview: preview,
  );

  /// Routes the definition commands and confirmed edit workflow through the
  /// same revision, segment and identity transaction. Only the confirmed
  /// workflow requests immediate resolution of matching pending projections.
  /// [writeReminders] optionally commits replacement defaults with the rule.
  EResultFuture<ScheduleDefinition> _revise(
    ScheduleDefinition schedule,
    RecurrenceRule rule, {
    String? occurrenceId,
    OccurrenceEditState? observedCut,
    String? confirmationToken,
    int? civilToday,
    bool reconcile = false,
    String? historicalDeviceZone,
    Future<void> Function(ScheduleDefinition)? writeReminders,
  }) => _applySeriesEdit(
    schedule,
    rule,
    occurrenceId,
    observedCut,
    confirmationToken,
    civilToday,
    reconcile,
    historicalDeviceZone,
    writeReminders: writeReminders,
  );

  /// Current revision query. The UI replaces subscriptions on profile change.
  Selectable<QueryRow> _targetDefinitions(WorkTarget target) => _sql.select(
    '''$_definitions WHERE s.owner_id=? AND s.task_id IS ? AND s.subtask_id IS ?
      AND r.revision=s.current_revision ORDER BY s.id''',
    [access.owner, ...access.columns(target)],
    {
      'schedules',
      'schedule_revisions',
      'schedule_lifecycle_cutoffs',
      'tasks',
      'subtasks',
    },
  );

  /// Watches materialization inputs, never the projection table it writes.
  /// EXISTS avoids multiplying schedule identities through tag membership.
  /// Opaque pre-v4 intent is not expandable; its actual stored rows remain
  /// readable via [watchPlacements], never inferred from old selectors.
  @override
  Stream<List<CalendarSource>> watchCalendarInputs({
    String? projectId,
    String? categoryId,
    String? tagId,
  }) => _sql
      .select(
        '''SELECT d.*,coalesce(sub.title,t.title) AS target_title FROM ($_definitions) d
       LEFT JOIN subtasks sub ON sub.id=d.subtask_id AND sub.owner_id=d.owner_id
       JOIN tasks t ON t.id=coalesce(d.task_id,sub.task_id) AND t.owner_id=d.owner_id
       WHERE d.owner_id=? AND d.revision=d.current_revision
       AND (? IS NULL OR t.project_id=?) AND (? IS NULL OR t.category_id=?)
       AND (? IS NULL OR EXISTS(SELECT 1 FROM task_tags tt
         WHERE tt.task_id=t.id AND tt.owner_id=t.owner_id AND tt.tag_id=?))
       ORDER BY d.id''',
        [
          access.owner,
          projectId,
          projectId,
          categoryId,
          categoryId,
          tagId,
          tagId,
        ],
        {
          'schedules',
          'schedule_revisions',
          'schedule_exceptions',
          'schedule_lifecycle_cutoffs',
          'tasks',
          'subtasks',
          'task_tags',
        },
      )
      .watch()
      .map(
        (rows) => [
          for (final row in rows)
            (
              scheduleId: row.read<String>('id'),
              target: access.target(row),
              title: row.read<String>('target_title'),
              definition: row.read<String>('shape') == 'legacy'
                  ? null
                  : _definition(row),
            ),
        ],
      );

  /// Reads exactly one target's owned current definitions.
  @override
  EResultFuture<List<ScheduleDefinition>> forTarget(WorkTarget target) =>
      _sql.attempt(
        () async =>
            (await _targetDefinitions(target).get()).map(_definition).toList(),
      );

  /// Emits current definitions after committed writes.
  @override
  Stream<List<ScheduleDefinition>> watchForTarget(WorkTarget target) =>
      _targetDefinitions(target)
          .watch()
          .map((rows) => rows.map(_definition).toList());

  /// Reads historical rule snapshots without treating them as effective.
  @override
  EResultFuture<List<ScheduleDefinition>> revisionsFor(
    ScheduleDefinition schedule,
  ) => _sql.attempt(() async {
    final owner = access.owner;
    await _checked(owner, schedule);
    return (await _sql.select(
      '$_definitions WHERE s.id=? AND s.owner_id=? ORDER BY r.revision',
      [schedule.id, owner],
    ).get()).map(_definition).toList();
  });

  /// Reads effective segments for the verified schedule target.
  @override
  EResultFuture<List<ScheduleSegment>> segmentsFor(
    ScheduleDefinition schedule,
  ) => _sql.attempt(() async {
    final owner = access.owner;
    await _checked(owner, schedule);
    return _segments(owner, schedule.id);
  });

  /// Expands [schedule] outside SQLite and publishes one atomic [window].
  /// Returns only committed membership or an explicit local failure.
  @override
  EResultFuture<List<ScheduleOccurrence>> materialize(
    ScheduleDefinition schedule,
    MaterializationWindow window,
  ) => _sql.attempt(() async {
    try {
      return await _OccurrenceMaterialization(this, schedule, window).run();
    } on ScheduleTimezoneException catch (error) {
      // Keep actionable zone/coverage failures through the shared SQL adapter.
      throw StateError(error.toString());
    }
  });

  /// Shared projection read with exception intent and historical protection.
  /// The optimistic recheck uses the exception version and owner-scoped link
  /// existence, not net progress or elapsed duration. A correction is covered
  /// by its owning time session.
  static const _occurrences = '''
    SELECT o.*,r.calendar_code,e.kind AS exception_kind,e.version AS exception_version,
      e.replacement_date,e.replacement_calendar,e.minute_of_day,e.end_minute,
      e.end_day_offset,e.timezone_mode,e.timezone_id,
      (EXISTS(SELECT 1 FROM time_sessions ts WHERE ts.occurrence_id=o.id AND ts.owner_id=o.owner_id)
      OR EXISTS(SELECT 1 FROM goal_progress gp WHERE gp.occurrence_id=o.id AND gp.owner_id=o.owner_id)) AS activity
    FROM scheduled_occurrences o JOIN schedule_revisions r
      ON r.schedule_id=o.schedule_id AND r.revision=o.schedule_revision AND r.owner_id=o.owner_id
    LEFT JOIN schedule_exceptions e ON e.schedule_id=o.schedule_id AND e.nominal_key=o.nominal_key AND e.owner_id=o.owner_id''';

  /// Adds a positive witness for pre-R3 v6 stores, which did not retain
  /// elapsed exceptions. If the immediately preceding segment is historical,
  /// only the current revision could have frozen it. A version-one fixed
  /// move on that prefix necessarily existed before the freeze (a first
  /// move cannot be created on a frozen base), and cannot have rebased.
  /// Compare its stored UTC start with that exact revision decision. Later
  /// versions, device projections and floating dates have no such proof.
  /// Reminder override data also participates in the series edit snapshot.
  /// All three joins use schedule/revision keys, not a scan of old edits.
  static const _editOccurrences =
      """
    SELECT x.*, ro.mode AS reminder_mode, ro.configuration AS reminder_configuration,
      (x.exception_kind='move' AND x.exception_version=1
      AND x.timezone_mode='fixed' AND f.historical=1 AND f.active=1
      AND x.origin_revision=f.origin_revision
      AND (f.lower_slot IS NULL OR x.original_slot>=f.lower_slot)
      AND x.original_slot<f.upper_slot AND x.start_ms<=d.created_at_ms)
      IS TRUE AS witnessed_move
    FROM ($_occurrences) x JOIN schedules s
      ON s.id=x.schedule_id AND s.owner_id=x.owner_id
    JOIN schedule_revisions d ON d.schedule_id=s.id AND d.owner_id=s.owner_id
      AND d.revision=s.current_revision
    LEFT JOIN schedule_segments f ON f.schedule_id=s.id AND f.owner_id=s.owner_id
      AND f.revision=s.current_revision-1
    LEFT JOIN reminder_occurrence_settings ro ON ro.occurrence_id=x.id AND ro.owner_id=x.owner_id""";

  /// Loads a scoped occurrence, including hidden or retained identities.
  Future<QueryRow> _loadOccurrence(String owner, String id) async {
    final row = await _sql.select(
      '$_editOccurrences WHERE x.owner_id=? AND x.id=?',
      [owner, id],
    ).getSingleOrNull();
    if (row == null) {
      throw ScheduleEditFailure(
        ScheduleEditError.notFound,
        'Occurrence not found for this profile.',
      );
    }
    return row;
  }

  /// Detects historical state and any linked activity, including open/paused
  /// sessions or zero net quantity progress after corrections.
  bool _isProtected(QueryRow row) =>
      row.read<String>('status') != 'planned' ||
      row.read<int>('activity') != 0 ||
      row.read<int>('retained') != 0;

  /// Maps projections, keeping pre-v4 keys opaque and preserving legacy ends.
  ScheduleOccurrence _occurrence(QueryRow row) {
    final id = row.read<String>('id');
    final scheduleId = row.read<String>('schedule_id');
    final revision = row.read<int>('schedule_revision');
    final state = ScheduledOccurrenceState.values.byName(
      row.read<String>('status'),
    );
    final start = row.readNullable<int>('start_ms');
    final end = row.readNullable<int>('end_ms');
    final zone = row.readNullable<String>('resolved_timezone');
    final civilDay = row.readNullable<int>('civil_day');
    final coordinate = row.readNullable<String>('original_slot')?.split('/');
    if (coordinate == null) {
      return ScheduleOccurrence.fromLegacy(
        id: id,
        scheduleId: scheduleId,
        scheduleRevision: revision,
        nominalKey: row.read<String>('nominal_key'),
        state: state,
        moved: row.readNullable<String>('exception_kind') == 'move',
        protected: _isProtected(row),
        placement: SchedulePlacement.fromLegacy(
          access.instant(start!),
          end == null ? null : access.instant(end),
          zone!,
        ),
      );
    }
    return ScheduleOccurrence(
      id: id,
      scheduleId: scheduleId,
      scheduleRevision: revision,
      state: state,
      moved: row.readNullable<String>('exception_kind') == 'move',
      protected: _isProtected(row),
      original: OriginalScheduleSlot(
        originRevision: row.read<int>('origin_revision'),
        calendar: ScheduleCalendar.values.byName(
          row.read<String>('calendar_code'),
        ),
        date: _date(coordinate[0]),
        minuteOfDay: int.tryParse(coordinate[1]),
      ),
      placement: start == null
          ? SchedulePlacement.date(civilDay!)
          : SchedulePlacement.timed(
              civilDay: civilDay!,
              startsAt: access.instant(start),
              resolvedTimezone: zone!,
              endsAt: end == null ? null : access.instant(end),
            ),
    );
  }

  /// Binds effective placement independently of identity or execution state.
  List<Object?> _placement(SchedulePlacement placement) => [
    placement.shape.name,
    placement.civilDay,
    placement.startsAt?.millisecondsSinceEpoch,
    placement.endsAt?.millisecondsSinceEpoch,
    placement.resolvedTimezone,
  ];

  /// Verifies supplied shape and fixed zone without resolving DST in storage.
  /// A timed gap adjustment can move the effective civil day.
  void _validatePlacement(
    ScheduleTime time,
    SchedulePlacement placement,
    int day,
  ) {
    if (time.shape != placement.shape ||
        (time.shape == ScheduleShape.date && day != placement.civilDay) ||
        (time.zoneMode == ScheduleZoneMode.fixed &&
            time.timezoneId != placement.resolvedTimezone)) {
      throw ArgumentError('Projection does not match the temporal intent.');
    }
  }

  /// Persists an effective known slot or returns the canonical identity on replay.
  /// Frozen history is projected by [materialize] from its retained context;
  /// a supplied projection cannot create or change a frozen placement.
  @override
  EResultFuture<ScheduleOccurrence> saveOccurrence(
    ScheduleOccurrence occurrence,
  ) => _sql.attempt(() async {
    final owner = access.owner;
    return _sql.transaction(() async {
      await access.validateScheduleExecution(occurrence.scheduleId);
      final original = occurrence.original;
      if (original == null ||
          occurrence.state != ScheduledOccurrenceState.planned) {
        throw StateError('Only structured, planned slots may be projected.');
      }
      final segments = await _editSegments(owner, occurrence.scheduleId);
      final index = segments.indexWhere(
        (segment) => segment.contains(original),
      );
      if (index < 0 ||
          segments[index].definition.revision != occurrence.scheduleRevision) {
        throw ScheduleEditFailure(
          ScheduleEditError.stale,
          'The occurrence revision is no longer effective.',
          occurrenceId: occurrence.id,
        );
      }
      final segment = segments[index];
      final rule = segment.definition.rule;
      final candidate = original.date;
      final floating = rule.time.shape == ScheduleShape.date;
      final subDay =
          rule.intervalUnit == RecurrenceStepUnit.minutes ||
          rule.intervalUnit == RecurrenceStepUnit.hours;
      // A clamped placement must not be supplied as the original day.
      // Validate the retained month/year components without enumerating slots.
      final yearStep =
          rule.frequency == RecurrenceFrequency.yearly ||
          rule.intervalUnit == RecurrenceStepUnit.years;
      final monthStep =
          yearStep ||
          rule.frequency == RecurrenceFrequency.monthly ||
          rule.intervalUnit == RecurrenceStepUnit.months;
      final nominalDay = candidate.dayNumber(
        rule.calendar,
        clamp: rule.invalidDatePolicy == InvalidDatePolicy.clamp,
      );
      if (candidate.compareTo(rule.anchor) < 0 ||
          (rule.frequency == null && candidate != rule.anchor) ||
          (monthStep && candidate.day != rule.anchor.day) ||
          (yearStep && candidate.month != rule.anchor.month) ||
          (rule.inclusiveEndDate != null &&
              nominalDay > rule.inclusiveEndDate!.dayNumber(rule.calendar)) ||
          floating != (original.minuteOfDay == null) ||
          (!subDay && original.minuteOfDay != rule.time.minuteOfDay) ||
          (candidate == rule.anchor &&
              !floating &&
              original.minuteOfDay! < rule.time.minuteOfDay!)) {
        throw ArgumentError('Original slot does not match its rule.');
      }
      _validatePlacement(rule.time, occurrence.placement, nominalDay);
      final row = await _sql.select(
        '$_occurrences WHERE o.owner_id=? AND o.schedule_id=? AND o.nominal_key=?',
        [owner, occurrence.scheduleId, occurrence.nominalKey],
      ).getSingleOrNull();
      if (segment.historical &&
          (row == null || row.read<int>('retired') != 0)) {
        throw ScheduleEditFailure(
          ScheduleEditError.protected,
          'Use historical materialization for frozen slots.',
          occurrenceId: occurrence.id,
        );
      }
      if (row == null) {
        await _sql.write(
          '''INSERT INTO scheduled_occurrences(id,owner_id,schedule_id,schedule_revision,nominal_key,
                origin_revision,original_slot,shape,civil_day,start_ms,end_ms,resolved_timezone,status)
                VALUES (?,?,?,?,?,?,?,?,?,?,?,?,'planned')''',
          [
            occurrence.id,
            owner,
            occurrence.scheduleId,
            occurrence.scheduleRevision,
            occurrence.nominalKey,
            original.originRevision,
            original.coordinate,
            ..._placement(occurrence.placement),
          ],
          {'scheduled_occurrences'},
        );
        return _occurrence(await _loadOccurrence(owner, occurrence.id));
      }

      final existing = _occurrence(row);
      if (existing.original != original) {
        throw StateError('Conflicting original slot.');
      }
      // Retry IDs are provisional. A durable exception always wins over a
      // replay of the unmodified slot; it never creates a second identity.
      if (row.readNullable<String>('exception_kind') != null) return existing;
      if (segment.historical) {
        if (existing.placement != occurrence.placement) {
          throw ScheduleEditFailure(
            ScheduleEditError.protected,
            'A frozen historical placement cannot be changed.',
            occurrenceId: existing.id,
          );
        }
        return existing;
      }
      final retired = row.read<int>('retired') != 0;
      if (!retired &&
          existing.placement == occurrence.placement &&
          (existing.scheduleRevision == occurrence.scheduleRevision ||
              _isProtected(row))) {
        return existing;
      }
      if (_isProtected(row)) {
        throw ScheduleEditFailure(
          ScheduleEditError.protected,
          'Occurrence history cannot be rewritten.',
          occurrenceId: existing.id,
        );
      }
      if (!retired) {
        // A replay above is harmless. An actual replacement must preserve
        // both ends of the temporal decision even on this direct-write API.
        // Date-only base projections already match their original civil day.
        final decision = access.now;
        if (_timedStartReached(existing.placement, decision) ||
            _timedStartReached(occurrence.placement, decision)) {
          throw ScheduleEditFailure(
            ScheduleEditError.protected,
            'Occurrence history cannot be rewritten.',
            occurrenceId: existing.id,
          );
        }
        if (existing.id != occurrence.id) {
          throw StateError('Occurrence identity cannot be rewritten.');
        }
      }
      await _sql.write(
        '''UPDATE scheduled_occurrences SET schedule_revision=?,shape=?,civil_day=?,
              start_ms=?,end_ms=?,resolved_timezone=?,retired=0 WHERE id=? AND owner_id=?''',
        [
          occurrence.scheduleRevision,
          ..._placement(occurrence.placement),
          existing.id,
          owner,
        ],
        {'scheduled_occurrences'},
      );
      return _occurrence(await _loadOccurrence(owner, existing.id));
    });
  });

  /// Maps the active override joined to [item]; a restoration tombstone
  /// advances the edit token but never appears as an active exception.
  ScheduleException? _overrideFromRow(QueryRow row, ScheduleOccurrence item) {
    final version = row.readNullable<int>('exception_version');
    if (version == null) return null;
    final date = row.readNullable<String>('replacement_date');
    return ScheduleException(
      nominalKey: item.nominalKey,
      version: version,
      destination: date == null
          ? null
          : ScheduleDestination(
              date: _date(date),
              time: _time(row),
              calendar: ScheduleCalendar.values.byName(
                row.read<String>('replacement_calendar'),
              ),
            ),
    );
  }

  /// Exposes saved skip/move intent and its optimistic version.
  @override
  EResultFuture<ScheduleException?> exceptionFor(String occurrenceId) =>
      _sql.attempt(() async {
        final row = await _loadOccurrence(access.owner, occurrenceId);
        return _overrideFromRow(row, _occurrence(row));
      });

  /// Updates one override and its already-resolved placement in one
  /// transaction. [civilToday] supplies explicit context for date-only edits.
  @override
  EResultFuture<ScheduleException> overrideOccurrence(
    ScheduleDefinition schedule,
    String occurrenceId, {
    required int? expectedVersion,
    ScheduleDestination? destination,
    SchedulePlacement? placement,
    int? civilToday,
  }) => _editAttempt(() async {
    _validateEditDay(civilToday);
    final owner = access.owner;
    return _sql.transaction(() async {
      final current = await _checked(owner, schedule, current: true);
      await access.validateScheduleExecution(current.id);
      final row = await _loadOccurrence(owner, occurrenceId);
      final item = _occurrence(row);
      if (item.scheduleId != current.id ||
          item.original == null ||
          row.read<int>('retired') != 0) {
        throw ScheduleEditFailure(
          ScheduleEditError.notFound,
          'This occurrence cannot be moved or skipped.',
          occurrenceId: occurrenceId,
        );
      }
      if ((destination == null) != (placement == null)) {
        throw ArgumentError(
          'A move requires destination intent and its projection.',
        );
      }
      if (destination != null) {
        _validatePlacement(
          destination.time,
          placement!,
          destination.date.dayNumber(destination.calendar),
        );
      }
      final existingVersion = _overrideVersion(row);
      if (existingVersion != (expectedVersion ?? 0)) {
        throw ScheduleEditFailure(
          ScheduleEditError.stale,
          'Occurrence override changed. Reload before editing.',
          occurrenceId: occurrenceId,
        );
      }
      if (_overrideFromRow(row, item)?.destination == null) {
        final segments = await _editSegments(owner, schedule.id);
        _expectMutableNominal(
          item,
          historical: segments.any(
            (segment) => segment.historical && segment.contains(item.original!),
          ),
          editsBase: true,
        );
      }
      if (placement != null) {
        await ReminderSettingsSql(_sql)
            .checkPlacement(owner, current.id, item.id, placement.shape);
      }
      _expectEditOwner(owner);
      // Unlike a workflow move, the supplied placement needs no platform
      // preflight. Compare both placements at the single write decision.
      final time = _editTime(
        civilToday,
        floating:
            item.placement.shape == ScheduleShape.date ||
            placement?.shape == ScheduleShape.date,
      );
      _expectEditable(row, item, time);
      if (placement != null) _checkEditDestination(placement, time, item.id);
      final version = existingVersion + 1;
      await _writeOverride(owner, item, version, destination, placement);
      _expectEditOwner(owner);
      return ScheduleException(
        nominalKey: item.nominalKey,
        version: version,
        destination: destination,
      );
    });
  });

  /// Writes the active override and optional resolved placement inside the
  /// caller's transaction, after comparing the durable token and protection.
  Future<void> _writeOverride(
    String owner,
    ScheduleOccurrence item,
    int version,
    ScheduleDestination? destination,
    SchedulePlacement? placement,
  ) async {
    await _sql.write(
      '''INSERT INTO schedule_exceptions(schedule_id,nominal_key,owner_id,version,kind,
          replacement_date,replacement_calendar,minute_of_day,end_minute,end_day_offset,timezone_mode,timezone_id)
          VALUES (?,?,?,?,?,?,?,?,?,?,?,?)
          ON CONFLICT(schedule_id,nominal_key) DO UPDATE SET version=excluded.version,kind=excluded.kind,
          replacement_date=excluded.replacement_date,replacement_calendar=excluded.replacement_calendar,
          minute_of_day=excluded.minute_of_day,end_minute=excluded.end_minute,end_day_offset=excluded.end_day_offset,
          timezone_mode=excluded.timezone_mode,timezone_id=excluded.timezone_id''',
      [
        item.scheduleId,
        item.nominalKey,
        owner,
        version,
        destination == null ? 'skip' : 'move',
        destination?.date.coordinate,
        destination?.calendar.name,
        ..._timing(destination?.time),
      ],
      {'schedule_exceptions'},
    );
    if (placement != null) {
      await _sql.write(
        '''UPDATE scheduled_occurrences SET shape=?,civil_day=?,start_ms=?,end_ms=?,resolved_timezone=?
            WHERE id=? AND owner_id=?''',
        [..._placement(placement), item.id, owner],
        {'scheduled_occurrences'},
      );
    }
    // A skip suppresses a projection without deleting its slot or consuming
    // an execution transition. It still counts as a valid recurrence slot.
  }

  /// Checks both the persisted profile selection and the caller's lifetime.
  /// Cache equality alone cannot authorize a command queued behind a profile
  /// transaction. The selection read and status write share one transaction.
  Future<void> _requireExecutionOwner(
    String owner,
    bool Function()? current,
  ) async {
    _expectEditOwner(owner);
    final selected = await _sql
        .select(
          'SELECT profile_id FROM local_profile_selection WHERE singleton_id=1',
        )
        .getSingleOrNull();
    if (selected?.read<String>('profile_id') != owner ||
        access.identity.userId != owner ||
        current?.call() == false) {
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'Occurrence access changed. Reopen its details.',
      );
    }
  }

  /// Writes only execution state and a durable historical retention witness.
  /// No timer, goal, reminder intent or other slot is edited here. The timer
  /// eligibility read and update are atomic; unrelated sessions are ignored.
  Future<void> _writeExecutionState(
    String owner,
    String id, {
    required bool completed,
  }) async {
    if (completed) {
      final active = await _sql.select(
        "SELECT 1 FROM time_sessions WHERE owner_id=? AND occurrence_id=? "
        "AND state IN ('running','paused') LIMIT 1",
        [owner, id],
      ).getSingleOrNull();
      if (active != null) {
        throw StateError(
          'Stop the running or paused occurrence timer before completing.',
        );
      }
    }
    // Retention preserves the exact placement even after a later reopening.
    // A skip, retired projection, cancellation or duplicate command fails.
    final changed = await _sql.write(
      '''UPDATE scheduled_occurrences AS o SET status=?, retained=1
        WHERE id=? AND owner_id=? AND status=? AND retired=0
        AND (status='completed' OR (${WorkRecordAccess.scheduledExecution('o')}))
        AND NOT EXISTS(SELECT 1 FROM schedule_exceptions e WHERE e.schedule_id=o.schedule_id
          AND e.nominal_key=o.nominal_key AND e.owner_id=o.owner_id AND e.kind='skip')''',
      [
        completed ? 'completed' : 'planned',
        id,
        owner,
        completed ? 'planned' : 'completed',
      ],
      {'scheduled_occurrences'},
    );
    if (changed != 1) {
      throw ScheduleEditFailure(
        ScheduleEditError.stale,
        'Occurrence status changed or is no longer eligible. Reload its details.',
        occurrenceId: id,
      );
    }
  }

  /// Retains the existing explicit ID-based completion API for compatible
  /// callers. The production editor uses the stronger observed-state command.
  @override
  EResultFuture<void> completeOccurrence(String occurrenceId) =>
      _editAttempt(() {
        final owner = access.owner;
        return _sql.transaction(() async {
          await _requireExecutionOwner(owner, null);
          await _writeExecutionState(owner, occurrenceId, completed: true);
          await _requireExecutionOwner(owner, null);
        });
      });

  /// Compares the exact revision, original identity, effective placement,
  /// execution state and exception token within the write transaction. Unlike
  /// a placement edit, a completion can act on elapsed or activity-linked
  /// slots. Reopening retains the completed placement and all associated work.
  /// The existing snapshot token is not a unique lifecycle revision (ABA).
  @override
  EResultFuture<OccurrenceEditState> setOccurrenceCompletion(
    OccurrenceEditState observed, {
    required bool completed,
    bool Function()? current,
  }) => _editAttempt(() {
    final owner = access.owner;
    return _sql.transaction(() async {
      await _requireExecutionOwner(owner, current);
      final schedule = await _checked(owner, observed.schedule, current: true);
      if (schedule != observed.schedule) {
        throw ScheduleEditFailure(
          ScheduleEditError.stale,
          'Schedule changed. Reload before editing.',
        );
      }
      final id = observed.occurrence.id;
      final before = _editState(schedule, await _loadOccurrence(owner, id));
      _expectObserved(observed, before);
      if (before.occurrence.moved != observed.occurrence.moved ||
          before.occurrence.protected != observed.occurrence.protected) {
        throw ScheduleEditFailure(
          ScheduleEditError.stale,
          'Occurrence protection changed. Reload its details.',
          occurrenceId: id,
        );
      }
      await _requireExecutionOwner(owner, current);
      if (completed) await access.validateExecutableTarget(schedule.target);
      await _writeExecutionState(owner, id, completed: completed);
      final saved = _editState(schedule, await _loadOccurrence(owner, id));
      await _requireExecutionOwner(owner, current);
      return saved;
    });
  });

  /// Explicitly hides or reveals a missed base slot without changing placement.
  /// A moved slot cannot be suppressed by overwriting its only move intent.
  /// Completed status and linked work remain protected. Reopened planned slots
  /// may be explicitly hidden without erasing their retained placement. The
  /// exception token advances on both commands, and retention prevents future
  /// materialization or a rewound clock from reprojecting the stored history.
  @override
  EResultFuture<OccurrenceEditState> setHistoricalSuppression(
    OccurrenceEditState observed, {
    required bool skipped,
    int? civilToday,
    bool Function()? current,
  }) => _editAttempt(() {
    final owner = access.owner;
    return _sql.transaction(() async {
      await _requireExecutionOwner(owner, current);
      final schedule = await _checked(owner, observed.schedule, current: true);
      await access.validateScheduleExecution(schedule.id);
      if (schedule != observed.schedule) {
        throw ScheduleEditFailure(
          ScheduleEditError.stale,
          'Schedule changed. Reload before editing.',
        );
      }
      final id = observed.occurrence.id;
      final row = await _loadOccurrence(owner, id);
      final before = _editState(schedule, row);
      _expectObserved(observed, before);
      final item = before.occurrence;
      final activeSkip = row.readNullable<String>('exception_kind') == 'skip';
      final retained = row.read<int>('retained') != 0;
      if (item.state != ScheduledOccurrenceState.planned ||
          row.read<int>('activity') != 0 ||
          (skipped ? before.exception != null : !activeSkip)) {
        throw ScheduleEditFailure(
          ScheduleEditError.protected,
          'Recorded work, non-planned status or move intent prevents this change.',
          occurrenceId: id,
        );
      }
      // A skip may have replaced a former move. Only reveal the stored
      // placement if the source revision and stored zone prove it is a base
      // projection. Do not query the live device or silently rebase history.
      final sourceRow = await _sql.select(
        '$_definitions WHERE s.id=? AND s.owner_id=? AND r.revision=?',
        [schedule.id, owner, item.scheduleRevision],
      ).getSingleOrNull();
      if (sourceRow == null) {
        throw ScheduleEditFailure(
          ScheduleEditError.ambiguous,
          'The historical source revision is unavailable.',
          occurrenceId: id,
        );
      }
      final source = _definition(sourceRow);
      final base = _resolveEdit(
        item.original!,
        source.rule,
        item.placement.resolvedTimezone,
      );
      if (base != item.placement) {
        throw ScheduleEditFailure(
          ScheduleEditError.ambiguous,
          'The stored placement cannot be verified without changing history.',
          occurrenceId: id,
        );
      }
      await _requireExecutionOwner(owner, current);
      final now = access.clock();
      _editTime(
        civilToday,
        floating: item.placement.shape == ScheduleShape.date,
        sample: now,
      );
      if (!item.isMissedAt(now) && (skipped || !retained)) {
        throw ScheduleEditFailure(
          ScheduleEditError.protected,
          'This command requires a missed occurrence or a retained skip.',
          occurrenceId: id,
        );
      }
      final version = before.version + 1;
      if (skipped) {
        await _writeOverride(owner, item, version, null, null);
      } else {
        final removed = await _sql.write(
          'DELETE FROM schedule_exceptions WHERE owner_id=? AND schedule_id=? '
          'AND nominal_key=? AND kind=\'skip\' AND version=?',
          [owner, schedule.id, item.nominalKey, before.version],
          {'schedule_exceptions'},
        );
        if (removed != 1) {
          throw ScheduleEditFailure(
            ScheduleEditError.stale,
            'The skip changed. Reload before restoring.',
            occurrenceId: id,
          );
        }
      }
      // Keep original identity, source revision and every placement column.
      // On restoration, the tombstone advances beyond the removed skip token.
      final updated = await _sql.write(
        skipped
            ? 'UPDATE scheduled_occurrences SET retained=1 WHERE owner_id=? AND id=?'
            : 'UPDATE scheduled_occurrences SET retained=1, restored_exception_version=? '
                  'WHERE owner_id=? AND id=?',
        [if (!skipped) version, owner, id],
        {'scheduled_occurrences'},
      );
      if (updated != 1) {
        throw ScheduleEditFailure(
          ScheduleEditError.stale,
          'The occurrence changed. Reload its details.',
          occurrenceId: id,
        );
      }
      final saved = _editState(schedule, await _loadOccurrence(owner, id));
      await _requireExecutionOwner(owner, current);
      return saved;
    });
  });

  /// Observes the existing half-open timed start-window contract.
  @override
  Stream<List<ScheduleOccurrence>> watchAgenda(
    DateTime from,
    DateTime until, {
    String? projectId,
    String? categoryId,
    String? tagId,
  }) => _watch(
    from,
    until,
    projectId: projectId,
    categoryId: categoryId,
    tagId: tagId,
  );

  /// Observes civil/instant membership with optional exact target scope.
  @override
  Stream<List<ScheduleOccurrence>> watchPlacements(
    DateTime from,
    DateTime until, {
    required int civilFrom,
    required int civilUntil,
    WorkTarget? target,
    String? projectId,
    String? categoryId,
    String? tagId,
  }) => _watch(
    from,
    until,
    civilFrom: civilFrom,
    civilUntil: civilUntil,
    target: target,
    projectId: projectId,
    categoryId: categoryId,
    tagId: tagId,
  );

  /// Filters only effective placements so moved slots enter/leave naturally.
  /// Registered Drift dependencies invalidate the stream only after commit.
  Stream<List<ScheduleOccurrence>> _watch(
    DateTime from,
    DateTime until, {
    int? civilFrom,
    int? civilUntil,
    WorkTarget? target,
    String? projectId,
    String? categoryId,
    String? tagId,
  }) {
    if (!until.isAfter(from) ||
        (civilFrom != null && civilUntil! <= civilFrom)) {
      return Stream.error(
        ArgumentError('Agenda boundaries must be increasing.'),
      );
    }
    final start = from.millisecondsSinceEpoch;
    final end = until.millisecondsSinceEpoch;
    final window = civilFrom == null
        ? 'o.start_ms>=? AND o.start_ms<?'
        : _effectiveWindow;
    return _sql
        .select(
          '''$_occurrences JOIN schedules s ON s.id=o.schedule_id AND s.owner_id=o.owner_id
        LEFT JOIN subtasks sub ON sub.id=s.subtask_id AND sub.owner_id=s.owner_id
        JOIN tasks t ON t.id=coalesce(s.task_id,sub.task_id) AND t.owner_id=s.owner_id
        WHERE o.owner_id=? AND o.retired=0 AND e.kind IS NOT 'skip' AND ($window)
        AND (o.status='completed' OR activity OR (${WorkRecordAccess.visibleScheduleHistory('o')}))
        ${target == null ? '' : 'AND s.task_id IS ? AND s.subtask_id IS ?'}
        AND (? IS NULL OR t.project_id=?) AND (? IS NULL OR t.category_id=?)
        AND (? IS NULL OR EXISTS(SELECT 1 FROM task_tags tt
          WHERE tt.task_id=t.id AND tt.owner_id=t.owner_id AND tt.tag_id=?))
        ORDER BY o.start_ms,o.civil_day,o.id''',
          [
            access.owner,
            if (civilFrom == null) ...[
              start,
              end,
            ] else ...[
              civilFrom,
              civilUntil,
              end,
              start,
              start,
            ],
            if (target != null) ...access.columns(target),
            projectId,
            projectId,
            categoryId,
            categoryId,
            tagId,
            tagId,
          ],
          {
            'scheduled_occurrences',
            'time_sessions',
            'goal_progress',
            'schedule_lifecycle_cutoffs',
            'schedule_revisions',
            'schedule_exceptions',
            'schedules',
            'subtasks',
            'tasks',
            'task_tags',
          },
        )
        .watch()
        .map((rows) => rows.map(_occurrence).toList());
  }

  /// Watches committed skip exceptions with current schedule metadata in one
  /// statement. No recurrence engine, materialization, or write is involved.
  @override
  Stream<SkippedOccurrencePage> watchSkippedPlacements({
    required String ownerId,
    required MaterializationWindow window,
    String? afterId,
    int limit = SkippedOccurrencePage.maxPageSize,
    String? projectId,
    String? categoryId,
    String? tagId,
  }) {
    if (limit < 1 ||
        limit > SkippedOccurrencePage.maxPageSize ||
        window.civilUntil != window.civilFrom + 1 ||
        (afterId != null && afterId.isEmpty)) {
      return Stream.error(ArgumentError('Invalid skipped occurrence page.'));
    }
    if (ownerId.isEmpty || ownerId != access.identity.userId) {
      return Stream.error(StateError('Profile changed.'));
    }
    // Current-rule columns are namespaced because the occurrence and current
    // revision have different IDs, shapes, calendar and timing fields.
    const definitionColumns = '''
      d.id AS definition_id, d.owner_id AS definition_owner_id,
      d.task_id AS definition_task_id, d.subtask_id AS definition_subtask_id,
      d.revision AS definition_revision, d.calendar_code AS definition_calendar_code,
      d.anchor_date AS definition_anchor_date, d.frequency_code AS definition_frequency_code,
      d.shape AS definition_shape, d.minute_of_day AS definition_minute_of_day,
      d.timezone_mode AS definition_timezone_mode, d.timezone_id AS definition_timezone_id,
      d.end_minute AS definition_end_minute, d.end_day_offset AS definition_end_day_offset,
      d.inclusive_end_date AS definition_inclusive_end_date, d.interval_unit AS definition_interval_unit,
      d.weekdays_mask AS definition_weekdays_mask, d.occurrence_limit AS definition_occurrence_limit,
      d.interval_count AS definition_interval_count, d.invalid_date_policy AS definition_invalid_date_policy''';
    return _sql
        .select(
          '''SELECT o.*, $definitionColumns, coalesce(sub.title,t.title) AS target_title
      FROM ($_occurrences) o
      JOIN ($_definitions) d ON d.id=o.schedule_id AND d.owner_id=o.owner_id
        AND d.revision=d.current_revision
      LEFT JOIN subtasks sub ON sub.id=d.subtask_id AND sub.owner_id=d.owner_id
      JOIN tasks t ON t.id=coalesce(d.task_id,sub.task_id) AND t.owner_id=d.owner_id
      WHERE o.owner_id=? AND o.retired=0 AND o.exception_kind='skip'
        AND o.original_slot IS NOT NULL AND d.shape!='legacy'
        AND ($_effectiveWindow)
        AND (? IS NULL OR o.id COLLATE BINARY>?)
        AND (? IS NULL OR t.project_id=?) AND (? IS NULL OR t.category_id=?)
        AND (? IS NULL OR EXISTS(SELECT 1 FROM task_tags tt
          WHERE tt.task_id=t.id AND tt.owner_id=t.owner_id AND tt.tag_id=?))
      ORDER BY o.id COLLATE BINARY LIMIT ?''',
          [
            ownerId,
            window.civilFrom,
            window.civilUntil,
            window.until.millisecondsSinceEpoch,
            window.from.millisecondsSinceEpoch,
            window.from.millisecondsSinceEpoch,
            afterId,
            afterId,
            projectId,
            projectId,
            categoryId,
            categoryId,
            tagId,
            tagId,
            limit + 1,
          ],
          {
            'scheduled_occurrences',
            'schedule_exceptions',
            'schedules',
            'schedule_revisions',
            'tasks',
            'subtasks',
            'task_tags',
            'time_sessions',
            'goal_progress',
          },
        )
        .watch()
        .map((rows) {
          // Do not publish a result for a profile that was deselected while SQL
          // was running. The route independently revokes on identity events.
          if (access.identity.userId != ownerId) {
            throw StateError('Profile changed.');
          }
          final entries = <SkippedOccurrenceEntry>[];
          for (final row in rows.take(limit)) {
            final definitionRow = QueryRow({
              for (final field in row.data.entries)
                if (field.key.startsWith('definition_'))
                  field.key.substring('definition_'.length): field.value,
            }, _sql.database);
            entries.add((
              occurrence: _occurrence(row),
              schedule: _definition(definitionRow),
              title: row.read<String>('target_title'),
            ));
          }
          return SkippedOccurrencePage(
            entries,
            nextAfterId: rows.length > limit
                ? entries.last.occurrence.id
                : null,
          );
        });
  }

  /// Shared effective membership predicate. Bind civil start/end, instant end,
  /// then instant start twice. The equality case preserves legacy points.
  static const _effectiveWindow =
      '''(o.shape='date' AND o.civil_day>=? AND o.civil_day<?)
    OR (o.shape!='date' AND o.start_ms<? AND
      (((o.end_ms IS NULL OR o.end_ms=o.start_ms) AND o.start_ms>=?) OR o.end_ms>?))''';
}
