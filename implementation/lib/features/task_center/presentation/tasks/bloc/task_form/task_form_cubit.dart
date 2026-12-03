// Loads/edits task and one-level child drafts. Persists through the atomic editor and
// retains fields/children on failed saves.
//
import 'package:bloc/bloc.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_editor.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import 'task_form_state.dart';

/// Loads/edits task and one-level child drafts. Persists through the atomic editor and
/// retains fields/children on failed saves.
class TaskFormCubit extends Cubit<TaskFormState> {
  /// Creates TaskFormCubit from its explicit dependencies and values. Construction starts the
  /// repository observations/initial load shown below; the owning provider must dispose it.
  ///
  /// [taskId]: Stable task/parent identity; one subtask has one parent.
  TaskFormCubit({
    String? taskId,
    required this._tasks,
    required this._subtasks,
    required this._editor,
    required CurrentUserProvider userProvider,
  }) : _profile = userProvider,
       super(const TaskFormLoading()) {
    load(taskId);
  }

  /// Retained tasks component of this task form cubit value.
  final TaskRepository _tasks;

  /// Child drafts; project/category context remains on their parent.
  final SubtaskRepository _subtasks;

  /// Retained editor component of this task form cubit value.
  final TaskEditor _editor;

  /// Retained profile component of this task form cubit value.
  final CurrentUserProvider _profile;

  /// Reloads persisted/observed data; lifecycle/generation guards below prevent stale
  /// asynchronous results.
  Future<void> load(String? id) async {
    if (id == null) {
      emit(
        TaskFormLoaded(
          task: TaskEntity.create(
            userId: _profile.userId,
            title: '',
            colorCode: 0xff6750a4,
            iconCode: 0xe5ca,
            priority: Priority.medium,
            categoryId: null,
            fixedTagIds: [],
            archived: false,
            taskStatus: TaskStatus.pending,
          ),
        ),
      );
      return;
    }
    final result = await _tasks.getById(id);
    if (isClosed) return;
    await result.fold(
      (failure) async {
        emit(TaskFormError(message: failure.message));
      },
      (task) async {
        if (task == null) {
          emit(const TaskFormError(message: 'Task not found.'));
          return;
        }
        final children = await _subtasks.getByTaskId(id);
        if (isClosed) return;
        children.fold(
          (failure) => emit(TaskFormError(message: failure.message)),
          (list) => emit(
            TaskFormLoaded(task: task, subtasks: list, isFormValid: true),
          ),
        );
      },
    );
  }

  /// Edits draft title/validity without writing storage.
  void updateTitle(String value) => _edit((t) => t.copyWith(title: value));

  /// Edits draft description without writing storage.
  void updateDescription(String value) =>
      _edit((t) => t.copyWith(description: value));

  /// Edits draft priority without changing completion or recorded time.
  void updatePriority(Priority value) =>
      _edit((t) => t.copyWith(priority: value));

  /// Edits the task draft project; null explicitly clears membership.
  void assignProject(String? id) =>
      _edit((t) => t.copyWith(projectId: id, clearProjectId: id == null));

  /// Edits the task draft category; null explicitly clears the sole category relationship.
  void assignCategory(String? id) =>
      _edit((t) => t.copyWith(categoryId: id, clearCategoryId: id == null));

  /// Adds/removes one draft tag identity without duplicates; links persist with the atomic
  /// draft save.
  void assignTag(String id, bool selected) => _edit(
    (t) => t.copyWith(
      fixedTagIds: selected
          ? {...t.fixedTagIds, id}.toList()
          : t.fixedTagIds.where((value) => value != id).toList(),
    ),
  );

  /// Applies a draft transformation while editable, or opens the component draft dialog;
  /// persistence is deferred to save.
  void _edit(TaskEntity Function(TaskEntity) transform) {
    final s = state;
    if (s is! TaskFormLoaded || s.isSaving) return;
    final task = transform(s.task);
    emit(s.copyWith(task: task, isFormValid: task.isTitleValid));
  }

  /// Adds a new child draft with the same owner/parent; inherited organization is not
  /// duplicated.
  void addSubtask() {
    final s = state;
    if (s is! TaskFormLoaded || s.isSaving) return;
    emit(
      s.copyWith(
        subtasks: [
          ...s.subtasks,
          SubtaskEntity.create(
            userId: _profile.userId,
            taskId: s.task.id,
            title: '',
            priority: Priority.medium,
            status: TaskStatus.pending,
            totalSpentTime: Duration.zero,
          ),
        ],
      ),
    );
  }

  /// Edits a valid child index; out-of-range/busy changes are ignored.
  void updateSubtask(int index, String title) {
    final s = state;
    if (s is! TaskFormLoaded ||
        s.isSaving ||
        index < 0 ||
        index >= s.subtasks.length) {
      return;
    }
    final children = [...s.subtasks];
    children[index] = children[index].copyWith(title: title);
    emit(s.copyWith(subtasks: children));
  }

  /// Removes a child from the draft; retained history can still cause atomic save to
  /// reject deletion.
  void removeSubtask(int index) {
    final s = state;
    if (s is! TaskFormLoaded ||
        s.isSaving ||
        index < 0 ||
        index >= s.subtasks.length) {
      return;
    }
    emit(s.copyWith(subtasks: [...s.subtasks]..removeAt(index)));
  }

  /// Validates titles and atomically saves task/children, then emits success. Persistence
  /// failures restore editable fields with an error.
  Future<void> saveTask() async {
    final s = state;
    if (s is! TaskFormLoaded || s.isSaving) return;
    if (!s.task.isTitleValid || s.subtasks.any((c) => c.title.trim().isEmpty)) {
      emit(s.copyWith(error: 'Enter a title for the task and each subtask.'));
      return;
    }
    emit(s.copyWith(isSaving: true));
    final result = await _editor.save(s.task, s.subtasks);
    if (isClosed) return;
    result.fold(
      (failure) => emit(s.copyWith(error: failure.message)),
      (_) => emit(TaskFormSuccess(s.task)),
    );
  }
}
