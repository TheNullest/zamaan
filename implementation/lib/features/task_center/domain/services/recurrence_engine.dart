import '../entities/schedule/recurrence_rule.dart';
import '../entities/schedule/schedule_definition.dart';

/// One bounded page of original slots. Clamped slots retain their invalid
/// nominal day; [CivilDate.dayNumber] with clamp enabled gives their effective
/// civil date without performing zone or exception resolution.
final class RecurrencePage {
  /// Stores the original [slots], consumed work [examined] and continuation
  /// [next]. Only the engine constructs pages.
  RecurrencePage._(
    List<OriginalScheduleSlot> slots, {
    required this.examined,
    this.next,
  }) : slots = List.unmodifiable(slots);

  /// Valid slots in civil order, before applying manual exceptions.
  final List<OriginalScheduleSlot> slots;

  /// Number of candidates examined, including omitted invalid dates and any
  /// prefix needed to recover an exact valid-slot count.
  final int examined;

  /// Null when the requested window is complete. A page may be empty yet have
  /// a continuation; callers must follow this token rather than the last slot.
  final RecurrenceCursor? next;
}

/// Binds a continuation to its immutable rule, origin and civil window.
typedef _Query = ({
  RecurrenceRule rule,
  int originRevision,
  int from,
  int until,
});

/// Opaque in-memory continuation for the same nominal recurrence query.
final class RecurrenceCursor {
  /// Records the next candidate, not the last emitted slot, in [_query].
  const RecurrenceCursor._(this._query, this._index, this._valid);

  /// Identity of the query whose prefix has been examined.
  final _Query _query;

  /// First candidate index not yet examined in the anchored sequence.
  final int _index;

  /// Valid slots consumed before [_index] on count-limited rules; zero when
  /// the rule does not need a rank.
  final int _valid;
}

/// Deterministic Gregorian/Jalali nominal recurrence. Operates on one rule
/// and a stable origin; selects no effective segments, creates no projections
/// and never reads a clock, device zone, database or external state.
abstract final class RecurrenceEngine {
  /// Upper bound on examined candidates per invocation, not a series cutoff.
  static const maxBudget = 512;

  /// Wall-clock minutes per civil day; only used for nominal ordering.
  static const _minutesPerDay = 1440;

  /// Generates one page for the original [rule] and its stable [originRevision].
  /// The canonical absolute civil day bounds [fromDay] and [untilDay] use
  /// [CivilDate.dayNumber]; optional wall minutes narrow the half-open window
  /// for timed slots. Date-only windows require both minute offsets to be zero.
  ///
  /// Windows and inclusive end dates use the civil start after any clamp;
  /// returned [OriginalScheduleSlot] coordinates remain unclamped. Manual
  /// skips/moves are applied later, so their slots count here. Invalid dates
  /// under SKIP do not count.
  ///
  /// [budget] (1–[maxBudget]) limits candidates examined, even for empty
  /// pages. Pass [after] from the prior page with the same rule, origin and
  /// bounds; changing only the budget is allowed. Invalid ranges, opaque
  /// legacy rules and mismatched cursors throw [ArgumentError]. Windows can
  /// extend outside a rule's calendar range but must fit the supported common
  /// day-number axis (Gregorian 1–9999, including its exclusive final bound).
  static RecurrencePage generate({
    required RecurrenceRule rule,
    required int originRevision,
    required int fromDay,
    required int untilDay,
    int fromMinute = 0,
    int untilMinute = 0,
    int budget = maxBudget,
    RecurrenceCursor? after,
  }) {
    if (rule.time.shape == ScheduleShape.legacy || originRevision < 1) {
      throw ArgumentError(
        'Recurrence needs a structured rule and valid origin.',
      );
    }
    if (budget < 1 || budget > maxBudget) {
      throw ArgumentError.value(budget, 'budget', 'Expected 1–$maxBudget.');
    }
    final from = _windowPosition(fromDay, fromMinute);
    final until = _windowPosition(untilDay, untilMinute);
    if (from >= until ||
        (rule.time.shape == ScheduleShape.date &&
            (fromMinute != 0 || untilMinute != 0))) {
      throw ArgumentError('Invalid half-open civil recurrence window.');
    }
    final query = (
      rule: rule,
      originRevision: originRevision,
      from: from,
      until: until,
    );
    if (after != null && after._query != query) {
      throw ArgumentError(
        'Continuation belongs to a different recurrence query.',
      );
    }

    final sequence = _sequence(rule);
    // End dates include every wall minute on the last civil day. Tightening
    // the query before a rank scan avoids walking an irrelevant prefix.
    var effectiveUntil = until;
    if (rule.inclusiveEndDate case final end?) {
      final exclusive = (end.dayNumber(rule.calendar) + 1) * _minutesPerDay;
      if (exclusive < effectiveUntil) effectiveUntil = exclusive;
    }
    final start = sequence.lowerBound(from);
    final stop = sequence.lowerBound(effectiveUntil);
    if (start >= stop) return RecurrencePage._([], examined: 0);

    final limit = rule.occurrenceLimit;
    // Fixed/weekly patterns and clamped month patterns have no holes. Their
    // candidate index is already the count consumed. A counted SKIP pattern
    // that can hit a missing month day needs to recover rank from the anchor.
    final scanPrefix = limit != null && _needsSkipRank(rule, sequence);
    var index = after?._index ?? (scanPrefix ? 0 : start);
    var valid = after?._valid ?? (limit == null || scanPrefix ? 0 : start);
    var examined = 0;
    final slots = <OriginalScheduleSlot>[];
    while (index < stop &&
        examined < budget &&
        (limit == null || valid < limit)) {
      final current = index++;
      examined++;
      final candidate = sequence.at(current);
      // Advance the candidate index even on SKIP, but increment valid-slot
      // rank only when the rule actually produces a nominal occurrence.
      if (candidate == null) continue;
      if (limit != null) valid++;
      if (current < start) continue;
      slots.add(
        OriginalScheduleSlot(
          originRevision: originRevision,
          calendar: rule.calendar,
          date: candidate.date,
          minuteOfDay: candidate.minute,
        ),
      );
    }
    return RecurrencePage._(
      slots,
      examined: examined,
      next: index < stop && (limit == null || valid < limit)
          ? RecurrenceCursor._(query, index, valid)
          : null,
    );
  }

