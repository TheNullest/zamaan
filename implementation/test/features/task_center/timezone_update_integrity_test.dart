import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_time_tracking_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/materialization_window.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_timezone.dart';
import 'package:zamaan/features/task_center/domain/usecases/schedule/schedule_edits.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// One exact zone name shared by two deliberately different offline datasets.
const _zone = 'America/New_York';

/// Owner-scoped task used by this isolated on-disk fixture.
final _task = WorkTarget.task('task');

/// Calendar used for nominal slots; not changed by the dataset replacement.
const _calendar = ScheduleCalendar.gregorian;

/// Immutable test dataset with a deliberately changed offset for the same name.
final class _Dataset implements ScheduleTimezoneDatabase {
  /// Supplies a fixed offset solely to model two installed data releases.
  const _Dataset(this.offset);

  /// Offset in milliseconds; the fixture is not a real IANA release.
  final int offset;

  /// Refuses names that are not in the fixture, without fallback.
  @override
  ScheduleTimezoneRules? lookup(String id) =>
      id == _zone ? _Rules(offset) : null;
}

/// A constant period for the deliberately simplified release fixture.
final class _Rules implements ScheduleTimezoneRules {
  /// Uses the supplied release's offset, without a clock or host lookup.
  const _Rules(this.offset);

  /// UTC offset in milliseconds.
  final int offset;

  /// Exact lower bound for candidate filtering.
  @override
  int get minOffsetMillis => offset;

  /// Exact upper bound for candidate filtering.
  @override
  int get maxOffsetMillis => offset;

  /// Returns the single unbounded period in this synthetic dataset.
  @override
  ({int offsetMillis, int? untilMillis}) periodAt(int utcMillis) =>
      (offsetMillis: offset, untilMillis: null);
}

/// Stable device name, deliberately unchanged across application restarts.
final class _Device implements DeviceScheduleZoneProvider {
  /// Captures the same exact named zone for both installed datasets.
  @override
  Future<String> capture() async => _zone;
}

/// Converts a normal repository result; unexpected failure fails the test.
T _right<T>(EResult<T> result) => result.fold(
  (failure) => throw StateError(failure.message),
  (value) => value,
);

/// A real isolated SQLite file and reopened profile/repository composition.
final class _Fixture {
  /// Retains only this fixture's owned resources.
  const _Fixture(
    this.database,
    this.sql,
    this.identity,
    this.access,
    this.schedules,
  );

  /// Actual Drift database; no application database is used.
  final ZamaanDatabase database;

  /// Query access for durable state comparisons.
  final SqlStore sql;

  /// Persisted profile selection loaded on every reopen.
  final DriftLocalIdentity identity;

  /// Shared owner and injected clock for all persistence workflows.
  final WorkRecordAccess access;

  /// Repository supplied with one immutable installed timezone dataset.
  final DriftScheduleRepository schedules;

  /// Opens [file] with the given release. Seed only the initial installation.
  static Future<_Fixture> open(
    File file,
    _Dataset data,
    DateTime Function() clock, {
    bool seed = false,
  }) async {
    final database = ZamaanDatabase(NativeDatabase(file));
    final sql = SqlStore(database);
    final identity = DriftLocalIdentity(sql);
    try {
      await database.initialize();
      await identity.load();
      if (seed) {
        await identity.setCurrentUser(
          UserEntity.createLocal(displayName: 'Owner'),
        );
        await database.customStatement(
          "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
          [identity.userId],
        );
      }
      final access = WorkRecordAccess(sql, identity, clock: clock);
      return _Fixture(
        database,
        sql,
        identity,
        access,
        DriftScheduleRepository(access, timezones: data, deviceZone: _Device()),
      );
    } catch (_) {
      await identity.dispose();
      await database.close();
      rethrow;
    }
  }

  /// Closes all fixture resources before reopening with a new dataset.
  Future<void> close() async {
    await identity.dispose();
    await database.close();
  }

