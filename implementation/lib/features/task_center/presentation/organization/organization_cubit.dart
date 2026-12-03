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

enum OrganizationKind { project, category, tag }

class OrganizationState {
  OrganizationState({
    List<ProjectEntity> projects = const [],
    List<CategoryEntity> categories = const [],
    List<TagEntity> tags = const [],
    Set<OrganizationKind> ready = const {},
    this.saving = false,
    this.error,
  }) : projects = List.unmodifiable(projects),
       categories = List.unmodifiable(categories),
       tags = List.unmodifiable(tags),
       ready = Set.unmodifiable(ready);
  final List<ProjectEntity> projects;
  final List<CategoryEntity> categories;
  final List<TagEntity> tags;
  final Set<OrganizationKind> ready;
  final bool saving;
  final String? error;
  bool get loading => ready.length != OrganizationKind.values.length;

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
    error: clearError ? null : (error ?? this.error),
  );
}

/// Owns organization mutations and observes repository lists; forms own drafts.
class OrganizationCubit extends Cubit<OrganizationState> {
  OrganizationCubit({
    required this.projects,
    required this.categories,
    required this.tags,
    required this.identity,
  }) : super(OrganizationState()) {
    load();
  }
  final ProjectRepository projects;
  final CategoryRepository categories;
  final TagRepository tags;
  final CurrentUserProvider identity;
  final _subscriptions = <StreamSubscription<Object?>>[];
  bool _closing = false;
  int _generation = 0;
  bool get _active => !isClosed && !_closing;

  Future<void> load() async {
    if (!_active || state.saving) return;
    final generation = ++_generation;
    await _cancel();
    if (!_active || generation != _generation) return;
    emit(state.copyWith(ready: {}, clearError: true));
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

  Future<bool> _save<T>(Future<EResult<T>> Function() action) async {
    if (!_active || state.saving || state.loading) return false;
    emit(state.copyWith(saving: true, clearError: true));
    try {
      final result = await action();
      if (!_active) return false;
      return result.fold<bool>((failure) {
        _failed(failure);
        return false;
      }, (_) => true);
    } on Object catch (error) {
      _failed(error);
      return false;
    } finally {
      if (_active) emit(state.copyWith(saving: false));
    }
  }

  Future<bool> saveProject(
    ProjectEntity? old,
    String title,
    String description,
  ) => _save(() {
    if (old != null) {
      return projects.update(
        old.copyWith(title: title, description: description),
      );
    }
    return projects.create(
      ProjectEntity.create(
        userId: identity.userId,
        title: title,
        description: description,
        colorCode: 0xff6750a4,
        iconCode: 0xe2c7,
      ),
    );
  });

  Future<bool> saveCategory(
    CategoryEntity? old,
    String title,
    String description,
  ) => _save(() {
    if (old != null) {
      return categories.update(
        old.copyWith(title: title, description: description),
      );
    }
    return categories.create(
      CategoryEntity.create(
        userId: identity.userId,
        title: title,
        description: description,
        colorCode: 0xff6750a4,
        iconCode: 0xe574,
      ),
    );
  });

  Future<bool> saveTag(TagEntity? old, String title, String description) =>
      _save(() {
        if (old != null) {
          return tags.update(
            old.copyWith(title: title, description: description),
          );
        }
        return tags.create(
          TagEntity.create(
            userId: identity.userId,
            title: title,
            description: description,
            colorCode: 0xff6750a4,
            iconCode: 0xe892,
          ),
        );
      });

  Future<bool> delete(OrganizationKind kind, String id) => _save(
    () => switch (kind) {
      OrganizationKind.project => projects.delete(id),
      OrganizationKind.category => categories.delete(id),
      OrganizationKind.tag => tags.delete(id),
    },
  );

  Future<void> _cancel() async {
    final subscriptions = [..._subscriptions];
    _subscriptions.clear();
    await Future.wait(subscriptions.map((s) => s.cancel()));
  }

  @override
  Future<void> close() async {
    _closing = true;
    ++_generation;
    await _cancel();
    return super.close();
  }
}
