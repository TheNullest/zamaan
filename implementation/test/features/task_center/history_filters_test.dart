// Synthetic effective rows exercise presentation filtering without persistence.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/task_center/domain/entities/time_session.dart';
import 'package:zamaan/features/task_center/domain/entities/work_target.dart';
import 'package:zamaan/features/task_center/presentation/history/history_filters.dart';

/// Creates an isolated read model with an optional correction and open end.
TimeHistoryEntry _entry(
  String id,
  DateTime start, {
  DateTime? end,
  WorkTarget? target,
  List<TimeCorrection> corrections = const [],
}) => TimeHistoryEntry(
  original: TimeSegment(
    id: id,
    sessionId: 'session-$id',
    startsAt: start,
    endsAt: end,
  ),
  source: TimeRecordSource.manual,
  state: end == null ? TimerSessionState.running : TimerSessionState.stopped,
  targetLabel: 'Shared title',
  target: target,
  corrections: corrections,
);

/// Covers exact identity, corrected interval intersection, civil dates, stable
/// ordering and clipped totals independently of a live repository.
void main() {
  test(
    'date filters intersect corrected intervals and inclusive civil dates',
    () {
      final now = DateTime(2026, 12, 13, 12);
      final before = _entry(
        'before',
        DateTime(2026, 12, 6, 23),
        end: DateTime(2026, 12, 7, 1),
      );
      final edge = _entry(
        'edge',
        DateTime(2026, 12, 7),
        end: DateTime(2026, 12, 7, 1),
      );
      final corrected = _entry(
        'corrected',
        DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 1, 1),
        corrections: [
          TimeCorrection(
            revision: 1,
            startsAt: DateTime(2026, 12, 13, 23),
            endsAt: DateTime(2026, 12, 14, 1),
            reason: 'Correct date',
            createdAt: now,
          ),
        ],
      );
      final next = _entry(
        'next',
        DateTime(2026, 12, 14),
        end: DateTime(2026, 12, 14, 1),
      );
      final rows = [before, edge, corrected, next];
      final filtered = const HistoryFilter(period: HistoryPeriod.lastSeven)
          .apply(rows, now);
      expect(filtered.map((row) => row.original.id), [
        'corrected',
        'edge',
        'before',
      ]);
      expect(historyClosedDuration(filtered), '05:00:00');
      expect(
        historyClosedDuration(
          filtered,
          window: const HistoryFilter(period: HistoryPeriod.lastSeven)
              .window(now),
        ),
        '03:00:00',
      );
      final exact = HistoryFilter(
        period: HistoryPeriod.custom,
        range: DateTimeRange(
          start: DateTime(2026, 12, 13),
          end: DateTime(2026, 12, 13),
        ),
        jalali: true,
      ).apply(rows, now);
      expect(exact, [corrected]);
      expect(
        historyClosedDuration(
          exact,
          window: const HistoryFilter(period: HistoryPeriod.today).window(now),
        ),
        '01:00:00',
      );
      expect(
        const HistoryFilter(period: HistoryPeriod.today).apply(rows, now),
        exact,
      );
      expect(rows, [before, edge, corrected, next]);
    },
  );

  // Esfand 1403 includes a leap day. Explicit month calendars stay distinct
  // even when a report labels both windows in Jalali.
  test('Jalali month uses leap-day boundaries independent of display', () {
    final local = DateTime(2025, 3, 20, 12);
    final jalali = const HistoryFilter(period: HistoryPeriod.jalaliMonth);
    final gregorian = const HistoryFilter(
      period: HistoryPeriod.gregorianMonth,
      jalali: true,
    );
    expect(jalali.window(local).start, DateTime(2025, 2, 19).toUtc());
    expect(jalali.window(local).end, DateTime(2025, 3, 21).toUtc());
    expect(gregorian.window(local).start, DateTime(2025, 3, 1).toUtc());
    expect(gregorian.window(local).end, DateTime(2025, 4, 1).toUtc());
    expect(jalali.availableAt(DateTime(5000, 1, 1)), isFalse);
    expect(
      jalali.apply([
        _entry('outside', local, end: DateTime(2025, 3, 21)),
      ], DateTime(5000)),
      isEmpty,
    );
  });

  test(
    'exact target and standalone filtering never matches identical titles',
    () {
      final now = DateTime(2026, 12, 13, 12);
      final parent = _entry(
        'parent',
        now,
        end: now.add(const Duration(minutes: 5)),
        target: WorkTarget.task('same'),
      );
      final child = _entry(
        'child',
        now,
        end: now.add(const Duration(minutes: 8)),
        target: WorkTarget.subtask('same'),
      );
      final other = _entry('other', now, target: WorkTarget.task('other'));
      final standalone = _entry(
        'standalone',
        now,
        end: now.add(const Duration(minutes: 2)),
      );
      final rows = [parent, child, other, standalone];
      expect(
        HistoryFilter(target: WorkTarget.subtask('same')).apply(rows, now),
        [child],
      );
      expect(const HistoryFilter(standaloneOnly: true).apply(rows, now), [
        standalone,
      ]);
      expect(
        const HistoryFilter().apply(rows, now).map((row) => row.original.id),
        ['child', 'other', 'parent', 'standalone'],
      );
    },
  );

  test(
    'closed duration sum counts overlap, excludes open rows, truncates once',
    () {
      final from = DateTime.utc(2026, 12, 13);
      final first = _entry(
        'a',
        from,
        end: from.add(const Duration(minutes: 20, milliseconds: 600)),
      );
      final second = _entry(
        'b',
        from,
        end: from.add(const Duration(minutes: 30, milliseconds: 600)),
      );
      final open = _entry('open', from);
      expect(historyClosedDuration([first, second, open]), '00:50:01');
      expect(historyClosedDuration([open]), '00:00:00');
    },
  );
}
