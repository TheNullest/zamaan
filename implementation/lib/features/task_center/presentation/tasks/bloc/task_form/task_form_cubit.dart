// Route-owned task editing; atomic snapshot comparison protects saved work.
import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:zamaan/features/task_center/domain/entities/task/task.dart';
import 'package:zamaan/features/task_center/domain/entities/task/subtask.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/subtask_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/task/task_editor.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

import 'task_form_state.dart';

/// Owns one profile-bound task/child draft. Completion and reopening change
/// only the selected draft status and commit with the explicit Save action.
class TaskFormCubit extends Cubit<TaskFormState> {
  /// [taskId] selects an existing task or null for a new one. The existing
  /// [tasks] and [subtasks] constructor arguments retain call-site compatibility;
  /// [editor] is the sole consistent editor read/write authority.
  TaskFormCubit({
    String? taskId,
    required TaskRepository tasks,
    required SubtaskRepository subtasks,
    required this._editor,
    required CurrentUserProvider userProvider,
  }) : _profile = userProvider,
       _owner = userProvider.userId,
       super(const TaskFormLoading()) {
    _profiles = _profile.userChanges.listen(
      (user) {
        if (user?.id != _owner) {
          _revoke();
        }
      },
      onError: (Object _) => _revoke(),
      onDone: _revoke,
    );
    unawaited(load(taskId));
  }

  /// Consistent snapshot and checked mutation contract.
  final CheckedTaskEditor _editor;

  /// Local selection source, independent of remote accounts.
  final CurrentUserProvider _profile;

  /// Owner pinned for this entire route lifetime.
  final String _owner;

  /// Profile observation permanently revokes this route on selection loss.
  late final StreamSubscription<Object?> _profiles;

  /// Exact originally observed graph, kept separately from edited input.
  TaskDraftSnapshot? _baseline;

  /// Invalidates late load/save results from replaced or closed workflows.
  int _generation = 0;

  /// A route cannot regain authority after its original owner departs.
  bool _revoked = false;

  /// Close starts before asynchronous subscription cleanup.
  bool _closing = false;

  /// Whether this route can accept input and publish results.
  bool get _active =>
      !_closing &&
      !isClosed &&
      !_revoked &&
      _owner.isNotEmpty &&
      _profile.userId == _owner;

  /// Permanently removes old-owner content, including unsaved edits.
  void _revoke() {
    if (_revoked || _closing || isClosed) {
      return;
    }
    _revoked = true;
    ++_generation;
    _baseline = null;
    emit(
      const TaskFormError(
        message: 'Profile changed. Close and reopen the task.',
      ),
    );
  }

  /// Lifecycle writes use a separate confirmation and then reload the saved
  /// graph. Protect unsaved edits from that deliberate reload.
  bool get canReviewLifecycle =>
      _active &&
      (switch (state) {
        TaskFormLoaded(
          task: final task,
          subtasks: final children,
          isSaving: false,
        ) =>
          _baseline?.matches(TaskDraftSnapshot(task, children)) == true,
        _ => false,
      });