  /// Returns zero-based ranks for [slots] admitted by [rule], omitting absent
  /// slots. Count and inclusive-end limits apply; skips/moves stored by the
  /// application do not. Origin filtering is the caller's responsibility.
  ///
  /// Fixed and CLAMP patterns seek directly. For month/year SKIP patterns,
  /// a single ordered scan counts valid prefix candidates for all requested
  /// ranks. The scan is bounded by the supported calendar's number of months,
  /// even for rules spanning the entire supported civil axis.
  static Map<OriginalScheduleSlot, int> ranks(
    RecurrenceRule rule,
    Iterable<OriginalScheduleSlot> slots,
  ) {
    if (rule.time.shape == ScheduleShape.legacy) {
      throw ArgumentError('Slot ranks require a structured recurrence rule.');
    }
    final sequence = _sequence(rule);
    final ranked = <({OriginalScheduleSlot slot, int index})>[];
    final end = rule.inclusiveEndDate?.dayNumber(rule.calendar);
    for (final slot in slots) {
      if (slot.calendar != rule.calendar) continue;
      final day = slot.date.dayNumber(rule.calendar, clamp: true);
      if (end != null && day > end) continue;
      final position = day * _minutesPerDay + (slot.minuteOfDay ?? 0);
      final index = sequence.lowerBound(position);
      // The half-open minute interval ensures we never dereference a past-end
      // index. A clamped coordinate must also match its original month day.
      if (index == sequence.lowerBound(position + 1)) continue;
      final candidate = sequence.at(index);
      if (candidate?.date == slot.date &&
          candidate?.minute == slot.minuteOfDay) {
        ranked.add((slot: slot, index: index));
      }
    }

    final scanPrefix = _needsSkipRank(rule, sequence);
    if (scanPrefix) ranked.sort((a, b) => a.index.compareTo(b.index));
    var cursor = 0;
    var valid = 0;
    final ranks = <OriginalScheduleSlot, int>{};
    for (final entry in ranked) {
      // Do not count the queried slot in its own prefix rank.
      if (scanPrefix) {
        while (cursor < entry.index) {
          if (sequence.at(cursor++) != null) valid++;
        }
      }
      final rank = scanPrefix ? valid : entry.index;
      final limit = rule.occurrenceLimit;
      if (limit == null || rank < limit) ranks[entry.slot] = rank;
    }
    return ranks;
  }

