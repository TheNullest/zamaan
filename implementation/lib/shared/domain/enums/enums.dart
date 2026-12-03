// Typed enums vocabulary/labels. Declaring a value does not execute a workflow or establish
// ordinal persistence.
//
export 'day_type.dart';
export 'goal_constraint.dart';
export 'interval_unit.dart';
export 'measurement_category.dart';
export 'measurement_unit.dart';
export 'occurrence_status.dart';
export 'os.dart';
export 'priority.dart';
export 'reference_type.dart';
export 'registration_status.dart';
export 'repetition_type.dart';
export 'schedule_type.dart';
export 'scheduled_time_mode.dart';
export 'sync_action.dart';
export 'task_status.dart';
export 'week_day.dart';

/// Legacy pointer/activation presentation states; spelling is retained for compatibility.
enum ButtonStates {
  /// Legacy exited pointer/activation presentation state.
  exited,

  /// Legacy hoverd pointer/activation presentation state.
  hoverd,

  /// Legacy tapped pointer/activation presentation state.
  tapped,

  /// Legacy tap down pointer/activation presentation state.
  tapDown,

  /// Legacy tap up pointer/activation presentation state.
  tapUp,

  /// Legacy long pressed pointer/activation presentation state.
  longPressed,

  /// Legacy long press start pointer/activation presentation state.
  longPressStart,

  /// Legacy long press end pointer/activation presentation state.
  longPressEnd,

  /// Legacy activated pointer/activation presentation state.
  activated,

  /// Legacy disabled pointer/activation presentation state.
  disabled,

  /// Legacy dragged pointer/activation presentation state.
  dragged,

  /// Legacy dropped pointer/activation presentation state.
  dropped,
}

/// Legacy task-tile size variants, not responsive layout constraints.
enum TaskTileSizes {
  /// Big task-tile presentation variant.
  big,

  /// Small task-tile presentation variant.
  small,
}
