import 'dart:collection';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:zamaan/core/utils/typedef.dart';

import '../../task_center/data/repositories/drift_schedule_repository.dart';
import '../../task_center/data/repositories/work_record_access.dart';
import '../../task_center/domain/entities/schedule/materialization_window.dart';
import '../../task_center/domain/entities/schedule/recurrence_rule.dart';
import '../../task_center/domain/entities/schedule/schedule_definition.dart';
import '../../task_center/domain/entities/schedule/schedule_edit.dart';
import '../../task_center/domain/entities/work_target.dart';
import '../../task_center/domain/services/schedule_temporal_resolver.dart';
import '../application/reminder_contracts.dart';
import '../domain/reminder_intent.dart';
import '../domain/reminder_plan.dart';
import 'reminder_settings_sql.dart';

/// Owns portable settings and device journal operations on the application
/// connection. Uses [DriftScheduleRepository] as the sole projection authority.
final class DriftReminderRepository
    implements ReminderManagement, ReminderReconciliationStore {
  /// Injects shared [access], authoritative [schedules] and offline [resolver].
  DriftReminderRepository(this.access, this.schedules, this.resolver)
    : _settings = ReminderSettingsSql(access.sql);

  /// Active local identity, database and clock.
  final WorkRecordAccess access;

  /// Authority for current definitions and committed projections.
  final DriftScheduleRepository schedules;

  /// Shared temporal conversion for explicitly zoned civil reminder minutes.
  final ScheduleTemporalResolver resolver;

  /// Canonical encoding and shared schedule-write validation.
  final ReminderSettingsSql _settings;

  /// Bounded count of participating schedules and distinct offset windows per
  /// refresh. Excess work fails visibly without installing a partial priority set.
  static const _workLimit = 128;

  /// Bound on previously committed input rows read for a single window.
  static const _rowLimit = 4096;

  /// Caps total candidate inspection even across many distinct offset windows.
  static const _passRowLimit = 8192;

  /// Result when the pass cannot establish a global priority set.
  static const ReminderPlan _workExceeded = (
    desired: <DesiredReminder>[],
    outside: 0,
    failures: 1,
    budgetLimited: true,
  );

  /// Profile whose unsuccessful window refreshes are tracked by this worker.
  String? _refreshOwner;

  /// Failed schedule/offset windows, bounded by the current discovery budget.
  /// A placement event cannot make a failed timezone refresh authoritative.
  final _unrefreshed = <(String, int)>{};

  /// Tables that can affect reminder intent without being projection outputs.
  static const _inputs = {
    'schedules',
    'schedule_segments',
    'schedule_revisions',
    'schedule_exceptions',
    'reminder_schedule_settings',
    'schedule_lifecycle_cutoffs',
    'tasks',
    'subtasks',
    'reminder_occurrence_settings',
  };

  /// Delivers table updates after commit. Projection-only changes never
  /// schedule another round of materialization and journal changes are ignored.
  @override
  Stream<bool> get changes => access.sql.database
      .tableUpdates()
      .where(
        (events) => events.any(
          (event) =>
              _inputs.contains(event.table) ||
              event.table == 'scheduled_occurrences',
        ),
      )
      .map((events) => events.any((event) => _inputs.contains(event.table)));

  /// Verifies the observed profile, revision and target, and returns persisted
  /// shape for validation. A caller's draft rule carries no write authority.
  Future<({String owner, ScheduleShape shape})> _checkSchedule(
    ScheduleDefinition observed,
  ) async {
    final owner = access.owner;
    final row = await access.sql
        .select(
          '''SELECT s.task_id,s.subtask_id,r.shape FROM schedules s JOIN schedule_revisions r
      ON r.schedule_id=s.id AND r.owner_id=s.owner_id AND r.revision=s.current_revision
      WHERE s.owner_id=? AND s.id=? AND s.current_revision=?''',
          [owner, observed.id, observed.revision],
        )
        .getSingleOrNull();
    if (owner != observed.ownerId ||
        row == null ||
        access.target(row) != observed.target) {
      throw StateError('The reminder schedule is stale or unavailable.');
    }
    await _checkOwner(owner);
    return (
      owner: owner,
      shape: ScheduleShape.values.byName(row.read<String>('shape')),
    );
  }

  /// Checks the persisted selection as well as the profile cache before writes.
  Future<void> _checkOwner(String owner) async {
    final selected = await access.sql
        .select(
          'SELECT profile_id FROM local_profile_selection WHERE singleton_id=1',
        )
        .getSingleOrNull();
    if (access.identity.userId != owner ||
        selected?.read<String>('profile_id') != owner) {
      throw StateError('The active local profile changed.');
    }
  }

  /// Reads defaults for a current saved schedule in one owned snapshot.
  @override
  EResultFuture<List<ReminderDefinition>> defaults(
    ScheduleDefinition schedule,
  ) => access.sql.attempt(
    () => access.sql.transaction(() async {
      final (:owner, shape: _) = await _checkSchedule(schedule);
      return ReminderSettingsSql.decode(
        await _settings.defaults(owner, schedule.id),
      );
    }),
  );

  /// Coordinates strict reminder compare-and-swap with the schedule write.
  /// The schedule repository keeps temporal preflight outside the transaction.
  @override
  EResultFuture<ScheduleDefinition> saveSchedule({
    required String owner,
    required String id,
    required WorkTarget target,
    required ScheduleDefinition? original,
    required RecurrenceRule rule,
    required int civilToday,
    required List<ReminderDefinition>? definitions,
    required List<ReminderDefinition> expected,
  }) async {
    /// Validates and writes an explicit replacement in the schedule transaction.
    Future<void> write(ScheduleDefinition saved) async {
      await _checkOwner(owner);
      if (definitions != null) {
        final result = await replaceDefaults(
          saved,
          definitions,
          expected: expected,
        );
        // A Left here must escape the outer schedule transaction as well.
        result.fold((failure) => throw failure, (_) {});
      }
    }

    if (owner.isEmpty || (original != null && original.ownerId != owner)) {
      return access.sql.attempt(
        () async => throw StateError('The profile changed.'),
      );
    }
    if (original == null) {
      return schedules.create(
        id: id,
        target: target,
        rule: rule,
        expectedOwner: owner,
        writeReminders: write,
      );
    }
    if (original.id != id || original.target != target) {
      return access.sql.attempt(
        () async => throw StateError('The schedule changed.'),
      );
    }
    if (original.rule == rule) {
      return access.sql.attempt(() async {
        if (definitions == null) {
          await _checkSchedule(original);
        } else {
          await write(original);
        }
        return original;
      });
    }
    return schedules.revise(
      original,
      rule,
      civilToday: civilToday,
      writeReminders: definitions == null ? null : write,
    );
  }

  /// Reads exact stable intent and its schedule defaults in one owned snapshot.
  @override
  EResultFuture<OccurrenceReminderIntent> occurrenceIntent(
    OccurrenceEditState occurrence,
  ) => access.sql.attempt(
    () => access.sql.transaction(() async {
      final owner = await _checkOccurrence(occurrence);
      return (
        override: await _settings.overrideFor(owner, occurrence.occurrence.id),
        defaults: ReminderSettingsSql.decode(
          await _settings.defaults(owner, occurrence.schedule.id),
        ),
      );
    }),
  );

  /// Reads reminder markers independently of the calendar materializer.
  /// JSON binds visible IDs using one parameter even for a large agenda.
  @override
  Stream<Map<String, ReminderMarker>> watchMarkers(
    String owner,
    List<String> occurrenceIds,
  ) => access.sql
      .select(
        '''
    SELECT o.id, r.mode FROM json_each(?) j
    JOIN scheduled_occurrences o ON o.id=j.value AND o.owner_id=? AND o.retired=0
    LEFT JOIN reminder_schedule_settings d ON d.schedule_id=o.schedule_id AND d.owner_id=o.owner_id
    LEFT JOIN reminder_occurrence_settings r ON r.occurrence_id=o.id AND r.owner_id=o.owner_id
    WHERE (d.configuration IS NOT NULL OR r.mode IS NOT NULL)
    AND EXISTS (SELECT 1 FROM local_profile_selection WHERE singleton_id=1 AND profile_id=o.owner_id)
    ''',
        [jsonEncode(occurrenceIds), owner],
        {
          'local_profile_selection',
          'scheduled_occurrences',
          'reminder_schedule_settings',
          'reminder_occurrence_settings',
        },
      )
      .watch()
      .map(
        (rows) => access.identity.userId != owner
            ? const {}
            : {
                for (final row in rows)
                  row.read<String>('id'): switch (row.readNullable<String>(
                    'mode',
                  )) {
                    'disabled' => ReminderMarker.disabled,
                    'replace' => ReminderMarker.customized,
                    _ => ReminderMarker.inherited,
                  },
              },
      );

  /// Commits defaults only if current schedule authority and observed settings
  /// match. Existing eligible moved placements are checked before inheritance.
  @override
  EResultFuture<void> replaceDefaults(
    ScheduleDefinition schedule,
    List<ReminderDefinition> definitions, {
    required List<ReminderDefinition> expected,
  }) => access.sql.attempt(
    () => access.sql.transaction(() async {
      final (:owner, :shape) = await _checkSchedule(schedule);
      await access.validateScheduleExecution(schedule.id);
      final next = _validated(definitions, shape);
      final current = ReminderSettingsSql.decode(
        await _settings.defaults(owner, schedule.id),
      );
      _expectDefinitions(current, expected);
      if (next.isNotEmpty) {
        // A split may leave a different shape before its future cut. Explicit
        // occurrence modes mask defaults; only inherited moves matter here.
        final shapes = await access.sql
            .select(
              '''
          SELECT DISTINCT r.shape FROM schedule_segments g JOIN schedule_revisions r
            ON r.schedule_id=g.schedule_id AND r.revision=g.revision AND r.owner_id=g.owner_id
            WHERE g.owner_id=? AND g.schedule_id=? AND g.active=1 AND g.historical=0
          UNION SELECT DISTINCT o.shape FROM scheduled_occurrences o JOIN schedule_exceptions e
            ON e.owner_id=o.owner_id AND e.schedule_id=o.schedule_id AND e.nominal_key=o.nominal_key
            WHERE o.owner_id=? AND o.schedule_id=? AND o.retired=0 AND o.status='planned' AND e.kind='move'
            AND (coalesce(o.end_ms,o.start_ms)>? OR (o.shape='date' AND o.civil_day>=?))
            AND NOT EXISTS (SELECT 1 FROM reminder_occurrence_settings a WHERE a.occurrence_id=o.id)''',
              [
                owner,
                schedule.id,
                owner,
                schedule.id,
                access.now,
                _day(access.now) - 1,
              ],
            )
            .get();
        for (final row in shapes) {
          ReminderSettingsSql.checkShape(
            next,
            ScheduleShape.values.byName(row.read<String>('shape')),
          );
        }
      }
      await _checkOwner(owner);
      if (next.isEmpty) {
        await access.sql.write(
          'DELETE FROM reminder_schedule_settings WHERE schedule_id=? AND owner_id=?',
          [schedule.id, owner],
          {'reminder_schedule_settings'},
        );
      } else {
        await access.sql.write(
          '''INSERT INTO reminder_schedule_settings(schedule_id,owner_id,configuration)
          VALUES (?,?,?) ON CONFLICT(schedule_id) DO UPDATE SET configuration=excluded.configuration
          WHERE reminder_schedule_settings.configuration IS NOT excluded.configuration''',
          [schedule.id, owner, ReminderSettingsSql.encode(next)],
          {'reminder_schedule_settings'},
        );
      }
    }),
  );

  /// Reads a mode by exact stable occurrence after checking the observed edit
  /// token and current profile. A skipped occurrence may retain its intent.
  @override
  EResultFuture<ReminderOverride> overrideFor(OccurrenceEditState occurrence) =>
      access.sql.attempt(
        () => access.sql.transaction(() async {
          final owner = await _checkOccurrence(occurrence);
          return _settings.overrideFor(owner, occurrence.occurrence.id);
        }),
      );

  /// Commits an explicit mode, returning to inheritance by removing the row.
  /// The move/restore token and existing configuration guard concurrent edits.
  @override
  EResultFuture<void> replaceOverride(
    OccurrenceEditState occurrence,
    ReminderOverride value, {
    required ReminderOverride expected,
  }) => access.sql.attempt(
    () => access.sql.transaction(() async {
      final owner = await _checkOccurrence(occurrence);
      final item = occurrence.occurrence;
      final existing = await _settings.overrideFor(owner, item.id);
      if (existing.mode != expected.mode) {
        throw StateError('The reminder override changed.');
      }
      _expectDefinitions(existing.definitions, expected.definitions);
      final next = _validated(
        value.effective(
          ReminderSettingsSql.decode(
            await _settings.defaults(owner, occurrence.schedule.id),
          ),
        ),
        item.placement.shape,
      );
      // Unlike schedule defaults, this edit already has an exact placement.
      // Reject unsupported arithmetic or timezone coverage before committing.
      for (final definition in next) {
        definition.instant(item.placement, resolver);
      }
      await schedules.checkReminderEdit(occurrence);
      await _checkOwner(owner);
      if (value.mode == ReminderOverrideMode.inherit) {
        await access.sql.write(
          'DELETE FROM reminder_occurrence_settings WHERE occurrence_id=? AND owner_id=?',
          [item.id, owner],
          {'reminder_occurrence_settings'},
        );
      } else {
        await access.sql.write(
          '''INSERT INTO reminder_occurrence_settings(occurrence_id,owner_id,mode,configuration)
          VALUES (?,?,?,?) ON CONFLICT(occurrence_id) DO UPDATE SET mode=excluded.mode,configuration=excluded.configuration
          WHERE reminder_occurrence_settings.mode IS NOT excluded.mode
            OR reminder_occurrence_settings.configuration IS NOT excluded.configuration''',
          [item.id, owner, value.mode.name, ReminderSettingsSql.encode(next)],
          {'reminder_occurrence_settings'},
        );
      }
    }),
  );

  /// Compares the exact scoped occurrence token, source revision and placement.
  Future<String> _checkOccurrence(OccurrenceEditState observed) async {
    final (:owner, shape: _) = await _checkSchedule(observed.schedule);
    final item = observed.occurrence;
    final row = await access.sql
        .select(
          '''$_projection WHERE (${WorkRecordAccess.executableTarget('s')})
      AND (${WorkRecordAccess.scheduledExecution('o')}) AND o.owner_id=? AND o.id=?''',
          [owner, item.id],
        )
        .getSingleOrNull();
    if (row == null ||
        row.read<String>('schedule_id') != observed.schedule.id ||
        row.read<int>('retired') != 0 ||
        item.original == null ||
        row.read<String>('status') != item.state.name ||
        row.read<int>('schedule_revision') != item.scheduleRevision ||
        row.read<int>('exception_version') != observed.version ||
        _placement(row) != item.placement) {
      throw StateError('The reminder occurrence is stale or unavailable.');
    }
    return owner;
  }

  /// Validates canonical values, shape and explicit civil-zone availability.
  List<ReminderDefinition> _validated(
    List<ReminderDefinition> definitions,
    ScheduleShape shape,
  ) {
    final result = distinctReminderDefinitions(definitions);
    ReminderSettingsSql.checkShape(result, shape);
    for (final definition in result) {
      if (definition.zone case final zone?
          when resolver.timezones.lookup(zone) == null) {
        throw ArgumentError('The selected reminder timezone is unavailable.');
      }
    }
    return result;
  }

  /// Optimistic compare-and-swap for a portable configuration.
  void _expectDefinitions(
    List<ReminderDefinition> current,
    List<ReminderDefinition> expected,
  ) {
    if (ReminderSettingsSql.encode(current) !=
        ReminderSettingsSql.encode(distinctReminderDefinitions(expected))) {
      throw StateError(
        'The reminder configuration changed. Reload before editing.',
      );
    }
  }

  /// Effective projection and all persisted inputs needed to fence installation.
  static const _projection =
      '''SELECT o.id,o.owner_id,o.schedule_id,o.schedule_revision,o.shape,
    o.civil_day,o.start_ms,o.end_ms,o.resolved_timezone,o.status,o.retired,
    coalesce(e.version,o.restored_exception_version) AS exception_version,e.kind,
    s.current_revision,d.configuration AS defaults,r.mode,r.configuration AS exception_config
    FROM scheduled_occurrences o JOIN schedules s ON s.id=o.schedule_id AND s.owner_id=o.owner_id
    LEFT JOIN schedule_exceptions e ON e.owner_id=o.owner_id AND e.schedule_id=o.schedule_id AND e.nominal_key=o.nominal_key
    LEFT JOIN reminder_schedule_settings d ON d.schedule_id=o.schedule_id AND d.owner_id=o.owner_id
    LEFT JOIN reminder_occurrence_settings r ON r.occurrence_id=o.id AND r.owner_id=o.owner_id''';

  /// Converts only already committed coordinates without resolving or shifting.
  SchedulePlacement _placement(QueryRow row) {
    final day = row.read<int>('civil_day');
    final start = row.readNullable<int>('start_ms');
    final end = row.readNullable<int>('end_ms');
    return start == null
        ? SchedulePlacement.date(day)
        : SchedulePlacement.timed(
            civilDay: day,
            startsAt: access.instant(start),
            endsAt: end == null ? null : access.instant(end),
            resolvedTimezone: row.read<String>('resolved_timezone'),
          );
  }

  /// Floors an instant on the shared Gregorian/Jalali civil-day axis.
  static int _day(int millis) =>
      (millis - millis % Duration.millisecondsPerDay) ~/
      Duration.millisecondsPerDay;

  /// True only when the exact snapshot and active profile still authorize the
  /// request. An in-flight OS call is compensated by the coordinator if stale.
  @override
  Future<bool> isCurrent(DesiredReminder request) async {
    final key = request.key;
    final row = await access.sql
        .select(
          '''$_projection WHERE (${WorkRecordAccess.executableTarget('s')})
      AND (${WorkRecordAccess.scheduledExecution('o')}) AND o.owner_id=? AND o.id=?
      AND EXISTS (SELECT 1 FROM local_profile_selection WHERE singleton_id=1 AND profile_id=o.owner_id)''',
          [key.owner, key.occurrence],
        )
        .getSingleOrNull();
    return access.identity.userId == key.owner &&
        row != null &&
        jsonEncode(row.data) == request.authority;
  }

  /// Rechecks the current effective intent for an already submitted request.
  /// The reconciliation workflow owns expiration and never resubmits it.
  @override
  Future<bool> isStillAuthorized(ReminderDeviceRecord record) async {
    final key = record.key;
    final row = await access.sql
        .select(
          '''$_projection WHERE (${WorkRecordAccess.executableTarget('s')})
      AND (${WorkRecordAccess.scheduledExecution('o')}) AND o.owner_id=? AND o.id=?
      AND o.status='planned' AND o.retired=0 AND o.shape!='legacy' AND e.kind IS NOT 'skip'
      AND EXISTS (SELECT 1 FROM local_profile_selection WHERE singleton_id=1 AND profile_id=o.owner_id)''',
          [key.owner, key.occurrence],
        )
        .getSingleOrNull();
    if (row == null || access.identity.userId != key.owner) return false;
    final config = row.readNullable<String>('mode') == null
        ? 'defaults'
        : 'exception_config';
    final definition = ReminderSettingsSql.decode(
      row.readNullable<String>(config),
    ).where((definition) => definition.key == key.trigger).firstOrNull;
    if (definition == null) return false;
    try {
      return !_unrefreshed.contains((
            row.read<String>('schedule_id'),
            definition.elapsedOffsetMillis,
          )) &&
          definition
                  .instant(_placement(row), resolver)
                  .millisecondsSinceEpoch ==
              int.tryParse(record.fingerprint.split('/').first);
    } on Object {
      return false;
    }
  }

  /// Looks up saved settings for eligible sources, refreshes the necessary
  /// boundary windows, then derives a bounded priority set from committed rows.
  @override
  Future<ReminderPlan> plan(
    String owner,
    DateTime now,
    DateTime until, {
    required bool materialize,
  }) async {
    await _checkOwner(owner);
    if (_refreshOwner != owner) {
      _refreshOwner = owner;
      _unrefreshed.clear();
    }
    final from = now.millisecondsSinceEpoch;
    final bound = until.millisecondsSinceEpoch;
    // Override-only sources already have an occurrence. Keep a conservative
    // zone-change margin so a future device re-projection can enter the window.
    final liveOverrides =
        '''FROM reminder_occurrence_settings r JOIN scheduled_occurrences o
      ON o.id=r.occurrence_id AND o.owner_id=r.owner_id
      JOIN schedules s ON s.id=o.schedule_id AND s.owner_id=o.owner_id
      WHERE (${WorkRecordAccess.executableTarget('s')}) AND (${WorkRecordAccess.scheduledExecution('o')})
      AND NOT EXISTS(SELECT 1 FROM schedule_lifecycle_cutoffs cut WHERE cut.schedule_id=s.id)
      AND r.owner_id=? AND r.mode='replace'
      AND o.retired=0 AND o.status='planned' AND o.shape!='legacy'
      AND (coalesce(o.end_ms,o.start_ms)>? OR (o.shape='date' AND o.civil_day>=?))
      AND NOT EXISTS (SELECT 1 FROM schedule_exceptions e WHERE e.owner_id=o.owner_id
        AND e.schedule_id=o.schedule_id AND e.nominal_key=o.nominal_key AND e.kind='skip')''';
    final liveArgs = [
      owner,
      from - 2 * Duration.millisecondsPerDay,
      _day(from) - 2,
    ];
    final sources = await access.sql
        .select(
          '''SELECT d.schedule_id FROM reminder_schedule_settings d
      JOIN schedules s ON s.id=d.schedule_id AND s.owner_id=d.owner_id
      WHERE d.owner_id=? AND (${WorkRecordAccess.executableTarget('s')})
      AND NOT EXISTS(SELECT 1 FROM schedule_lifecycle_cutoffs cut WHERE cut.schedule_id=s.id)
      UNION SELECT o.schedule_id $liveOverrides ORDER BY schedule_id LIMIT ?''',
          [owner, ...liveArgs, _workLimit + 1],
        )
        .get();
    if (sources.length > _workLimit) {
      return _workExceeded;
    }
    final overrides = await access.sql
        .select(
          '''SELECT DISTINCT o.schedule_id,r.configuration $liveOverrides LIMIT ?''',
          [...liveArgs, _rowLimit + 1],
        )
        .get();
    if (overrides.length > _rowLimit) {
      return _workExceeded;
    }
    final active = await schedules.reminderSchedules(
      owner,
      sources.map((row) => row.read<String>('schedule_id')).toList(),
    );
    final windows = <(ScheduleDefinition, int)>{};
    for (final source in active) {
      final offsets = <int>{};
      final settings = [
        await _settings.defaults(owner, source.id),
        for (final row in overrides)
          if (row.read<String>('schedule_id') == source.id)
            row.read<String>('configuration'),
      ];
      for (final config in settings) {
        offsets.addAll(
          ReminderSettingsSql.decode(config)
              .map((definition) => definition.elapsedOffsetMillis),
        );
      }
      windows.addAll(offsets.map((offset) => (source, offset)));
      if (windows.length > _workLimit) {
        return _workExceeded;
      }
    }

    _unrefreshed.retainAll(windows.map((window) => (window.$1.id, window.$2)));
    final desired = SplayTreeSet<DesiredReminder>(DesiredReminder.compare);
    var eligible = 0;
    var inspected = 0;
    var outside = 0;
    var failures = 0;
    for (final (source, offset) in windows) {
      await _checkOwner(owner);
      final scope = (source.id, offset);
      try {
        final window = _window(from + offset, bound + offset);
        if (window == null) {
          outside++;
          continue;
        }
        if (materialize) {
          // Record failure before awaiting so a later placement-only pass
          // cannot use the old projection after an unsuccessful refresh.
          _unrefreshed.add(scope);
          (await schedules.materialize(
            source,
            window,
          )).fold((failure) => throw failure, (_) {});
          _unrefreshed.remove(scope);
        } else if (_unrefreshed.contains(scope)) {
          failures++;
          continue;
        }
        final candidates = await _candidates(owner, source, window, offset);
        inspected += candidates.length;
        if (inspected > _passRowLimit) {
          return _workExceeded;
        }
        if (candidates.isEmpty) outside++;
        for (final row in candidates) {
          final config = row.readNullable<String>('mode') == null
              ? 'defaults'
              : 'exception_config';
          for (final definition in ReminderSettingsSql.decode(
            row.readNullable<String>(config),
          )) {
            if (definition.elapsedOffsetMillis != offset) continue;
            try {
              final request = planReminder(
                owner: owner,
                occurrenceId: row.read<String>('id'),
                placement: _placement(row),
                state: ScheduledOccurrenceState.planned,
                suppressed: false,
                definition: definition,
                resolver: resolver,
                authority: jsonEncode(row.data),
                now: now,
                until: until,
              );
              if (request == null) {
                outside++;
                continue;
              }
              eligible++;
              desired.add(request);
              if (desired.length > reminderDeviceCapacity) {
                desired.remove(desired.last);
              }
            } on Exception {
              failures++;
            } on ArgumentError {
              failures++;
            }
          }
        }
      } on Object {
        // A failed materialization must not install from its old placement.
        failures++;
      }
    }
    await _checkOwner(owner);
    return (
      desired: List<DesiredReminder>.unmodifiable(desired),
      outside: outside + eligible - desired.length,
      failures: failures,
      budgetLimited: false,
    );
  }

  /// Builds boundary discovery bounds without changing any configured trigger.
  MaterializationWindow? _window(int from, int until) {
    const calendar = ScheduleCalendar.gregorian;
    final first = calendar.firstDayNumber * Duration.millisecondsPerDay;
    final last = (calendar.lastDayNumber + 1) * Duration.millisecondsPerDay;
    if (from >= last || until <= first) return null;
    final start = from.clamp(first, last);
    final end = until.clamp(first, last);
    return MaterializationWindow(
      from: access.instant(start),
      until: access.instant(end),
      civilFrom: (_day(start) - 2).clamp(
        calendar.firstDayNumber,
        calendar.lastDayNumber,
      ),
      civilUntil: (_day(end - 1) + 3).clamp(
        calendar.firstDayNumber + 1,
        calendar.lastDayNumber + 1,
      ),
    );
  }

  /// Filters only eligible committed rows and checks schedule freshness while
  /// reading. Date occurrences participate only in the unshifted window.
  Future<List<QueryRow>> _candidates(
    String owner,
    ScheduleDefinition schedule,
    MaterializationWindow window,
    int offset,
  ) async {
    final from = window.from.millisecondsSinceEpoch;
    final until = window.until.millisecondsSinceEpoch;
    final rows = await access.sql
        .select(
          '''$_projection WHERE (${WorkRecordAccess.executableTarget('s')})
      AND (${WorkRecordAccess.scheduledExecution('o')}) AND o.owner_id=? AND o.schedule_id=?
      AND s.current_revision=? AND o.status='planned' AND o.retired=0 AND e.kind IS NOT 'skip'
      AND (r.mode='replace' OR (r.mode IS NULL AND d.configuration IS NOT NULL)) AND
      ((o.shape IN ('point','range') AND ((o.start_ms>=? AND o.start_ms<?) OR
      (o.end_ms>=? AND o.end_ms<?))) OR (?=0 AND o.shape='date' AND o.civil_day>=? AND o.civil_day<?))
      ORDER BY o.id LIMIT ?''',
          [
            owner,
            schedule.id,
            schedule.revision,
            from,
            until,
            from,
            until,
            offset,
            window.civilFrom,
            window.civilUntil,
            _rowLimit + 1,
          ],
        )
        .get();
    if (rows.length > _rowLimit) {
      throw StateError('Reminder candidate window is too dense.');
    }
    return rows;
  }

  /// Reads every unresolved or acknowledged possible platform side effect.
  @override
  Future<List<ReminderDeviceRecord>> deviceRecords() async {
    final rows = await access.sql
        .select(
          '''SELECT id,owner_id,occurrence_id,trigger_key,fingerprint,acknowledged
      FROM device_reminder_requests WHERE fingerprint IS NOT NULL ORDER BY id LIMIT ?''',
          [_workLimit + 1],
        )
        .get();
    if (rows.length > _workLimit) {
      throw StateError('Reminder journal exceeds its reconciliation bound.');
    }
    return [
      for (final row in rows)
        (
          id: row.read<int>('id'),
          key: (
            owner: row.read<String>('owner_id'),
            occurrence: row.read<String>('occurrence_id'),
            trigger: row.read<String>('trigger_key'),
          ),
          fingerprint: row.read<String>('fingerprint'),
          acknowledged: row.read<int>('acknowledged') != 0,
        ),
    ];
  }

  /// Reserves stable identity and uncertain state before any scheduling call.
  @override
  Future<int> reserve(
    ReminderKey key,
    String fingerprint,
  ) => access.sql.transaction(() async {
    await _checkOwner(key.owner);
    // UPDATE first avoids burning an AUTOINCREMENT ID on each recovery replay.
    final values = [fingerprint, key.owner, key.occurrence, key.trigger];
    final updated = await access.sql.write(
      '''UPDATE device_reminder_requests
      SET fingerprint=?,acknowledged=0 WHERE owner_id=? AND occurrence_id=? AND trigger_key=?''',
      values,
      {'device_reminder_requests'},
    );
    if (updated == 0) {
      await access.sql.write(
        '''INSERT INTO device_reminder_requests(fingerprint,owner_id,occurrence_id,trigger_key)
        VALUES (?,?,?,?)''',
        values,
        {'device_reminder_requests'},
      );
    }
    return (await access.sql.select(
      '''SELECT id FROM device_reminder_requests
      WHERE owner_id=? AND occurrence_id=? AND trigger_key=?''',
      values.sublist(1),
    ).getSingle()).read<int>('id');
  });

  /// Marks only the operation whose fingerprint the platform just accepted.
  @override
  Future<void> acknowledge(int id, String fingerprint) async {
    await access.sql.write(
      'UPDATE device_reminder_requests SET acknowledged=1 WHERE id=? AND fingerprint=?',
      [id, fingerprint],
      {'device_reminder_requests'},
    );
  }

  /// Durably downgrades the acknowledgement while keeping the exact effect.
  /// Orphan cache IDs may have no journal row and need no reservation.
  @override
  Future<void> markCancellationPending(int id) async {
    await access.sql.write(
      '''UPDATE device_reminder_requests SET acknowledged=0
      WHERE id=? AND fingerprint IS NOT NULL AND acknowledged=1''',
      [id],
      {'device_reminder_requests'},
    );
  }

  /// Removes the possible effect, retaining the ID for the same logical key.
  @override
  Future<void> clear(int id) async {
    await access.sql.write(
      'UPDATE device_reminder_requests SET fingerprint=NULL,acknowledged=0 WHERE id=?',
      [id],
      {'device_reminder_requests'},
    );
  }
}
