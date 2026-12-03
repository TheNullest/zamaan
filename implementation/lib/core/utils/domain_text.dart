// Pure legacy label formatting isolated from Flutter; no recurrence/calendar arithmetic.
//
/// Pure formatting helpers retained for legacy domain labels.
extension DomainStringText on String {
  /// Returns the to sentence case representation using the explicit conversion below
  /// without persisting/mutating input.
  String toSentenceCase() =>
      isEmpty ? this : this[0].toUpperCase() + substring(1).toLowerCase();

  /// Parses an integer label and applies English ordinal suffixes; nonnumeric input returns
  /// the literal null text.
  String get getMonthDayWithOrdinalSuffix {
    final number = int.tryParse(this);
    if (number == null) return 'null';
    final lastTwo = number.abs() % 100;
    final suffix = lastTwo >= 11 && lastTwo <= 13
        ? 'th'
        : switch (number.abs() % 10) {
            1 => 'st',
            2 => 'nd',
            3 => 'rd',
            _ => 'th',
          };
    return '$number$suffix';
  }

  /// Parses slash/dash-separated date text and formats an English weekday/date label.
  /// Malformed input throws FormatException; no Jalali conversion occurs.
  String get toDateStringWithWeekDay {
    final date = DateTime.parse(replaceAll('/', '-'));
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return '${days[date.weekday - 1]}, ${date.year.toString().padLeft(4, '0')}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
  }
}

/// Pure legacy label formatting isolated from Flutter; no recurrence/calendar
/// arithmetic.
extension DomainMinuteTime on int {
  /// Treats this integer as total minutes on a local Gregorian date. DateTime normalization
  /// is retained; not a named-zone/DST resolver.
  DateTime toDateTimeForDate(DateTime date) =>
      DateTime(date.year, date.month, date.day, this ~/ 60, this % 60);
}
