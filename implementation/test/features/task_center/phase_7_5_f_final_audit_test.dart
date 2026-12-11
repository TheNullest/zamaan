import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/data/database/sql_store.dart';
import 'package:zamaan/core/data/database/zamaan_database.dart'
    show ZamaanDatabase;
import 'package:zamaan/core/services/flutter/secure_storage.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/data/repositories/drift_schedule_repository.dart';
import 'package:zamaan/features/task_center/data/repositories/work_record_access.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/materialization_window.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/schedule_definition.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/domain/services/schedule_timezone.dart';
import 'package:zamaan/features/task_center/presentation/calendar/calendar_cubit.dart';
import 'package:zamaan/features/task_center/presentation/calendar/calendar_navigation.dart';
import 'package:zamaan/shared/data/repositories/drift_local_identity.dart';
import 'package:zamaan/shared/domain/entities/user_entity.dart';

/// Shared Gregorian day axis, independent of the host's local zone.
const _gregorian = ScheduleCalendar.gregorian;

/// Synthetic exact zone name shared by the controlled data releases.
const _name = 'America/New_York';

/// Unwraps success without hiding any unexpected repository failure.
T _right<T>(EResult<T> result) => result.fold(
  (failure) => throw StateError(failure.message),
  (value) => value,
);

/// Absolute civil ordinal of a UTC scalar, including dates before the epoch.
int _day(DateTime instant) {
  const scale = Duration.millisecondsPerDay;
  final value = instant.millisecondsSinceEpoch;
  return (value - value % scale) ~/ scale;
}

/// Independent civil and half-open instant bounds. Timed fixtures never use
/// the civil bounds for membership; date-only cases supply exact bounds.
MaterializationWindow _window(DateTime from, DateTime until) =>
    MaterializationWindow(
      from: from,
      until: until,
      civilFrom: _day(from),
      civilUntil: _day(until.subtract(const Duration(milliseconds: 1))) + 1,
    );

/// Captures an explicit device zone without touching OS settings.
final class _Device implements DeviceScheduleZoneProvider {
  /// Mutable snapshot source for the recovery scenario.
  String name = 'Etc/UTC';

  /// Returns the exact currently selected test identity.
  @override
  Future<String> capture() async => name;
}

/// Models immutable installed releases, not claims about actual IANA offsets.
final class _Dataset implements ScheduleTimezoneDatabase {
  /// Null means the named zone is unavailable in this release.
  const _Dataset(this.offset);

  /// One synthetic offset in milliseconds, or no available data.
  final int? offset;

  /// Exact-name lookup; no implicit UTC fallback when data is missing.
  @override
  ScheduleTimezoneRules? lookup(String id) {
    final value = offset;
    return id == _name && value != null ? _Rules(value) : null;
  }
}

/// A synthetic, single-period offset table used only to isolate refresh logic.
final class _Rules implements ScheduleTimezoneRules {
  /// Retains the release-specific [offset] in milliseconds.
  const _Rules(this.offset);

  /// Exact signed UTC offset in milliseconds.
  final int offset;

  /// Lower conservative bound equals the sole period's offset.
  @override
  int get minOffsetMillis => offset;

  /// Upper conservative bound equals the sole period's offset.
  @override
  int get maxOffsetMillis => offset;

  /// One unbounded period; does not consult the workstation clock.
  @override
  ({int offsetMillis, int? untilMillis}) periodAt(int utcMillis) =>
      (offsetMillis: offset, untilMillis: null);
}

/// One-shot transaction acquisition gate on the real SQLite store.
/// The test changes the clock or commits a competing command while planning
/// is complete but the first publication transaction has not yet started.
final class _Gate extends SqlStore {
  /// Shares the test database; no persistence operation is mocked.
  _Gate(super.database);

  /// Signals the first attempt at transaction acquisition.
  final entered = Completer<void>();

  /// Releases the first attempt after the competing action.
  final release = Completer<void>();

  /// Subsequent optimistic retries must not encounter the gate again.
  @override
  Future<T> transaction<T>(Future<T> Function() action) async {
    if (!entered.isCompleted) {
      entered.complete();
      await release.future;
    }
    return super.transaction(action);
  }
}

