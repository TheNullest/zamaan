// Typed datasource policy vocabulary/labels. Declaring a value does not execute a workflow
// or establish ordinal persistence.
//
/// Legacy source-selection intent. The current composition uses local Drift and does not
/// implement remote fallback/synchronization.
enum DataSourcePolicy {
  /// Both category in the retained DataSourcePolicy vocabulary.
  both,

  /// Local only category in the retained DataSourcePolicy vocabulary.
  localOnly,

  /// Remote only category in the retained DataSourcePolicy vocabulary.
  remoteOnly,

  /// Local first category in the retained DataSourcePolicy vocabulary.
  localFirst,

  /// Remote first category in the retained DataSourcePolicy vocabulary.
  remoteFirst;

  /// Whether the is remote predicate below holds. This check alone does not authorize
  /// persistence or verify remote state.
  static bool isRemote(DataSourcePolicy policy) =>
      policy == DataSourcePolicy.both || policy == DataSourcePolicy.remoteOnly;

  /// Whether the is local predicate below holds. This check alone does not authorize
  /// persistence or verify remote state.
  static bool isLocal(DataSourcePolicy policy) =>
      policy == DataSourcePolicy.both || policy == DataSourcePolicy.localOnly;
}
