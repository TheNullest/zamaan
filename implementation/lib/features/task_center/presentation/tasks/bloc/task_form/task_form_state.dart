import 'package:equatable/equatable.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';

sealed class TaskFormState extends Equatable {
  const TaskFormState();
  @override
  List<Object?> get props => [];
}

final class TaskFormLoading extends TaskFormState {
  const TaskFormLoading();
}

final class TaskFormLoaded extends TaskFormState {
  TaskFormLoaded({
    required this.task,
    List<SubtaskEntity> subtasks = const [],
    this.isFormValid = false,
    this.isSaving = false,
    this.error,
  }) : subtasks = List.unmodifiable(subtasks);
  final TaskEntity task;
  final List<SubtaskEntity> subtasks;
  final bool isFormValid;
  final bool isSaving;
  final String? error;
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
  @override
  List<Object?> get props => [task, subtasks, isFormValid, isSaving, error];
}

final class TaskFormSuccess extends TaskFormState {
  const TaskFormSuccess(this.task);
  final TaskEntity task;
  @override
  List<Object?> get props => [task];
}

final class TaskFormError extends TaskFormState {
  const TaskFormError({required this.message});
  final String message;
  @override
  List<Object?> get props => [message];
}
