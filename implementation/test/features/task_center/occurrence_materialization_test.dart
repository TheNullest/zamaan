import 'dart:async';

import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/features/task_center/presentation/calendar/calendar_cubit.dart';
import 'package:zamaan/features/task_center/presentation/calendar/calendar_navigation.dart';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_deadline_repository.dart';
import 'package:zamaan/features/task_center/data/timezone/iana_schedule_timezones.dart';
import 'package:zamaan/features/task_center/domain/entities/deadline.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_temporal_resolver.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_task_goal_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_time_tracking_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/materialization_window.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_edit.dart';
import 'package:zamaan/features/task_center/domain/entities/task_goal.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_timezone.dart';
import 'package:zamaan/features/task_center/domain/usecases/schedule/schedule_edits.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Isolated platform preference substitute; never touches workstation settings.
final class _CalendarStorage implements FlutterSecureStorageWrapper {
  /// Namespaced values survive remounts within one scenario only.
  final values = <String, String>{};

  /// Returns the active owner's previously committed display choice.
  @override
  Future<String?> read(String key) async => values[key];

  /// Records a profile-local preference without changing scheduling data.
  @override
  Future<void> write({required String key, required String value}) async {
    values[key] = value;
  }
}

/// Mutable source models travel and a change during the bracketed zone reads.
final class _DeviceZone implements DeviceScheduleZoneProvider {
  /// Default named zone for the isolated fixture.
  String name = 'Etc/UTC';

  /// Optional one-shot answer, cleared after the next device sample.
  String? firstSample;

  /// Optional one-shot barrier used to interleave a real persistence mutation
  /// after planning has read the occurrence state.
  Future<void> Function()? holdNext;

  /// Number of actual device reads; fixed and floating rules need none.
  int reads = 0;

  /// Advances the scripted device reading, without any real system mutation.
  @override
  Future<String> capture() async {
    reads++;
    final value = firstSample ?? name;
    firstSample = null;
    final hold = holdNext;
    holdNext = null;
    if (hold != null) await hold();
    return value;
  }
}

/// Pauses an edit after preflight but before Drift can acquire the transaction.
/// Other fixture operations run normally; the gate is armed for one write only.
final class _GatedEditStore extends SqlStore {
  /// Uses the fixture's real database; the gate does not simulate persistence.
  _GatedEditStore(super.database);

  /// Completes when the edit reaches transaction acquisition.
  final reached = Completer<void>();

  /// Releases the edit after its injected time has been advanced.
  final proceed = Completer<void>();

  /// Delegates to Drift only after the test releases this barrier.
  @override
  Future<T> transaction<T>(Future<T> Function() action) async {
    reached.complete();
    await proceed.future;
    return super.transaction(action);
  }
}

/// Converts fixture success to a value; failures fail the test with their cause.
T _right<T>(EResult<T> result) => result.fold(
  (failure) => throw StateError(failure.message),
  (value) => value,
);

/// Extracts an expected operation failure without accepting false success.
String _failure<T>(EResult<T> result) => result.fold(
  (failure) => failure.message,
  (_) => throw StateError('Expected failure.'),
);

/// Extracts a typed edit rejection, not just its user-facing prose.
ScheduleEditFailure _editFailure<T>(EResult<T> result) => result.fold(
  (failure) => failure as ScheduleEditFailure,
  (_) => throw StateError('Expected an edit rejection.'),
);

/// Absolute ordinal for fixture windows on the common Gregorian axis.
const _calendar = ScheduleCalendar.gregorian;

/// One fixture window with UTC day-derived floating bounds, or an explicit
/// independent civil day when checking cross-calendar behavior.
MaterializationWindow _window(DateTime from, DateTime until, {int? civilDay}) =>
    MaterializationWindow(
      from: from,
      until: until,
      civilFrom: civilDay ?? from.difference(DateTime.utc(1970)).inDays,
      civilUntil: civilDay == null
          ? until.difference(DateTime.utc(1970)).inDays + 1
          : civilDay + 1,
    );

/// A fixed point independent of the fake device context.
ScheduleTime _point(int minute, [String zone = 'Etc/UTC']) =>
    ScheduleTime.point(minute, ScheduleZoneMode.fixed, timezoneId: zone);

/// A Gregorian daily fixture whose nominal sequence can survive a timing edit.
RecurrenceRule _daily(ScheduleTime time, {int count = 4}) => RecurrenceRule(
  calendar: _calendar,
  anchor: CivilDate(2030, 1, 2),
  time: time,
  frequency: RecurrenceFrequency.daily,
  interval: 1,
  invalidDatePolicy: InvalidDatePolicy.skip,
  occurrenceLimit: count,
);

/// A dense minute rule forces cursor continuation within a single request.
RecurrenceRule _dense() => RecurrenceRule(
  calendar: _calendar,
  anchor: CivilDate(2030, 1, 2),
  time: _point(0),
  frequency: RecurrenceFrequency.interval,
  interval: 1,
  intervalUnit: RecurrenceStepUnit.minutes,
  invalidDatePolicy: InvalidDatePolicy.skip,
);

