import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/utils/validators/birthdate_validator.dart';

void main() {
  group('validateBirthdate', () {
    test('rejects null', () {
      const DateTime? birthdate = null;
      final result = birthdate.validateBirthdate();

      expect(result.isValid, isFalse);
      expect(result.errorMessage, 'Birthdate is required');
    });

    test('rejects a future date', () {
      final result = DateTime.now().add(const Duration(days: 1)).validateBirthdate();

      expect(result.isValid, isFalse);
      expect(result.errorMessage, 'Birthdate cannot be in the future');
    });

    test('accepts an age inside the allowed range', () {
      final now = DateTime.now();
      final result = DateTime(now.year - 30, now.month, now.day).validateBirthdate();

      expect(result.isValid, isTrue);
      expect(result.errorMessage, isNull);
    });

    test('rejects an age below minAge', () {
      final now = DateTime.now();
      final result = DateTime(now.year - 10, now.month, now.day).validateBirthdate(minAge: 18);

      expect(result.isValid, isFalse);
      expect(result.errorMessage, 'You are too young');
    });

    test('rejects an age above maxAge', () {
      final now = DateTime.now();
      final result = DateTime(now.year - 130, now.month, now.day).validateBirthdate();

      expect(result.isValid, isFalse);
      expect(result.errorMessage, 'You are too old');
    });

    test('treats a birthday later this year as not yet reached', () {
      final now = DateTime.now();
      final almost18 = DateTime(now.year - 18, now.month, now.day).add(const Duration(days: 1));

      expect(almost18.validateBirthdate(minAge: 18).isValid, isFalse);
    });
  });
}
