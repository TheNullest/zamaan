import 'package:drift/drift.dart';

/// Exact SQLite quantity aggregation independent of record insertion order.
abstract final class StoredQuantityTotal {
  /// Sums the signed high half and unsigned low half separately. This avoids
  /// overflowing a 64-bit accumulator while adding a credit before its offsetting
  /// correction. Each half fits comfortably for the supported archive ceiling.
  static const columns =
      'coalesce(sum(delta_value >> 32),0) AS quantity_high, '
      'coalesce(sum(delta_value & 4294967295),0) AS quantity_low';

  /// Combines the two aggregates with a wide accumulator before applying the
  /// caller's signed 64-bit result constraint.
  static BigInt read(QueryRow row) =>
      (BigInt.from(row.read<int>('quantity_high')) << 32) +
      BigInt.from(row.read<int>('quantity_low'));
}
