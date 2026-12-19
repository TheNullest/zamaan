part of 'recovery_engine.dart';

/// Portable field allowlist in forward FK dependency order. A hash denotes
/// an integer, a question mark denotes SQL NULL, and unmarked fields are text.
final _sections = [
  _Section(
    'local_profiles',
    'id',
    'id display_name email? created_at_ms# updated_at_ms#?',
  ),
  _Section(
    'projects',
    'id',
    'id owner_id title description? color_code# icon_code# archived#'
        ' sort_order#? created_at_ms# updated_at_ms#?',
  ),
  _Section(
    'categories',
    'id',
    'id owner_id title description? color_code# icon_code# sort_order#?'
        ' created_at_ms# updated_at_ms#?',
  ),
  _Section(
    'tags',
    'id',
    'id owner_id title description? color_code# icon_code# sort_order#?'
        ' created_at_ms# updated_at_ms#?',
  ),
  _Section(
    'tasks',
    'id',
    'id owner_id title description? color_code# icon_code# priority_code'
        ' status_code project_id? category_id? archived# sort_order#? created_at_ms# updated_at_ms#?',
  ),
  _Section(
    'subtasks',
    'id',
    'id owner_id task_id title description? priority_code status_code'
        ' sort_order#? created_at_ms# updated_at_ms#?',
  ),
  _Section('task_tags', 'task_id,tag_id', 'task_id tag_id owner_id'),
  _Section('quantity_units', 'id', 'id owner_id label decimal_places#'),
  _Section(
    'task_goals',
    'id',
    'id owner_id task_id? subtask_id? kind scope current_revision#',
  ),
  _Section(
    'goal_revisions',
    'goal_id,revision',
    'goal_id owner_id revision# target_value# unit_id? created_at_ms#',
  ),
  _Section(
    'schedules',
    'id',
    'id owner_id task_id? subtask_id? current_revision#',
  ),
  _Section(
    'schedule_revisions',
    'schedule_id,revision',
    'schedule_id owner_id revision# calendar_code frequency_code? interval_count#? interval_unit?'
        ' anchor_date shape minute_of_day#? end_minute#? end_day_offset#? weekdays_mask# timezone_mode?'
        ' timezone_id? invalid_date_policy? occurrence_limit#? inclusive_end_date? created_at_ms#',
  ),
  _Section(
    'schedule_segments',
    'schedule_id,revision',
    'schedule_id revision# owner_id origin_revision# replaces_revision#? lower_slot? upper_slot?'
        ' active# historical# historical_device_zone?',
  ),
  _Section(
    'scheduled_occurrences',
    'id',
    'id owner_id schedule_id schedule_revision# nominal_key origin_revision#? original_slot?'
        ' shape civil_day#? start_ms#? end_ms#? resolved_timezone? status retired#'
        ' retained# restored_exception_version#',
  ),
  _Section(
    'schedule_exceptions',
    'schedule_id,nominal_key',
    'schedule_id nominal_key owner_id version# kind replacement_date? replacement_calendar?'
        ' minute_of_day#? end_minute#? end_day_offset#? timezone_mode? timezone_id?',
  ),
  _Section(
    'time_sessions',
    'id',
    'id owner_id task_id? subtask_id? occurrence_id? state source'
        ' created_at_ms#',
  ),
  _Section(
    'time_segments',
    'id',
    'id owner_id session_id started_at_ms# ended_at_ms#?',
  ),
  _Section(
    'time_corrections',
    'segment_id,revision',
    'segment_id revision# started_at_ms# ended_at_ms# reason created_at_ms#',
  ),
  _Section(
    'goal_progress',
    'id',
    'id owner_id goal_id goal_revision# occurrence_id? delta_value# correction_of?'
        ' recorded_at_ms#',
  ),
  _Section(
    'occurrence_goal_bindings',
    'goal_id,occurrence_id',
    'owner_id goal_id occurrence_id goal_revision# bound_at_ms# binding_source',
  ),
  _Section(
    'reminder_schedule_settings',
    'schedule_id',
    'schedule_id owner_id configuration',
  ),
  _Section(
    'reminder_occurrence_settings',
    'occurrence_id',
    'occurrence_id owner_id mode configuration',
  ),
  _Section(
    'work_deadlines',
    'id',
    'id owner_id task_id? subtask_id? civil_day# minute_of_day#? timezone_id? due_ms#?',
  ),
  _Section(
    'timer_clock_events',
    'id',
    'id segment_id kind observed_at_ms# expected_at_ms#? resolution? resolved_at_ms#? credited_end_ms#? reason?',
  ),
  _Section(
    'schedule_lifecycle_cutoffs',
    'schedule_id',
    'schedule_id owner_id cutoff_ms# cutoff_day#',
  ),
  _Section(
    'work_effort_estimates',
    'id',
    'id owner_id task_id? subtask_id? minutes#',
  ),
  _Section(
    'time_organization_attributions',
    'segment_id,revision',
    'segment_id revision# captured_at_ms# project_id? project_title?'
        ' category_id? category_title? tags_json reason?',
  ),
  _Section('subtask_archives', 'subtask_id', 'subtask_id owner_id'),
  _Section(
    'work_effort_revisions',
    'owner_id,target_key,scope_key,revision',
    'owner_id target_key task_id? subtask_id? scope_key civil_day#? occurrence_id?'
        ' revision# effective_at_ms# previous_minutes#? minutes#?',
  ),
];

/// The authenticated payload-v1 manifest ends before v9 deadlines. Never
/// interpret a v2 payload missing its required deadline section as legacy.
const _legacySectionCount = 22;

/// The v2 payload has deadlines but no clock evidence. Both legacy formats
/// map absent newer sections to empty lists only after version-specific checks.
const _deadlineSectionCount = 23;

/// Other schema objects and their prescribed treatment in v1.
const _omitted = <String, Set<String>>{
  'local_profiles': {'avatar_path'},
  'local_profile_selection': {'singleton_id', 'profile_id'},
  'device_reminder_requests': {
    'id',
    'owner_id',
    'occurrence_id',
    'trigger_key',
    'fingerprint',
    'acknowledged',
  },
  'effective_time_segments': {
    'id',
    'owner_id',
    'session_id',
    'started_at_ms',
    'ended_at_ms',
  },
  'sqlite_sequence': {'name', 'seq'},
};
