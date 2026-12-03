import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/utils/typedef.dart';

import '../../domain/entities/work_target.dart';
import '../../domain/entities/schedule/materialization_window.dart';
import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/repositories/schedule_repository.dart';
import '../../domain/services/recurrence_engine.dart';
import '../../domain/services/schedule_temporal_resolver.dart';
import '../../domain/services/schedule_timezone.dart';
import '../timezone/iana_schedule_timezones.dart';
import 'work_record_access.dart';

part 'drift_occurrence_materialization.dart';

/// Drift adapter for owned schedule commands and committed queries. Recurrence
/// expansion and zone resolution do not run inside its transactions.
class DriftScheduleRepository implements ScheduleRepository {
  /// Injects [access] for SQLite, ownership and the clock. [timezones] defaults
  /// to bundled offline rules. Without `deviceZone`, fixed/floating requests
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
      ownerId: row.read<String>('owner_id'),
      target: access.target(row),
      revision: row.read<int>('revision'),
      rule: rule,
    );
  }

  /// Immutable revision data plus the schedule's stable target.
  static const _definitions = '''
    SELECT s.id,s.task_id,s.subtask_id,s.current_revision,r.*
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
      throw StateError('Schedule not found for this profile and target.');
    }
    if (current && row.read<int>('current_revision') != observed.revision) {
      throw StateError('Schedule changed. Reload before editing.');
    }
    return _definition(row);
  }

  /// Inserts an immutable revision; callers own the schedule edit transaction.
  Future<void> _insertRevision(ScheduleDefinition definition) async {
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
        access.now,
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
                '''SELECT d.*,g.origin_revision,g.replaces_revision,g.lower_slot,g.upper_slot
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
            ),
          )
          .toList();

  /// Creates the stable schedule, first rule and unbounded segment together.
  @override
  EResultFuture<ScheduleDefinition> create({
    required String id,
    required WorkTarget target,
    required RecurrenceRule rule,
  }) => _sql.attempt(() async {
    final owner = access.owner;
    return _sql.transaction(() async {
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
      return definition;
    });
  });

  /// Replaces editable segments; unsafe historical correspondence is rejected.
  @override
  EResultFuture<ScheduleDefinition> revise(
    ScheduleDefinition schedule,
    RecurrenceRule rule, {
    int? civilToday,
  }) => _revise(schedule, rule, civilToday: civilToday);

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

  /// Revises effective segments and retires only editable projections. A new
  /// grammar can replace a suffix only if none of its retained identities would
  /// need unproved mapping. Matched historical rows keep their source revision.
  EResultFuture<ScheduleDefinition> _revise(
    ScheduleDefinition schedule,
    RecurrenceRule rule, {
    String? occurrenceId,
    int? civilToday,
  }) => _sql.attempt(() async {
    final owner = access.owner;
    return _sql.transaction(() async {
      final current = await _checked(owner, schedule, current: true);
      final segments = await _segments(owner, current.id);
      if (segments.isEmpty) {
        throw StateError('Legacy schedule requires reconciliation.');
      }
      final cutRow = occurrenceId == null
          ? null
          : await _loadOccurrence(owner, occurrenceId);
      final cut = cutRow == null ? null : _occurrence(cutRow);
      if (cut != null &&
          (cut.scheduleId != current.id ||
              cut.original == null ||
              cutRow!.read<int>('retired') != 0)) {
        throw StateError(
          'Split occurrence is not an effective slot of this schedule.',
        );
      }
      final original = cut?.original;
      final pivotIndex = original == null
          ? 0
          : segments.indexWhere((segment) => segment.contains(original));
      if (pivotIndex < 0) {
        throw StateError('Split occurrence is no longer effective.');
      }
      final pivot = segments[pivotIndex];
      final sameSequence = pivot.definition.rule.hasSameSequence(rule);
      if (!sameSequence && original != null) {
        final cutDay = original.date.dayNumber(original.calendar, clamp: true);
        final newDay = rule.anchor.dayNumber(rule.calendar);
        if (newDay < cutDay ||
            (newDay == cutDay &&
                (rule.time.minuteOfDay ?? -1) < (original.minuteOfDay ?? -1))) {
          throw StateError(
            'The replacement anchor precedes the original split slot.',
          );
        }
      }

      // Includes hidden skips; never rematch by UTC or moved destination.
      final rows = await _sql.select(
        '$_occurrences WHERE o.owner_id=? AND o.schedule_id=? AND o.retired=0',
        [owner, current.id],
      ).get();
      final now = access.now;
      final editable = <String>[];
      final retained = <String>[];
      final unchanged = <String>[];
      for (final row in rows) {
        final item = _occurrence(row);
        final slot = item.original;
        if (slot == null) {
          throw StateError('Unknown original slot: ${item.id}.');
        }
        final index = segments.indexWhere((segment) => segment.contains(slot));
        if (index < 0) {
          throw StateError('Cannot locate original occurrence ${item.id}.');
        }
        if (index < pivotIndex ||
            (index == pivotIndex &&
                original != null &&
                slot.coordinate.compareTo(original.coordinate) < 0)) {
          continue;
        }
        final matched =
            sameSequence &&
            slot.originRevision == pivot.originRevision &&
            rule.admitsKnownSlot(slot.date, segments[index].definition.rule);
        final exception = row.readNullable<String>('exception_kind') != null;
        final history =
            _isProtected(row) ||
            (!exception && _elapsed(item, now, civilToday));
        if (history || exception) {
          if (!matched) {
            throw StateError(
              'Cannot preserve occurrence ${item.id} across this edit. Choose a later split.',
            );
          }
          if (history) retained.add(item.id);
        } else if (matched &&
            segments[index].definition.rule.time == rule.time) {
          unchanged.add(item.id);
        } else {
          editable.add(item.id);
        }
      }

      final next = ScheduleDefinition(
        id: current.id,
        ownerId: owner,
        target: current.target,
        revision: current.revision + 1,
        rule: rule,
      );
      // Pointer CAS, revision, effective intervals and projection visibility
      // share a single transaction. Earlier prefixes and inactive lineage stay.
      final updated = await _sql.write(
        'UPDATE schedules SET current_revision=? WHERE id=? AND owner_id=? AND current_revision=?',
        [next.revision, current.id, owner, current.revision],
        {'schedules'},
      );
      if (updated != 1) {
        throw StateError('Schedule changed. Reload before editing.');
      }
      await _insertRevision(next);
      for (final segment in segments.skip(pivotIndex)) {
        final revision = segment.definition.revision;
        if (revision == pivot.definition.revision &&
            original != null &&
            original.coordinate != pivot.lowerSlot) {
          await _sql.write(
            'UPDATE schedule_segments SET upper_slot=? WHERE schedule_id=? AND revision=? AND owner_id=?',
            [original.coordinate, current.id, revision, owner],
            {'schedule_segments'},
          );
        } else {
          await _sql.write(
            'UPDATE schedule_segments SET active=0 WHERE schedule_id=? AND revision=? AND owner_id=?',
            [current.id, revision, owner],
            {'schedule_segments'},
          );
        }
      }
      await _insertSegment(
        ScheduleSegment(
          definition: next,
          originRevision: sameSequence ? pivot.originRevision : next.revision,
          replacesRevision: pivot.definition.revision,
          lowerSlot: sameSequence
              ? (original?.coordinate ?? pivot.lowerSlot)
              : null,
        ),
      );
      // Retained exclusions are explicit even for elapsed slots that don't
      // have a time/goal link. Later projector retries cannot rewrite them.
      for (final id in retained) {
        await _sql.write(
          'UPDATE scheduled_occurrences SET retained=1 WHERE id=? AND owner_id=?',
          [id, owner],
          {'scheduled_occurrences'},
        );
      }
      for (final id in unchanged) {
        await _sql.write(
          'UPDATE scheduled_occurrences SET schedule_revision=? WHERE id=? AND owner_id=?',
          [next.revision, id, owner],
          {'scheduled_occurrences'},
        );
      }
      for (final id in editable) {
        await _sql.write(
          'UPDATE scheduled_occurrences SET retired=1 WHERE id=? AND owner_id=?',
          [id, owner],
          {'scheduled_occurrences'},
        );
      }
      return next;
    });
  });

  /// Determines elapsed placement without converting a floating day to midnight.
  bool _elapsed(ScheduleOccurrence occurrence, int now, int? civilToday) {
    final placement = occurrence.placement;
    if (placement.shape == ScheduleShape.date) {
      if (civilToday == null) {
        throw ArgumentError(
          'A civil edit date is required for floating occurrences.',
        );
      }
      return placement.civilDay! < civilToday;
    }
    return (placement.endsAt ?? placement.startsAt!).millisecondsSinceEpoch <
        now;
  }

  /// Current revision query. The UI replaces subscriptions on profile change.
  Selectable<QueryRow> _targetDefinitions(WorkTarget target) => _sql.select(
    '''$_definitions WHERE s.owner_id=? AND s.task_id IS ? AND s.subtask_id IS ?
      AND r.revision=s.current_revision ORDER BY s.id''',
    [access.owner, ...access.columns(target)],
    {'schedules', 'schedule_revisions'},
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

  /// Loads a scoped occurrence, including hidden or retained identities.
  Future<QueryRow> _loadOccurrence(String owner, String id) async {
    final row = await _sql.select(
      '$_occurrences WHERE o.owner_id=? AND o.id=?',
      [owner, id],
    ).getSingleOrNull();
    if (row == null) throw StateError('Occurrence not found for this profile.');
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
  @override
  EResultFuture<ScheduleOccurrence> saveOccurrence(
    ScheduleOccurrence occurrence,
  ) => _sql.attempt(() async {
    final owner = access.owner;
    return _sql.transaction(() async {
      final original = occurrence.original;
      if (original == null ||
          occurrence.state != ScheduledOccurrenceState.planned) {
        throw StateError('Only structured, planned slots may be projected.');
      }
      final segments = await _segments(owner, occurrence.scheduleId);
      final index = segments.indexWhere(
        (segment) => segment.contains(original),
      );
      if (index < 0 ||
          segments[index].definition.revision != occurrence.scheduleRevision) {
        throw StateError('The occurrence revision is no longer effective.');
      }
      final rule = segments[index].definition.rule;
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
      final retired = row.read<int>('retired') != 0;
      if (!retired &&
          existing.placement == occurrence.placement &&
          (existing.scheduleRevision == occurrence.scheduleRevision ||
              _isProtected(row))) {
        return existing;
      }
      if (_isProtected(row) || (!retired && existing.id != occurrence.id)) {
        throw StateError('Occurrence history or identity cannot be rewritten.');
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

  /// Reads one override by original key, if stored.
  Future<ScheduleException?> _exception(
    String owner,
    ScheduleOccurrence item,
  ) async {
    final row = await _sql.select(
      'SELECT * FROM schedule_exceptions WHERE owner_id=? AND schedule_id=? AND nominal_key=?',
      [owner, item.scheduleId, item.nominalKey],
    ).getSingleOrNull();
    if (row == null) return null;
    final date = row.readNullable<String>('replacement_date');
    return ScheduleException(
      nominalKey: item.nominalKey,
      version: row.read<int>('version'),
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
        final owner = access.owner;
        return _exception(
          owner,
          _occurrence(await _loadOccurrence(owner, occurrenceId)),
        );
      });

  /// Updates one override and the observable placement in the same transaction.
  @override
  EResultFuture<ScheduleException> overrideOccurrence(
    ScheduleDefinition schedule,
    String occurrenceId, {
    required int? expectedVersion,
    ScheduleDestination? destination,
    SchedulePlacement? placement,
  }) => _sql.attempt(() async {
    final owner = access.owner;
    return _sql.transaction(() async {
      final current = await _checked(owner, schedule, current: true);
      final row = await _loadOccurrence(owner, occurrenceId);
      final item = _occurrence(row);
      if (item.scheduleId != current.id ||
          item.original == null ||
          row.read<int>('retired') != 0 ||
          _isProtected(row)) {
        throw StateError('This occurrence cannot be moved or skipped.');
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
      final existing = await _exception(owner, item);
      if (existing?.version != expectedVersion) {
        throw StateError('Occurrence override changed. Reload before editing.');
      }
      final version = (expectedVersion ?? 0) + 1;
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
      return ScheduleException(
        nominalKey: item.nominalKey,
        version: version,
        destination: destination,
      );
    });
  });

  /// Completes only a visible planned slot. No related workflow is triggered.
  @override
  EResultFuture<void> completeOccurrence(String occurrenceId) =>
      _sql.attempt(() async {
        if (await _sql.write(
              '''UPDATE scheduled_occurrences AS o SET status='completed'
        WHERE id=? AND owner_id=? AND status='planned' AND retired=0
        AND NOT EXISTS(SELECT 1 FROM schedule_exceptions e WHERE e.schedule_id=o.schedule_id
          AND e.nominal_key=o.nominal_key AND e.owner_id=o.owner_id AND e.kind='skip')''',
              [occurrenceId, access.owner],
              {'scheduled_occurrences'},
            ) !=
            1) {
          throw StateError('Planned occurrence not found.');
        }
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

  /// Shared effective membership predicate. Bind civil start/end, instant end,
  /// then instant start twice. The equality case preserves legacy points.
  static const _effectiveWindow =
      '''(o.shape='date' AND o.civil_day>=? AND o.civil_day<?)
    OR (o.shape!='date' AND o.start_ms<? AND
      (((o.end_ms IS NULL OR o.end_ms=o.start_ms) AND o.start_ms>=?) OR o.end_ms>?))''';
}