/// Isolated preferences for a real route-scoped calendar worker.
final class _Preferences implements FlutterSecureStorageWrapper {
  /// Stored values belong only to this fixture.
  final _values = <String, String>{};

  /// Reads the requested key without using platform plugins.
  @override
  Future<String?> read(String key) async => _values[key];

  /// Records a profile-specific value without changing occurrence storage.
  @override
  Future<void> write({required String key, required String value}) async {
    _values[key] = value;
  }
}

/// Bounded, fixed-zone range for synthetic data-update tests.
RecurrenceRule _fixedRange() => RecurrenceRule(
  calendar: _gregorian,
  anchor: CivilDate(2040, 1, 2),
  time: ScheduleTime.range(
    minuteOfDay: 540,
    endMinute: 600,
    endsNextDay: false,
    zoneMode: ScheduleZoneMode.fixed,
    timezoneId: _name,
  ),
  frequency: RecurrenceFrequency.daily,
  interval: 1,
  invalidDatePolicy: InvalidDatePolicy.skip,
  occurrenceLimit: 2,
);

/// Final-audit cross-layer gaps only. Existing R1 and inherited tests are
/// unchanged. Every fixture uses real isolated in-memory SQLite and public
/// repository APIs; these are not device, production or durability tests.
void main() {
  late ZamaanDatabase database;
  late SqlStore sql;
  late DriftLocalIdentity identity;
  late DateTime clock;
  late _Device device;
  late DriftScheduleRepository schedules;

  setUp(() async {
    clock = DateTime.utc(2029);
    device = _Device();
    database = ZamaanDatabase(NativeDatabase.memory());
    await database.initialize();
    sql = SqlStore(database);
    identity = DriftLocalIdentity(sql);
    await identity.load();
    await identity.setCurrentUser(UserEntity.createLocal(displayName: 'Audit'));
    await database.customStatement(
      "INSERT INTO tasks(id,owner_id,title,color_code,icon_code,priority_code,status_code,created_at_ms) VALUES ('task',?,'Audit',0,1,'medium','pending',0)",
      [identity.userId],
    );
    schedules = DriftScheduleRepository(
      WorkRecordAccess(sql, identity, clock: () => clock),
      deviceZone: device,
    );
  });

  tearDown(() async {
    await identity.dispose();
    await database.close();
  });

  /// Composes an alternate installed release over the same isolated store.
  DriftScheduleRepository release(int? offset, {SqlStore? store}) =>
      DriftScheduleRepository(
        WorkRecordAccess(store ?? sql, identity, clock: () => clock),
        timezones: _Dataset(offset),
        deviceZone: device,
      );

  /// Creates one owned schedule using the real repository contract.
  Future<ScheduleDefinition> create(
    String id,
    RecurrenceRule rule, {
    DriftScheduleRepository? repo,
  }) async => _right(
    await (repo ?? schedules).create(
      id: id,
      target: WorkTarget.task('task'),
      rule: rule,
    ),
  );

  /// Materializes the requested effective window atomically.
  Future<List<ScheduleOccurrence>> generate(
    ScheduleDefinition schedule,
    MaterializationWindow window, {
    DriftScheduleRepository? repo,
  }) async => _right(await (repo ?? schedules).materialize(schedule, window));

  /// Committed reactive membership with both independent bounds.
  Future<List<ScheduleOccurrence>> watched(
    MaterializationWindow window, {
    DriftScheduleRepository? repo,
  }) => (repo ?? schedules)
      .watchPlacements(
        window.from,
        window.until,
        civilFrom: window.civilFrom,
        civilUntil: window.civilUntil,
      )
      .first;

  /// Reads the complete owned scheduling graph, including hidden rows,
  /// immutable revisions, segment lineage and exception tokens.
  Future<List<Object?>> graph() async => [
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

  /// SQLite connection write count detects even no-op replay updates.
  Future<int> changes() async =>
      (await sql.select('SELECT total_changes() AS total').getSingle())
          .read<int>('total');

  test(
    'F-04 Paris second offset survives exact UTC query boundaries',
    () async {
      // Historical Paris mean time was UTC+00:09:21. A nominal 09:00
      // must not be rounded to an integral offset minute by persistence.
      clock = DateTime.utc(1899);
      final series = await create(
        'paris-second-offset',
        RecurrenceRule.once(
          calendar: _gregorian,
          anchor: CivilDate(1900, 1, 1),
          time: ScheduleTime.point(
            540,
            ScheduleZoneMode.fixed,
            timezoneId: 'Europe/Paris',
          ),
        ),
      );
      final instant = DateTime.utc(1900, 1, 1, 8, 50, 39);
      const tick = Duration(milliseconds: 1);
      expect(
        await generate(series, _window(instant.subtract(tick), instant)),
        isEmpty,
      );
      final exact = _window(instant, instant.add(tick));
      final rows = await generate(series, exact);
      expect(rows.single.startsAt, instant);
      expect(rows.single.original!.minuteOfDay, 540);
      expect(await watched(exact), rows);
      expect(await watched(_window(instant.subtract(tick), instant)), isEmpty);
      final before = await graph();
      final count = await changes();
      expect(await generate(series, exact), rows);
      expect(await graph(), before);
      expect(await changes(), count);
    },
  );

  test(
    'F-05 Apia dateline gap keeps two distinct nominal keys at one UTC instant',
    () async {
      // 2011-12-30 was omitted in Apia. Noon on both nominal Dec 30 and
      // Dec 31 resolves to Dec 30 22:00 UTC under the approved full-gap shift.
      clock = DateTime.utc(2011, 12, 1);
      final series = await create(
        'apia-dateline',
        RecurrenceRule(
          calendar: _gregorian,
          anchor: CivilDate(2011, 12, 30),
          time: ScheduleTime.point(
            720,
            ScheduleZoneMode.fixed,
            timezoneId: 'Pacific/Apia',
          ),
          frequency: RecurrenceFrequency.daily,
          interval: 1,
          invalidDatePolicy: InvalidDatePolicy.skip,
          occurrenceLimit: 2,
        ),
      );
      final instant = DateTime.utc(2011, 12, 30, 22);
      const tick = Duration(milliseconds: 1);
      expect(
        await generate(series, _window(instant.subtract(tick), instant)),
        isEmpty,
      );
      final exact = _window(instant, instant.add(tick));
      final rows = await generate(series, exact);
      expect(rows, hasLength(2));
      expect(rows.map((row) => row.id).toSet(), hasLength(2));
      expect(rows.map((row) => row.nominalKey).toSet(), hasLength(2));
      expect(rows.map((row) => row.original!.date.coordinate).toSet(), {
        '2011-12-30',
        '2011-12-31',
      });
      expect(rows.map((row) => row.startsAt), everyElement(instant));
      expect(
        rows.map((row) => row.placement.civilDay),
        everyElement(CivilDate(2011, 12, 31).dayNumber(_gregorian)),
      );
      final before = await graph();
      final count = await changes();
      final broad = _window(
        instant.subtract(const Duration(days: 1)),
        instant.add(const Duration(days: 1)),
      );
      expect(await generate(series, broad), rows);
      expect(await watched(exact), rows);
      expect(await graph(), before);
      expect(await changes(), count);
    },
  );

  for (final (label, offset, planned, decision, newStart) in [
    (
      'old start reached',
      -7200000,
      DateTime.utc(2040, 1, 2, 8),
      DateTime.utc(2040, 1, 2, 9),
      11,
    ),
    (
      'new start reached',
      7200000,
      DateTime.utc(2040, 1, 2, 6),
      DateTime.utc(2040, 1, 2, 7),
      7,
    ),
  ]) {
    test(
      'F-06 dataset refresh protects $label at transaction acquisition',
      () async {
        clock = planned;
        final old = release(0);
        final series = await create('clock-race', _fixedRange(), repo: old);
        final window = _window(
          DateTime.utc(2040, 1, 2),
          DateTime.utc(2040, 1, 4),
        );
        final before = await generate(series, window, repo: old);
        expect(before, hasLength(2));
        final gate = _Gate(database);
        final updated = release(offset, store: gate);
        final pending = updated.materialize(series, window);
        await gate.entered.future;
        // The sampled plan was eligible; the transaction must not publish the
        // first replacement once either its old or proposed start is reached.
        clock = decision;
        gate.release.complete();
        final after = _right(await pending);
        expect(after.first, before.first);
        expect(after.last.id, before.last.id);
        expect(after.last.nominalKey, before.last.nominalKey);
        expect(after.last.startsAt, DateTime.utc(2040, 1, 3, newStart));
        expect(
          after.last.placement.endsAt,
          DateTime.utc(2040, 1, 3, newStart + 1),
        );
        expect(await watched(window, repo: updated), after);
        final snapshot = await graph();
        final count = await changes();
        expect(await generate(series, window, repo: updated), after);
        expect(await graph(), snapshot);
        expect(await changes(), count);
      },
    );
  }

  test('F-07 competing completion between projection and transaction preserves history', () async {
    final old = release(0);
    final series = await create('complete-race', _fixedRange(), repo: old);
    final window = _window(DateTime.utc(2040, 1, 2), DateTime.utc(2040, 1, 4));
    final before = await generate(series, window, repo: old);
    final gate = _Gate(database);
    final updated = release(7200000, store: gate);
    final pending = updated.materialize(series, window);
    await gate.entered.future;
    try {
      _right(await old.completeOccurrence(before.first.id));
    } finally {
      gate.release.complete();
    }
    final after = _right(await pending);
    expect(after.first.id, before.first.id);
    expect(after.first.nominalKey, before.first.nominalKey);
    expect(after.first.placement, before.first.placement);
    expect(after.first.state, ScheduledOccurrenceState.completed);
    expect(after.last.id, before.last.id);
    expect(after.last.startsAt, DateTime.utc(2040, 1, 3, 7));
    expect(after.last.placement.endsAt, DateTime.utc(2040, 1, 3, 8));
    expect(await watched(window, repo: updated), after);
    final snapshot = await graph();
    final count = await changes();
    expect(await generate(series, window, repo: updated), after);
    expect(await graph(), snapshot);
    expect(await changes(), count);
  });

  test('F-08 unavailable same-name release is atomic and later release recovers ranges', () async {
    final old = release(0);
    final series = await create('missing-release', _fixedRange(), repo: old);
    final window = _window(DateTime.utc(2040, 1, 2), DateTime.utc(2040, 1, 4));
    final before = await generate(series, window, repo: old);
    _right(await old.completeOccurrence(before.first.id));
    final complete = await watched(window, repo: old);
    final snapshot = await graph();
    final count = await changes();
    final unavailable = release(null);
    final failure = await unavailable.materialize(series, window);
    expect(failure.isLeft(), isTrue);
    expect(await graph(), snapshot);
    expect(await changes(), count);
    expect(await watched(window, repo: unavailable), complete);
    final recovered = release(3600000);
    final after = await generate(series, window, repo: recovered);
    expect(after.first, complete.first);
    expect(after.last.id, complete.last.id);
    expect(after.last.nominalKey, complete.last.nominalKey);
    expect(after.last.startsAt, DateTime.utc(2040, 1, 3, 8));
    expect(after.last.placement.endsAt, DateTime.utc(2040, 1, 3, 9));
    expect(await watched(window, repo: recovered), after);
  });

  test('F-11 retired same-origin range reactivates without replacing identity or completed history', () async {
    final repo = release(0);
    final rule = _fixedRange();
    final series = await create('retired-reactivation', rule, repo: repo);
    final window = _window(DateTime.utc(2040, 1, 2), DateTime.utc(2040, 1, 4));
    final before = await generate(series, window, repo: repo);
    expect(before, hasLength(2));
    _right(await repo.completeOccurrence(before.first.id));
    final protected = (await watched(window, repo: repo)).first;
    expect(protected.state, ScheduledOccurrenceState.completed);

    // Change only the termination. The nominal sequence and origin survive
    // both confirmed revisions, so re-admitting the second slot must reuse
    // its original durable identity rather than insert a replacement row.
    final shrink = _right(
      await repo.previewAll(series, rule.withTermination(count: 1)),
    );
    final shortened = _right(await repo.editAllConfirmed(shrink));
    expect(await generate(shortened, window, repo: repo), [protected]);
    final retired = await sql.select(
      'SELECT retired FROM scheduled_occurrences WHERE id=?',
      [before.last.id],
    ).getSingle();
    expect(retired.read<int>('retired'), 1);
    final expand = _right(await repo.previewAll(shortened, rule));
    final extended = _right(await repo.editAllConfirmed(expand));
    final after = await generate(extended, window, repo: repo);
    expect(after, hasLength(2));
    expect(after.first, protected);
    expect(after.last.id, before.last.id);
    expect(after.last.nominalKey, before.last.nominalKey);
    expect(after.last.original, before.last.original);
    expect(after.last.placement, before.last.placement);
    expect(after.last.scheduleRevision, extended.revision);
    final active = await sql.select(
      'SELECT retired FROM scheduled_occurrences WHERE id=?',
      [before.last.id],
    ).getSingle();
    expect(active.read<int>('retired'), 0);
    expect(await watched(window, repo: repo), after);
    final snapshot = await graph();
    final count = await changes();
    expect(await generate(extended, window, repo: repo), after);
    expect(await graph(), snapshot);
    expect(await changes(), count);
  });

  test('F-09 calendar failure never publishes warm cache as success; explicit retry recovers', () async {
    final instant = DateTime.utc(2500, 1, 2, 12);
    final series = await create(
      'calendar-horizon',
      RecurrenceRule.once(
        calendar: _gregorian,
        anchor: CivilDate(2500, 1, 2),
        time: ScheduleTime.point(720, ScheduleZoneMode.device),
      ),
    );
    final seedWindow = _window(
      instant,
      instant.add(const Duration(milliseconds: 1)),
    );
    final initial = (await generate(series, seedWindow)).single;
    final before = await graph();
    final count = await changes();
    device.name = _name;
    // Select the local civil date containing the persisted UTC instant so the
    // regression does not assume the workstation's timezone.
    final navigation = CalendarNavigation(
      _Preferences(),
      identity,
      () => instant.toLocal(),
    );
    final calendar = CalendarCubit(schedules, navigation);
    try {
      final failed = await calendar.stream.firstWhere(
        (s) => s is! CalendarLoading,
      );
      expect(failed, isA<CalendarFailure>());
      expect((failed as CalendarFailure).message, contains('coverage'));
      expect(await graph(), before);
      expect(await changes(), count);
      device.name = 'Etc/UTC';
      final retry = calendar.stream.firstWhere((s) => s is! CalendarLoading);
      calendar.refresh();
      final result = await retry;
      expect(result, isA<CalendarRows>());
      final rows = result as CalendarRows;
      expect(rows.rows, [initial]);
      expect(rows.sources[series.id]!.definition, series);
      expect(await graph(), before);
      expect(await changes(), count);
    } finally {
      await calendar.close();
    }
  });

  for (final calendar in ScheduleCalendar.values) {
    test(
      'F-10 ${calendar.name} final supported civil day materializes and terminates',
      () async {
        final last = calendar.lastDayNumber;
        final anchor = calendar.dateFromDayNumber(last - 1);
        final series = await create(
          'calendar-end',
          RecurrenceRule(
            calendar: calendar,
            anchor: anchor,
            time: const ScheduleTime.date(),
            frequency: RecurrenceFrequency.daily,
            interval: 1,
            invalidDatePolicy: InvalidDatePolicy.skip,
            inclusiveEndDate: calendar.dateFromDayNumber(last),
          ),
        );
        // Epoch UTC is just an arithmetic day axis, not a floating placement.
        final epoch = DateTime.utc(1970);
        final end = epoch.add(Duration(days: last + 1));
        final finalDay = _window(epoch.add(Duration(days: last)), end);
        final tail = (await generate(series, finalDay)).single;
        expect(tail.original!.date, calendar.dateFromDayNumber(last));
        expect(tail.placement.civilDay, last);
        expect(tail.startsAt, isNull);
        final all = _window(epoch.add(Duration(days: last - 1)), end);
        final rows = await generate(series, all);
        expect(rows, hasLength(2));
        expect(rows.last, tail);
        expect(rows.map((r) => r.placement.civilDay), [last - 1, last]);
        expect(await watched(all), rows);
        final before = await graph();
        final count = await changes();
        expect(await generate(series, all), rows);
        expect(await graph(), before);
        expect(await changes(), count);
      },
    );
  }
}