  /// Returns the immutable scheduling intent, not the derived placements.
  Future<List<Object?>> intent() async => [
    for (final (table, order) in [
      ('schedules', 'id'),
      ('schedule_revisions', 'schedule_id,revision'),
      ('schedule_segments', 'schedule_id,revision'),
      ('schedule_exceptions', 'schedule_id,nominal_key'),
    ])
      (await sql.select('SELECT * FROM $table ORDER BY $order').get())
          .map((row) => row.data)
          .toList(),
  ];

  /// Counts SQLite connection writes to detect a needless replay update.
  Future<int> changes() async =>
      (await sql.select('SELECT total_changes() AS total').getSingle())
          .read<int>('total');

  /// Uses the real materializer, rather than constructing projected rows by hand.
  Future<List<ScheduleOccurrence>> generate(
    ScheduleDefinition definition,
    MaterializationWindow window,
  ) async => _right(await schedules.materialize(definition, window));
}

/// Daily timed intent retained unchanged between the two data releases.
RecurrenceRule _daily(ScheduleTime time, {int count = 6}) => RecurrenceRule(
  calendar: _calendar,
  anchor: CivilDate(2040, 1, 2),
  time: time,
  frequency: RecurrenceFrequency.daily,
  interval: 1,
  invalidDatePolicy: InvalidDatePolicy.skip,
  occurrenceLimit: count,
);

/// Creates real UTC/civil bounds without depending on the machine timezone.
MaterializationWindow _window(DateTime start, DateTime end) =>
    MaterializationWindow(
      from: start,
      until: end,
      civilFrom: start.difference(DateTime.utc(1970)).inDays,
      civilUntil: end.difference(DateTime.utc(1970)).inDays + 1,
    );

