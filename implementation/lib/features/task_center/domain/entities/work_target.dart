import 'package:equatable/equatable.dart';

enum WorkTargetKind { task, subtask }

final class WorkTarget extends Equatable {
  WorkTarget(this.kind, this.id) {
    if (id.isEmpty) throw ArgumentError('Target ID is required.');
  }
  WorkTarget.task(String id) : this(WorkTargetKind.task, id);
  WorkTarget.subtask(String id) : this(WorkTargetKind.subtask, id);
  final WorkTargetKind kind;
  final String id;
  @override
  List<Object?> get props => [kind, id];
}
