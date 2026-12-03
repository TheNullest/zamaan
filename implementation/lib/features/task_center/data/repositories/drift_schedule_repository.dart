// Stores rule revisions and projected occurrences. Does not expand recurrence or schedule OS
// reminders. Completed occurrence identity/history is protected.
//
import 'package:drift/drift.dart';
import 'package:zamaan/core/utils/typedef.dart';

import '../../domain/entities/work_target.dart';
import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import '../../domain/repositories/schedule_repository.dart';
import 'work_record_access.dart';

/// Stores rule revisions and projected occurrences. Does not expand recurrence or
/// schedule OS reminders. Completed occurrence identity/history is protected.
class DriftScheduleRepository implements ScheduleRepository {
  /// Creates DriftScheduleRepository from its explicit dependencies and values.
  ///
  /// [access]: Injected ownership checks, clock and SQL mechanics.
  DriftScheduleRepository(this.access);

  /// Injected ownership checks, clock and SQL mechanics.
  final WorkRecordAccess access;

  /// Maps a stored rule revision into recurrence intent without generating occurrences.
  ScheduleDefinition _definition(QueryRow row) {
    final date = row
        .read<String>('anchor_date')
        .split('-')
        .map(int.parse)
        .toList();
    final mask = row.read<int>('weekdays_mask');
    return ScheduleDefinition(
      id: row.read<String>('id'),
      ownerId: row.read<String>('owner_id'),
      target: access.target(row),
      revision: row.read<int>('revision'),
      rule: RecurrenceRule(
        calendar: ScheduleCalendar.values.byName(
          row.read<String>('calendar_code'),
        ),
        frequency: RecurrenceFrequency.values.byName(
          row.read<String>('frequency_code'),
        ),
        interval: row.read<int>('interval_count'),
        intervalUnit: row.readNullable<String>('interval_unit') == null
            ? null
            : RecurrenceStepUnit.values.byName(
                row.read<String>('interval_unit'),
              ),
        anchor: CivilDate(date[0], date[1], date[2]),
        minuteOfDay: row.read<int>('minute_of_day'),
        zoneMode: ScheduleZoneMode.values.byName(
          row.read<String>('timezone_mode'),
        ),
        timezoneId: row.readNullable<String>('timezone_id'),
        invalidDatePolicy: InvalidDatePolicy.values.byName(
          row.read<String>('invalid_date_policy'),
        ),
        occurrenceLimit: row.readNullable<int>('occurrence_limit'),
        weekdays: {
          for (var d = 1; d <= 7; d++)
            if (mask & (1 << (d - 1)) != 0) d,
        },
      ),
    );
  }

  /// Loads exactly the supplied owned schedule revision for validation/history; storage does
  /// not regenerate occurrences.
  Future<ScheduleDefinition> _get(String id, int revision) async => _definition(
    await access.sql.select(
      'SELECT s.*,r.* FROM schedules s JOIN schedule_revisions r ON r.schedule_id=s.id WHERE s.id=? AND s.owner_id=? AND r.revision=?',
      [id, access.owner, revision],
    ).getSingle(),
  );

  /// Appends an immutable target/rule revision in the owning pointer-update transaction.
  Future<void> _revision(String id, int revision, RecurrenceRule r) async {
    final date =
        '${r.anchor.year.toString().padLeft(4, '0')}-${r.anchor.month.toString().padLeft(2, '0')}-${r.anchor.day.toString().padLeft(2, '0')}';
    await access.sql.write(
      '''INSERT INTO schedule_revisions(schedule_id,owner_id,revision,calendar_code,frequency_code,interval_count,interval_unit,anchor_date,minute_of_day,weekdays_mask,timezone_mode,timezone_id,invalid_date_policy,occurrence_limit,created_at_ms)
      VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)''',
      [
        id,
        access.owner,
        revision,
        r.calendar.name,
        r.frequency.name,
        r.interval,
        r.intervalUnit?.name,
        date,
        r.minuteOfDay,
        r.weekdays.fold<int>(0, (mask, d) => mask | (1 << (d - 1))),
        r.zoneMode.name,
        r.timezoneId,
        r.invalidDatePolicy.name,
        r.occurrenceLimit,
        access.now,
      ],
      {'schedule_revisions'},
    );
  }

  /// Persists a new owned record and returns its identity/payload after success;
  /// validation/constraint failures remain explicit results.
  @override
  EResultFuture<ScheduleDefinition> create({
    required String id,
    required WorkTarget target,
    required RecurrenceRule rule,
  }) => access.sql.attempt(
    () => access.sql.transaction(() async {
      await access.validateTarget(target);
      await access.sql.write(
        'INSERT INTO schedules(id,owner_id,task_id,subtask_id,current_revision) VALUES (?,?,?,?,1)',
        [id, access.owner, ...access.columns(target)],
        {'schedules'},
      );
      await _revision(id, 1, rule);
      return _get(id, 1);
    }),
  );

  /// Appends a revision and advances its current pointer only when the supplied revision
  /// is current. Earlier targets/history remain.
  @override
  EResultFuture<ScheduleDefinition> revise(
    ScheduleDefinition schedule,
    RecurrenceRule rule,
  ) => access.sql.attempt(
    () => access.sql.transaction(() async {
      if (schedule.ownerId != access.owner) {
        throw StateError('Schedule belongs to another profile.');
      }
      if (await access.sql.write(
            'UPDATE schedules SET current_revision=current_revision+1 WHERE id=? AND owner_id=? AND current_revision=?',
            [schedule.id, access.owner, schedule.revision],
            {'schedules'},
          ) !=
          1) {
        throw StateError('Schedule changed. Reload before editing.');
      }
      await _revision(schedule.id, schedule.revision + 1, rule);
      return _get(schedule.id, schedule.revision + 1);
    }),
  );

