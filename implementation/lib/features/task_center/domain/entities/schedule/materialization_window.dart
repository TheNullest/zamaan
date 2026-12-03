import 'recurrence_rule.dart';
import 'schedule_definition.dart';

/// Independent half-open UTC and civil bounds for one materialization request.
/// Timed ranges intersect the UTC interval; floating dates use civil ordinals.
final class MaterializationWindow {
  /// Requires increasing bounds, millisecond-aligned [from]/[until], and
  /// [civilFrom]/[civilUntil] on the supported Gregorian day-number axis
  /// (including the exclusive final day). Invalid input throws [ArgumentError].
  MaterializationWindow({
    required DateTime from,
    required DateTime until,
    required this.civilFrom,
    required this.civilUntil,
  }) : from = from.toUtc(),
       until = until.toUtc() {
    const calendar = ScheduleCalendar.gregorian;
    if (!until.isAfter(from) ||
        from.microsecond != 0 ||
        until.microsecond != 0 ||
        civilFrom < calendar.firstDayNumber ||
        civilUntil > calendar.lastDayNumber + 1 ||
        civilFrom >= civilUntil) {
      throw ArgumentError('Invalid materialization window.');
    }
  }

  /// Inclusive instant boundary, normalized to UTC without changing its value.
  final DateTime from;

  /// Exclusive instant boundary, normalized to UTC without changing its value.
  final DateTime until;

  /// Inclusive floating-day ordinal.
  final int civilFrom;

  /// Exclusive floating-day ordinal.
  final int civilUntil;

  /// Tests effective [placement], not its original slot or date of creation.
  bool includes(SchedulePlacement placement) {
    final start = placement.startsAt;
    if (start == null) {
      final day = placement.civilDay!;
      return day >= civilFrom && day < civilUntil;
    }
    return start.isBefore(until) &&
        (placement.endsAt?.isAfter(from) ?? !start.isBefore(from));
  }
}
