import 'package:zamaan/core/utils/typedef.dart';

import '../entities/task_goal.dart';
import '../entities/work_target.dart';

abstract interface class TaskGoalRepository {
  EResultFuture<void> createUnit(QuantityUnit unit);
  EResultFuture<List<QuantityUnit>> units();
  EResultFuture<TaskGoal> create({
    required String id,
    required WorkTarget target,
    required TaskGoalScope scope,
    required GoalTarget value,
  });
  EResultFuture<TaskGoal> revise(TaskGoal goal, GoalTarget value);
  EResultFuture<List<TaskGoal>> forTarget(WorkTarget target);
  Stream<List<TaskGoal>> watchForTarget(WorkTarget target);
  Stream<GoalProgressValue> watchProgress(
    TaskGoal goal, {
    String? occurrenceId,
  });
  EResultFuture<List<TaskGoal>> revisions(String goalId);
  EResultFuture<void> record(GoalProgressRecord progress);
  EResultFuture<List<GoalProgressRecord>> history(String goalId);
  EResultFuture<GoalProgressValue> progress(
    TaskGoal goal, {
    String? occurrenceId,
  });
}
