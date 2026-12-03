/// Pure formatting helpers retained for legacy domain labels.
extension DomainStringText on String {
  String toSentenceCase() =>
      isEmpty ? this : this[0].toUpperCase() + substring(1).toLowerCase();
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

extension DomainMinuteTime on int {
  DateTime toDateTimeForDate(DateTime date) =>
      DateTime(date.year, date.month, date.day, this ~/ 60, this % 60);
}
