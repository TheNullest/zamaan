// Parses/formats exact minor-unit quantities without floating-point rounding; the accepted
// range is exact on native and JavaScript runtimes.
//
/// Converts Persian and Arabic-Indic digits and the Arabic decimal separator
/// to the same ungrouped ASCII grammar used for exact goal inputs. Other
/// punctuation, signs and internal whitespace are left for validation to reject.
String normalizeQuantityInput(String text) {
  final buffer = StringBuffer();
  for (final rune in text.trim().runes) {
    if (rune >= 0x06f0 && rune <= 0x06f9) {
      buffer.writeCharCode(0x30 + rune - 0x06f0);
    } else if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(0x30 + rune - 0x0660);
    } else if (rune == 0x066b) {
      buffer.write('.');
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// Parses a positive decimal at the unit's fixed scale (zero through six).
/// Accepts English, Persian and Arabic-Indic digits without rounding. Grouping,
/// signs, exponents, extra precision and out-of-range values are rejected.
int parseQuantity(String text, int decimalPlaces) {
  if (decimalPlaces < 0 || decimalPlaces > 6) {
    throw ArgumentError('Invalid measurement unit.');
  }
  final match = RegExp(r'^(\d+)(?:\.(\d+))?$')
      .firstMatch(normalizeQuantityInput(text));
  if (match == null || (match[2]?.length ?? 0) > decimalPlaces) {
    throw ArgumentError(
      'Enter a positive number with up to $decimalPlaces decimal places.',
    );
  }
  final digits = '${match[1]}${(match[2] ?? '').padRight(decimalPlaces, '0')}';
  final amount = BigInt.parse(digits);
  // Keep the same exact range on native and JavaScript platforms.
  if (amount <= BigInt.zero || amount > BigInt.from(9007199254740991)) {
    throw ArgumentError(
      'The amount must be positive and within the supported range.',
    );
  }
  return amount.toInt();
}

/// Formats signed exact minor units without floating-point rounding. Use
/// BigInt before taking the magnitude so the minimum native int cannot wrap.
String formatQuantity(int amount, int decimalPlaces) {
  if (decimalPlaces < 0 || decimalPlaces > 6) {
    throw ArgumentError('Invalid measurement unit.');
  }
  final digits = BigInt.from(amount)
      .abs()
      .toString()
      .padLeft(decimalPlaces + 1, '0');
  final sign = amount < 0 ? '-' : '';
  if (decimalPlaces == 0) return '$sign$digits';
  final split = digits.length - decimalPlaces;
  return '$sign${digits.substring(0, split)}.${digits.substring(split)}';
}
