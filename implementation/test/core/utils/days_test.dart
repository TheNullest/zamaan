import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/utils/days.dart';
import 'package:zamaan/shared/domain/enums/hive/week_day.dart';

void main() {
  test('weekDays contains every WeekDay exactly once', () {
    expect(weekDays.length, WeekDay.values.length);
    expect(weekDays, containsAll(WeekDay.values));
  });

  test('monthDays covers 1 to 31', () {
    expect(monthDays.length, 31);
    expect(monthDays.reduce((a, b) => a < b ? a : b), 1);
    expect(monthDays.reduce((a, b) => a > b ? a : b), 31);
  });
}