  /// Detects when candidate index and valid rank can diverge.
  static bool _needsSkipRank(RecurrenceRule rule, _Sequence sequence) =>
      sequence is _MonthSequence &&
      sequence._skipInvalid &&
      rule.anchor.day > (rule.calendar == ScheduleCalendar.gregorian ? 28 : 29);

  /// Validates a civil window coordinate before multiplication, both to bound
  /// the common calendar axis and to prevent integer overflow on malformed input.
  static int _windowPosition(int day, int minute) {
    final calendar = ScheduleCalendar.gregorian;
    final last = calendar.lastDayNumber;
    if (day < calendar.firstDayNumber ||
        day > last + 1 ||
        minute < 0 ||
        minute >= _minutesPerDay ||
        (day == last + 1 && minute != 0)) {
      throw ArgumentError('Window bound is outside the supported civil range.');
    }
    return day * _minutesPerDay + minute;
  }

  /// Dispatches only the approved single-unit grammars. A once-only rule
  /// uses one effectively unreachable second period on the supported axis.
  static _Sequence _sequence(RecurrenceRule rule) {
    final frequency = rule.frequency;
    final unit = rule.intervalUnit;
    final repeat = rule.interval ?? 1;
    final monthScale = switch ((frequency, unit)) {
      (RecurrenceFrequency.monthly, _) ||
      (RecurrenceFrequency.interval, RecurrenceStepUnit.months) => 1,
      (RecurrenceFrequency.yearly, _) ||
      (RecurrenceFrequency.interval, RecurrenceStepUnit.years) => 12,
      _ => null,
    };
    if (monthScale != null) return _MonthSequence(rule, repeat, monthScale);

    const day = _minutesPerDay;
    const week = 7 * day;
    final anchor = rule.anchor.dayNumber(rule.calendar);
    final minute = rule.time.minuteOfDay;
    final selectedWeeks = frequency == RecurrenceFrequency.weekly;
    // Day 0 is Thursday (1970-01-01), so this is zero on ISO Monday.
    final daysFromMonday = (anchor + 3) % 7;
    final anchorOffset = selectedWeeks ? daysFromMonday * day : 0;
    final origin = anchor * day + (minute ?? 0) - anchorOffset;
    final exclusive = (rule.calendar.lastDayNumber + 1) * day;
    final offsets = selectedWeeks
        ? (rule.weekdays.map((weekday) => (weekday - 1) * day).toList()..sort())
        : const [0];
    final unitMinutes = switch ((frequency, unit)) {
      (null, _) => exclusive - origin + 1,
      (RecurrenceFrequency.weekly, _) ||
      (RecurrenceFrequency.interval, RecurrenceStepUnit.weeks) => week,
      (RecurrenceFrequency.daily, _) ||
      (RecurrenceFrequency.interval, RecurrenceStepUnit.days) => day,
      (RecurrenceFrequency.interval, RecurrenceStepUnit.hours) => 60,
      (RecurrenceFrequency.interval, RecurrenceStepUnit.minutes) => 1,
      _ => throw StateError('Unsupported recurrence grammar.'),
    };
    return _WallSequence(
      calendar: rule.calendar,
      timed: minute != null,
      origin: origin,
      period: _boundedStep(repeat, unitMinutes, exclusive - origin),
      offsets: offsets,
      beforeAnchor: offsets.where((offset) => offset < anchorOffset).length,
      exclusive: exclusive,
    );
  }
}

/// Saturates a positive stride beyond [span]. A larger interval cannot yield
/// another supported candidate, so there is no need to multiply and overflow.
int _boundedStep(int repeat, int multiplier, int span) {
  if (repeat < 1 || multiplier < 1) {
    throw ArgumentError('A recurrence step must advance.');
  }
  return repeat > span ~/ multiplier ? span + 1 : repeat * multiplier;
}

/// Raw coordinates for a valid candidate before it is given a stable origin.
typedef _Candidate = ({CivilDate date, int? minute});

/// Indexable anchored sequence. Invalid month candidates occupy an examined
/// index (but no valid-slot rank) so pagination can advance through them.
sealed class _Sequence {
  /// Candidate index at or after [position], or the exclusive sequence length.
  /// Missing month days are ordered by their hypothetical clamped placement.
  int lowerBound(int position);

  /// Reads the candidate at a valid [index], or null for a skipped month day.
  _Candidate? at(int index);
}

