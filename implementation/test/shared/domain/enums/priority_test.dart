import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/shared/domain/enums/hive/interval_unit.dart';
import 'package:zamaan/shared/domain/enums/hive/priority.dart';
import 'package:zamaan/shared/domain/enums/hive/registration_status.dart';

void main() {
  group('Priority', () {
    test('is ordered from optional to critical', () {
      expect(Priority.values.first, Priority.optional);
      expect(Priority.values.last, Priority.critical);
      expect(Priority.high.index, greaterThan(Priority.low.index));
    });

    test('fromName is case insensitive and throws for unknown names', () {
      expect(Priority.fromName('MEDIUM'), Priority.medium);
      expect(() => Priority.fromName('urgent'), throwsException);
    });

    test('fromIndex returns the English or Persian name', () {
      expect(Priority.fromIndex(2), 'Medium');
      expect(Priority.fromIndex(3, inPersian: true), 'بالا');
      expect(() => Priority.fromIndex(Priority.values.length), throwsException);
    });

    test('name and nameInPersian', () {
      expect(Priority.high.name, 'High');
      expect(Priority.critical.nameInPersian, 'بحرانی');
    });
  });

  group('IntervalUnit', () {
    test('fromName is case insensitive and throws for unknown names', () {
      expect(IntervalUnit.fromName('weeks'), IntervalUnit.weeks);
      expect(IntervalUnit.fromName('YEARS'), IntervalUnit.years);
      expect(() => IntervalUnit.fromName('decades'), throwsException);
    });

    test('fromIndex returns the English or Persian name', () {
      expect(IntervalUnit.fromIndex(2), 'Days');
      expect(IntervalUnit.fromIndex(3, inPersian: true), 'هفته');
      expect(() => IntervalUnit.fromIndex(-1), throwsException);
    });

    test('name and nameInPersian', () {
      expect(IntervalUnit.months.name, 'Months');
      expect(IntervalUnit.days.nameInPersian, 'روز');
    });
  });

  group('RegistrationStatus', () {
    test('fromName is case and space insensitive', () {
      expect(RegistrationStatus.fromName('Registered'), RegistrationStatus.registered);
      expect(RegistrationStatus.fromName('UNREGISTERED'), RegistrationStatus.unregistered);
      expect(() => RegistrationStatus.fromName('banned'), throwsA(isA<FormatException>()));
    });

    test('fromIndex returns the sentence cased name', () {
      expect(RegistrationStatus.fromIndex(0), 'Unregistered');
      expect(RegistrationStatus.fromIndex(1), 'Registered');
      expect(() => RegistrationStatus.fromIndex(2), throwsException);
    });
  });
}