/// Runs isolated behavioral scenarios against real SQLite constraints, rule
/// revisions and the offline IANA resolver. No live app storage is opened.
void main() {
  late ZamaanDatabase database;
  late SqlStore sql;
  late DriftLocalIdentity identity;
  late DriftScheduleRepository schedules;
  late ScheduleEdits edits;
  late WorkRecordAccess access;
  late _DeviceZone device;
  late DateTime clock;
  final task = WorkTarget.task('task');
  final child = WorkTarget.subtask('child');
  final january = _window(DateTime.utc(2030, 1, 2), DateTime.utc(2030, 1, 6));

  setUp(() async {
    database = ZamaanDatabase(NativeDatabase.memory());
    await database.initialize();
    sql = SqlStore(database);
    identity = DriftLocalIdentity(sql);
    await identity.load();
    await identity.setCurrentUser(UserEntity.createLocal(displayName: 'Owner'));
    await database.customStatement(
      "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
      [identity.userId],
    );
    await database.customStatement(
      "INSERT INTO subtasks(id,owner_id,task_id,title,priority_code,status_code,created_at_ms) VALUES ('child',?,'task','Chapter','medium','pending',0)",
      [identity.userId],
    );
    clock = DateTime.utc(2029);
    device = _DeviceZone();
    access = WorkRecordAccess(sql, identity, clock: () => clock);
    schedules = DriftScheduleRepository(access, deviceZone: device);
    edits = ScheduleEdits(schedules);
  });

  tearDown(() async {
    await identity.dispose();
    await database.close();
  });

  /// Shares the real store and clock, with the same offline resolver as production.
  DriftDeadlineRepository deadlines() => DriftDeadlineRepository(
    access,
    const ScheduleTemporalResolver(
      timezones: IanaScheduleTimezones(),
      deviceTimezoneId: null,
    ),
    device,
  );

  test('independent task and child deadlines compare civil and fixed boundaries', () async {
    final repo = deadlines();
    final owner = identity.userId;
    final day = CivilDate(2030, 1, 2).dayNumber(_calendar);
    final jalali = ScheduleCalendar.jalali.dateFromDayNumber(day);
    expect(jalali.dayNumber(ScheduleCalendar.jalali), day);
    final initial = _right(await repo.observe(owner, task));
    final taskDue = _right(await repo.replace(initial, DeadlineIntent(day)));
    final childInitial = _right(await repo.observe(owner, child));
    final childDue = _right(
      await repo.replace(
        childInitial,
        DeadlineIntent(day, minuteOfDay: 480, timezoneId: 'UTC'),
      ),
    );
    expect(
      taskDue.value!.isOverdueAt(DateTime.utc(2030, 1, 2, 23, 59)),
      isFalse,
    );
    expect(taskDue.value!.isOverdueAt(DateTime.utc(2030, 1, 3)), isTrue);
    expect(childDue.value!.isOverdueAt(DateTime.utc(2030, 1, 2, 8)), isFalse);
    expect(
      childDue.value!.isOverdueAt(DateTime.utc(2030, 1, 2, 8, 0, 0, 1)),
      isTrue,
    );
    expect(
      (await repo.watchSelected().first).keys,
      unorderedEquals([task, child]),
    );
    // Completion does not erase the deadline or change its temporal classifier.
    await sql.write("UPDATE tasks SET status_code='done' WHERE id='task'", [], {
      'tasks',
    });
    expect(_right(await repo.observe(owner, task)), taskDue);
    _right(await repo.replace(childDue, null));
    expect(_right(await repo.observe(owner, child)).value, isNull);
    expect(_right(await repo.observe(owner, task)), taskDue);
    expect(await sql.select('SELECT * FROM schedules').get(), isEmpty);
    expect(await sql.select('SELECT * FROM time_sessions').get(), isEmpty);
    expect(await sql.select('SELECT * FROM task_goals').get(), isEmpty);
  });

  test(
    'deadline fixed DST projection, stale edit and revoked route are atomic',
    () async {
      final repo = deadlines();
      final owner = identity.userId;
      final day = CivilDate(2030, 3, 10).dayNumber(_calendar);
      final initial = _right(await repo.observe(owner, task));
      final intent = DeadlineIntent(
        day,
        minuteOfDay: 150,
        timezoneId: 'America/New_York',
      );
      final saved = _right(await repo.replace(initial, intent));
      expect(
        saved.value!.dueMs,
        DateTime.utc(2030, 3, 10, 7, 30).millisecondsSinceEpoch,
      );
      device.name = 'Asia/Tehran';
      expect(_right(await repo.replace(saved, intent)), saved);
      expect((await repo.replace(initial, null)).isLeft(), isTrue);
      var checks = 0;
      expect(
        (await repo.replace(
          saved,
          DeadlineIntent(day + 1),
          current: () => ++checks < 2,
        )).isLeft(),
        isTrue,
      );
      expect(checks, 2);
      expect(_right(await repo.observe(owner, task)), saved);
      final originalOwner = identity.currentUser!;
      final foreign = UserEntity.createLocal(displayName: 'Other');
      // Direct profile switching is not supported. Clear only the selection,
      // then select the foreign profile through the supported identity flow.
      await identity.setCurrentUser(null);
      expect((await repo.replace(saved, null)).isLeft(), isTrue);
      await identity.setCurrentUser(foreign);
      expect((await repo.replace(saved, null)).isLeft(), isTrue);
      expect((await repo.observe(owner, task)).isLeft(), isTrue);
      expect(await repo.watchSelected().first, isEmpty);
      // Returning to the original owner must expose the unchanged deadline.
      await identity.setCurrentUser(null);
      await identity.setCurrentUser(originalOwner);
      expect(_right(await repo.observe(owner, task)), saved);
    },
  );

  /// Creates one owned schedule through the normal write API.
  Future<ScheduleDefinition> create(
    String id,
    RecurrenceRule rule, [
    WorkTarget? target,
  ]) async => _right(
    await schedules.create(id: id, target: target ?? task, rule: rule),
  );

  /// Materializes one explicit window and returns committed membership.
  Future<List<ScheduleOccurrence>> generate(
    ScheduleDefinition series, [
    MaterializationWindow? window,
  ]) async => _right(await schedules.materialize(series, window ?? january));

  /// Reads actual stored rows, including suppressed ones, for rollback checks.
  Future<int> stored() async =>
      (await sql
              .select('SELECT count(*) AS total FROM scheduled_occurrences')
              .getSingle())
          .read<int>('total');

  /// Produces a workflow sharing the real database and owner but with a
  /// controllable transaction acquisition point.
  ScheduleEdits gatedEdits(_GatedEditStore store) => ScheduleEdits(
    DriftScheduleRepository(
      WorkRecordAccess(store, identity, clock: () => clock),
      deviceZone: device,
    ),
  );

  /// Captures the persisted scheduling graph, including suppressed rows and
  /// exception versions. Each table is ordered by its own stable key so
  /// equality verifies durable state rather than query iteration order.
  Future<List<Object?>> snapshot() async => [
    for (final (table, order) in [
      ('schedules', 'id'),
      ('schedule_revisions', 'schedule_id,revision'),
      ('schedule_segments', 'schedule_id,revision'),
      ('scheduled_occurrences', 'id'),
      ('schedule_exceptions', 'schedule_id,nominal_key'),
    ])
      (await sql.select('SELECT * FROM $table ORDER BY $order').get())
          .map((row) => row.data)
          .toList(),
  ];

  // An overdue deadline is not an execution command. A linked timer blocks
  // completion/suppression, and independent deadline edits cannot erase the
  // stored slot, the other target's deadline, or stopped activity.
  test(
    'integrated overdue deadline and linked occurrence preserve activity',
    () async {
      final repo = deadlines();
      final owner = identity.userId;
      final day = CivilDate(2030, 1, 2).dayNumber(_calendar);
      final taskDue = _right(
        await repo.replace(
          _right(await repo.observe(owner, task)),
          DeadlineIntent(day, minuteOfDay: 480, timezoneId: 'UTC'),
        ),
      );
      final childDue = _right(
        await repo.replace(
          _right(await repo.observe(owner, child)),
          DeadlineIntent(day + 1),
        ),
      );
      final series = await create('integrated-activity', _daily(_point(540)));
      final rows = await generate(series);
      final first = rows.first;
      clock = DateTime.utc(2030, 1, 2, 9, 1);
      expect(taskDue.value!.isOverdueAt(clock), isTrue);
      expect(childDue.value!.isOverdueAt(clock), isFalse);
      final timers = DriftTimeTrackingRepository(access);
      _right(
        await timers.start(
          sessionId: 'integrated-session',
          target: task,
          occurrenceId: first.id,
        ),
      );
      final running = _right(await edits.observe(series, first.id));
      expect(running.occurrence.isMissedAt(clock), isTrue);
      final before = await snapshot();
      expect(
        (await edits.setCompletion(running, completed: true)).isLeft(),
        isTrue,
      );
      expect(
        (await edits.setHistoricalSuppression(running, skipped: true)).isLeft(),
        isTrue,
      );
      final revisedDue = _right(
        await repo.replace(taskDue, DeadlineIntent(day + 2)),
      );
      expect(await snapshot(), before);
      expect(_right(await repo.observe(owner, child)), childDue);
      clock = clock.add(const Duration(minutes: 5));
      _right(await timers.stop('integrated-session'));
      final sessions = (await sql.select('SELECT * FROM time_sessions').get())
          .map((r) => r.data)
          .toList();
      final segments = (await sql.select('SELECT * FROM time_segments').get())
          .map((r) => r.data)
          .toList();
      expect(sessions, hasLength(1));
      expect(segments, hasLength(1));
      final stopped = _right(await edits.observe(series, first.id));
      final done = _right(await edits.setCompletion(stopped, completed: true));
      expect(done.occurrence.state, ScheduledOccurrenceState.completed);
      expect(done.occurrence.isMissedAt(clock), isFalse);
      final reopened = _right(
        await edits.setCompletion(done, completed: false),
      );
      expect(reopened.occurrence.placement, first.placement);
      expect(reopened.occurrence.isMissedAt(clock), isTrue);
      expect(
        (await edits.setHistoricalSuppression(
          reopened,
          skipped: true,
        )).isLeft(),
        isTrue,
      );
      expect(_right(await repo.observe(owner, task)), revisedDue);
      expect(_right(await repo.observe(owner, child)), childDue);
      expect(
        (await sql.select('SELECT * FROM time_sessions').get()).map(
          (r) => r.data,
        ),
        sessions,
      );
      expect(
        (await sql.select('SELECT * FROM time_segments').get()).map(
          (r) => r.data,
        ),
        segments,
      );
      final refreshed = await generate(series);
      expect(refreshed.map((r) => r.id), rows.map((r) => r.id));
      expect(
        refreshed
            .skip(1)
            .every((r) => r.state == ScheduledOccurrenceState.planned),
        isTrue,
      );
      expect(
        (await sql
                .select("SELECT status_code FROM tasks WHERE id='task'")
                .getSingle())
            .read<String>('status_code'),
        'pending',
      );
    },
  );

  // Missed suppression is explicit and changes no placement, recurrence or
  // execution state. The original slot remains discoverable and restorable.
  test(
    'missed base slot is suppressed and restored without reprojection',
    () async {
      final series = await create(
        'historical-skip',
        _daily(ScheduleTime.point(540, ScheduleZoneMode.device)),
      );
      final rows = await generate(series);
      final first = rows.first;
      final observed = _right(await edits.observe(series, first.id));
      clock = first.startsAt!;
      expect(
        (await edits.setHistoricalSuppression(
          observed,
          skipped: true,
        )).isLeft(),
        isTrue,
      );
      clock = clock.add(const Duration(seconds: 1));
      final skipped = _right(
        await edits.setHistoricalSuppression(observed, skipped: true),
      );
      expect(skipped.exception?.destination, isNull);
      expect(skipped.exception, isNotNull);
      expect(skipped.version, observed.version + 1);
      expect(skipped.occurrence, first);
      expect(skipped.occurrence.protected, isTrue);
      expect(
        (await generate(series)).map((r) => r.id),
        rows.skip(1).map((r) => r.id),
      );
      expect(
        (await edits.setHistoricalSuppression(
          observed,
          skipped: true,
        )).isLeft(),
        isTrue,
      );
      // Change the device zone and rewind the clock; the retained placement is
      // still restored as stored rather than resolved in the new device zone.
      device.name = 'America/New_York';
      clock = DateTime.utc(2029);
      final restored = _right(
        await edits.setHistoricalSuppression(skipped, skipped: false),
      );
      expect(restored.exception, isNull);
      expect(restored.version, skipped.version + 1);
      expect(restored.occurrence, first);
      expect(restored.occurrence.protected, isTrue);
      final refreshed = await generate(series);
      expect(
        refreshed.firstWhere((r) => r.id == first.id).placement,
        first.placement,
      );
      clock = first.startsAt!.add(const Duration(seconds: 1));
      final reskipped = _right(
        await edits.setHistoricalSuppression(restored, skipped: true),
      );
      expect(reskipped.version, restored.version + 1);
      expect(reskipped.occurrence.placement, first.placement);
    },
  );

  // Floating dates use the explicitly captured civil day and guard revocation
  // after writes rolls back both retention and the exception token.
  test(
    'missed date suppression validates civil day and rolls back on revocation',
    () async {
      final series = await create(
        'historical-date',
        _daily(const ScheduleTime.date()),
      );
      final first = (await generate(series)).first;
      final observed = _right(await edits.observe(series, first.id));
      final day = first.placement.civilDay!;
      clock = DateTime.utc(2030, 1, 3);
      final before = await snapshot();
      expect(
        (await edits.setHistoricalSuppression(
          observed,
          skipped: true,
          civilToday: day,
        )).isLeft(),
        isTrue,
      );
      var checks = 0;
      expect(
        (await edits.setHistoricalSuppression(
          observed,
          skipped: true,
          civilToday: day + 1,
          current: () => ++checks < 3,
        )).isLeft(),
        isTrue,
      );
      expect(checks, 3);
      expect(await snapshot(), before);
      final skipped = _right(
        await edits.setHistoricalSuppression(
          observed,
          skipped: true,
          civilToday: day + 1,
        ),
      );
      final restored = _right(
        await edits.setHistoricalSuppression(
          skipped,
          skipped: false,
          civilToday: day + 1,
        ),
      );
      expect(restored.occurrence.placement, first.placement);
      expect(restored.occurrence.isMissedAt(clock), isTrue);
    },
  );

  // An explicit missed skip is not permission to hide linked work or destroy
  // the only stored move intent. These failures leave the graph unchanged.
  test('missed suppression protects linked work and moved slots', () async {
    final series = await create('historical-protection', _daily(_point(540)));
    final rows = await generate(series);
    final moved = _right(
      await edits.move(
        _right(await edits.observe(series, rows[1].id)),
        ScheduleDestination(
          calendar: _calendar,
          date: CivilDate(2030, 1, 3),
          time: _point(600),
        ),
      ),
    );
    final timers = DriftTimeTrackingRepository(access);
    _right(
      await timers.start(
        sessionId: 'historical-work',
        target: task,
        occurrenceId: rows.first.id,
      ),
    );
    clock = DateTime.utc(2030, 1, 4);
    _right(await timers.stop('historical-work'));
    final linked = _right(await edits.observe(series, rows.first.id));
    final before = await snapshot();
    expect(
      (await edits.setHistoricalSuppression(linked, skipped: true)).isLeft(),
      isTrue,
    );
    expect(
      (await edits.setHistoricalSuppression(moved, skipped: true)).isLeft(),
      isTrue,
    );
    expect(await snapshot(), before);
  });

  // Early completion is explicit, never a recurrence or parent mutation.
  // Reopen preserves the placement even when the device zone changes later.
  test(
    'checked occurrence completion and reopening retain the exact slot',
    () async {
      final series = await create(
        'lifecycle',
        _daily(ScheduleTime.point(540, ScheduleZoneMode.device)),
      );
      final rows = await generate(series);
      final first = rows.first;
      final observed = _right(await edits.observe(series, first.id));
      final done = _right(await edits.setCompletion(observed, completed: true));
      expect(done.occurrence.state, ScheduledOccurrenceState.completed);
      expect(done.occurrence.placement, first.placement);
      expect(
        (await edits.setCompletion(observed, completed: true)).isLeft(),
        isTrue,
      );
      final reopened = _right(
        await edits.setCompletion(done, completed: false),
      );
      expect(reopened.occurrence.state, ScheduledOccurrenceState.planned);
      expect(reopened.occurrence.protected, isTrue);
      expect(reopened.occurrence.id, first.id);
      expect(reopened.occurrence.placement, first.placement);
      device.name = 'America/New_York';
      final refreshed = await generate(series);
      expect(refreshed.first.placement, first.placement);
      expect(refreshed.first.id, first.id);
      expect(refreshed.length, rows.length);
      expect(
        refreshed
            .skip(1)
            .every((row) => row.state == ScheduledOccurrenceState.planned),
        isTrue,
      );
      final parent = await sql
          .select("SELECT status_code FROM tasks WHERE id='task'")
          .getSingle();
      expect(parent.read<String>('status_code'), 'pending');
    },
  );

  // Running and paused associated sessions block completion without changing
  // the session or the occurrence. Stopped activity is preserved on reopen.
  test('associated timer must stop before occurrence completion', () async {
    final series = await create('lifecycle-timer', _daily(_point(540)));
    final first = (await generate(series)).first;
    final timers = DriftTimeTrackingRepository(access);
    _right(
      await timers.start(
        sessionId: 'lifecycle-session',
        target: task,
        occurrenceId: first.id,
      ),
    );
    final running = _right(await edits.observe(series, first.id));
    expect(
      (await edits.setCompletion(running, completed: true)).isLeft(),
      isTrue,
    );
    expect((await schedules.completeOccurrence(first.id)).isLeft(), isTrue);
    clock = clock.add(const Duration(minutes: 5));
    _right(await timers.pause('lifecycle-session'));
    final paused = _right(await edits.observe(series, first.id));
    expect(
      (await edits.setCompletion(paused, completed: true)).isLeft(),
      isTrue,
    );
    _right(await timers.stop('lifecycle-session'));
    final historyBefore =
        (await sql.select('SELECT * FROM time_sessions').get())
            .map((r) => r.data)
            .toList();
    final segmentBefore =
        (await sql.select('SELECT * FROM time_segments').get())
            .map((r) => r.data)
            .toList();
    final stopped = _right(await edits.observe(series, first.id));
    final done = _right(await edits.setCompletion(stopped, completed: true));
    _right(await edits.setCompletion(done, completed: false));
    expect(
      (await sql.select('SELECT * FROM time_sessions').get())
          .map((r) => r.data)
          .toList(),
      historyBefore,
    );
    expect(
      (await sql.select('SELECT * FROM time_segments').get())
          .map((r) => r.data)
          .toList(),
      segmentBefore,
    );
  });

  // Stale exceptions and a guard revoked by the last transactional read must
  // never publish a partial state change. The snapshot includes all slot bytes.
  test(
    'checked execution rejects skipped and revoked commands atomically',
    () async {
      final series = await create('lifecycle-guard', _daily(_point(540)));
      final rows = await generate(series);
      final observed = _right(await edits.observe(series, rows.first.id));
      final skipped = _right(await edits.skip(observed));
      final before = await snapshot();
      expect(
        (await edits.setCompletion(observed, completed: true)).isLeft(),
        isTrue,
      );
      expect(
        (await edits.setCompletion(skipped, completed: true)).isLeft(),
        isTrue,
      );
      final second = _right(await edits.observe(series, rows[1].id));
      var checks = 0;
      // The third check occurs after the status update inside the transaction.
      expect(
        (await edits.setCompletion(
          second,
          completed: true,
          current: () => ++checks < 3,
        )).isLeft(),
        isTrue,
      );
      expect(checks, 3);
      expect(await snapshot(), before);
    },
  );

  // The domain derives missed at the actual effective point/range boundary,
  // and at the next civil day for floating dates. No status is persisted.
  test(
    'missed conditions follow effective placement and independent civil date',
    () async {
      final point = await create('missed-point', _daily(_point(540)));
      final p = (await generate(point)).first;
      expect(p.isMissedAt(p.startsAt!), isFalse);
      expect(
        p.isMissedAt(p.startsAt!.add(const Duration(milliseconds: 1))),
        isTrue,
      );
      final range = await create(
        'missed-range',
        _daily(
          ScheduleTime.range(
            minuteOfDay: 540,
            endMinute: 600,
            endsNextDay: false,
            zoneMode: ScheduleZoneMode.fixed,
            timezoneId: 'Etc/UTC',
          ),
        ),
      );
      final r = (await generate(range)).first;
      expect(
        r.isMissedAt(r.startsAt!.add(const Duration(minutes: 30))),
        isFalse,
      );
      expect(r.isMissedAt(r.placement.endsAt!), isFalse);
      expect(
        r.isMissedAt(r.placement.endsAt!.add(const Duration(milliseconds: 1))),
        isTrue,
      );
      final floating = await create(
        'missed-date',
        _daily(const ScheduleTime.date()),
      );
      final f = (await generate(floating)).first;
      expect(f.isMissedAt(DateTime.utc(2030, 1, 2, 23, 59, 59)), isFalse);
      expect(f.isMissedAt(DateTime.utc(2030, 1, 3)), isTrue);
      final observed = _right(await edits.observe(point, p.id));
      final done = _right(await edits.setCompletion(observed, completed: true));
      expect(done.occurrence.isMissedAt(DateTime.utc(2030, 1, 5)), isFalse);
      expect(
        (await generate(point)).first.state,
        ScheduledOccurrenceState.completed,
      );
      expect(
        (await generate(range)).first.state,
        ScheduledOccurrenceState.planned,
      );
    },
  );

  test(
    'suffix confirmation binds the adjusted count beyond cached rows',
    () async {
      // Only the second slot is materialized. Both counts keep that slot, but
      // the suffix's count is stored relative to the original sequence anchor.
      final old = await create('suffix-count', _daily(_point(540)));
      final cut = (await generate(
        old,
        _window(DateTime.utc(2030, 1, 3), DateTime.utc(2030, 1, 4)),
      )).single;
      final preview = _right(
        await edits.previewFuture(
          old,
          cut.id,
          old.rule.withTermination(count: 2),
          inheritTermination: false,
        ),
      );
      expect(preview.rule.occurrenceLimit, 3);
      final before = await snapshot();
      // Change only termination, not schedule, cut, time, cached rows or token.
      final altered = ScheduleSplitPreview(
        cut: preview.cut,
        rule: preview.rule.withTermination(count: 4),
        suffixCount: 3,
        confirmationToken: preview.confirmationToken,
      );
      final result = await edits.applyFuture(altered);
      expect(
        result.fold((f) => f, (saved) => saved.rule.occurrenceLimit),
        isA<ScheduleEditFailure>().having(
          (f) => f.reason,
          'reason',
          ScheduleEditError.stale,
        ),
      );
      expect(await snapshot(), before);
      // Rejection consumes no version and changes no segment or occurrence.
      final saved = _right(await edits.applyFuture(preview));
      expect(saved.rule, preview.rule);
      expect(_right(await schedules.revisionsFor(saved)), [old, saved]);
      final rows = await generate(saved);
      expect(rows, hasLength(3));
      expect(rows[1].id, cut.id);
    },
  );

  group('E3-3A whole-series preview', () {
    test(
      'preview is read-only and an unchanged plan publishes one revision',
      () async {
        final old = await create('whole-preview', _daily(_point(540)));
        final original = await generate(old);
        final before = await snapshot();
        final replacement = _daily(_point(540, 'Europe/Paris'));
        final preview = _right(await edits.previewAll(old, replacement));
        final repeated = _right(await edits.previewAll(old, replacement));
        expect(await snapshot(), before);
        expect(preview.schedule, old);
        expect(preview.rule, replacement);
        expect(preview.confirmationToken, repeated.confirmationToken);
        expect(preview.retainedCount, 0);
        expect(preview.retiringCount, 0);
        expect(preview.updatingCount, original.length);
        // A harmless clock advance before the anchor does not invalidate this plan.
        clock = clock.add(const Duration(seconds: 30));
        final next = _right(await edits.applyAllConfirmed(preview));
        expect(next.revision, old.revision + 1);
        expect(next.rule, replacement);
        final after = await generate(next);
        expect(after.map((row) => row.id), original.map((row) => row.id));
        expect(after.first.startsAt, DateTime.utc(2030, 1, 2, 8));
        expect(_right(await schedules.revisionsFor(next)), [old, next]);
      },
    );

    test(
      'a direct revision invalidates a preview without replaying it',
      () async {
        final old = await create('whole-stale-revision', _daily(_point(540)));
        final preview = _right(
          await edits.previewAll(old, old.rule.withTermination(count: 6)),
        );
        final winner = _right(
          await edits.applyAll(old, old.rule.withTermination(count: 5)),
        );
        final before = await snapshot();
        expect(
          _editFailure(await edits.applyAllConfirmed(preview)).reason,
          ScheduleEditError.stale,
        );
        expect(await snapshot(), before);
        expect(_right(await schedules.revisionsFor(winner)), [old, winner]);
      },
    );

    test('concurrent confirmation publishes at most one revision', () async {
      final old = await create('whole-duplicate', _daily(_point(540)));
      final preview = _right(
        await edits.previewAll(old, old.rule.withTermination(count: 6)),
      );
      final results = await Future.wait([
        edits.applyAllConfirmed(preview),
        edits.applyAllConfirmed(preview),
      ]);
      expect(results.where((result) => result.isRight()), hasLength(1));
      expect(
        _editFailure(results.singleWhere((result) => result.isLeft())).reason,
        ScheduleEditError.stale,
      );
      expect(_right(await schedules.revisionsFor(old)), hasLength(2));
    });

    test(
      'sibling skip and restoration each invalidate the stored row token',
      () async {
        final old = await create('whole-exception-token', _daily(_point(540)));
        final slot = (await generate(old)).last;
        final replacement = old.rule.withTermination(count: 6);
        final beforeSkip = _right(await edits.previewAll(old, replacement));
        final skipped = _right(
          await edits.skip(_right(await edits.observe(old, slot.id))),
        );
        final skippedSnapshot = await snapshot();
        expect(
          _editFailure(await edits.applyAllConfirmed(beforeSkip)).reason,
          ScheduleEditError.stale,
        );
        expect(await snapshot(), skippedSnapshot);
        final beforeRestore = _right(await edits.previewAll(old, replacement));
        final restored = _right(await edits.restore(skipped));
        final restoredSnapshot = await snapshot();
        expect(restored.version, skipped.version + 1);
        expect(
          _editFailure(await edits.applyAllConfirmed(beforeRestore)).reason,
          ScheduleEditError.stale,
        );
        expect(await snapshot(), restoredSnapshot);
      },
    );

    test('newly materialized rows invalidate a cold-cache preview', () async {
      final old = await create('whole-new-rows', _daily(_point(540)));
      final preview = _right(
        await edits.previewAll(old, old.rule.withTermination(count: 6)),
      );
      expect(await stored(), 0);
      expect(preview.updatingCount, 0);
      await generate(old);
      final before = await snapshot();
      expect(
        _editFailure(await edits.applyAllConfirmed(preview)).reason,
        ScheduleEditError.stale,
      );
      expect(await snapshot(), before);
    });

    test(
      'changed completion invalidates preview and fresh plan preserves history',
      () async {
        final old = await create('whole-completed', _daily(_point(540)));
        final original = await generate(old);
        final replacement = _daily(_point(540, 'America/New_York'));
        final stale = _right(await edits.previewAll(old, replacement));
        _right(await schedules.completeOccurrence(original[1].id));
        final before = await snapshot();
        expect(
          _editFailure(await edits.applyAllConfirmed(stale)).reason,
          ScheduleEditError.stale,
        );
        expect(await snapshot(), before);
        clock = DateTime.utc(2030, 1, 2, 10);
        final preview = _right(await edits.previewAll(old, replacement));
        // The elapsed base slot is protected by its frozen segment, not a row action.
        expect(preview.retainedCount, greaterThanOrEqualTo(1));
        final next = _right(await edits.applyAllConfirmed(preview));
        final after = await generate(next);
        expect(after.first, original.first);
        expect(after[1].state, ScheduledOccurrenceState.completed);
        expect(after[1].placement, original[1].placement);
        expect(after[2].id, original[2].id);
        expect(after[2].startsAt, DateTime.utc(2030, 1, 4, 14));
      },
    );

    test(
      'new activity invalidates preview and fresh confirmation keeps links',
      () async {
        final old = await create('whole-linked', _daily(_point(540)));
        final original = await generate(old);
        final replacement = _daily(_point(540, 'Europe/Paris'));
        final stale = _right(await edits.previewAll(old, replacement));
        final timers = DriftTimeTrackingRepository(access);
        final goals = DriftTaskGoalRepository(access);
        _right(
          await timers.start(
            sessionId: 'live',
            target: task,
            occurrenceId: original.first.id,
          ),
        );
        _right(
          await goals.createUnit(QuantityUnit(id: 'pages', label: 'Pages')),
        );
        final goal = _right(
          await goals.create(
            id: 'target',
            target: task,
            scope: TaskGoalScope.occurrence,
            value: QuantityGoalTarget(minorUnits: 10, unitId: 'pages'),
          ),
        );
        _right(
          await goals.record(
            GoalProgressRecord(
              id: 'delta',
              goalId: goal.id,
              goalRevision: goal.revision,
              occurrenceId: original[1].id,
              delta: 3,
              recordedAt: clock,
            ),
          ),
        );
        final before = await snapshot();
        expect(
          _editFailure(await edits.applyAllConfirmed(stale)).reason,
          ScheduleEditError.stale,
        );
        expect(await snapshot(), before);
        final fresh = _right(await edits.previewAll(old, replacement));
        expect(fresh.retainedCount, 2);
        final next = _right(await edits.applyAllConfirmed(fresh));
        final after = await generate(next);
        expect(after.take(2), original.take(2));
        expect(after[2].id, original[2].id);
        expect(after[2].startsAt, DateTime.utc(2030, 1, 4, 8));
        expect(
          (await timers.watchActive().first)?.occurrenceId,
          original.first.id,
        );
        final progress = await sql
            .select('SELECT occurrence_id,delta_value FROM goal_progress')
            .getSingle();
        expect(progress.read<String>('occurrence_id'), original[1].id);
        expect(progress.read<int>('delta_value'), 3);
      },
    );

    test('a different owner cannot confirm an owned preview', () async {
      final old = await create('whole-owner', _daily(_point(540)));

      final preview = _right(
        await edits.previewAll(old, old.rule.withTermination(count: 6)),
      );

      final originalOwner = identity.currentUser!;
      final before = await snapshot();

      // Direct profile switching is not supported.
      // Clear selection without deleting the original profile or its data.
      await identity.setCurrentUser(null);

      await identity.setCurrentUser(
        UserEntity.createLocal(displayName: 'Other owner'),
      );

      try {
        expect(
          _editFailure(await edits.applyAllConfirmed(preview)).reason,
          ScheduleEditError.notFound,
        );
      } finally {
        // Restore the original profile through the supported selection flow.
        await identity.setCurrentUser(null);
        await identity.setCurrentUser(originalOwner);
      }

      expect(await snapshot(), before);
      expect(_right(await schedules.revisionsFor(old)), [old]);
    });

    test(
      'an uncached nominal start crossing requires a new whole preview',
      () async {
        clock = DateTime.utc(2030, 1, 4, 8, 59);
        final old = await create('whole-cold-boundary', _daily(_point(540)));
        final preview = _right(
          await edits.previewAll(old, _daily(_point(600))),
        );
        final before = await snapshot();
        expect(await stored(), 0);
        clock = DateTime.utc(2030, 1, 4, 9);
        expect(
          _editFailure(await edits.applyAllConfirmed(preview)).reason,
          ScheduleEditError.stale,
        );
        expect(await snapshot(), before);
        expect(_right(await schedules.revisionsFor(old)), [old]);
      },
    );

    test(
      'transaction acquisition still guards starts after a matching replan',
      () async {
        clock = DateTime.utc(2030, 1, 4, 8, 59);
        final old = await create('whole-held-boundary', _daily(_point(540)));
        final preview = _right(
          await edits.previewAll(old, _daily(_point(600))),
        );
        final before = await snapshot();
        final gate = _GatedEditStore(database);
        final pending = gatedEdits(gate).applyAllConfirmed(preview);
        // Release the transaction gate even if it is never reached, so an
        // unexpected preflight rejection cannot hang the fixture teardown.
        try {
          final reached = await Future.any<bool>([
            gate.reached.future.then((_) => true),
            pending.then((_) => false),
          ]).timeout(const Duration(seconds: 10));
          expect(reached, isTrue);
          clock = DateTime.utc(2030, 1, 4, 9);
        } finally {
          gate.proceed.complete();
        }
        expect(_editFailure(await pending).reason, ScheduleEditError.stale);
        expect(await snapshot(), before);
      },
    );

    test(
      'clock rewind cannot confirm even an unchanged cold-cache plan',
      () async {
        final old = await create('whole-rewind', _daily(_point(540)));
        final preview = _right(
          await edits.previewAll(old, old.rule.withTermination(count: 6)),
        );
        final before = await snapshot();
        clock = clock.subtract(const Duration(minutes: 1));
        expect(
          _editFailure(await edits.applyAllConfirmed(preview)).reason,
          ScheduleEditError.stale,
        );
        expect(await snapshot(), before);
      },
    );

    test(
      'floating preview captures the exact civil day across midnight',
      () async {
        clock = DateTime.utc(2030, 1, 2, 23, 59);
        final old = await create(
          'whole-civil-boundary',
          _daily(const ScheduleTime.date()),
        );
        final day = CivilDate(2030, 1, 2).dayNumber(_calendar);
        final preview = _right(
          await edits.previewAll(
            old,
            old.rule.withTermination(count: 6),
            civilToday: day,
          ),
        );
        final before = await snapshot();
        expect(preview.civilToday, day);
        expect(
          _editFailure(
            await edits.applyAllConfirmed(preview, civilToday: day + 1),
          ).reason,
          ScheduleEditError.stale,
        );
        clock = DateTime.utc(2030, 1, 3);
        expect(
          _editFailure(await edits.applyAllConfirmed(preview)).reason,
          ScheduleEditError.stale,
        );
        expect(await snapshot(), before);
      },
    );

    test(
      'historical device context is explicit and survives later travel',
      () async {
        final old = await create(
          'whole-history-zone',
          _daily(ScheduleTime.point(540, ScheduleZoneMode.device)),
        );
        clock = DateTime.utc(2030, 1, 4);
        device.name = 'Europe/Paris';
        final replacement = _daily(_point(600));
        final before = await snapshot();
        expect(
          _editFailure(await edits.previewAll(old, replacement)).reason,
          ScheduleEditError.timezone,
        );
        final preview = _right(
          await edits.previewAll(
            old,
            replacement,
            historicalDeviceZone: 'Europe/Paris',
          ),
        );
        expect(preview.historicalDeviceZone, 'Europe/Paris');
        expect(await snapshot(), before);
        final next = _right(await edits.applyAllConfirmed(preview));
        device.name = 'America/New_York';
        final history = await generate(
          next,
          _window(DateTime.utc(2030, 1, 2), DateTime.utc(2030, 1, 4)),
        );
        expect(history.map((row) => row.startsAt), [
          DateTime.utc(2030, 1, 2, 8),
          DateTime.utc(2030, 1, 3, 8),
        ]);
        expect(
          history.map((row) => row.placement.resolvedTimezone),
          everyElement('Europe/Paris'),
        );
      },
    );

    test(
      'a changed live zone invalidates the plan even without cached rows',
      () async {
        final old = await create('whole-live-zone', _daily(_point(540)));
        final replacement = _daily(
          ScheduleTime.point(600, ScheduleZoneMode.device),
        );
        final preview = _right(await edits.previewAll(old, replacement));
        expect(preview.liveDeviceZone, 'Etc/UTC');
        final before = await snapshot();
        device.name = 'Europe/Paris';
        expect(
          _editFailure(await edits.applyAllConfirmed(preview)).reason,
          ScheduleEditError.stale,
        );
        expect(await snapshot(), before);
      },
    );

    test('a token cannot be reused for a different replacement rule', () async {
      final old = await create('whole-rule-binding', _daily(_point(540)));
      final preview = _right(
        await edits.previewAll(old, old.rule.withTermination(count: 5)),
      );
      // Both requests have empty row sets and identical anchors. The exact
      // replacement intent must be bound, not only its stored row actions.
      final altered = ScheduleWholePreview(
        schedule: preview.schedule,
        rule: old.rule.withTermination(count: 6),
        civilToday: preview.civilToday,
        historicalDeviceZone: preview.historicalDeviceZone,
        liveDeviceZone: preview.liveDeviceZone,
        sampledAtMs: preview.sampledAtMs,
        retainedCount: preview.retainedCount,
        retiringCount: preview.retiringCount,
        updatingCount: preview.updatingCount,
        confirmationToken: preview.confirmationToken,
      );
      final before = await snapshot();
      expect(
        _editFailure(await edits.applyAllConfirmed(altered)).reason,
        ScheduleEditError.stale,
      );
      expect(await snapshot(), before);
    });

    test(
      'a retention write failure rolls the entire confirmed plan back',
      () async {
        final old = await create('whole-rollback', _daily(_point(540)));
        final first = (await generate(old)).first;
        final observed = _right(await edits.observe(old, first.id));
        final moved = _right(
          await edits.move(
            observed,
            ScheduleDestination(
              calendar: _calendar,
              date: CivilDate(2030, 1, 3),
              time: _point(540),
            ),
          ),
        );
        clock = DateTime.utc(2030, 1, 4);
        final preview = _right(
          await edits.previewAll(old, old.rule.withTermination(count: 6)),
        );
        expect(preview.retainedCount, greaterThan(0));
        final before = await snapshot();
        await database.customStatement(
          """CREATE TRIGGER reject_confirmed_retention AFTER UPDATE OF retained
        ON scheduled_occurrences WHEN NEW.retained=1
        BEGIN SELECT RAISE(ABORT,'test confirmed retention rollback'); END""",
        );
        expect((await edits.applyAllConfirmed(preview)).isLeft(), isTrue);
        expect(await snapshot(), before);
        expect(_right(await schedules.revisionsFor(old)), [old]);
        final after = _right(await edits.observe(old, first.id));
        expect(after.occurrence, moved.occurrence);
        expect(after.version, moved.version);
      },
    );
  });

  group('E1 calendar', () {
    late CalendarCubit calendar;
    late _CalendarStorage preferences;
    late CalendarNavigation nav;

    /// Start a real route workflow at an explicit local civil day. The test
    /// disposes it before the outer fixture closes SQLite or identity.
    void open({int year = 2030}) {
      preferences = _CalendarStorage();
      nav = CalendarNavigation(
        preferences,
        identity,
        () => DateTime(year, 1, 2),
      );
      calendar = CalendarCubit(schedules, nav);
      expect(calendar.state, isA<CalendarLoading>());
    }

    /// Wait for a matching committed snapshot; surface query failures directly
    /// rather than letting an unexpected error look like a slow empty result.
    Future<List<ScheduleOccurrence>> next(
      bool Function(List<ScheduleOccurrence>) matches,
    ) async {
      final result = await calendar.stream.firstWhere(
        (s) => s is CalendarFailure || (s is CalendarRows && matches(s.rows)),
      );
      if (result is CalendarFailure) throw StateError(result.message);
      return (result as CalendarRows).rows;
    }

    test('loads owned shapes; organization changes invalidate inherited membership', () async {
      await create('day', _daily(const ScheduleTime.date()));
      await create('child-point', _daily(_point(600)), child);
      await create(
        'overnight',
        _daily(
          ScheduleTime.range(
            minuteOfDay: 1320,
            endMinute: 360,
            endsNextDay: true,
            zoneMode: ScheduleZoneMode.fixed,
            timezoneId: 'Etc/UTC',
          ),
        ),
      );
      open();
      try {
        // Use the device-local civil day containing the range start. Its end
        // is on the next UTC day, even when both instants share a display date.
        final instant = DateTime.utc(2030, 1, 2, 22).toLocal();
        nav.select(CivilDate(instant.year, instant.month, instant.day));
        final rows = await next(
          (r) => r.any((o) => o.scheduleId == 'overnight'),
        );
        expect(rows.firstWhere((o) => o.scheduleId == 'day').startsAt, isNull);
        final overnight = rows.firstWhere((o) => o.scheduleId == 'overnight');
        expect(
          overnight.placement.endsAt!.difference(overnight.startsAt!),
          const Duration(hours: 8),
        );
        expect(rows.map((o) => o.id).toSet().length, rows.length);
        nav.filter((project: null, category: null, tag: 'new-tag'));
        await next((r) => r.isEmpty);
        final added = next((r) => r.any((o) => o.scheduleId == 'day'));
        await sql.write(
          "INSERT INTO tags(id,owner_id,title,color_code,icon_code,created_at_ms) VALUES(?,?,?,0,1,0)",
          ['new-tag', identity.userId, 'New'],
          {'tags'},
        );
        await sql.write(
          "INSERT INTO task_tags(task_id,tag_id,owner_id) VALUES(?,?,?)",
          ['task', 'new-tag', identity.userId],
          {'task_tags'},
        );
        final filtered = await added;
        expect(filtered.any((o) => o.id == overnight.id), isTrue);
        expect(filtered.any((o) => o.scheduleId == 'child-point'), isTrue);
        // Task metadata is reactive even when placement membership is unchanged.
        final renamed = calendar.stream.firstWhere(
          (s) =>
              s is CalendarRows &&
              s.sources['child-point']?.title == 'Next chapter',
        );
        await sql.write(
          "UPDATE subtasks SET title=? WHERE owner_id=? AND id=?",
          ['Next chapter', identity.userId, 'child'],
          {'subtasks'},
        );
        expect(
          ((await renamed) as CalendarRows).sources['child-point']!.target,
          child,
        );
      } finally {
        await calendar.close();
      }
    });

    test(
      'revision, move, skip and restoration update committed membership',
      () async {
        final series = await create('changes', _daily(_point(540)));
        open();
        try {
          final first = (await next((r) => r.isNotEmpty)).single;
          final revised = next((r) => r.any((o) => o.scheduleRevision == 2));
          final current = _right(
            await edits.applyAll(series, _daily(_point(600))),
          );
          final item = (await revised).single;
          final observed = _right(await edits.observe(current, item.id));
          final removed = next((r) => r.isEmpty);
          final moved = _right(
            await edits.move(
              observed,
              ScheduleDestination(
                calendar: _calendar,
                date: CivilDate(2030, 2, 1),
                time: _point(600),
              ),
            ),
          );
          await removed;
          nav.select(CivilDate(2030, 2, 1));
          expect(
            (await next((r) => r.isNotEmpty)).single.original,
            item.original,
          );
          final skippedRows = next((r) => r.isEmpty);
          final skipped = _right(await edits.skip(moved));
          await skippedRows;
          nav.today();
          await next((r) => r.isEmpty);
          final restored = next((r) => r.isNotEmpty);
          _right(await edits.restore(skipped));
          expect((await restored).single.id, item.id);
          expect(first.scheduleId, item.scheduleId);
        } finally {
          await calendar.close();
        }
      },
    );

    test('dense paging, replay and representation changes preserve persisted identity', () async {
      // Floating identity remains independent of either display calendar; a
      // dense timed series additionally forces the existing engine to paginate.
      await create('dense-page', _dense());
      open();
      try {
        final rows = await next((r) => r.length > 256);
        final ids = rows.map((o) => o.id).toList();
        expect(ids.toSet().length, ids.length);
        nav.sortDescending(true);
        expect(
          (calendar.state as CalendarRows).ordered(nav).first.id,
          ids.last,
        );
        final ordinal = nav.day;
        await nav.display(ScheduleCalendar.jalali, CalendarPage.agenda);
        expect(nav.selected.dayNumber(ScheduleCalendar.jalali), ordinal);
        expect(nav.page, CalendarPage.agenda);
        nav.navigate(1);
        expect(nav.day, ordinal + 1);
        nav.today();
        calendar.refresh();
        expect((await next((r) => r.isNotEmpty)).map((o) => o.id), ids);
      } finally {
        await calendar.close();
      }
    });

    test('overlapping pages preserve shared ids and reject a late successful window', () async {
      await create('floating-pages', _daily(const ScheduleTime.date()));
      final series = await create(
        'gate',
        _daily(ScheduleTime.point(540, ScheduleZoneMode.device)),
      );
      open();
      try {
        nav.showDays(3);
        final initial = await next(
          (r) => r.where((o) => o.scheduleId == 'floating-pages').length == 3,
        );
        final known = {
          for (final o in initial.where(
            (o) => o.scheduleId == 'floating-pages',
          ))
            o.nominalKey: o.id,
        };
        final entered = Completer<void>();
        final release = Completer<void>();
        device.holdNext = () async {
          entered.complete();
          await release.future;
        };
        calendar.refresh();
        await entered.future;
        nav.navigate(1);
        nav.navigate(1);
        final visible = next((r) => true);
        release.complete();
        final rows = await visible;
        expect(rows.every((o) => nav.window.includes(o.placement)), isTrue);
        final dates = rows
            .where((o) => o.scheduleId == 'floating-pages')
            .toList();
        expect(dates.map((o) => o.placement.civilDay), [nav.day, nav.day + 1]);
        expect(dates.first.id, known[dates.first.nominalKey]);
        expect(rows.any((o) => o.scheduleId == series.id), isTrue);
        expect(rows.map((o) => o.id).toSet().length, rows.length);
      } finally {
        await calendar.close();
      }
    });

    test('pre-v4 authoritative placements remain readable without inventing a timeline', () async {
      // Model v3 storage after the additive migration: a stable key but no
      // structured original coordinates, segment history or reliable range rule.
      final owner = identity.userId;
      await database.customStatement(
        "INSERT INTO schedules VALUES('old',?,'task',NULL,1)",
        [owner],
      );
      await database.customStatement(
        """INSERT INTO schedule_revisions
        (schedule_id,owner_id,revision,calendar_code,frequency_code,interval_count,anchor_date,
         minute_of_day,weekdays_mask,timezone_mode,timezone_id,invalid_date_policy,created_at_ms)
        VALUES ('old',?,1,'gregorian','daily',1,'2030-01-02',540,0,'fixed','Etc/UTC','skip',0)""",
        [owner],
      );
      await database.customStatement(
        """INSERT INTO scheduled_occurrences
        (id,owner_id,schedule_id,schedule_revision,nominal_key,start_ms,resolved_timezone,status)
        VALUES ('opaque',?,'old',1,'unparsed',?,'Etc/UTC','completed')""",
        [owner, DateTime(2030, 1, 2, 12).millisecondsSinceEpoch],
      );
      open();
      try {
        final row = (await next((r) => true)).single;
        expect(row.id, 'opaque');
        expect(row.original, isNull);
        expect(row.state, ScheduledOccurrenceState.completed);
        expect(await stored(), 1);
      } finally {
        await calendar.close();
      }
    });

    test(
      'blocked projection cannot publish after navigation or profile switch',
      () async {
        await create(
          'device',
          _daily(ScheduleTime.point(540, ScheduleZoneMode.device)),
        );
        final entered = Completer<void>();
        final release = Completer<void>();
        device.holdNext = () async {
          entered.complete();
          await release.future;
        };
        open();
        final published = <CalendarResult>[];
        final listener = calendar.stream.listen(published.add);
        try {
          await entered.future;
          nav.navigate(1);
          nav.navigate(1);
          expect(calendar.state, isA<CalendarLoading>());
          await identity.setCurrentUser(null);
          await identity.setCurrentUser(
            UserEntity.createLocal(displayName: 'Second'),
          );
          final empty = next((r) => r.isEmpty);
          release.complete();
          await empty;
          expect(
            published.whereType<CalendarRows>().expand((s) => s.rows),
            isEmpty,
          );
        } finally {
          if (!release.isCompleted) release.complete();
          await listener.cancel();
          await calendar.close();
        }
      },
    );

    test('device refresh is explicit and cache output never schedules another pass', () async {
      await create(
        'travel',
        _daily(ScheduleTime.point(540, ScheduleZoneMode.device)),
      );
      open();
      try {
        final before = (await next((r) => r.isNotEmpty)).single;
        device.name = 'Asia/Tehran';
        calendar.refresh();
        final after = (await next((r) => r.isNotEmpty)).single;
        expect(after.id, before.id);
        expect(after.startsAt, isNot(before.startsAt));
        final reads = device.reads;
        final completed = next(
          (r) => r.any((o) => o.state == ScheduledOccurrenceState.completed),
        );
        _right(await schedules.completeOccurrence(after.id));
        await completed;
        expect(device.reads, reads);
      } finally {
        await calendar.close();
      }
    });

    test('unsupported coverage is a failure, never an empty agenda', () async {
      device.name = 'America/New_York';
      await create(
        'unsupported',
        RecurrenceRule.once(
          calendar: _calendar,
          anchor: CivilDate(2500, 1, 2),
          time: ScheduleTime.point(540, ScheduleZoneMode.device),
        ),
      );
      open(year: 2500);
      try {
        final result = await calendar.stream.firstWhere(
          (s) => s is! CalendarLoading,
        );
        expect((result as CalendarFailure).message, contains('coverage'));
      } finally {
        await calendar.close();
      }
    });

    test('close detaches inputs and suppresses a late projection', () async {
      await create(
        'closing',
        _daily(ScheduleTime.point(540, ScheduleZoneMode.device)),
      );
      final entered = Completer<void>();
      final release = Completer<void>();
      device.holdNext = () async {
        entered.complete();
        await release.future;
      };
      open();
      await entered.future;
      final closing = calendar.close();
      // A late platform resume callback during drain must not resubscribe.
      calendar.refresh();
      release.complete();
      await closing;
      expect(calendar.state, isA<CalendarLoading>());
      expect(calendar.isClosed, isTrue);
    });
  });

  test('elapsed nominal slots invalidate whole edits in cold, partial and warm caches', () async {
    final past = _window(DateTime.utc(2030, 1, 4), DateTime.utc(2030, 1, 5));
    final later = _window(DateTime.utc(2030, 1, 5), DateTime.utc(2030, 1, 6));
    for (final cache in ['cold', 'partial', 'warm']) {
      clock = DateTime.utc(2030, 1, 4, 8, 59);
      final old = await create('preflight-race-$cache', _daily(_point(540)));
      if (cache == 'partial') await generate(old, later);
      final cached = cache == 'warm'
          ? (await generate(old, past)).single
          : null;
      final rowsBefore = await stored();
      final waiting = Completer<void>();
      final resume = Completer<void>();

      // Reproduce asynchronous zone revalidation for the cold-cache case
      // and the initial discovery for the other cache states.
      /// Exposes a real asynchronous boundary to the injected test clock.
      Future<void> blockZone() async {
        waiting.complete();
        await resume.future;
      }

      if (cache != 'partial') {
        device.holdNext = () async {
          device.holdNext = blockZone;
        };
      } else {
        device.holdNext = blockZone;
      }
      final replacement = _daily(
        ScheduleTime.point(600, ScheduleZoneMode.device),
      );
      final operation = edits.applyAll(old, replacement);
      await waiting.future;
      clock = DateTime.utc(2030, 1, 4, 9, 1);
      resume.complete();
      final failure = _editFailure(await operation);
      expect(failure.reason, ScheduleEditError.stale);
      expect(failure.message, contains('nominal occurrence started'));
      expect(await stored(), rowsBefore);
      expect(_right(await schedules.revisionsFor(old)), [old]);
      expect(
        _right(await schedules.segmentsFor(old)).single.historical,
        isFalse,
      );

      // Subsequent intentional edits preserve 09:00 through two generations.
      final next = _right(await edits.applyAll(old, replacement));
      final third = _right(
        await edits.applyAll(
          next,
          _daily(_point(660)),
          historicalDeviceZone: 'Etc/UTC',
        ),
      );
      final history = await generate(third, past);
      expect(history.first.startsAt, DateTime.utc(2030, 1, 4, 9));
      expect(history.first.scheduleRevision, old.revision);
      if (cached != null) expect(history.first, cached);
    }
  });

  test('transaction acquisition guards an uncached overnight range at its exact start', () async {
    final anchor = CivilDate(2030, 1, 4);

    /// Fixture with a future start and an end on the following civil day.
    RecurrenceRule overnight(int minute) => RecurrenceRule.once(
      calendar: _calendar,
      anchor: anchor,
      time: ScheduleTime.range(
        minuteOfDay: minute,
        endMinute: 60,
        endsNextDay: true,
        zoneMode: ScheduleZoneMode.fixed,
        timezoneId: 'Etc/UTC',
      ),
    );

    clock = DateTime.utc(2030, 1, 4, 22, 59);
    final old = await create('overnight-edit-race', overnight(1380));
    final held = _GatedEditStore(database);
    final pending = gatedEdits(held).applyAll(old, overnight(1390));
    await held.reached.future;
    clock = DateTime.utc(2030, 1, 4, 23);
    held.proceed.complete();
    expect(_editFailure(await pending).reason, ScheduleEditError.stale);
    expect(_right(await schedules.revisionsFor(old)), [old]);
    expect(await stored(), 0);
    final original = (await generate(
      old,
      _window(DateTime.utc(2030, 1, 5), DateTime.utc(2030, 1, 6)),
    )).single;
    expect(original.startsAt, clock);
    expect(original.placement.endsAt, DateTime.utc(2030, 1, 5, 1));
  });

  test(
    'an edit can cross a wall minute without a nominal start and still commit',
    () async {
      // Both rules remain future at the decision point; synthetic minute
      // fences changing alone must not reject an unchanged eligibility plan.
      clock = DateTime.utc(2030, 1, 4, 8, 57);
      final old = await create('safe-clock-advance', _daily(_point(540)));
      final held = _GatedEditStore(database);
      final pending = gatedEdits(held).applyAll(old, _daily(_point(600)));
      await held.reached.future;
      clock = DateTime.utc(2030, 1, 4, 8, 58);
      held.proceed.complete();
      final next = _right(await pending);
      expect(next.revision, 2);
      expect((await generate(next)).map((item) => item.scheduleRevision), [
        1,
        1,
        2,
        2,
      ]);
    },
  );

  test('a newly started replacement invalidates the plan even while the old slot is future', () async {
    // Both origins are uncached. Only the proposed 09:00 point reaches its
    // start, so checking the old 10:00 timeline alone would miss this race.
    clock = DateTime.utc(2030, 1, 4, 8, 59);
    final old = await create('replacement-edit-race', _daily(_point(600)));
    final held = _GatedEditStore(database);
    final write = gatedEdits(held).applyAll(old, _daily(_point(540)));
    await held.reached.future;
    clock = DateTime.utc(2030, 1, 4, 9);
    held.proceed.complete();
    expect(_editFailure(await write).reason, ScheduleEditError.stale);
    expect(_right(await schedules.revisionsFor(old)), [old]);
    expect(await stored(), 0);
    final original = (await generate(
      old,
      _window(DateTime.utc(2030, 1, 4), DateTime.utc(2030, 1, 5)),
    )).single;
    expect(original.startsAt, DateTime.utc(2030, 1, 4, 10));
  });

  test(
    'a fixed DST gap uses the resolved start for transaction eligibility',
    () async {
      // New York's nonexistent 02:30 shifts to 03:30 EDT, i.e. 07:30 UTC.
      final anchor = CivilDate(2030, 3, 10);
      clock = DateTime.utc(2030, 3, 10, 7, 29);
      final old = await create(
        'gap-edit-race',
        RecurrenceRule.once(
          calendar: _calendar,
          anchor: anchor,
          time: _point(150, 'America/New_York'),
        ),
      );
      final held = _GatedEditStore(database);
      final write = gatedEdits(held).applyAll(
        old,
        RecurrenceRule.once(
          calendar: _calendar,
          anchor: anchor,
          time: _point(480),
        ),
      );
      await held.reached.future;
      clock = DateTime.utc(2030, 3, 10, 7, 30);
      held.proceed.complete();
      expect(_editFailure(await write).reason, ScheduleEditError.stale);
      expect(await stored(), 0);
      final original = (await generate(
        old,
        _window(DateTime.utc(2030, 3, 10), DateTime.utc(2030, 3, 11)),
      )).single;
      expect(original.startsAt, clock);
    },
  );

  test(
    'floating edits expire across midnight without changing the explicit day',
    () async {
      final today = CivilDate(2030, 1, 4).dayNumber(_calendar);
      final window = MaterializationWindow(
        from: DateTime.utc(2030, 1, 4),
        until: DateTime.utc(2030, 1, 5),
        civilFrom: today,
        civilUntil: today + 1,
      );
      clock = DateTime.utc(2030, 1, 4, 23, 59);
      final originalRule = _daily(const ScheduleTime.date());
      final old = await create('midnight-race', originalRule);
      final held = _GatedEditStore(database);
      final write = gatedEdits(held).applyAll(
        old,
        originalRule.withTermination(count: 6),
        civilToday: today,
      );
      await held.reached.future;
      clock = DateTime.utc(2030, 1, 5);
      held.proceed.complete();
      expect(_editFailure(await write).reason, ScheduleEditError.stale);
      expect(await stored(), 0);
      expect(_right(await schedules.revisionsFor(old)), [old]);
      final next = _right(
        await edits.applyAll(
          old,
          originalRule.withTermination(count: 6),
          civilToday: today + 1,
        ),
      );
      final past = (await generate(next, window)).single;
      expect(past.scheduleRevision, old.revision);
      expect(past.placement.civilDay, today);
    },
  );

  test('a split preview expires before confirmation or during its transaction acquisition', () async {
    final window = _window(DateTime.utc(2030, 1, 4), DateTime.utc(2030, 1, 5));
    for (final expiredBeforeConfirm in [false, true]) {
      clock = DateTime.utc(2030, 1, 4, 8, 59);
      final old = await create(
        'split-time-$expiredBeforeConfirm',
        _daily(_point(540)),
      );
      final cut = (await generate(old, window)).single;
      final preview = _right(await edits.previewFuture(old, cut.id, old.rule));
      if (expiredBeforeConfirm) {
        clock = DateTime.utc(2030, 1, 4, 9);
        expect(
          _editFailure(await edits.applyFuture(preview)).reason,
          ScheduleEditError.stale,
        );
      } else {
        final held = _GatedEditStore(database);
        final write = gatedEdits(held).applyFuture(preview);
        await held.reached.future;
        clock = DateTime.utc(2030, 1, 4, 9);
        held.proceed.complete();
        expect(_editFailure(await write).reason, ScheduleEditError.stale);
      }
      expect(_right(await schedules.revisionsFor(old)), [old]);
      expect(_right(await schedules.segmentsFor(old)), hasLength(1));
      expect(await generate(old, window), [cut]);
    }
  });

  test('a follow-device split confirmation cannot silently change its previewed zone', () async {
    final old = await create('preview-device-snapshot', _daily(_point(540)));
    final original = await generate(old);
    final cut = original[2];
    final replacement = RecurrenceRule(
      calendar: _calendar,
      anchor: cut.original!.date,
      time: ScheduleTime.point(600, ScheduleZoneMode.device),
      frequency: RecurrenceFrequency.daily,
      interval: 1,
      invalidDatePolicy: InvalidDatePolicy.skip,
    );
    final preview = _right(await edits.previewFuture(old, cut.id, replacement));
    // Both proposed suffixes would be eligible, but they resolve differently.
    // No original row changed, so the zone must be part of the preview token.
    device.name = 'America/New_York';
    expect(
      _editFailure(await edits.applyFuture(preview)).reason,
      ScheduleEditError.stale,
    );
    expect(_right(await schedules.revisionsFor(old)), [old]);
    expect(await generate(old), original);
  });

  test('move, skip and restore recheck both placements and leave no partial exception', () async {
    final window = _window(DateTime.utc(2030, 1, 4), DateTime.utc(2030, 1, 5));
    final destination = ScheduleDestination(
      date: CivilDate(2030, 1, 4),
      calendar: _calendar,
      time: ScheduleTime.point(600, ScheduleZoneMode.device),
    );
    for (final action in OccurrenceEditAction.values) {
      clock = DateTime.utc(2030, 1, 4, 8, 59);
      final series = await create(
        'single-race-${action.name}',
        _daily(_point(540)),
      );
      final item = (await generate(series, window)).single;
      final base = _right(await edits.observe(series, item.id));
      // Restore checks the original 09:00 destination even though its
      // currently visible 10:00 moved placement has not started yet.
      final before = action == OccurrenceEditAction.restore
          ? _right(await edits.move(base, destination))
          : base;
      final held = _GatedEditStore(database);
      final workflow = gatedEdits(held);
      final write = switch (action) {
        OccurrenceEditAction.move => workflow.move(before, destination),
        OccurrenceEditAction.skip => workflow.skip(before),
        OccurrenceEditAction.restore => workflow.restore(before),
      };
      await held.reached.future;
      clock = DateTime.utc(2030, 1, 4, 9);
      held.proceed.complete();
      expect(_editFailure(await write).reason, ScheduleEditError.protected);
      final after = _right(await edits.observe(series, item.id));
      expect(after.version, before.version);
      expect(after.exception?.destination, before.exception?.destination);
      expect(after.occurrence, before.occurrence);
    }
  });

  test('the direct override API cannot skip a slot that starts before transaction acquisition', () async {
    // Unlike the workflow APIs, the direct override accepts an already
    // resolved move or a skip and has no separate platform preflight.
    clock = DateTime.utc(2030, 1, 4, 8, 59);
    final old = await create('direct-override-race', _daily(_point(540)));
    final window = _window(DateTime.utc(2030, 1, 4), DateTime.utc(2030, 1, 5));
    final item = (await generate(old, window)).single;
    final held = _GatedEditStore(database);
    final direct = DriftScheduleRepository(
      WorkRecordAccess(held, identity, clock: () => clock),
    );
    final write = direct.overrideOccurrence(
      old,
      item.id,
      expectedVersion: null,
    );
    await held.reached.future;
    clock = DateTime.utc(2030, 1, 4, 9);
    held.proceed.complete();
    expect(_editFailure(await write).reason, ScheduleEditError.protected);
    expect(_right(await schedules.exceptionFor(item.id)), isNull);
    expect(await generate(old, window), [item]);
  });

  test(
    'a later clock reversal cannot make a frozen base occurrence editable',
    () async {
      // First publish an independently derived historical fence, then
      // materialize its uncached slot and rewind the clock before its start.
      clock = DateTime.utc(2030, 1, 4, 9);
      final old = await create('frozen-rewind', _daily(_point(540)));
      final next = _right(await edits.applyAll(old, _daily(_point(600))));
      final window = _window(
        DateTime.utc(2030, 1, 4),
        DateTime.utc(2030, 1, 4, 9, 30),
      );
      final item = (await generate(next, window)).single;
      expect(item.scheduleRevision, old.revision);
      clock = DateTime.utc(2030, 1, 4, 8, 59);
      final state = _right(await edits.observe(next, item.id));
      expect(
        _editFailure(await edits.skip(state)).reason,
        ScheduleEditError.protected,
      );
      expect(
        _editFailure(
          await schedules.overrideOccurrence(
            next,
            item.id,
            expectedVersion: null,
          ),
        ).reason,
        ScheduleEditError.protected,
      );
      expect(_right(await schedules.exceptionFor(item.id)), isNull);
      final overwrite = ScheduleOccurrence(
        id: item.id,
        scheduleId: item.scheduleId,
        scheduleRevision: item.scheduleRevision,
        original: item.original!,
        placement: SchedulePlacement.timed(
          civilDay: item.placement.civilDay!,
          startsAt: item.startsAt!.add(const Duration(minutes: 15)),
          resolvedTimezone: item.placement.resolvedTimezone!,
        ),
      );
      expect(
        _failure(await schedules.saveOccurrence(overwrite)),
        contains('frozen historical placement'),
      );
      expect(await generate(next, window), [item]);
    },
  );

  /// Fixed destination on January [day], or device-following when requested.
  ScheduleDestination destinationOn(int day, {bool deviceTime = false}) =>
      ScheduleDestination(
        date: CivilDate(2030, 1, day),
        calendar: _calendar,
        time: deviceTime
            ? ScheduleTime.point(540, ScheduleZoneMode.device)
            : _point(540),
      );

  test('elapsed January 3 move stays historical after rewind; future move stays editable', () async {
    // Both originals enter the same frozen prefix. Their destinations, not
    // their original dates or exception versions, distinguish the outcomes.
    final initial = await create('freeze-moves', _daily(_point(540)));
    final items = await generate(initial);
    final first = _right(await edits.observe(initial, items.first.id));
    final elapsed = _right(await edits.move(first, destinationOn(3)));
    final future = _right(
      await edits.move(
        _right(await edits.observe(initial, items[1].id)),
        destinationOn(7),
      ),
    );
    clock = DateTime.utc(2030, 1, 4);
    final revision = _right(await edits.applyAll(initial, initial.rule));
    final frozen = _right(await edits.observe(revision, first.occurrence.id));
    expect(
      _editFailure(await edits.move(frozen, destinationOn(6))).reason,
      ScheduleEditError.protected,
    );
    clock = DateTime.utc(2030, 1, 3, 8, 59);
    for (final result in [
      await edits.move(frozen, destinationOn(6)),
      await edits.restore(frozen),
      await edits.skip(frozen),
    ]) {
      expect(_editFailure(result).reason, ScheduleEditError.protected);
    }
    expect(
      _editFailure(
        await schedules.overrideOccurrence(
          revision,
          first.occurrence.id,
          expectedVersion: elapsed.version,
        ),
      ).reason,
      ScheduleEditError.protected,
    );
    final unchanged = _right(
      await edits.observe(revision, first.occurrence.id),
    );
    expect(unchanged.occurrence, elapsed.occurrence);
    expect(unchanged.version, elapsed.version);

    // Restoration writes to the frozen original, unlike another future move.
    final allowed = _right(await edits.observe(revision, future.occurrence.id));
    expect(
      _editFailure(await edits.restore(allowed)).reason,
      ScheduleEditError.protected,
    );
    // This replacement did not exist at the January 4 decision. Although
    // its new start precedes that stamp, it is still ahead of the live
    // clock. A schedule-wide maximum would incorrectly forbid the edit.
    final moved = _right(await edits.move(allowed, destinationOn(3)));
    expect(moved.occurrence.original, allowed.occurrence.original);
    expect(
      _editFailure(await edits.skip(allowed)).reason,
      ScheduleEditError.stale,
    );
    final skipped = _right(await edits.skip(moved));
    expect(skipped.version, moved.version + 1);
    expect(
      _editFailure(await edits.restore(skipped)).reason,
      ScheduleEditError.protected,
    );
  });

  test('pre-R3 v6 first fixed move has a provable freeze decision even without retention', () async {
    final initial = await create('legacy-move', _daily(_point(540)));
    final items = await generate(initial);
    final moved = _right(
      await edits.move(
        _right(await edits.observe(initial, items.first.id)),
        destinationOn(3),
      ),
    );
    clock = DateTime.utc(2030, 1, 4);
    final revision = _right(await schedules.revise(initial, initial.rule));
    // Reproduce precisely the old implementation's missing retained bit
    // without modifying any live database or historical migration fixture.
    await database.customStatement(
      'UPDATE scheduled_occurrences SET retained=0 WHERE id=?',
      [moved.occurrence.id],
    );
    clock = DateTime.utc(2030, 1, 3, 8, 59);
    final state = _right(await edits.observe(revision, moved.occurrence.id));
    expect(
      _editFailure(await edits.skip(state)).reason,
      ScheduleEditError.protected,
    );
    // An unrelated suffix must carry forward the proven fact before its
    // revision replaces the pointer, without changing the exception token.
    final next = _right(
      await schedules.reviseFrom(revision, items.last.id, initial.rule),
    );
    final current = _right(await edits.observe(next, moved.occurrence.id));
    expect(current.version, moved.version);
    expect(
      _editFailure(await edits.move(current, destinationOn(6))).reason,
      ScheduleEditError.protected,
    );
  });

  test(
    'suffix preview and write reject a newly started sibling move',
    () async {
      final initial = await create('suffix-move', _daily(_point(540)));
      final items = await generate(initial);
      final last = _right(await edits.observe(initial, items.last.id));
      final moved = _right(
        await edits.move(last, destinationOn(3, deviceTime: true)),
      );
      clock = DateTime.utc(2030, 1, 3, 8, 59);
      final preview = _right(
        await edits.previewFuture(initial, items[2].id, initial.rule),
      );
      final gate = _GatedEditStore(database);
      final pending = gatedEdits(gate).applyFuture(preview);
      await gate.reached.future;
      clock = DateTime.utc(2030, 1, 3, 9);
      gate.proceed.complete();
      expect(_editFailure(await pending).reason, ScheduleEditError.protected);
      expect(_right(await schedules.revisionsFor(initial)), [initial]);
      expect(
        _editFailure(await edits.applyFuture(preview)).reason,
        ScheduleEditError.stale,
      );

      // A fresh preview can retain the already-started move without retargeting
      // its original January 5 slot. Neither travel nor rewind may rebase it.
      final fresh = _right(
        await edits.previewFuture(initial, items[2].id, initial.rule),
      );
      final next = _right(await edits.applyFuture(fresh));
      clock = DateTime.utc(2030, 1, 2);
      device.name = 'America/New_York';
      expect(await generate(next), contains(moved.occurrence));
      final observed = _right(await edits.observe(next, moved.occurrence.id));
      expect(
        _editFailure(await edits.restore(observed)).reason,
        ScheduleEditError.protected,
      );
    },
  );

  test('restoration token survives a later freeze and direct projection cannot erase history', () async {
    final initial = await create('restored-freeze', _daily(_point(540)));
    final first = (await generate(initial)).first;
    final state = _right(await edits.observe(initial, first.id));
    final restored = _right(
      await edits.restore(_right(await edits.skip(state))),
    );
    clock = DateTime.utc(2030, 1, 2, 9);
    final overwrite = ScheduleOccurrence(
      id: first.id,
      scheduleId: initial.id,
      scheduleRevision: initial.revision,
      original: first.original!,
      placement: SchedulePlacement.timed(
        civilDay: first.placement.civilDay!,
        startsAt: DateTime.utc(2030, 1, 2, 10),
        resolvedTimezone: 'Etc/UTC',
      ),
    );
    // Even before the freeze, a direct writer cannot move a started slot.
    expect(
      _editFailure(await schedules.saveOccurrence(overwrite)).reason,
      ScheduleEditError.protected,
    );
    final second = _right(await edits.applyAll(initial, initial.rule));
    clock = DateTime.utc(2030, 1, 1);
    final frozen = _right(await edits.observe(second, first.id));
    expect(frozen.version, restored.version);
    expect(frozen.exception, isNull);
    expect(
      _editFailure(await edits.move(frozen, destinationOn(6))).reason,
      ScheduleEditError.protected,
    );
    expect(
      _editFailure(
        await schedules.overrideOccurrence(
          second,
          first.id,
          expectedVersion: restored.version - 1,
        ),
      ).reason,
      ScheduleEditError.stale,
    );
    expect(_right(await schedules.saveOccurrence(first)), first);
  });

  test('a rewound whole edit cannot recreate frozen dates under a different origin', () async {
    // No materialized rows can warn the planner about duplicates. Changing
    // the wall minute twice creates distinct original keys, not permission
    // to insert a second series before a previously established fence.
    final first = await create('origin-rewind', _daily(_point(540)));
    clock = DateTime.utc(2030, 1, 4);
    final second = _right(await edits.applyAll(first, _daily(_point(600))));
    clock = DateTime.utc(2030, 1, 2);
    for (final rule in [second.rule, _daily(_point(660))]) {
      expect(
        _editFailure(await edits.applyAll(second, rule)).reason,
        ScheduleEditError.ambiguous,
      );
    }
    expect(_right(await schedules.revisionsFor(first)), [first, second]);
    expect(await stored(), 0);
    // A replacement anchored beyond that history needs no clock repair.
    final later = RecurrenceRule.once(
      calendar: _calendar,
      anchor: CivilDate(2030, 1, 6),
      time: _point(660),
    );
    final third = _right(await edits.applyAll(second, later));
    expect((await generate(third)).map((item) => item.startsAt), [
      DateTime.utc(2030, 1, 2, 9),
      DateTime.utc(2030, 1, 3, 9),
    ]);
  });

  test(
    'a rewound suffix cannot reintroduce a placement behind a frozen revision',
    () async {
      // The new wall coordinate is after the cut in nominal order, but its
      // UTC+14 placement would enter the preceding revision's frozen interval.
      final initial = await create('suffix-rewind', _daily(_point(540)));
      clock = DateTime.utc(2030, 1, 4, 8, 30);
      final second = _right(await edits.applyAll(initial, _daily(_point(600))));
      final cut = (await generate(second))
          .firstWhere((item) => item.original!.date.day == 4);
      clock = DateTime.utc(2030, 1, 3, 8);
      final earlier = RecurrenceRule.once(
        calendar: _calendar,
        anchor: cut.original!.date,
        time: _point(660, 'Pacific/Kiritimati'),
      );
      expect(
        _editFailure(
          await edits.previewFuture(
            second,
            cut.id,
            earlier,
            inheritTermination: false,
          ),
        ).reason,
        ScheduleEditError.ambiguous,
      );
      expect(
        _editFailure(await schedules.reviseFrom(second, cut.id, earlier))
            .reason,
        ScheduleEditError.ambiguous,
      );
      expect(_right(await schedules.revisionsFor(initial)), [initial, second]);
    },
  );

  test('failed retention batch rolls the revision, exception and historical fence back', () async {
    // Force a real SQLite failure after the revision and cut have been written.
    // Rewinding after rollback must leave the still-future move editable.
    final initial = await create('retention-rollback', _daily(_point(540)));
    final first = (await generate(initial)).first;
    final state = _right(await edits.observe(initial, first.id));
    final moved = _right(await edits.move(state, destinationOn(3)));
    clock = DateTime.utc(2030, 1, 4);
    await database.customStatement(
      """CREATE TRIGGER reject_retention AFTER UPDATE OF retained
      ON scheduled_occurrences WHEN NEW.retained=1
      BEGIN SELECT RAISE(ABORT,'test retention rollback'); END""",
    );
    expect((await edits.applyAll(initial, initial.rule)).isLeft(), isTrue);
    expect(_right(await schedules.revisionsFor(initial)), [initial]);
    expect(
      _right(await schedules.segmentsFor(initial)).single.historical,
      isFalse,
    );
    clock = DateTime.utc(2030, 1, 3, 8, 59);
    final after = _right(await edits.observe(initial, first.id));
    expect(after.occurrence, moved.occurrence);
    expect(after.version, moved.version);
    expect(
      _right(await edits.move(after, destinationOn(6))).version,
      moved.version + 1,
    );
  });

  test(
    'floating move on a timed series remains eligible today, retained tomorrow',
    () async {
      final initial = await create('mixed-move', _daily(_point(540)));
      final first = (await generate(initial)).first;
      final day = CivilDate(2030, 1, 4).dayNumber(_calendar);
      final state = _right(await edits.observe(initial, first.id));
      final floating = ScheduleDestination(
        calendar: _calendar,
        date: CivilDate(2030, 1, 4),
        time: const ScheduleTime.date(),
      );
      _right(
        await edits.move(
          state,
          floating,
          civilToday: CivilDate(2029, 1, 1).dayNumber(_calendar),
        ),
      );
      // This floating exception is out of scope for a later timed split.
      // Previewing the suffix must not require an irrelevant civil date.
      final cut = (await generate(initial)).last;
      _right(await edits.previewFuture(initial, cut.id, initial.rule));
      clock = DateTime.utc(2030, 1, 4);
      expect((await edits.applyAll(initial, initial.rule)).isLeft(), isTrue);
      final second = _right(
        await edits.applyAll(initial, initial.rule, civilToday: day),
      );
      // The destination is still current, despite the now-frozen January 2 key.
      final today = _right(await edits.observe(second, first.id));
      final renewed = _right(
        await edits.move(today, floating, civilToday: day),
      );
      clock = DateTime.utc(2030, 1, 5);
      final third = _right(
        await edits.applyAll(second, initial.rule, civilToday: day + 1),
      );
      clock = DateTime.utc(2030, 1, 4);
      final old = _right(await edits.observe(third, first.id));
      expect(old.version, renewed.version);
      expect(
        _editFailure(await edits.move(old, destinationOn(6), civilToday: day))
            .reason,
        ScheduleEditError.protected,
      );
    },
  );

  test('whole-series edits preserve identical history with cold, partial and warm caches', () async {
    // Clone only the owner and schedule identity into three isolated databases.
    // The January 4 edit changes wall minute (hence origin), but January 2–3
    // must always come from revision 1, even if those windows were never read.
    final past = _window(DateTime.utc(2030, 1, 2), DateTime.utc(2030, 1, 4));
    final profile = identity.currentUser!;
    // Every clone uses its own in-memory executor rather than sharing a DB.
    final previousWarningSetting =
        driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
      () => driftRuntimeOptions.dontWarnAboutMultipleDatabases =
          previousWarningSetting,
    );
    List<ScheduleOccurrence>? baseline;
    for (final cachedDays in [0, 1, 2]) {
      final isolated = ZamaanDatabase(NativeDatabase.memory());
      final isolatedStore = SqlStore(isolated);
      final local = DriftLocalIdentity(isolatedStore);
      try {
        await isolated.initialize();
        await local.setCurrentUser(profile);
        await isolated.customStatement(
          "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Read',0,1,'medium','pending',0)",
          [profile.id],
        );
        var now = DateTime.utc(2030, 1, 4);
        final repository = DriftScheduleRepository(
          WorkRecordAccess(isolatedStore, local, clock: () => now),
        );
        final old = _right(
          await repository.create(
            id: 'cache-order',
            target: task,
            rule: _daily(_point(540)),
          ),
        );
        final cached = cachedDays == 0
            ? <ScheduleOccurrence>[]
            : _right(
                await repository.materialize(
                  old,
                  _window(
                    DateTime.utc(2030, 1, 2),
                    DateTime.utc(2030, 1, 2 + cachedDays),
                  ),
                ),
              );
        final next = _right(await repository.editAll(old, _daily(_point(600))));
        final count = await isolatedStore
            .select('SELECT count(*) AS total FROM scheduled_occurrences')
            .getSingle();
        expect(
          count.read<int>('total'),
          cachedDays,
          reason: 'Edit must not eagerly materialize history.',
        );
        final history = _right(await repository.materialize(next, past));
        expect(history.take(cachedDays), cached);
        expect(history.map((item) => item.startsAt), [
          DateTime.utc(2030, 1, 2, 9),
          DateTime.utc(2030, 1, 3, 9),
        ]);
        expect(history.map((item) => item.scheduleRevision), [1, 1]);
        baseline ??= history;
        expect(
          history,
          baseline,
          reason: 'Cache order must not affect IDs or results.',
        );

        // A subsequent edit only freezes the newly elapsed portion of r2.
        now = DateTime.utc(2030, 1, 5);
        final third = _right(
          await repository.editAll(next, _daily(_point(660))),
        );
        final all = _right(await repository.materialize(third, january));
        expect(all.take(2), history);
        expect(all.map((item) => item.scheduleRevision), [1, 1, 2, 3]);
        expect(all.skip(2).map((item) => item.startsAt), [
          DateTime.utc(2030, 1, 4, 10),
          DateTime.utc(2030, 1, 5, 11),
        ]);
      } finally {
        await local.dispose();
        await isolated.close();
      }
    }
  });

  test(
    'floating Jalali history keeps its original calendar and anchored count',
    () async {
      const jalali = ScheduleCalendar.jalali;
      final anchor = CivilDate(1408, 1, 1);
      final start = anchor.dayNumber(jalali);
      final today = start + 5;
      // The supplied civil edit day and the injected clock use the same frame.
      clock = DateTime.utc(1970).add(Duration(days: today));
      final old = _right(
        await schedules.create(
          id: 'jalali-float-cut',
          target: child,
          rule: RecurrenceRule(
            calendar: jalali,
            anchor: anchor,
            time: const ScheduleTime.date(),
            frequency: RecurrenceFrequency.daily,
            interval: 2,
            invalidDatePolicy: InvalidDatePolicy.skip,
            occurrenceLimit: 2,
          ),
        ),
      );
      final next = _right(
        await edits.applyAll(
          old,
          RecurrenceRule(
            calendar: _calendar,
            anchor: _calendar.dateFromDayNumber(start),
            time: const ScheduleTime.date(),
            frequency: RecurrenceFrequency.daily,
            interval: 1,
            invalidDatePolicy: InvalidDatePolicy.skip,
            occurrenceLimit: 7,
          ),
          civilToday: today,
        ),
      );
      final all = await generate(
        next,
        MaterializationWindow(
          from: DateTime.utc(2030),
          until: DateTime.utc(2031),
          civilFrom: start,
          civilUntil: today + 3,
        ),
      );
      expect(all.map((item) => item.placement.civilDay), [
        start,
        start + 2,
        today,
        today + 1,
      ]);
      expect(all.map((item) => item.original!.calendar), [
        jalali,
        jalali,
        _calendar,
        _calendar,
      ]);
      expect(all.map((item) => item.scheduleRevision), [1, 1, 2, 2]);
      expect(all.map((item) => item.placement.startsAt), everyElement(isNull));
    },
  );

  test('uncached follow-device history uses its explicit named context after travel', () async {
    final old = await create(
      'frozen-device-cut',
      _daily(ScheduleTime.point(540, ScheduleZoneMode.device)),
    );
    clock = DateTime.utc(2030, 1, 4);
    device.name = 'Europe/Paris';
    // A live zone alone does not establish historical context. The caller
    // must supply it before the command can freeze an uncached prefix.
    final unspecified = _editFailure(
      await edits.applyAll(old, _daily(_point(600))),
    );
    expect(unspecified.reason, ScheduleEditError.timezone);
    expect(_right(await schedules.revisionsFor(old)), [old]);
    final next = _right(
      await edits.applyAll(
        old,
        _daily(_point(600)),
        historicalDeviceZone: 'Europe/Paris',
      ),
    );
    device.name = 'America/New_York';
    final reads = device.reads;
    final history = await generate(
      next,
      _window(DateTime.utc(2030, 1, 2), DateTime.utc(2030, 1, 4)),
    );
    expect(history.map((item) => item.startsAt), [
      DateTime.utc(2030, 1, 2, 8),
      DateTime.utc(2030, 1, 3, 8),
    ]);
    expect(
      history.map((item) => item.placement.resolvedTimezone),
      everyElement('Europe/Paris'),
    );
    expect(history.map((item) => item.scheduleRevision), [1, 1]);
    expect(
      device.reads,
      reads,
      reason: 'Frozen history needs no live zone read.',
    );
  });

  test(
    'split preview rejects the same invalid anchor as confirmation',
    () async {
      final old = await create('preview-anchor', _daily(_point(540)));
      final existing = await generate(old);
      final cut = existing[2];
      final invalid = _editFailure(
        await edits.previewFuture(old, cut.id, _daily(_point(600))),
      );
      expect(invalid.reason, ScheduleEditError.invalid);
      expect(invalid.message, contains('precedes the original split slot'));
      expect(_right(await schedules.revisionsFor(old)), [old]);

      // Keep the accepted replacement anchored at the original cut. Preview
      // adjusts the count; confirmation can apply it without any intervening write.
      final rule = RecurrenceRule(
        calendar: _calendar,
        anchor: cut.original!.date,
        time: _point(600),
        frequency: RecurrenceFrequency.daily,
        interval: 1,
        invalidDatePolicy: InvalidDatePolicy.skip,
      );
      final preview = _right(await edits.previewFuture(old, cut.id, rule));
      final next = _right(await edits.applyFuture(preview));
      final after = await generate(next);
      expect(after.take(2), existing.take(2));
      expect(after.skip(2).map((item) => item.startsAt), [
        DateTime.utc(2030, 1, 4, 10),
        DateTime.utc(2030, 1, 5, 10),
      ]);
    },
  );

  test('a valid preview becomes stale when a sibling exception changes its suffix plan', () async {
    final old = await create('preview-sibling', _daily(_point(540)));
    final existing = await generate(old);
    final preview = _right(
      await edits.previewFuture(old, existing[1].id, old.rule),
    );
    // The cut itself is unchanged, and the rule still admits the sibling.
    // Confirming must nevertheless reject the now-different reviewed plan.
    _right(
      await edits.skip(_right(await edits.observe(old, existing.last.id))),
    );
    expect(
      _editFailure(await edits.applyFuture(preview)).reason,
      ScheduleEditError.stale,
    );
    expect(_right(await schedules.revisionsFor(old)), [old]);
  });

  test(
    'whole-series edit rejects a non-contiguous DST cut without writing',
    () async {
      // At 07:15 UTC, New York's gap-shifted 02:16 is still future, but
      // 03:00 is elapsed. A single nominal boundary cannot encode both.
      final old = await create(
        'dst-cut',
        RecurrenceRule(
          calendar: _calendar,
          anchor: CivilDate(2030, 3, 10),
          time: _point(0, 'America/New_York'),
          frequency: RecurrenceFrequency.interval,
          interval: 1,
          intervalUnit: RecurrenceStepUnit.minutes,
          invalidDatePolicy: InvalidDatePolicy.skip,
        ),
      );
      clock = DateTime.utc(2030, 3, 10, 7, 15);
      final error = _editFailure(await edits.applyAll(old, old.rule));
      expect(error.reason, ScheduleEditError.ambiguous);
      expect(_right(await schedules.revisionsFor(old)), [old]);
      expect(await stored(), 0);
    },
  );

  test('move, skip and restore preserve one slot and reject stale tokens after restore', () async {
    final series = await create(
      'edit-child',
      _daily(_point(540), count: 1),
      child,
    );
    final original = (await generate(series)).single;
    final observed = _right(await edits.observe(series, original.id));
    // Both endpoints use New York's real transition. The start is before the
    // spring gap and the end moves forward; the nominal slot still says Jan 2.
    final destination = ScheduleDestination(
      date: CivilDate(2030, 3, 9),
      calendar: _calendar,
      time: ScheduleTime.range(
        minuteOfDay: 23 * 60,
        endMinute: 210,
        endsNextDay: true,
        zoneMode: ScheduleZoneMode.fixed,
        timezoneId: 'America/New_York',
      ),
    );
    final moved = _right(await edits.move(observed, destination));
    expect(moved.version, 1);
    expect(moved.occurrence.original, original.original);
    expect(moved.occurrence.startsAt, DateTime.utc(2030, 3, 10, 4));
    expect(moved.occurrence.placement.endsAt, DateTime.utc(2030, 3, 10, 7, 30));
    expect(await generate(series), isEmpty);
    final destinationWindow = _window(
      DateTime.utc(2030, 3, 10),
      DateTime.utc(2030, 3, 11),
    );
    expect((await generate(series, destinationWindow)).single.id, original.id);

    final skipped = _right(await edits.skip(moved));
    expect(skipped.version, 2);
    expect(await generate(series, destinationWindow), isEmpty);
    final restored = _right(await edits.restore(skipped));
    expect(restored.version, 3);
    expect(restored.exception, isNull);
    expect(restored.occurrence, original);
    expect(
      _editFailure(await edits.skip(observed)).reason,
      ScheduleEditError.stale,
    );
    final again = _right(await edits.skip(restored));
    expect(again.version, 4);
    expect(
      _editFailure(await edits.restore(skipped)).reason,
      ScheduleEditError.stale,
    );
    expect(await stored(), 1);
  });

  test(
    'restoring a move uses the active base revision and current device zone',
    () async {
      final first = await create(
        'restore-effective',
        _daily(_point(540), count: 2),
      );
      final before = await generate(first);
      final selected = _right(await edits.observe(first, before.first.id));
      _right(
        await edits.move(
          selected,
          ScheduleDestination(
            date: CivilDate(2030, 1, 7),
            calendar: _calendar,
            time: _point(600, 'Europe/Paris'),
          ),
        ),
      );
      device.name = 'America/New_York';
      final next = _right(
        await edits.applyAll(
          first,
          _daily(ScheduleTime.point(540, ScheduleZoneMode.device), count: 2),
        ),
      );
      // The existing active move wins even when the base rule is reconciled.
      expect(
        (await generate(next)).single.startsAt,
        DateTime.utc(2030, 1, 3, 14),
      );
      final state = _right(await edits.observe(next, before.first.id));
      expect(state.occurrence.scheduleRevision, first.revision);
      expect(state.occurrence.placement.resolvedTimezone, 'Europe/Paris');
      final restored = _right(await edits.restore(state)).occurrence;
      expect(restored.id, before.first.id);
      expect(restored.nominalKey, before.first.nominalKey);
      expect(restored.scheduleRevision, next.revision);
      expect(restored.startsAt, DateTime.utc(2030, 1, 2, 14));
      expect((await generate(next)).first, restored);
    },
  );

  test(
    'split preview counts valid Gregorian slots before a moved cut',
    () async {
      // February and April have no 31st. The skipped January slot still
      // consumes one of the four valid slots before the May cut.
      final rule = RecurrenceRule(
        calendar: _calendar,
        anchor: CivilDate(2030, 1, 31),
        time: _point(540),
        frequency: RecurrenceFrequency.monthly,
        interval: 1,
        invalidDatePolicy: InvalidDatePolicy.skip,
        occurrenceLimit: 4,
      );
      final series = await create('ranked-split', rule);
      final horizon = _window(
        DateTime.utc(2030, 1, 1),
        DateTime.utc(2030, 8, 1),
      );
      final before = await generate(series, horizon);
      expect(before.map((item) => item.original!.date.month), [1, 3, 5, 7]);
      _right(
        await edits.skip(_right(await edits.observe(series, before.first.id))),
      );
      _right(
        await edits.move(
          _right(await edits.observe(series, before[2].id)),
          ScheduleDestination(
            date: CivilDate(2030, 6, 1),
            calendar: _calendar,
            time: _point(540),
          ),
        ),
      );
      final preview = _right(
        await edits.previewFuture(series, before[2].id, rule),
      );
      expect(preview.suffixCount, 2);
      expect(preview.rule.occurrenceLimit, 4);
      final next = _right(await edits.applyFuture(preview));
      final segments = _right(await schedules.segmentsFor(next));
      expect(segments.first.upperSlot, before[2].original!.coordinate);
      expect(segments.last.lowerSlot, before[2].original!.coordinate);
      expect(
        (await generate(next, horizon)).map((item) => item.id),
        before.skip(1).map((item) => item.id),
      );

      final shorter = _right(
        await edits.previewFuture(
          next,
          before[2].id,
          rule.withTermination(count: 1),
          inheritTermination: false,
        ),
      );
      expect(shorter.suffixCount, 1);
      expect(shorter.rule.occurrenceLimit, 3);
      final trimmed = _right(await edits.applyFuture(shorter));
      expect((await generate(trimmed, horizon)).map((item) => item.id), [
        before[1].id,
        before[2].id,
      ]);
    },
  );

  test('Jalali replacement interval and count open a new suffix without duplicating history', () async {
    final series = await create('cross-calendar', _daily(_point(540)));
    final before = await generate(series);
    _right(await schedules.completeOccurrence(before.first.id));
    const jalali = ScheduleCalendar.jalali;
    final anchor = jalali.dateFromDayNumber(
      CivilDate(2030, 1, 4).dayNumber(_calendar),
    );
    final nextRule = RecurrenceRule(
      calendar: jalali,
      anchor: anchor,
      time: _point(600),
      frequency: RecurrenceFrequency.interval,
      interval: 2,
      intervalUnit: RecurrenceStepUnit.days,
      invalidDatePolicy: InvalidDatePolicy.clamp,
    );
    final preview = _right(
      await edits.previewFuture(series, before[2].id, nextRule),
    );
    expect(preview.rule.calendar, jalali);
    expect(preview.rule.occurrenceLimit, 2);
    final next = _right(await edits.applyFuture(preview));
    final horizon = _window(DateTime.utc(2030, 1, 2), DateTime.utc(2030, 1, 7));
    final after = await generate(next, horizon);
    expect(after.first.id, before.first.id);
    expect(after.first.state, ScheduledOccurrenceState.completed);
    expect(after[1], before[1]);
    expect(after.skip(2).map((item) => item.original!.calendar), [
      jalali,
      jalali,
    ]);
    expect(after.skip(2).map((item) => item.startsAt), [
      DateTime.utc(2030, 1, 4, 10),
      DateTime.utc(2030, 1, 6, 10),
    ]);
    final overlap = _window(DateTime.utc(2030, 1, 4), DateTime.utc(2030, 1, 7));
    expect(await generate(next, overlap), after.skip(2));
    expect(await generate(next, horizon), after);
  });

  test('bulk termination rejects removed overrides and preserves completed and elapsed rows', () async {
    final rule = _daily(_point(540));
    final series = await create('bulk-guards', rule);
    final original = await generate(series);
    _right(
      await edits.skip(_right(await edits.observe(series, original.last.id))),
    );
    final result = _editFailure(
      await edits.applyAll(series, rule.withTermination(count: 3)),
    );
    expect(result.reason, ScheduleEditError.ambiguous);
    expect(result.occurrenceId, original.last.id);
    _right(await schedules.completeOccurrence(original[1].id));
    clock = DateTime.utc(2030, 1, 2, 10);
    final next = _right(
      await edits.applyAll(series, _daily(_point(540, 'America/New_York'))),
    );
    final after = await generate(next);
    expect(after.first, original.first);
    expect(after[1].state, ScheduledOccurrenceState.completed);
    expect(after[1].placement, original[1].placement);
    expect(after[2].id, original[2].id);
    expect(after[2].startsAt, DateTime.utc(2030, 1, 4, 14));
    expect(
      _editFailure(
        await edits.skip(_right(await edits.observe(next, original.first.id))),
      ).reason,
      ScheduleEditError.protected,
    );
  });

  test('competing edits and stale split previews cannot overwrite the winning exception or revision', () async {
    final rule = _daily(_point(540));
    final series = await create('racing-edits', rule);
    final original = await generate(series);
    final slot = original[2];
    final preview = _right(await edits.previewFuture(series, slot.id, rule));
    final observed = _right(await edits.observe(series, slot.id));
    final results = await Future.wait([
      edits.skip(observed),
      edits.skip(observed),
    ]);
    expect(results.where((result) => result.isRight()), hasLength(1));
    expect(
      _editFailure(results.singleWhere((result) => result.isLeft())).reason,
      ScheduleEditError.stale,
    );
    expect(
      _editFailure(await edits.applyFuture(preview)).reason,
      ScheduleEditError.stale,
    );
    final revisions = await Future.wait([
      edits.applyAll(series, _daily(_point(540, 'Asia/Tehran'))),
      edits.applyAll(series, _daily(_point(540, 'Europe/Paris'))),
    ]);
    expect(revisions.where((result) => result.isRight()), hasLength(1));
    expect(
      _editFailure(revisions.singleWhere((result) => result.isLeft())).reason,
      ScheduleEditError.stale,
    );
  });

  test(
    'confirmed edits retain session and goal links across timing changes',
    () async {
      // Future slots can already have real activity. Neither occurrence is
      // complete or elapsed, so it is the association alone that protects it.
      final series = await create('linked-edits', _daily(_point(540)));
      final before = await generate(series);
      final timers = DriftTimeTrackingRepository(access);
      final goals = DriftTaskGoalRepository(access);
      _right(
        await timers.start(
          sessionId: 'live',
          target: task,
          occurrenceId: before.first.id,
        ),
      );
      _right(await goals.createUnit(QuantityUnit(id: 'pages', label: 'Pages')));
      final goal = _right(
        await goals.create(
          id: 'target',
          target: task,
          scope: TaskGoalScope.occurrence,
          value: QuantityGoalTarget(minorUnits: 10, unitId: 'pages'),
        ),
      );
      _right(
        await goals.record(
          GoalProgressRecord(
            id: 'delta',
            goalId: goal.id,
            goalRevision: goal.revision,
            occurrenceId: before[1].id,
            delta: 3,
            recordedAt: clock,
          ),
        ),
      );
      for (final item in before.take(2)) {
        expect(
          _editFailure(
            await edits.skip(_right(await edits.observe(series, item.id))),
          ).reason,
          ScheduleEditError.protected,
        );
      }
      final next = _right(
        await edits.applyAll(series, _daily(_point(540, 'Europe/Paris'))),
      );
      final after = await generate(next);
      expect(after.take(2), before.take(2));
      expect(after[2].id, before[2].id);
      expect(after[2].startsAt, DateTime.utc(2030, 1, 4, 8));
      expect((await timers.watchActive().first)?.occurrenceId, before.first.id);
      final progress = await sql
          .select('SELECT occurrence_id,delta_value FROM goal_progress')
          .getSingle();
      expect(progress.read<String>('occurrence_id'), before[1].id);
      expect(progress.read<int>('delta_value'), 3);
    },
  );

  test(
    'inherited inclusive end keeps its civil day across a Jalali split',
    () async {
      final oldEnd = CivilDate(2030, 1, 5);
      final series = await create(
        'end-calendar',
        _daily(_point(540)).withTermination(end: oldEnd),
      );
      final old = await generate(series);
      const jalali = ScheduleCalendar.jalali;
      final replacement = RecurrenceRule(
        calendar: jalali,
        anchor: jalali.dateFromDayNumber(
          CivilDate(2030, 1, 4).dayNumber(_calendar),
        ),
        time: _point(540),
        frequency: RecurrenceFrequency.daily,
        interval: 1,
        invalidDatePolicy: InvalidDatePolicy.skip,
      );
      final preview = _right(
        await edits.previewFuture(series, old[2].id, replacement),
      );
      expect(preview.suffixCount, isNull);
      expect(
        preview.rule.inclusiveEndDate!.dayNumber(jalali),
        oldEnd.dayNumber(_calendar),
      );
      final applied = _right(await edits.applyFuture(preview));
      final horizon = _window(
        DateTime.utc(2030, 1, 2),
        DateTime.utc(2030, 1, 8),
      );
      final after = await generate(applied, horizon);
      expect(after.take(2), old.take(2));
      expect(after.last.startsAt, DateTime.utc(2030, 1, 5, 9));
      expect(after, hasLength(4));
    },
  );

  test('failed restoration and failed revision publication roll back all writes', () async {
    final series = await create('edit-rollback', _daily(_point(540)));
    final original = await generate(series);
    final selected = _right(await edits.observe(series, original.first.id));
    final skipped = _right(await edits.skip(selected));
    // Fail after the restoration has written its base placement and tombstone.
    await database.customStatement(
      '''CREATE TRIGGER reject_restore BEFORE DELETE ON schedule_exceptions
      BEGIN SELECT RAISE(ABORT,'restore failed'); END''',
    );
    expect((await edits.restore(skipped)).isLeft(), isTrue);
    final unchanged = _right(await edits.observe(series, original.first.id));
    expect(unchanged.version, skipped.version);
    expect(unchanged.exception, isNotNull);
    await database.customStatement('DROP TRIGGER reject_restore');
    _right(await edits.restore(skipped));
    // Fail at projection update after the new rule and segment were inserted.
    // January 2 is now elapsed, so the rollback also covers its frozen cut.
    clock = DateTime.utc(2030, 1, 2, 10);
    await database.customStatement('''CREATE TRIGGER reject_projection BEFORE UPDATE OF start_ms ON scheduled_occurrences
      BEGIN SELECT RAISE(ABORT,'projection failed'); END''');
    expect(
      (await edits.applyAll(
        series,
        _daily(_point(540, 'Europe/Paris')),
      )).isLeft(),
      isTrue,
    );
    expect(_right(await schedules.revisionsFor(series)), [series]);
    expect(
      _right(await schedules.segmentsFor(series)).single.historical,
      isFalse,
    );
    expect(await generate(series), original);
  });

  test(
    'unsupported or collapsed edits fail until a valid placement is chosen',
    () async {
      final series = await create('invalid-edits', _daily(_point(540)));
      final before = await generate(series);
      final state = _right(await edits.observe(series, before.first.id));
      final unsupported = _editFailure(
        await edits.move(
          state,
          ScheduleDestination(
            date: CivilDate(2500, 2, 1),
            calendar: _calendar,
            time: _point(540, 'America/New_York'),
          ),
        ),
      );
      expect(unsupported.reason, ScheduleEditError.timezone);
      final collapsed = _editFailure(
        await edits.move(
          state,
          ScheduleDestination(
            date: CivilDate(2030, 3, 10),
            calendar: _calendar,
            time: ScheduleTime.range(
              minuteOfDay: 150,
              endMinute: 210,
              endsNextDay: false,
              zoneMode: ScheduleZoneMode.fixed,
              timezoneId: 'America/New_York',
            ),
          ),
        ),
      );
      expect(collapsed.reason, ScheduleEditError.invalid);
      final invalidRule = RecurrenceRule.once(
        calendar: _calendar,
        anchor: CivilDate(2500, 2, 1),
        time: _point(540, 'America/New_York'),
      );
      expect(
        _editFailure(await edits.applyAll(series, invalidRule)).reason,
        ScheduleEditError.timezone,
      );
      expect((await generate(series)), before);
      await identity.setCurrentUser(null);
      await identity.setCurrentUser(
        UserEntity.createLocal(displayName: 'Unrelated'),
      );
      expect(
        _editFailure(await edits.skip(state)).reason,
        ScheduleEditError.notFound,
      );
    },
  );

  test('once and recurring floating schedules preserve calendar and target identity', () async {
    // Both calendars share the window axis, not the original coordinate.
    final once = await create(
      'task-once',
      RecurrenceRule.once(
        calendar: _calendar,
        anchor: CivilDate(2030, 2, 28),
        time: const ScheduleTime.date(),
      ),
    );
    final clamped = await create(
      'child-monthly',
      RecurrenceRule(
        calendar: _calendar,
        anchor: CivilDate(2030, 1, 31),
        time: const ScheduleTime.date(),
        frequency: RecurrenceFrequency.monthly,
        interval: 1,
        invalidDatePolicy: InvalidDatePolicy.clamp,
      ),
      child,
    );
    const jalali = ScheduleCalendar.jalali;
    final day = CivilDate(2030, 2, 28).dayNumber(_calendar);
    final jalaliDate = jalali.dateFromDayNumber(day);
    final other = await create(
      'child-jalali',
      RecurrenceRule(
        calendar: jalali,
        anchor: jalaliDate,
        time: const ScheduleTime.date(),
        frequency: RecurrenceFrequency.daily,
        interval: 1,
        invalidDatePolicy: InvalidDatePolicy.skip,
      ),
      child,
    );
    final window = _window(
      DateTime.utc(2030, 2, 28),
      DateTime.utc(2030, 3, 1),
      civilDay: day,
    );
    final results = [
      (await generate(once, window)).single,
      (await generate(clamped, window)).single,
      (await generate(other, window)).single,
    ];
    expect(
      results.map((item) => item.placement),
      List.filled(3, SchedulePlacement.date(day)),
    );
    expect(results[1].original!.date, CivilDate(2030, 2, 31));
    expect(results[2].original!.date, jalaliDate);
    expect(results[2].original!.calendar, jalali);
    expect(results.map((item) => item.id).toSet(), hasLength(3));
    expect(await generate(once, window), [results.first]);
    expect(_right(await schedules.forTarget(task)), [once]);
    expect(
      _right(await schedules.forTarget(child)),
      unorderedEquals([clamped, other]),
    );
    expect(device.reads, 0);
  });

  test(
    'overnight ranges intersect but exclude an end exactly at the boundary',
    () async {
      final series = await create(
        'overnight',
        RecurrenceRule.once(
          calendar: _calendar,
          anchor: CivilDate(2030, 1, 2),
          time: ScheduleTime.range(
            minuteOfDay: 23 * 60,
            endMinute: 60,
            endsNextDay: true,
            zoneMode: ScheduleZoneMode.fixed,
            timezoneId: 'Etc/UTC',
          ),
        ),
      );
      final nextDay = _window(
        DateTime.utc(2030, 1, 3),
        DateTime.utc(2030, 1, 3, 1),
      );
      final item = (await generate(series, nextDay)).single;
      expect(item.startsAt, DateTime.utc(2030, 1, 2, 23));
      expect(item.placement.endsAt, DateTime.utc(2030, 1, 3, 1));
      expect(
        await generate(
          series,
          _window(DateTime.utc(2030, 1, 3, 1), DateTime.utc(2030, 1, 3, 2)),
        ),
        isEmpty,
      );
      expect(device.reads, 0);
    },
  );

  test(
    'DST gaps and overlaps retain nominal minutes and a single canonical ID',
    () async {
      // Independent New York transition vectors for 2030.
      for (final (label, date, minute, instant) in [
        ('gap', CivilDate(2030, 3, 10), 150, DateTime.utc(2030, 3, 10, 7, 30)),
        (
          'overlap',
          CivilDate(2030, 11, 3),
          90,
          DateTime.utc(2030, 11, 3, 5, 30),
        ),
      ]) {
        final series = await create(
          label,
          RecurrenceRule.once(
            calendar: _calendar,
            anchor: date,
            time: _point(minute, 'America/New_York'),
          ),
        );
        final window = _window(instant, instant.add(const Duration(hours: 1)));
        final item = (await generate(series, window)).single;
        expect(item.original!.minuteOfDay, minute);
        expect(item.startsAt, instant);
        expect(await generate(series, window), [item]);
      }
      expect(await stored(), 2);
    },
  );

  test(
    'overlapping concurrent pages reuse stable IDs and never duplicate slots',
    () async {
      final series = await create('dense', _dense());
      final first = _window(
        DateTime.utc(2030, 1, 2),
        DateTime.utc(2030, 1, 2, 12),
      );
      final second = _window(
        DateTime.utc(2030, 1, 2, 10),
        DateTime.utc(2030, 1, 2, 18),
      );
      // Two repository instances deliberately share the actual database, not an
      // in-memory request lock. Snapshot races must converge at persistence.
      final other = DriftScheduleRepository(access);
      final results = await Future.wait([
        generate(series, first),
        other.materialize(series, second).then(_right),
      ]);
      expect(results.first, hasLength(720));
      expect(results.last, hasLength(480));
      expect(results.first.skip(600), results.last.take(120));
      expect(await stored(), 1080);
      expect(await generate(series, first), results.first);
    },
  );

  test(
    'selects the prefix and revised suffix at a skipped original cut',
    () async {
      final first = await create('split', _daily(_point(540)));
      final occurrences = await generate(first);
      final skipped = occurrences[1];
      _right(
        await schedules.overrideOccurrence(
          first,
          skipped.id,
          expectedVersion: null,
        ),
      );
      final next = _right(
        await schedules.reviseFrom(
          first,
          skipped.id,
          _daily(_point(540), count: 6),
        ),
      );
      expect(
        _failure(await schedules.materialize(first, january)),
        contains('changed'),
      );
      final placements = await generate(next);
      expect(placements.map((item) => item.scheduleRevision), [1, 2, 2]);
      expect(placements.map((item) => item.id), [
        occurrences[0].id,
        occurrences[2].id,
        occurrences[3].id,
      ]);
      expect(
        _right(await schedules.exceptionFor(skipped.id))!.destination,
        isNull,
      );
      expect(await stored(), 4);
    },
  );

  test('move enters a distant window and leaves its nominal window', () async {
    final series = await create(
      'move',
      _daily(const ScheduleTime.date(), count: 1),
    );
    final original = (await generate(series)).single;
    final moved = CivilDate(2030, 8, 1);
    final day = moved.dayNumber(_calendar);
    _right(
      await schedules.overrideOccurrence(
        series,
        original.id,
        expectedVersion: null,
        destination: ScheduleDestination(
          date: moved,
          calendar: _calendar,
          time: const ScheduleTime.date(),
        ),
        placement: SchedulePlacement.date(day),
        civilToday: CivilDate(
          clock.year,
          clock.month,
          clock.day,
        ).dayNumber(_calendar),
      ),
    );
    expect(await generate(series), isEmpty);
    final distant = _window(
      DateTime.utc(2030, 8, 1),
      DateTime.utc(2030, 8, 2),
      civilDay: day,
    );
    final result = (await generate(series, distant)).single;
    expect(result.id, original.id);
    expect(result.original, original.original);
    expect(await stored(), 1);
  });

  test('travel refreshes only future unprotected device projections and keeps activity', () async {
    final series = await create(
      'travel',
      _daily(ScheduleTime.point(540, ScheduleZoneMode.device), count: 5),
    );
    final horizon = _window(DateTime.utc(2030, 1, 2), DateTime.utc(2030, 1, 7));
    final before = await generate(series, horizon);
    final timers = DriftTimeTrackingRepository(access);
    final goals = DriftTaskGoalRepository(access);
    _right(
      await timers.start(
        sessionId: 's',
        target: task,
        occurrenceId: before[1].id,
      ),
    );
    _right(await goals.createUnit(QuantityUnit(id: 'pages', label: 'Pages')));
    final goal = _right(
      await goals.create(
        id: 'g',
        target: task,
        scope: TaskGoalScope.occurrence,
        value: QuantityGoalTarget(minorUnits: 10, unitId: 'pages'),
      ),
    );
    _right(
      await goals.record(
        GoalProgressRecord(
          id: 'p',
          goalId: goal.id,
          goalRevision: goal.revision,
          occurrenceId: before[2].id,
          delta: 3,
          recordedAt: clock,
        ),
      ),
    );
    _right(await schedules.completeOccurrence(before[3].id));
    clock = DateTime.utc(2030, 1, 2, 10);
    device.name = 'America/New_York';
    final after = await generate(series, horizon);
    expect(after.take(3), before.take(3));
    expect(after[3].state, ScheduledOccurrenceState.completed);
    expect(after[3].placement, before[3].placement);
    expect(after.last.startsAt, DateTime.utc(2030, 1, 6, 14));
    expect(after.last.id, before.last.id);
    expect((await timers.watchActive().first)?.occurrenceId, before[1].id);
    final progress = await sql
        .select('SELECT occurrence_id,delta_value FROM goal_progress')
        .getSingle();
    expect(progress.read<String>('occurrence_id'), before[2].id);
    expect(progress.read<int>('delta_value'), 3);
  });

  test('refreshes a device move into a window even when neither old coordinate is in it', () async {
    final series = await create('move-travel', _daily(_point(540), count: 1));
    final original = (await generate(series)).single;
    final destination = CivilDate(2030, 6, 3);
    final day = destination.dayNumber(_calendar);
    _right(
      await schedules.overrideOccurrence(
        series,
        original.id,
        expectedVersion: null,
        destination: ScheduleDestination(
          date: destination,
          calendar: _calendar,
          time: ScheduleTime.point(540, ScheduleZoneMode.device),
        ),
        placement: SchedulePlacement.timed(
          civilDay: day,
          startsAt: DateTime.utc(2030, 6, 3, 9),
          resolvedTimezone: 'Etc/UTC',
        ),
      ),
    );
    device.name = 'America/New_York';
    final movedIn = _window(
      DateTime.utc(2030, 6, 3, 13),
      DateTime.utc(2030, 6, 3, 14),
    );
    final result = (await generate(series, movedIn)).single;
    expect(result.startsAt, DateTime.utc(2030, 6, 3, 13));
    expect(result.id, original.id);
    expect(result.original, original.original);
    device.name = 'Etc/UTC';
    expect(await generate(series, movedIn), isEmpty);
    expect(_right(await schedules.exceptionFor(original.id))!.version, 1);
  });

  test(
    'zone changes during planning discard stale snapshots; unknown names fail',
    () async {
      final series = await create(
        'snapshot',
        _daily(ScheduleTime.point(540, ScheduleZoneMode.device)),
      );
      device.name = 'America/New_York';
      device.firstSample = 'Etc/UTC';
      expect(
        (await generate(series)).first.startsAt,
        DateTime.utc(2030, 1, 2, 14),
      );
      expect(device.reads, 4);
      device.name = 'Invalid/Device';
      expect(
        _failure(await schedules.materialize(series, january)),
        contains('Unknown'),
      );
      expect(await stored(), 4);
    },
  );

  test(
    'completion during zone discovery cannot rewrite protected history',
    () async {
      final series = await create(
        'race-complete',
        _daily(ScheduleTime.point(540, ScheduleZoneMode.device), count: 2),
      );
      final before = await generate(series);
      final entering = Completer<void>();
      final resume = Completer<void>();
      device.name = 'America/New_York';
      device.holdNext = () async {
        entering.complete();
        await resume.future;
      };
      final request = generate(series);
      await entering.future;
      try {
        _right(await schedules.completeOccurrence(before.first.id));
      } finally {
        resume.complete();
      }
      final results = await request;
      expect(results.first.state, ScheduledOccurrenceState.completed);
      expect(results.first.placement, before.first.placement);
      expect(results.last.id, before.last.id);
      expect(results.last.startsAt, DateTime.utc(2030, 1, 3, 14));
    },
  );

  test('post-2038 named recurrence materializes and edits without changing identity', () async {
    final series = await create(
      'extended-horizon',
      RecurrenceRule.once(
        calendar: _calendar,
        anchor: CivilDate(2040, 3, 11),
        time: _point(150, 'America/New_York'),
      ),
    );
    final horizon = _window(
      DateTime.utc(2040, 3, 11),
      DateTime.utc(2040, 3, 12),
    );
    final original = (await generate(series, horizon)).single;
    expect(original.startsAt, DateTime.utc(2040, 3, 11, 7, 30));
    final moved = _right(
      await edits.move(
        _right(await edits.observe(series, original.id)),
        ScheduleDestination(
          date: CivilDate(2040, 11, 4),
          calendar: _calendar,
          time: _point(90, 'America/New_York'),
        ),
      ),
    );
    expect(moved.occurrence.id, original.id);
    expect(moved.occurrence.nominalKey, original.nominalKey);
    expect(moved.occurrence.startsAt, DateTime.utc(2040, 11, 4, 5, 30));
    expect(await generate(series, horizon), isEmpty);
  });

  test('unsupported 2500 projection rolls back the entire refresh', () async {
    final series = await create(
      'horizon',
      RecurrenceRule(
        calendar: _calendar,
        anchor: CivilDate(2499, 12, 31),
        time: ScheduleTime.point(540, ScheduleZoneMode.device),
        frequency: RecurrenceFrequency.daily,
        interval: 1,
        invalidDatePolicy: InvalidDatePolicy.skip,
        occurrenceLimit: 2,
      ),
    );
    final window = _window(
      DateTime.utc(2499, 12, 31),
      DateTime.utc(2500, 1, 2),
    );
    final before = await generate(series, window);
    device.name = 'America/New_York';
    expect(
      _failure(await schedules.materialize(series, window)),
      contains('coverage'),
    );
    expect(
      await schedules
          .watchPlacements(
            window.from,
            window.until,
            civilFrom: window.civilFrom,
            civilUntil: window.civilUntil,
          )
          .first,
      before,
    );
    device.name = 'Etc/UTC';
    expect(await generate(series, window), before);
  });

  test(
    'an interrupted later page rolls back earlier rows and can be retried',
    () async {
      final series = await create('atomic', _dense());
      final window = _window(
        DateTime.utc(2030, 1, 2),
        DateTime.utc(2030, 1, 2, 12),
      );
      final observer = StreamIterator(
        schedules.watchPlacements(
          window.from,
          window.until,
          civilFrom: window.civilFrom,
          civilUntil: window.civilUntil,
        ),
      );
      addTearDown(observer.cancel);
      expect(await observer.moveNext(), isTrue);
      expect(observer.current, isEmpty);
      // Fail after 600 successful statements in the same commit, rather than
      // rejecting during nominal computation.
      await database.customStatement(
        '''CREATE TRIGGER fail_late BEFORE INSERT ON scheduled_occurrences
      WHEN NEW.original_slot LIKE '%/0600' BEGIN SELECT RAISE(ABORT,'test failure'); END''',
      );
      expect((await schedules.materialize(series, window)).isLeft(), isTrue);
      expect(await stored(), 0);
      await database.customStatement('DROP TRIGGER fail_late');
      final recovered = await generate(series, window);
      expect(recovered, hasLength(720));
      expect(await observer.moveNext(), isTrue);
      expect(observer.current, recovered);
      expect(await stored(), 720);
      final oversized = _window(
        DateTime.utc(2030, 1, 2),
        DateTime.utc(2030, 3, 1),
      );
      expect(
        _failure(await schedules.materialize(series, oversized)),
        contains('budget'),
      );
      expect(await stored(), 720);
    },
  );

  test(
    'rejects opaque legacy identity even outside the requested window',
    () async {
      final series = await create('legacy', _daily(_point(540)));
      await database.customStatement(
        """INSERT INTO scheduled_occurrences(id,owner_id,schedule_id,schedule_revision,nominal_key,start_ms,resolved_timezone,status)
         VALUES ('opaque',?,'legacy',1,'opaque-key',0,'Etc/UTC','completed')""",
        [identity.userId],
      );
      expect(
        _failure(await schedules.materialize(series, january)),
        contains('reconciliation'),
      );
      expect(await stored(), 1);
    },
  );

  test(
    'rejects a foreign owner or a forged target before generation',
    () async {
      final series = await create('private', _daily(_point(540)));
      final forged = ScheduleDefinition(
        id: series.id,
        ownerId: series.ownerId,
        revision: series.revision,
        target: child,
        rule: series.rule,
      );
      expect((await schedules.materialize(forged, january)).isLeft(), isTrue);
      await identity.setCurrentUser(null);
      await identity.setCurrentUser(
        UserEntity.createLocal(displayName: 'Other profile'),
      );
      expect((await schedules.materialize(series, january)).isLeft(), isTrue);
      expect(await stored(), 0);
    },
  );
}