/// A fixed number of nominal wall minutes per period, with one or more
/// sorted positions per period. Weekly selectors share one active ISO week.
final class _WallSequence implements _Sequence {
  /// Uses [period] and sorted [offsets] relative to [origin], cutting the
  /// leading [beforeAnchor] selectors and stopping at [exclusive].
  const _WallSequence({
    required this.calendar,
    required this.timed,
    required this.origin,
    required this.period,
    required this.offsets,
    required this.beforeAnchor,
    required this.exclusive,
  });

  /// Calendar used when converting an absolute day back to coordinates.
  final ScheduleCalendar calendar;

  /// Whether returned candidates have an original wall-clock minute.
  final bool timed;

  /// Civil minute position of the first period boundary.
  final int origin;

  /// Positive nominal minute step, including inactive weeks between periods.
  final int period;

  /// Sorted offsets from each period boundary, in wall minutes.
  final List<int> offsets;

  /// Selectors earlier than the anchor in the first week; never counted.
  final int beforeAnchor;

  /// Exclusive civil minute bound of the calendar.
  final int exclusive;

  /// Seeks in constant work (at most seven weekday comparisons).
  @override
  int lowerBound(int position) {
    final bounded = position < exclusive ? position : exclusive;
    final distance = bounded - origin;
    if (distance <= 0) return 0;
    final elapsedPeriods = distance ~/ period;
    final remainder = distance % period;
    // Count only starts strictly before the boundary. An exact boundary
    // match remains the first eligible index of a half-open window.
    final index =
        elapsedPeriods * offsets.length +
        offsets.where((offset) => offset < remainder).length -
        beforeAnchor;
    return index < 0 ? 0 : index;
  }

  /// Computes from the original lattice, not yesterday's generated slot.
  @override
  _Candidate at(int index) {
    final raw = index + beforeAnchor;
    final position =
        origin +
        (raw ~/ offsets.length) * period +
        offsets[raw % offsets.length];
    final minute = position % RecurrenceEngine._minutesPerDay;
    // Subtract the nonnegative remainder before division: Dart's truncating
    // quotient alone would assign pre-1970 evening slots to the next day.
    final day = (position - minute) ~/ RecurrenceEngine._minutesPerDay;
    return (
      date: calendar.dateFromDayNumber(day),
      minute: timed ? minute : null,
    );
  }
}

/// Monthly/yearly sequence represented as stepped months. Always combines
/// the indexed month with the original anchor day, never a clamped result.
final class _MonthSequence implements _Sequence {
  /// Interprets [repeat] in [monthScale] months using [rule]'s original anchor.
  _MonthSequence(this.rule, int repeat, int monthScale)
    : _anchorMonth = (rule.anchor.year - 1) * 12 + rule.anchor.month - 1,
      _stride = _boundedStep(
        repeat,
        monthScale,
        rule.calendar.lastYear * 12 - 1,
      );

  /// Source calendar, anchor and validity policy.
  final RecurrenceRule rule;

  /// Zero-based index of the immutable anchor month.
  final int _anchorMonth;

  /// Positive month step, saturated only beyond the supported calendar.
  final int _stride;

  /// Whether invalid month dates must be omitted rather than clamped.
  bool get _skipInvalid => rule.invalidDatePolicy == InvalidDatePolicy.skip;

  /// Number of candidate months through the end of the supported calendar.
  int get _length =>
      (rule.calendar.lastYear * 12 - 1 - _anchorMonth) ~/ _stride + 1;

  /// Builds original coordinates from the anchor and [index].
  CivilDate _dateAt(int index) {
    final month = _anchorMonth + index * _stride;
    return CivilDate(month ~/ 12 + 1, month % 12 + 1, rule.anchor.day);
  }

  /// Binary search is safe even under SKIP: the hypothetical clamped dates
  /// are strictly increasing because each candidate is in a later month.
  @override
  int lowerBound(int position) {
    var low = 0;
    var high = _length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      final date = _dateAt(mid);
      final minute =
          date.dayNumber(rule.calendar, clamp: true) *
              RecurrenceEngine._minutesPerDay +
          (rule.time.minuteOfDay ?? 0);
      if (minute < position) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  /// Returns the original month day even when its placement is clamped.
  @override
  _Candidate? at(int index) {
    final date = _dateAt(index);
    if (_skipInvalid &&
        date.day > rule.calendar.daysInMonth(date.year, date.month)) {
      return null;
    }
    return (date: date, minute: rule.time.minuteOfDay);
  }
}
