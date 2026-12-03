// Typed operators vocabulary/labels. Declaring a value does not execute a workflow or
// establish ordinal persistence.
//
// filter_operator.dart
/// Legacy filter-operator vocabulary and text symbols; it does not interpolate or execute
/// production SQL.
enum FilterOperator {
  /// Equals variant of FilterOperator.
  equals('eq'),

  /// Not equals variant of FilterOperator.
  notEquals('neq'),

  /// Greater than variant of FilterOperator.
  greaterThan('gt'),

  /// Less than variant of FilterOperator.
  lessThan('lt'),

  /// Greater than or equal variant of FilterOperator.
  greaterThanOrEqual('gte'),

  /// Less than or equal variant of FilterOperator.
  lessThanOrEqual('lte'),

  /// Like variant of FilterOperator.
  like('like'),

  /// Ilike variant of FilterOperator.
  ilike('ilike'),

  /// In list variant of FilterOperator.
  inList('in'),

  /// Contains variant of FilterOperator.
  contains('cs'),

  /// Contains any variant of FilterOperator.
  containsAny('cd'),

  /// Is null variant of FilterOperator.
  isNull('is'),

  /// Is not null variant of FilterOperator.
  isNotNull('not.is');

  /// Creates FilterOperator from its explicit dependencies and values.
  const FilterOperator(this.symbol);

  /// Legacy display/query symbol represented by this operator case.
  final String symbol;
}

/// Typed operators vocabulary/labels. Declaring a value does not execute a workflow or
/// establish ordinal persistence.
enum LogicalOperator {
  /// And variant of LogicalOperator.
  and,

  /// Or variant of LogicalOperator.
  or,
}
