import 'package:flutter_test/flutter_test.dart';
import 'package:zamaan/core/utils/uuid.dart';

void main() {
  test('uuidGenerator returns a fresh valid v4 uuid on every call', () {
    final first = uuidGenerator;
    final second = uuidGenerator;

    expect(isValidUUID(first), isTrue);
    expect(isValidUUID(second), isTrue);
    expect(first, isNot(second));
  });

  test('isValidUUID rejects malformed values', () {
    expect(isValidUUID(''), isFalse);
    expect(isValidUUID('not-a-uuid'), isFalse);
    expect(isValidUUID('123e4567-e89b-12d3-a456-42661417400'), isFalse);
  });
}
