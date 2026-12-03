import 'package:zamaan/core/utils/domain_text.dart';

enum EntityType {
  task,
  subtask,
  goal,
  schedule,
  activity,
  category,
  tag,
  project,
  user,
  settings,
}

extension EntityTypeExtension on EntityType {
  String get displayName => toString().split('.').last.toSentenceCase();
}