/// Verifies a dataset change across a real offline database close/reopen.
void main() {
  test('same-name rules update only eligible future rows across reopen', () async {
    final directory = await Directory.systemTemp.createTemp(
      'zamaan-timezone-update-',
    );
    final file = File('${directory.path}${Platform.pathSeparator}test.sqlite');
    addTearDown(() async {
      await directory.delete(recursive: true);
    });
    var clock = DateTime.utc(2040, 1, 1);
    final window = _window(DateTime.utc(2040, 1, 2), DateTime.utc(2040, 1, 9));
    late ScheduleDefinition deviceSeries;
    late ScheduleDefinition fixedSeries;
    late ScheduleDefinition fixedMoveSeries;
    late List<ScheduleOccurrence> before;
    late List<ScheduleOccurrence> fixedBefore;
    late ScheduleOccurrence movedBefore;
    late List<Object?> intent;
    late String owner;

    final first = await _Fixture.open(
      file,
      const _Dataset(0),
      () => clock,
      seed: true,
    );
    try {
      owner = first.identity.userId;
      deviceSeries = _right(
        await first.schedules.create(
          id: 'device',
          target: _task,
          rule: _daily(ScheduleTime.point(540, ScheduleZoneMode.device)),
        ),
      );
      fixedSeries = _right(
        await first.schedules.create(
          id: 'fixed',
          target: _task,
          rule: _daily(
            ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: _zone),
            count: 2,
          ),
        ),
      );
      fixedMoveSeries = _right(
        await first.schedules.create(
          id: 'fixed-move',
          target: _task,
          rule: _daily(
            ScheduleTime.point(540, ScheduleZoneMode.fixed, timezoneId: _zone),
            count: 1,
          ),
        ),
      );
      before = await first.generate(deviceSeries, window);
      fixedBefore = await first.generate(fixedSeries, window);
      final original = (await first.generate(fixedMoveSeries, window)).single;
      final edits = ScheduleEdits(first.schedules);
      final moved = _right(
        await edits.move(
          _right(await edits.observe(fixedMoveSeries, original.id)),
          ScheduleDestination(
            date: CivilDate(2040, 1, 8),
            calendar: _calendar,
            time: ScheduleTime.point(
              540,
              ScheduleZoneMode.fixed,
              timezoneId: _zone,
            ),
          ),
        ),
      );
      movedBefore = moved.occurrence;
      final timers = DriftTimeTrackingRepository(first.access);
      final goals = DriftTaskGoalRepository(first.access);
      _right(
        await timers.start(
          sessionId: 'session',
          target: _task,
          occurrenceId: before[1].id,
        ),
      );
      _right(await goals.createUnit(QuantityUnit(id: 'pages', label: 'Pages')));
      final goal = _right(
        await goals.create(
          id: 'goal',
          target: _task,
          scope: TaskGoalScope.occurrence,
          value: QuantityGoalTarget(minorUnits: 10, unitId: 'pages'),
        ),
      );
      _right(
        await goals.record(
          GoalProgressRecord(
            id: 'progress',
            goalId: goal.id,
            goalRevision: goal.revision,
            occurrenceId: before[2].id,
            delta: 3,
            recordedAt: clock,
          ),
        ),
      );
      _right(await first.schedules.completeOccurrence(before[3].id));
      final skipped = _right(
        await edits.skip(
          _right(await edits.observe(deviceSeries, before[4].id)),
        ),
      );
      expect(skipped.version, 1);
      before = await first.generate(deviceSeries, window);
      intent = await first.intent();
      // The old Jan 2 placement is future at 08:00, but the new offset
      // would move it to 07:00. Neither fixed nor device may rebase into past.
      clock = DateTime.utc(2040, 1, 2, 8);
    } finally {
      await first.close();
    }

    final second = await _Fixture.open(
      file,
      const _Dataset(7200000),
      () => clock,
    );
    try {
      expect(second.identity.userId, owner);
      final after = await second.generate(deviceSeries, window);
      expect(after.length, before.length); // skip stays suppressed
      for (var i = 0; i < after.length; i++) {
        expect(after[i].id, before[i].id);
        expect(after[i].nominalKey, before[i].nominalKey);
        expect(after[i].original, before[i].original);
        expect(after[i].scheduleRevision, before[i].scheduleRevision);
      }
      expect(after.take(4), before.take(4));
      expect(after.last.startsAt, DateTime.utc(2040, 1, 7, 7));
      final fixedAfter = await second.generate(fixedSeries, window);
      expect(fixedAfter.first, fixedBefore.first);
      expect(fixedAfter.last.id, fixedBefore.last.id);
      expect(fixedAfter.last.startsAt, DateTime.utc(2040, 1, 3, 7));
      expect(
        (await second.generate(fixedMoveSeries, window)).single,
        movedBefore,
      );
      expect(await second.intent(), intent);
      expect(
        (await DriftTimeTrackingRepository(
          second.access,
        ).watchActive().first)?.occurrenceId,
        before[1].id,
      );
      final progress = await second.sql
          .select('SELECT occurrence_id,delta_value FROM goal_progress')
          .getSingle();
      expect(progress.read<String>('occurrence_id'), before[2].id);
      expect(progress.read<int>('delta_value'), 3);
      expect(
        (await second.sql
                .select('SELECT count(*) AS total FROM scheduled_occurrences')
                .getSingle())
            .read<int>('total'),
        9,
      );
      final count = await second.changes();
      expect(await second.generate(deviceSeries, window), after);
      expect(await second.generate(fixedSeries, window), fixedAfter);
      expect(await second.changes(), count);
      // Once time passes the retained Jan 2 placement, it is elapsed history.
      clock = DateTime.utc(2040, 1, 2, 10);
      expect((await second.generate(deviceSeries, window)).first, before.first);
      expect(
        (await second.generate(fixedSeries, window)).first,
        fixedBefore.first,
      );
    } finally {
      await second.close();
    }
  });
}
