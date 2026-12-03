import 'package:zamaan/core/utils/typedef.dart';

import '../entities/work_target.dart';
import '../entities/schedule/recurrence_rule.dart';
import '../entities/schedule/schedule_definition.dart';

abstract interface class ScheduleRepository {
  EResultFuture<ScheduleDefinition> create({
    required String id,
    required WorkTarget target,
    required RecurrenceRule rule,
  });
  EResultFuture<ScheduleDefinition> revise(
    ScheduleDefinition schedule,
    RecurrenceRule rule,
  );
  EResultFuture<List<ScheduleDefinition>> forTarget(WorkTarget target);
  EResultFuture<void> saveOccurrence(ScheduleOccurrence occurrence);
  EResultFuture<void> completeOccurrence(String occurrenceId);
  Stream<List<ScheduleOccurrence>> watchAgenda(
    DateTime from,
    DateTime until, {
    String? projectId,
    String? categoryId,
    String? tagId,
  });
}
