// Loading, editable draft, committed success and failure states. Equality includes payloads;
// children are defensively copied.
//
import 'package:equatable/equatable.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';

/// Closed task-form lifecycle family used to distinguish loading, editing, success and
/// unrecoverable load error.
sealed class TaskFormState extends Equatable {
  /// Creates TaskFormState from its explicit dependencies and values. Copies supplied
  /// collections where the initializer makes them immutable.
  const TaskFormState();

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [];
}

/// Initial asynchronous task/child load has not supplied an editable draft.
final class TaskFormLoading extends TaskFormState {
  /// Creates TaskFormLoading from its explicit dependencies and values.
  const TaskFormLoading();
}

/// Draft validation feedback shared by the save workflow and field rendering.
const invalidWorkTitleMessage =
    'Enter a title of 1–100 characters for the task and each subtask.';

/// Editable task/child snapshot with save/error metadata. The child list is immutable but
/// business success still requires atomic persistence.
final class TaskFormLoaded extends TaskFormState {
  /// Creates TaskFormLoaded from its explicit dependencies and values.
  ///
  /// [subtasks]: Child drafts; project/category context remains on their parent.
  /// [isFormValid]: Presentation validity hint; save still validates the current draft.
  /// [isSaving]: Whether a draft mutation is in flight; input is disabled while true.
  /// [error]: User-visible failure; failed writes retain editable input.
  TaskFormLoaded({
    required this.task,
    List<SubtaskEntity> subtasks = const [],
    this.isFormValid = false,
    this.isSaving = false,
    this.error,
  }) : subtasks = List.unmodifiable(subtasks);

  /// Retained task component of this task form loaded value.
  final TaskEntity task;

  /// Child drafts; project/category context remains on their parent.
  final List<SubtaskEntity> subtasks;

  /// Presentation validity hint; save still validates the current draft.
  final bool isFormValid;

  /// Whether a draft mutation is in flight; input is disabled while true.
  final bool isSaving;

  /// User-visible failure; failed writes retain editable input.
  final String? error;

  /// Returns an edited draft. Omitted task/children/validity are retained; omitted isSaving
  /// resets to false and omitted error clears it. This supports returning to editable state
  /// after a failed save.
  TaskFormLoaded copyWith({
    TaskEntity? task,
    List<SubtaskEntity>? subtasks,
    bool? isFormValid,
    bool isSaving = false,
    String? error,
  }) => TaskFormLoaded(
    task: task ?? this.task,
    subtasks: subtasks ?? this.subtasks,
    isFormValid: isFormValid ?? this.isFormValid,
    isSaving: isSaving,
    error: error,
  );

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [task, subtasks, isFormValid, isSaving, error];
}

/// Task draft committed successfully; the view may now navigate away.
final class TaskFormSuccess extends TaskFormState {
  /// Creates TaskFormSuccess from its explicit dependencies and values.
  const TaskFormSuccess(this.task);

  /// Retained task component of this task form success value.
  final TaskEntity task;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [task];
}

/// Task/child load failed before an editable draft was available.
final class TaskFormError extends TaskFormState {
  /// Creates TaskFormError from its explicit dependencies and values.
  ///
  /// [message]: Public failure text, separate from internal diagnostics.
  const TaskFormError({required this.message});

  /// Public failure text, separate from internal diagnostics.
  final String message;

  /// Fields participating in value equality, exactly as listed below.
  @override
  List<Object?> get props => [message];
}
