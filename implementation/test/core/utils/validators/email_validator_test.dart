import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/utils/validators/email_validator.dart';

void main() {
  group('EmailValidator.validate', () {
    test('accepts a well formed email and normalizes it', () {
      final result = EmailValidator.validate('  User.Name@Example.COM ');

      expect(result.isValid, isTrue);
      expect(result.email, 'user.name@example.com');
      expect(result.error, isNull);
    });

    test('rejects empty input', () {
      final result = EmailValidator.validate('   ');

      expect(result.isValid, isFalse);
      expect(result.error, EmailError.empty);
      expect(result.errorMessage, 'Email cannot be empty');
    });

    test('rejects emails longer than 254 characters', () {
      final result = EmailValidator.validate('${'a' * 250}@example.com');

      expect(result.error, EmailError.tooLong);
    });

    test('rejects malformed syntax', () {
      expect(EmailValidator.validate('no-at-sign').error, EmailError.invalidFormat);
      expect(EmailValidator.validate('user@domain').error, EmailError.invalidFormat);
      expect(EmailValidator.validate('user@@example.com').error, EmailError.invalidFormat);
    });

    test('rejects a local part longer than 64 characters', () {
      final result = EmailValidator.validate('${'a' * 65}@example.com');

      expect(result.error, EmailError.localPartTooLong);
    });

    test('rejects local parts with leading, trailing or consecutive dots', () {
      expect(EmailValidator.validate('.user@example.com').error, EmailError.invalidLocalPart);
      expect(EmailValidator.validate('user.@example.com').error, EmailError.invalidLocalPart);
      expect(EmailValidator.validate('us..er@example.com').error, EmailError.consecutiveDots);
    });

    test('rejects numeric and too short top level domains', () {
      expect(
        EmailValidator.validate('user@example.12', level: ValidationLevel.strict).error,
        EmailError.numericTld,
      );
      expect(
        EmailValidator.validate('user@example.c', level: ValidationLevel.strict).error,
        EmailError.invalidTld,
      );
      expect(EmailValidator.validate('user@example.c').error, EmailError.invalidFormat);
    });

    test('rejects disposable domains only when the check is enabled', () {
      expect(EmailValidator.validate('user@mailinator.com').error, EmailError.disposable);
      expect(
        EmailValidator.validate('user@mailinator.com', checkDisposable: false).isValid,
        isTrue,
      );
    });

    test('suggests a correction for common domain typos', () {
      final result = EmailValidator.validate('user@gmial.com');

      expect(result.isValid, isTrue);
      expect(result.suggestions, contains('Did you mean gmail.com?'));
    });

    test('rfc level rejects emails containing comments', () {
      final result = EmailValidator.validate(
        'user(comment)@example.com',
        level: ValidationLevel.rfc,
      );

      expect(result.isValid, isFalse);
    });
  });

  group('EmailValidator.isValid', () {
    test('uses the basic level by default', () {
      expect(EmailValidator.isValid('a@b.c'), isTrue);
      expect(EmailValidator.isValid('a@b.c', level: ValidationLevel.standard), isFalse);
    });

    test('rejects empty and overlong input', () {
      expect(EmailValidator.isValid(''), isFalse);
      expect(EmailValidator.isValid('${'a' * 250}@example.com'), isFalse);
    });
  });

  group('EmailValidator.parse', () {
    test('splits the email into its parts', () {
      final parts = EmailValidator.parse('User@Mail.Example.com');

      expect(parts.localPart, 'user');
      expect(parts.domain, 'mail.example.com');
      expect(parts.tld, 'com');
      expect(parts.domainParts, ['mail', 'example', 'com']);
    });

    test('throws when there is no @', () {
      expect(() => EmailValidator.parse('invalid'), throwsA(isA<FormatException>()));
    });
  });

  group('EmailValidationExtension', () {
    test('delegates to the validator', () {
      expect('user@example.com'.isValidEmail(), isTrue);
      expect('user@example.com'.validateEmail().isValid, isTrue);
      expect('user@example.com'.parseEmail().domain, 'example.com');
    });
  });

  test('validateWithDomainCheck returns the syntactic result unchanged', () async {
    expect((await EmailValidator.validateWithDomainCheck('user@example.com')).isValid, isTrue);
    expect((await EmailValidator.validateWithDomainCheck('nope')).error, EmailError.invalidFormat);
  });
}
