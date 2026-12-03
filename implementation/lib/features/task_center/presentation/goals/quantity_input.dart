// Parses/formats exact minor-unit quantities without floating-point rounding; the accepted
// range is exact on native and JavaScript runtimes.
//
/// Decimal input is converted exactly, without binary floating-point rounding.
int parseQuantity(String text, int decimalPlaces) {
  final match = RegExp(r'^(\d+)(?:\.(\d+))?$').firstMatch(text.trim());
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

/// Formats exact minor units at the specified scale without floating-point rounding.
String formatQuantity(int amount, int decimalPlaces) {
  final digits = amount.abs().toString().padLeft(decimalPlaces + 1, '0');
  final sign = amount < 0 ? '-' : '';
  if (decimalPlaces == 0) return '$sign$digits';
  final split = digits.length - decimalPlaces;
  return '$sign${digits.substring(0, split)}.${digits.substring(split)}';
}