  /// Loads an atomic task/child snapshot. Superseded requests cannot publish.
  Future<void> load(String? id) async {
    if (!_active) {
      _revoke();
      return;
    }
    if (state case TaskFormLoaded(isSaving: true)) {
      return;
    }
    final generation = ++_generation;
    _baseline = null;
    emit(const TaskFormLoading());
    if (id == null) {
      emit(
        TaskFormLoaded(
          task: TaskEntity.create(
            userId: _owner,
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
    try {
      final result = await _editor.loadDraft(id);
      if (!_active || generation != _generation) {
        return;
      }
      result.fold((failure) => emit(TaskFormError(message: failure.message)), (
        snapshot,
      ) {
        if (snapshot.task.userId != _owner || snapshot.task.id != id) {
          _revoke();
          return;
        }
        _baseline = snapshot;
        emit(
          TaskFormLoaded(
            task: snapshot.task,
            subtasks: snapshot.subtasks,
            isFormValid: snapshot.task.isTitleValid,
          ),
        );
      });
    } catch (_) {
      if (_active && generation == _generation) {
        emit(
          const TaskFormError(message: 'Unable to load the task. Reopen it.'),
        );
      }
    }
  }

  /// Edits draft title without writing storage.
  void updateTitle(String value) => _edit((t) => t.copyWith(title: value));

  /// Edits draft description without writing storage.
  void updateDescription(String value) =>
      _edit((t) => t.copyWith(description: value));

  /// Edits priority independently of completion or recorded time.
  void updatePriority(Priority value) =>
      _edit((t) => t.copyWith(priority: value));

  /// Assigns or explicitly clears the sole project membership.
  void assignProject(String? id) =>
      _edit((t) => t.copyWith(projectId: id, clearProjectId: id == null));

  /// Assigns or explicitly clears the sole category membership.
  void assignCategory(String? id) =>
      _edit((t) => t.copyWith(categoryId: id, clearCategoryId: id == null));

  /// Adds/removes one tag identity without duplicates.
  void assignTag(String id, bool selected) => _edit(
    (t) => t.copyWith(
      fixedTagIds: selected
          ? {...t.fixedTagIds, id}.toList()
          : t.fixedTagIds.where((value) => value != id).toList(),
    ),
  );

  /// Changes only the saved task's draft completion state. Reopening returns
  /// to pending. A second press before saving restores the original status.
  void toggleTaskCompletion() => _edit((task) {
    if (task.isNew || task.archived) {
      return task;
    }
    final original = _baseline?.task.taskStatus;
    if (original == null) {
      return task;
    }
    if (task.taskStatus != original) {
      return task.copyWith(taskStatus: original);
    }
    if (original.isCompleted) {
      return task.copyWith(taskStatus: TaskStatus.pending);
    }
    return original.canComplete
        ? task.copyWith(taskStatus: TaskStatus.done)
        : task;
  });

  /// Whether this route still owns the same committed task shown in the list.
  /// Derived time can change while the confirmation is open.
  bool canChangeListCompletion(TaskEntity visible) {
    final baseline = _baseline;
    return _active &&
        baseline != null &&
        TaskDraftSnapshot.sameTask(baseline.task, visible) &&
        !visible.archived &&
        (visible.taskStatus.isCompleted || visible.taskStatus.canComplete);
  }

  /// Applies the explicit list action to the original task and child snapshot.
  /// A failed save can be retried without toggling the pending status back.
  Future<void> saveListCompletion(TaskEntity visible) async {
    final draft = state;
    if (draft is! TaskFormLoaded ||
        draft.isSaving ||
        !canChangeListCompletion(visible)) {
      return;
    }
    if (draft.task.taskStatus == visible.taskStatus) toggleTaskCompletion();
    await saveTask();
  }

  /// Applies a draft transform only while the route owns editable input.
  void _edit(TaskEntity Function(TaskEntity) transform) {
    final s = state;
    if (!_active || s is! TaskFormLoaded || s.isSaving) {
      return;
    }
    final task = transform(s.task);
    emit(s.copyWith(task: task, isFormValid: task.isTitleValid));
  }

  /// Adds a new independent child draft with the pinned owner/parent.
  void addSubtask() {
    final s = state;
    if (!_active || s is! TaskFormLoaded || s.isSaving) {
      return;
    }
    emit(
      s.copyWith(
        subtasks: [
          ...s.subtasks,
          SubtaskEntity.create(
            userId: _owner,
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

  /// Edits a child's title using its current draft index.
  void updateSubtask(int index, String title) =>
      _editChild(index, (child) => child.copyWith(title: title));

  /// Edits the description of the current child, retaining its raw draft.
  void updateSubtaskDescription(int index, String value) =>
      _editChild(index, (child) => child.copyWith(description: value));

  /// Changes the child's priority independently of the parent task.
  void updateSubtaskPriority(int index, Priority value) =>
      _editChild(index, (child) => child.copyWith(priority: value));

  /// Changes only this child's completion; the parent and sibling states are
  /// untouched. A second press before Save restores its original status.
  void toggleSubtaskCompletion(int index) => _editChild(index, (child) {
    if (child.isNew) {
      return child;
    }
    final baseline = _baseline;
    final original = baseline?.subtasks
        .where((s) => s.id == child.id)
        .firstOrNull
        ?.status;
    if (original == null) {
      return child;
    }
    if (child.status != original) {
      return child.copyWith(status: original);
    }
    if (original.isCompleted) {
      return child.copyWith(status: TaskStatus.pending);
    }
    return original.canComplete
        ? child.copyWith(status: TaskStatus.done)
        : child;
  });

  /// Updates the exact child in the current draft; out-of-range events fail closed.
  void _editChild(int index, SubtaskEntity Function(SubtaskEntity) transform) {
    final s = state;
    if (!_active ||
        s is! TaskFormLoaded ||
        s.isSaving ||
        index < 0 ||
        index >= s.subtasks.length) {
      return;
    }
    final children = [...s.subtasks];
    children[index] = transform(children[index]);
    emit(s.copyWith(subtasks: children));
  }

  /// Removes a child from the draft. The checked repository compares the
  /// original membership and retains existing foreign-key deletion restrictions.
  void removeSubtask(int index) {
    final s = state;
    if (!_active ||
        s is! TaskFormLoaded ||
        s.isSaving ||
        index < 0 ||
        index >= s.subtasks.length) {
      return;
    }
    emit(s.copyWith(subtasks: [...s.subtasks]..removeAt(index)));
  }

  /// Removes exactly the child whose removal was confirmed. A delayed result
  /// cannot delete a different child after indices shift or the draft reloads.
  void removeConfirmedSubtask(SubtaskEntity child) {
    final draft = state;
    if (draft is! TaskFormLoaded) return;
    final index = draft.subtasks.indexWhere((item) => identical(item, child));
    removeSubtask(index);
  }

  /// Checks the title of a child that would be written by the checked save.
  /// An unchanged historical child stays readable even if its title predates
  /// the current constraint. The repository applies the same snapshot test.
  bool isSubtaskTitleValidForSave(SubtaskEntity child) {
    if (child.isTitleValid) return true;
    final previous = _baseline?.subtasks
        .where((item) => item.id == child.id)
        .firstOrNull;
    return previous != null && TaskDraftSnapshot.sameChild(previous, child);
  }

  /// Validates draft titles before committing against the original snapshot.
  /// A failed save retains the draft and its original concurrency baseline.
  Future<void> saveTask() async {
    final s = state;
    if (!_active || s is! TaskFormLoaded || s.isSaving) {
      return;
    }
    if (!s.task.isTitleValid ||
        s.subtasks.any((child) => !isSubtaskTitleValidForSave(child))) {
      emit(s.copyWith(error: invalidWorkTitleMessage));
      return;
    }
    final generation = _generation;
    final baseline = _baseline;
    emit(s.copyWith(isSaving: true));
    try {
      final result = await _editor.saveChecked(
        s.task,
        s.subtasks,
        expected: baseline,
        current: () => _active && generation == _generation,
      );
      if (!_active || generation != _generation) {
        return;
      }
      result.fold(
        (failure) => emit(s.copyWith(error: failure.message)),
        (_) => emit(TaskFormSuccess(s.task)),
      );
    } catch (_) {
      if (_active && generation == _generation) {
        emit(
          s.copyWith(
            error: 'Unable to save the task. Reopen it before retrying.',
          ),
        );
      }
    }
  }

  /// Revokes publication and transactional route authority before disposal.
  @override
  Future<void> close() async {
    _closing = true;
    ++_generation;
    _baseline = null;
    await _profiles.cancel();
    await super.close();
  }
}
