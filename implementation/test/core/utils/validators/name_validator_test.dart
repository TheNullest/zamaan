import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/utils/validators/name_validator.dart';

void main() {
  group('NameValidator.validateFirstName', () {
    test('accepts a simple trimmed name', () {
      final result = NameValidator.validateFirstName('  Moien ');

      expect(result.isValid, isTrue);
      expect(result.name, 'Moien');
      expect(result.fieldName, 'First name');
    });

    test('rejects empty input', () {
      final result = NameValidator.validateFirstName('   ');

      expect(result.error, NameError.empty);
      expect(result.errorMessage, 'First name cannot be empty');
    });

    test('rejects names longer than maxLength', () {
      final result = NameValidator.validateFirstName('a' * 51);

      expect(result.error, NameError.tooLong);
      expect(result.errorMessage, 'First name cannot exceed 50 characters');
    });

    test('rejects names shorter than a custom minLength', () {
      final result = NameValidator.validateFirstName('Al', minLength: 3);

      expect(result.error, NameError.tooShort);
      expect(result.errorMessage, 'First name must be at least 3 characters');
    });

    test('rejects digits and special characters', () {
      expect(NameValidator.validateFirstName('Moien1').error, NameError.invalidCharacters);
      expect(NameValidator.validateFirstName('Moien!').error, NameError.invalidCharacters);
    });

    test('rejects spaces unless allowed', () {
      expect(NameValidator.validateFirstName('Mary Jane').error, NameError.invalidCharacters);
      expect(NameValidator.validateFirstName('Mary Jane', allowSpaces: true).isValid, isTrue);
    });

    test('rejects hyphens and apostrophes when disallowed', () {
      expect(NameValidator.validateFirstName('Mary-Anne').isValid, isTrue);
      expect(
        NameValidator.validateFirstName('Mary-Anne', allowHyphens: false).error,
        NameError.invalidCharacters,
      );
      expect(
        NameValidator.validateFirstName("O'Neil", allowApostrophes: false).error,
        NameError.invalidCharacters,
      );
    });

    test('rejects consecutive special characters', () {
      expect(NameValidator.validateFirstName('Mary--Anne').error, NameError.invalidPattern);
    });

    test('rejects trailing special characters', () {
      expect(NameValidator.validateFirstName('Anne-').error, NameError.invalidStructure);
      expect(NameValidator.validateFirstName("Anne'").error, NameError.invalidStructure);
    });

    test('rejects prohibited words, including custom ones', () {
      expect(NameValidator.validateFirstName('admin').error, NameError.prohibitedWord);
      expect(
        NameValidator.validateFirstName(
          'Zamaan',
          additionalProhibitedWords: {'zamaan'},
        ).error,
        NameError.prohibitedWord,
      );
    });
  });

  test('validateLastName allows spaces by default', () {
    expect(NameValidator.validateLastName('Van Der Berg').isValid, isTrue);
    expect(
      NameValidator.validateLastName('Van Der Berg', allowSpaces: false).error,
      NameError.invalidCharacters,
    );
  });

  test('validateName uses the supplied field name in messages', () {
    final result = NameValidator.validateName('', fieldName: 'Nickname');

    expect(result.errorMessage, 'Nickname cannot be empty');
  });

  test('quick checks mirror the full validation result', () {
    expect(NameValidator.isFirstNameValid('Moien'), isTrue);
    expect(NameValidator.isFirstNameValid('Mary Jane'), isFalse);
    expect(NameValidator.isLastNameValid('Van Der Berg'), isTrue);
  });

  group('formatName', () {
    test('capitalizes single, spaced and hyphenated names', () {
      expect(NameValidator.formatName('moien'), 'Moien');
      expect(NameValidator.formatName('  mary jane '), 'Mary Jane');
      expect(NameValidator.formatName('mary-anne'), 'Mary-Anne');
    });

    test('returns empty input unchanged', () {
      expect(NameValidator.formatName(''), '');
    });
  });

  group('getSuggestions', () {
    test('suggests formatting, space removal and digit removal', () {
      expect(
        NameValidator.getSuggestions('moien', 'First name'),
        contains('Consider formatting as "Moien"'),
      );
      expect(NameValidator.getSuggestions('mary  jane', 'First name'), contains('Remove extra spaces'));
      expect(
        NameValidator.getSuggestions('Moien1', 'First name'),
        contains('Remove numbers from First name'),
      );
    });

    test('has nothing to suggest for an already formatted name', () {
      expect(NameValidator.getSuggestions('Moien', 'First name'), isEmpty);
    });
  });

  group('NameValidationExtension', () {
    test('delegates to the validator', () {
      expect('Moien'.isValidFirstName, isTrue);
      expect('Van Der Berg'.isValidLastName, isTrue);
      expect('moien'.formattedName, 'Moien');
      expect('Moien'.validateFirstName().isValid, isTrue);
      expect('Van Der Berg'.validateLastName().isValid, isTrue);
    });
  });

  test('NameValidationResult serializes to json', () {
    final json = NameValidator.validateFirstName('Moien1').toJson();

    expect(json['isValid'], isFalse);
    expect(json['error'], 'invalidCharacters');
    expect(json['fieldName'], 'First name');
  });
}
