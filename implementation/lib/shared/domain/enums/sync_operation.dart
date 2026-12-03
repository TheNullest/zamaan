// Typed sync operation vocabulary/labels. Declaring a value does not execute a workflow or
// establish ordinal persistence.
//
/// Typed sync operation vocabulary/labels. Declaring a value does not execute a workflow
/// or establish ordinal persistence.
enum SyncOperation {
  /// Initialize variant of SyncOperation.
  initialize, // One-time setup: replaces entire list
  /// Insert variant of SyncOperation.
  insert, // Adds new items dynamically
  /// Update variant of SyncOperation.
  update, // Updates existing items
}
