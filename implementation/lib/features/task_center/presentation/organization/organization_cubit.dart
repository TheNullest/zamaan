// Owns project/category/tag commands and observed lists. Forms retain text drafts;
// persistence remains the authoritative relationship source.
//
import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:zamaan/core/error/exceptions/failure.dart';
import 'package:zamaan/core/utils/typedef.dart';
import 'package:zamaan/features/task_center/domain/entities/project.dart';
import 'package:zamaan/features/task_center/domain/entities/category.dart';
import 'package:zamaan/features/task_center/domain/entities/tag.dart';
import 'package:zamaan/features/task_center/domain/repositories/project_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/category_repository.dart';
import 'package:zamaan/features/task_center/domain/repositories/tag_repository.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';

/// Selects one of the distinct project/category/tag management workflows.
enum OrganizationKind {
  /// Task grouping with task-owned membership.
  project,

  /// Single optional category relationship.
  category,

  /// Reusable task label.
  tag,
}

/// Immutable owner-scoped organization lists plus initial-read readiness, busy state and
/// user-visible failure.
class OrganizationState {
  /// Creates OrganizationState from its explicit dependencies and values. Copies supplied
  /// collections where the initializer makes them immutable.
  ///
  /// [ready]: Organization lists that supplied an initial snapshot in this load.
  /// [saving]: Busy guard while awaiting a persisted mutation result.
  /// [revoked]: Permanent loss of the original profile selection authority.
  /// [error]: User-visible failure; failed writes retain editable input.
  OrganizationState({
    List<ProjectEntity> projects = const [],
    List<CategoryEntity> categories = const [],
    List<TagEntity> tags = const [],
    Set<OrganizationKind> ready = const {},
    this.saving = false,
    this.revoked = false,
    this.error,
  }) : projects = List.unmodifiable(projects),
       categories = List.unmodifiable(categories),
       tags = List.unmodifiable(tags),
       ready = Set.unmodifiable(ready);

  /// Immutable observed projects list.
  final List<ProjectEntity> projects;

  /// Immutable observed categories list.
  final List<CategoryEntity> categories;

  /// Immutable observed tags list.
  final List<TagEntity> tags;

  /// Organization lists that supplied an initial snapshot in this load.
  final Set<OrganizationKind> ready;

  /// Busy guard while awaiting a persisted mutation result.
  final bool saving;

  /// Whether profile authority was permanently revoked for this workflow.
  final bool revoked;

  /// User-visible failure; failed writes retain editable input.
  final String? error;

  /// Whether any required organization list is still missing its first snapshot.
  bool get loading => ready.length != OrganizationKind.values.length;

  /// Copies list/readiness/busy state without mutating earlier snapshots. Errors persist
  /// until replaced or explicitly cleared.
  OrganizationState copyWith({
    List<ProjectEntity>? projects,
    List<CategoryEntity>? categories,
    List<TagEntity>? tags,
    Set<OrganizationKind>? ready,
    bool? saving,
    String? error,
    bool clearError = false,
  }) => OrganizationState(
    projects: projects ?? this.projects,
    categories: categories ?? this.categories,
    tags: tags ?? this.tags,
    ready: ready ?? this.ready,
    saving: saving ?? this.saving,
    revoked: revoked,
    error: clearError ? null : (error ?? this.error),
  );
}

/// Owns organization mutations and observes repository lists; forms own drafts.
class OrganizationCubit extends Cubit<OrganizationState> {
  /// Creates OrganizationCubit from its explicit dependencies and values. Construction starts
  /// the repository observations/initial load shown below; the owning provider must dispose
  /// it.
  ///
  /// [identity]: Injected local-profile owner/selection, not remote authentication.
  OrganizationCubit({
    required this.projects,
    required this.categories,
    required this.tags,
    required this.identity,
  }) : _owner = identity.userId,
       super(OrganizationState()) {
    _profiles = identity.userChanges.listen(
      (user) {
        if (user?.id != _owner) _revoke();
      },
      onError: (Object _) => _revoke(),
      onDone: _revoke,
    );
    if (_owner.isEmpty) {
      _revoke();
    } else {
      unawaited(load());
    }
  }

  /// Injected projects repository.
  final ProjectRepository projects;

  /// Injected categories repository.
  final CategoryRepository categories;

  /// Injected tags repository.
  final TagRepository tags;

  /// Injected local-profile owner/selection, not remote authentication.
  final CurrentUserProvider identity;

  /// Opening local profile, pinned for the lifetime of the Cubit.
  final String _owner;

  /// Selection observation permanently revokes old-owner workflows.
  late final StreamSubscription<Object?> _profiles;

  /// Owned observation cancelled on retry/disposal to prevent late emissions.
  final _subscriptions = <StreamSubscription<Object?>>[];

  /// Lifecycle guard rejecting callbacks after disposal has started.
  bool _closing = false;

  /// Observation generation used to ignore callbacks from obsolete loads/subscriptions.
  int _generation = 0;

  /// A route cannot publish or authorize a write after losing its original owner.
  bool get _active =>
      !isClosed &&
      !_closing &&
      !state.revoked &&
      _owner.isNotEmpty &&
      identity.userId == _owner;

  /// Clears the old owner's lists and prevents retry after profile loss, even
  /// when that same profile is later selected. Pending checked writes recheck
  /// this guard inside their transaction.
  void _revoke() {
    if (_closing || isClosed || state.revoked) return;
    ++_generation;
    emit(
      OrganizationState(
        revoked: true,
        error: 'Profile changed. Close and reopen organization.',
      ),
    );
  }