  /// Reads current definitions for exactly one owned task/subtask.
  @override
  EResultFuture<List<ScheduleDefinition>> forTarget(WorkTarget target) =>
      access.sql.attempt(() async {
        return (await access.sql.select(
          'SELECT s.*,r.* FROM schedules s JOIN schedule_revisions r ON r.schedule_id=s.id AND r.revision=s.current_revision WHERE s.owner_id=? AND s.task_id IS ? AND s.subtask_id IS ? ORDER BY s.id',
          [access.owner, ...access.columns(target)],
        ).get()).map(_definition).toList();
      });

  /// Maps a stored occurrence identity/projection into a pure value.
  ScheduleOccurrence _occurrence(QueryRow r) => ScheduleOccurrence(
    id: r.read<String>('id'),
    scheduleId: r.read<String>('schedule_id'),
    scheduleRevision: r.read<int>('schedule_revision'),
    nominalKey: r.read<String>('nominal_key'),
    startsAt: access.instant(r.read<int>('start_ms')),
    endsAt: r.readNullable<int>('end_ms') == null
        ? null
        : access.instant(r.read<int>('end_ms')),
    resolvedTimezone: r.read<String>('resolved_timezone'),
    state: ScheduledOccurrenceState.values.byName(r.read<String>('status')),
  );

  /// Stores a validated projection, protecting completed occurrence
  /// identity/dates/revision. Does not expand recurrence.
  @override
  EResultFuture<void> saveOccurrence(ScheduleOccurrence o) =>
      access.sql.attempt(
        () => access.sql.transaction(() async {
          final existing = await access.sql.select(
            'SELECT * FROM scheduled_occurrences WHERE id=? AND owner_id=?',
            [o.id, access.owner],
          ).getSingleOrNull();
          if (existing != null &&
              (existing.read<String>('status') == 'completed' ||
                  existing.read<String>('schedule_id') != o.scheduleId ||
                  existing.read<String>('nominal_key') != o.nominalKey)) {
            throw StateError(
              'Occurrence history and identity cannot be rewritten.',
            );
          }
          if (existing == null) {
            await access.sql.write(
              'INSERT INTO scheduled_occurrences VALUES (?,?,?,?,?,?,?,?,?)',
              [
                o.id,
                access.owner,
                o.scheduleId,
                o.scheduleRevision,
                o.nominalKey,
                o.startsAt.millisecondsSinceEpoch,
                o.endsAt?.millisecondsSinceEpoch,
                o.resolvedTimezone,
                o.state.name,
              ],
              {'scheduled_occurrences'},
            );
          } else {
            await access.sql.write(
              'UPDATE scheduled_occurrences SET schedule_revision=?,start_ms=?,end_ms=?,resolved_timezone=?,status=? WHERE id=? AND owner_id=?',
              [
                o.scheduleRevision,
                o.startsAt.millisecondsSinceEpoch,
                o.endsAt?.millisecondsSinceEpoch,
                o.resolvedTimezone,
                o.state.name,
                o.id,
                access.owner,
              ],
              {'scheduled_occurrences'},
            );
          }
        }),
      );

  /// Marks an owned occurrence complete without rewriting its projection/history.
  @override
  EResultFuture<void> completeOccurrence(String id) =>
      access.sql.attempt(() async {
        if (await access.sql.write(
              "UPDATE scheduled_occurrences SET status='completed' WHERE id=? AND owner_id=? AND status='planned'",
              [id, access.owner],
              {'scheduled_occurrences'},
            ) !=
            1) {
          throw StateError('Planned occurrence not found.');
        }
      });

  /// Observes a half-open occurrence window and organization filters; subtask context
  /// joins through its parent.
  @override
  Stream<List<ScheduleOccurrence>> watchAgenda(
    DateTime from,
    DateTime until, {
    String? projectId,
    String? categoryId,
    String? tagId,
  }) {
    if (!until.isAfter(from)) {
      return Stream.error(ArgumentError('Agenda end must be after its start.'));
    }
    return access.sql
        .select(
          '''SELECT o.* FROM scheduled_occurrences o JOIN schedules s ON s.id=o.schedule_id
      LEFT JOIN subtasks sub ON sub.id=s.subtask_id JOIN tasks t ON t.id=coalesce(s.task_id,sub.task_id)
      WHERE o.owner_id=? AND o.start_ms>=? AND o.start_ms<? AND (? IS NULL OR t.project_id=?) AND (? IS NULL OR t.category_id=?)
      AND (? IS NULL OR EXISTS(SELECT 1 FROM task_tags tt WHERE tt.task_id=t.id AND tt.tag_id=?)) ORDER BY o.start_ms,o.id''',
          [
            access.owner,
            from.millisecondsSinceEpoch,
            until.millisecondsSinceEpoch,
            projectId,
            projectId,
            categoryId,
            categoryId,
            tagId,
            tagId,
          ],
          {
            'scheduled_occurrences',
            'schedules',
            'subtasks',
            'tasks',
            'task_tags',
          },
        )
        .watch()
        .map((rows) => rows.map(_occurrence).toList());
  }
}
