import 'time_session.dart';

/// Half-open UTC accounting window. Null bounds mean unrestricted time.
/// Calendar selection resolves civil boundaries before constructing this value.
final class TimeAccountingWindow {
  /// Creates a window; supplied bounds must describe a nonempty interval.
  const TimeAccountingWindow({this.start, this.end});

  /// Inclusive lower instant, or null for an unbounded past.
  final DateTime? start;

  /// Exclusive upper instant, or null for an unbounded future.
  final DateTime? end;

  /// Intersects a closed effective record without modifying its original or
  /// corrections. A zero-credit record remains visible at its start instant
  /// but contributes zero; touching positive intervals do not intersect.
  ({int start, int end})? clip(TimeHistoryEntry entry) {
    final closed = entry.endsAt;
    if (closed == null) return null;
    final first = entry.startsAt.microsecondsSinceEpoch;
    final last = closed.microsecondsSinceEpoch;
    final lower = start?.microsecondsSinceEpoch;
    final upper = end?.microsecondsSinceEpoch;
    if (last < first) {
      throw StateError('Effective time interval has reversed boundaries.');
    }
    if (first == last) {
      if ((lower != null && first < lower) ||
          (upper != null && first >= upper)) {
        return null;
      }
      return (start: first, end: last);
    }
    final from = lower != null && first < lower ? lower : first;
    final until = upper != null && last > upper ? upper : last;
    return from < until ? (start: from, end: until) : null;
  }

  /// Selects intersecting records; open records are informational only.
  /// An open record starting inside the window remains visible even when the
  /// clock is inconsistent. Earlier open records are included if the observed
  /// current instant has reached the window. No open duration is credited.
  bool includes(TimeHistoryEntry entry, DateTime now) {
    if (entry.endsAt != null) return clip(entry) != null;
    final first = entry.startsAt;
    final upper = end;
    final lower = start;
    return (upper == null || first.isBefore(upper)) &&
        (lower == null || !first.isBefore(lower) || !now.isBefore(lower));
  }
}

/// Exact read-only arithmetic and union coverage of effective closed records.
/// Values use BigInt microseconds so even very long retained histories cannot
/// overflow an integer aggregate. No values are written into goals or timers.
final class TimeCoverage {
  /// Creates the exact aggregate after clipping and merging intervals.
  const TimeCoverage.totals(this.recordedMicros, this.uniqueMicros);

  /// Clips each effective interval, sums its length, then merges the union.
  /// Sorting by start gives O(n log n) time and O(n) temporary storage; nested,
  /// duplicate and touching intervals require no per-second enumeration.
  factory TimeCoverage.fromEntries(
    Iterable<TimeHistoryEntry> entries, {
    TimeAccountingWindow window = const TimeAccountingWindow(),
  }) {
    final slices = <({int start, int end})>[];
    var recorded = BigInt.zero;
    for (final entry in entries) {
      final slice = window.clip(entry);
      if (slice == null) continue;
      recorded += BigInt.from(slice.end) - BigInt.from(slice.start);
      if (slice.start != slice.end) slices.add(slice);
    }
    slices.sort((a, b) => a.start.compareTo(b.start));
    var unique = BigInt.zero;
    if (slices.isNotEmpty) {
      var start = slices.first.start;
      var end = slices.first.end;
      for (final slice in slices.skip(1)) {
        // Extending a union never adds a nested interval a second time.
        if (slice.start <= end) {
          if (slice.end > end) end = slice.end;
        } else {
          unique += BigInt.from(end) - BigInt.from(start);
          start = slice.start;
          end = slice.end;
        }
      }
      unique += BigInt.from(end) - BigInt.from(start);
    }
    return TimeCoverage.totals(recorded, unique);
  }

  /// Computes only the arithmetic total in O(n) time without sorting a union.
  /// Used by history and source sums, which do not need separate coverage.
  static BigInt recordedOnly(
    Iterable<TimeHistoryEntry> entries, {
    TimeAccountingWindow window = const TimeAccountingWindow(),
  }) {
    var result = BigInt.zero;
    for (final entry in entries) {
      final slice = window.clip(entry);
      if (slice != null) {
        result += BigInt.from(slice.end) - BigInt.from(slice.start);
      }
    }
    return result;
  }

  /// Arithmetic sum of the clipped closed records, counting each association.
  final BigInt recordedMicros;

  /// Length of the union of clipped closed records, across all associations.
  final BigInt uniqueMicros;

  /// Repeated coverage (multiplicity beyond the first), not just the duration
  /// during which at least two records coexist.
  BigInt get duplicatedMicros => recordedMicros - uniqueMicros;
}