  /// Reloads persisted/observed data; lifecycle/generation guards below prevent stale
  /// asynchronous results.
  Future<void> load() async {
    if (!_active || state.saving) return;
    final generation = ++_generation;
    await _cancel();
    if (!_active || generation != _generation) return;
    emit(state.copyWith(ready: {}, clearError: true));

    /// Routes this stream error only if its observation generation is still current.
    void failed(Object error) {
      if (generation == _generation) _failed(error);
    }

    try {
      _subscriptions.add(
        projects.watch().listen((values) {
          if (_active && generation == _generation) {
            emit(
              state.copyWith(
                projects: values,
                ready: {...state.ready, OrganizationKind.project},
              ),
            );
          }
        }, onError: failed),
      );
      _subscriptions.add(
        categories.watch().listen((values) {
          if (_active && generation == _generation) {
            emit(
              state.copyWith(
                categories: values,
                ready: {...state.ready, OrganizationKind.category},
              ),
            );
          }
        }, onError: failed),
      );
      _subscriptions.add(
        tags.watch().listen((values) {
          if (_active && generation == _generation) {
            emit(
              state.copyWith(
                tags: values,
                ready: {...state.ready, OrganizationKind.tag},
              ),
            );
          }
        }, onError: failed),
      );
    } on Object catch (error) {
      _failed(error);
    }
  }

  /// Publishes a user-facing error while preserving data/drafts; internal SQL details are
  /// not exposed.
  void _failed(Object error) {
    if (!_active) return;
    emit(
      state.copyWith(
        error: switch (error) {
          Failure f => f.message,
          ArgumentError e => e.message.toString(),
          _ => 'Unable to load or save organization records. Please retry.',
        },
      ),
    );
  }

  /// Serializes asynchronous mutation and clears busy state in finally; failure retains
  /// editable input.
  Future<bool> _save<T>(
    Future<EResult<T>> Function() action, {
    void Function(T)? onCommitted,
  }) async {
    if (!_active || state.saving || state.loading) return false;
    emit(state.copyWith(saving: true, clearError: true));
    try {
      final result = await action();
      if (!_active) return false;
      return result.fold<bool>(
        (failure) {
          _failed(failure);
          return false;
        },
        (value) {
          onCommitted?.call(value);
          return true;
        },
      );
    } on Object catch (error) {
      _failed(error);
      return false;
    } finally {
      if (_active) emit(state.copyWith(saving: false));
    }
  }

  /// Creates a record through the checked repository and returns its committed
  /// ID. Assignment dialogs can select that exact record without title matching.
  Future<String?> createRecord(
    OrganizationKind kind,
    String title,
    String description,
  ) async {
    String? id;
    await _save<String>(
      () => switch (kind) {
        OrganizationKind.project => projects.createChecked(
          ProjectEntity.create(
            userId: _owner,
            title: title,
            description: description,
            colorCode: 0xff6750a4,
            iconCode: 0xe2c7,
          ),
          current: () => _active,
        ),
        OrganizationKind.category => categories.createChecked(
          CategoryEntity.create(
            userId: _owner,
            title: title,
            description: description,
            colorCode: 0xff6750a4,
            iconCode: 0xe574,
          ),
          current: () => _active,
        ),
        OrganizationKind.tag => tags.createChecked(
          TagEntity.create(
            userId: _owner,
            title: title,
            description: description,
            colorCode: 0xff6750a4,
            iconCode: 0xe892,
          ),
          current: () => _active,
        ),
      },
      onCommitted: (value) => id = value,
    );
    return id;
  }

  /// Creates a project or updates the exact observed project's editable fields.
  Future<bool> saveProject(
    ProjectEntity? old,
    String title,
    String description,
  ) async => old == null
      ? await createRecord(OrganizationKind.project, title, description) != null
      : _save(
          () => projects.updateChecked(
            old,
            old.copyWith(title: title, description: description),
            current: () => _active,
          ),
        );

  /// Creates a category or updates the exact observed category's editable fields.
  Future<bool> saveCategory(
    CategoryEntity? old,
    String title,
    String description,
  ) async => old == null
      ? await createRecord(OrganizationKind.category, title, description) !=
            null
      : _save(
          () => categories.updateChecked(
            old,
            old.copyWith(title: title, description: description),
            current: () => _active,
          ),
        );

  /// Creates a tag or updates the exact observed tag's editable fields.
  Future<bool> saveTag(
    TagEntity? old,
    String title,
    String description,
  ) async => old == null
      ? await createRecord(OrganizationKind.tag, title, description) != null
      : _save(
          () => tags.updateChecked(
            old,
            old.copyWith(title: title, description: description),
            current: () => _active,
          ),
        );

  /// Deletes the project captured when the confirmation was opened.
  Future<bool> deleteProject(ProjectEntity expected) =>
      _save(() => projects.deleteChecked(expected, current: () => _active));

  /// Deletes the category captured when the confirmation was opened.
  Future<bool> deleteCategory(CategoryEntity expected) =>
      _save(() => categories.deleteChecked(expected, current: () => _active));

  /// Deletes the tag captured when the confirmation was opened.
  Future<bool> deleteTag(TagEntity expected) =>
      _save(() => tags.deleteChecked(expected, current: () => _active));

  /// Cancels current subscriptions before replacement/disposal.
  Future<void> _cancel() async {
    final subscriptions = [..._subscriptions];
    _subscriptions.clear();
    await Future.wait(subscriptions.map((s) => s.cancel()));
  }

  /// Cancels owned observations and prevents late callbacks from publishing state.
  @override
  Future<void> close() async {
    _closing = true;
    ++_generation;
    // Start both cancellations before yielding; deferring Drift cleanup
    // can leave a scheduled stream-disposal timer after route removal.
    await Future.wait<void>([_cancel(), _profiles.cancel()]);
    return super.close();
  }
}
