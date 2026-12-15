-- Initial production persistence increment: local identity and task organization.
-- Historical Hive schemas and data files are not read by this database.

-- Local identity is independent of future authentication. Stable IDs own every
-- business row; selecting/clearing a profile must not delete its records.
CREATE TABLE local_profiles (
  id TEXT NOT NULL PRIMARY KEY CHECK(length(id) > 0),
  display_name TEXT NOT NULL CHECK(length(trim(display_name)) > 0),
  email TEXT,
  avatar_path TEXT,
  created_at_ms INTEGER NOT NULL,
  updated_at_ms INTEGER
);

-- A singleton selects the active profile. Profile creation and selection commit
-- together; repository notifications happen only after the transaction succeeds.
CREATE TABLE local_profile_selection (
  singleton_id INTEGER NOT NULL PRIMARY KEY DEFAULT 1 CHECK(singleton_id = 1),
  profile_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT
);

-- Organization values store metadata only. Tasks own optional membership, so no
-- reverse task-ID collection can become inconsistent with task foreign keys.
CREATE TABLE projects (
  id TEXT NOT NULL PRIMARY KEY CHECK(length(id) > 0),
  owner_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT,
  title TEXT NOT NULL CHECK(length(trim(title)) > 0),
  description TEXT,
  color_code INTEGER NOT NULL,
  icon_code INTEGER NOT NULL,
  archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0, 1)),
  sort_order INTEGER,
  created_at_ms INTEGER NOT NULL,
  updated_at_ms INTEGER,
  UNIQUE(id, owner_id)
);

-- Each task can reference one category. Subtasks inherit it through their parent.
CREATE TABLE categories (
  id TEXT NOT NULL PRIMARY KEY CHECK(length(id) > 0),
  owner_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT,
  title TEXT NOT NULL CHECK(length(trim(title)) > 0),
  description TEXT,
  color_code INTEGER NOT NULL,
  icon_code INTEGER NOT NULL,
  sort_order INTEGER,
  created_at_ms INTEGER NOT NULL,
  updated_at_ms INTEGER,
  UNIQUE(id, owner_id)
);

-- Reusable labels are independent of categories; membership lives in task_tags.
CREATE TABLE tags (
  id TEXT NOT NULL PRIMARY KEY CHECK(length(id) > 0),
  owner_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT,
  title TEXT NOT NULL CHECK(length(trim(title)) > 0),
  description TEXT,
  color_code INTEGER NOT NULL,
  icon_code INTEGER NOT NULL,
  sort_order INTEGER,
  created_at_ms INTEGER NOT NULL,
  updated_at_ms INTEGER,
  UNIQUE(id, owner_id)
);

-- Optional project/category references include the owner in their foreign keys.
-- RESTRICT preserves existing relationships/history instead of silently detaching
-- records. Explicit task status is independent of goal attainment.
CREATE TABLE tasks (
  id TEXT NOT NULL PRIMARY KEY CHECK(length(id) > 0),
  owner_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT,
  title TEXT NOT NULL CHECK(length(trim(title)) > 0),
  description TEXT,
  color_code INTEGER NOT NULL,
  icon_code INTEGER NOT NULL,
  priority_code TEXT NOT NULL CHECK(priority_code IN ('optional', 'low', 'medium', 'high', 'critical')),
  status_code TEXT NOT NULL CHECK(status_code IN ('in_progress', 'paused', 'done', 'overdue', 'done_late', 'failed', 'cancelled', 'scheduled', 'pending')),
  project_id TEXT,
  category_id TEXT,
  archived INTEGER NOT NULL DEFAULT 0 CHECK(archived IN (0, 1)),
  sort_order INTEGER,
  created_at_ms INTEGER NOT NULL,
  updated_at_ms INTEGER,
  UNIQUE(id, owner_id),
  FOREIGN KEY(project_id, owner_id) REFERENCES projects(id, owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(category_id, owner_id) REFERENCES categories(id, owner_id) ON DELETE RESTRICT
);
CREATE INDEX tasks_owner_project ON tasks(owner_id, project_id);
CREATE INDEX tasks_owner_category ON tasks(owner_id, category_id);
CREATE INDEX tasks_owner_status ON tasks(owner_id, status_code);

-- Only one parent-task level exists. No project/category columns are duplicated
-- here; queries derive that context by joining the parent with the same owner.
CREATE TABLE subtasks (
  id TEXT NOT NULL PRIMARY KEY CHECK(length(id) > 0),
  owner_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT,
  task_id TEXT NOT NULL,
  title TEXT NOT NULL CHECK(length(trim(title)) > 0),
  description TEXT,
  priority_code TEXT NOT NULL CHECK(priority_code IN ('optional', 'low', 'medium', 'high', 'critical')),
  status_code TEXT NOT NULL CHECK(status_code IN ('in_progress', 'paused', 'done', 'overdue', 'done_late', 'failed', 'cancelled', 'scheduled', 'pending')),
  sort_order INTEGER,
  created_at_ms INTEGER NOT NULL,
  updated_at_ms INTEGER,
  UNIQUE(id, owner_id),
  FOREIGN KEY(task_id, owner_id) REFERENCES tasks(id, owner_id) ON DELETE RESTRICT
);
CREATE INDEX subtasks_owner_parent ON subtasks(owner_id, task_id);

-- The single authoritative many-to-many tag assignment. The editor replaces
-- these links in the same transaction as the task and child draft writes.
CREATE TABLE task_tags (
  task_id TEXT NOT NULL,
  tag_id TEXT NOT NULL,
  owner_id TEXT NOT NULL,
  PRIMARY KEY(task_id, tag_id),
  FOREIGN KEY(task_id, owner_id) REFERENCES tasks(id, owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(tag_id, owner_id) REFERENCES tags(id, owner_id) ON DELETE RESTRICT
);
CREATE INDEX task_tags_owner_tag ON task_tags(owner_id, tag_id);

-- Named units carry fixed decimal precision. Integer minor units avoid rounding;
-- no arbitrary conversion expressions or mutable conversion rules are stored.
CREATE TABLE quantity_units (
  id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT,
  label TEXT NOT NULL CHECK(length(trim(label))>0),
  decimal_places INTEGER NOT NULL CHECK(decimal_places BETWEEN 0 AND 6),
  UNIQUE(id,owner_id)
);
-- Target identity/scope and current revision pointer are separate from immutable
-- target history. Partial unique indexes allow one duration and one quantity
-- target per task/subtask, independently of explicit task completion.
CREATE TABLE task_goals (
  id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT,
  task_id TEXT,
  subtask_id TEXT,
  kind TEXT NOT NULL CHECK(kind IN ('duration','quantity')),
  scope TEXT NOT NULL CHECK(scope IN ('cumulative','occurrence')),
  current_revision INTEGER NOT NULL CHECK(current_revision>0),
  CHECK((task_id IS NOT NULL AND subtask_id IS NULL) OR (task_id IS NULL AND subtask_id IS NOT NULL)),
  UNIQUE(id,owner_id),
  FOREIGN KEY(task_id,owner_id) REFERENCES tasks(id,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(subtask_id,owner_id) REFERENCES subtasks(id,owner_id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX task_goal_kind ON task_goals(task_id,kind) WHERE task_id IS NOT NULL;
CREATE UNIQUE INDEX subtask_goal_kind ON task_goals(subtask_id,kind) WHERE subtask_id IS NOT NULL;
-- Append-only target values preserve historical attribution when targets change.
-- Revision creation and current-pointer advancement commit atomically.
CREATE TABLE goal_revisions (
  goal_id TEXT NOT NULL,
  owner_id TEXT NOT NULL,
  revision INTEGER NOT NULL CHECK(revision>0),
  target_value INTEGER NOT NULL CHECK(target_value>0),
  unit_id TEXT,
  created_at_ms INTEGER NOT NULL,
  PRIMARY KEY(goal_id,revision),
  FOREIGN KEY(goal_id,owner_id) REFERENCES task_goals(id,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(unit_id,owner_id) REFERENCES quantity_units(id,owner_id) ON DELETE RESTRICT
);
-- Stable schedule identity/current pointer. Rule storage is not recurrence
-- expansion, reminder scheduling or a policy for missed occurrences.
CREATE TABLE schedules (
  id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT,
  task_id TEXT,
  subtask_id TEXT,
  current_revision INTEGER NOT NULL CHECK(current_revision>0),
  CHECK((task_id IS NOT NULL AND subtask_id IS NULL) OR (task_id IS NULL AND subtask_id IS NOT NULL)),
  UNIQUE(id,owner_id),
  FOREIGN KEY(task_id,owner_id) REFERENCES tasks(id,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(subtask_id,owner_id) REFERENCES subtasks(id,owner_id) ON DELETE RESTRICT
);
-- Immutable schedule intent. Legacy rows retain all v2/v3 fields but have no
-- trustworthy segment boundaries. New once rows have no recurrence fields.
CREATE TABLE schedule_revisions (
  schedule_id TEXT NOT NULL,
  owner_id TEXT NOT NULL,
  revision INTEGER NOT NULL CHECK(revision>0),
  calendar_code TEXT NOT NULL CHECK(calendar_code IN ('gregorian','jalali')),
  frequency_code TEXT CHECK(frequency_code IN ('daily','weekly','monthly','yearly','interval')),
  interval_count INTEGER CHECK(interval_count>0),
  interval_unit TEXT CHECK(interval_unit IN ('minutes','hours','days','weeks','months','years')),
  anchor_date TEXT NOT NULL,
  shape TEXT NOT NULL DEFAULT 'legacy' CHECK(shape IN ('legacy','date','point','range')),
  minute_of_day INTEGER CHECK(minute_of_day BETWEEN 0 AND 1439),
  end_minute INTEGER CHECK(end_minute BETWEEN 0 AND 1439),
  end_day_offset INTEGER CHECK(end_day_offset IN (0,1)),
  weekdays_mask INTEGER NOT NULL CHECK(weekdays_mask BETWEEN 0 AND 127),
  timezone_mode TEXT CHECK(timezone_mode IN ('fixed','device')),
  timezone_id TEXT,
  invalid_date_policy TEXT CHECK(invalid_date_policy IN ('skip','clamp')),
  occurrence_limit INTEGER CHECK(occurrence_limit>0),
  inclusive_end_date TEXT,
  created_at_ms INTEGER NOT NULL,
  CHECK(CASE shape
    WHEN 'date' THEN minute_of_day IS NULL AND timezone_mode IS NULL
    ELSE minute_of_day IS NOT NULL AND timezone_mode IS NOT NULL END),
  CHECK(CASE shape WHEN 'range' THEN end_minute IS NOT NULL AND end_day_offset IS NOT NULL
    AND end_minute + end_day_offset*1440 > minute_of_day
    ELSE end_minute IS NULL AND end_day_offset IS NULL END),
  CHECK(CASE WHEN timezone_mode='fixed' THEN timezone_id IS NOT NULL
    ELSE timezone_id IS NULL END),
  CHECK(CASE WHEN frequency_code IS NULL THEN interval_count IS NULL AND interval_unit IS NULL
    AND invalid_date_policy IS NULL AND weekdays_mask=0 AND occurrence_limit IS NULL AND inclusive_end_date IS NULL
    ELSE interval_count IS NOT NULL AND invalid_date_policy IS NOT NULL
    AND ((frequency_code='interval') = (interval_unit IS NOT NULL)) END),
  CHECK(shape='legacy' OR (frequency_code IS NOT 'weekly' AND weekdays_mask=0)
    OR (frequency_code='weekly' AND weekdays_mask>0)),
  CHECK(shape!='date' OR interval_unit IS NULL OR interval_unit NOT IN ('hours','minutes')),
  CHECK(occurrence_limit IS NULL OR inclusive_end_date IS NULL),
  CHECK(inclusive_end_date IS NULL OR inclusive_end_date>=anchor_date),
  PRIMARY KEY(schedule_id,revision),
  UNIQUE(schedule_id,revision,owner_id),
  FOREIGN KEY(schedule_id,owner_id) REFERENCES schedules(id,owner_id) ON DELETE RESTRICT
);
-- Effective windows are half-open in the original nominal coordinates of one
-- origin, not in UTC or at a moved destination. Superseded segments keep lineage.
CREATE TABLE schedule_segments (
  schedule_id TEXT NOT NULL,
  revision INTEGER NOT NULL,
  owner_id TEXT NOT NULL,
  origin_revision INTEGER NOT NULL,
  replaces_revision INTEGER,
  lower_slot TEXT,
  upper_slot TEXT,
  active INTEGER NOT NULL CHECK(active IN (0,1)),
  -- Whole-series edits freeze old nominal prefixes without creating rows.
  historical INTEGER NOT NULL DEFAULT 0 CHECK(historical IN (0,1)),
  historical_device_zone TEXT CHECK(historical_device_zone IS NULL OR historical=1),
  CHECK(lower_slot IS NULL OR upper_slot IS NULL OR lower_slot<upper_slot),
  PRIMARY KEY(schedule_id,revision),
  FOREIGN KEY(schedule_id,revision,owner_id) REFERENCES schedule_revisions(schedule_id,revision,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(schedule_id,origin_revision,owner_id) REFERENCES schedule_revisions(schedule_id,revision,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(schedule_id,replaces_revision) REFERENCES schedule_segments(schedule_id,revision) ON DELETE RESTRICT
);
-- Original typed slot and effective placement are separate. A legacy row has
-- unknown original coordinates, not a guessed key or an invented civil day.
CREATE TABLE scheduled_occurrences (
  id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL,
  schedule_id TEXT NOT NULL,
  schedule_revision INTEGER NOT NULL,
  nominal_key TEXT NOT NULL CHECK(length(nominal_key)>0),
  origin_revision INTEGER,
  original_slot TEXT,
  shape TEXT NOT NULL DEFAULT 'legacy' CHECK(shape IN ('legacy','date','point','range')),
  civil_day INTEGER,
  start_ms INTEGER,
  end_ms INTEGER,
  resolved_timezone TEXT,
  status TEXT NOT NULL CHECK(status IN ('planned','completed','cancelled')),
  retired INTEGER NOT NULL DEFAULT 0 CHECK(retired IN (0,1)),
  retained INTEGER NOT NULL DEFAULT 0 CHECK(retained IN (0,1)),
  -- The last restore advances the exception token even with no active row.
  restored_exception_version INTEGER NOT NULL DEFAULT 0 CHECK(restored_exception_version>=0),
  CHECK(retired=0 OR retained=0),
  CHECK((shape='legacy' AND origin_revision IS NULL AND original_slot IS NULL AND civil_day IS NULL)
    OR (shape!='legacy' AND origin_revision IS NOT NULL AND original_slot IS NOT NULL AND civil_day IS NOT NULL)),
  CHECK(CASE shape WHEN 'date' THEN start_ms IS NULL AND end_ms IS NULL AND resolved_timezone IS NULL
    WHEN 'point' THEN start_ms IS NOT NULL AND end_ms IS NULL AND resolved_timezone IS NOT NULL
    WHEN 'range' THEN start_ms IS NOT NULL AND end_ms IS NOT NULL AND end_ms>start_ms AND resolved_timezone IS NOT NULL
    ELSE start_ms IS NOT NULL AND resolved_timezone IS NOT NULL AND (end_ms IS NULL OR end_ms>=start_ms) END),
  UNIQUE(schedule_id,nominal_key),
  UNIQUE(schedule_id,origin_revision,original_slot),
  UNIQUE(id,owner_id),
  UNIQUE(schedule_id,nominal_key,owner_id),
  FOREIGN KEY(schedule_id,schedule_revision,owner_id) REFERENCES schedule_revisions(schedule_id,revision,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(schedule_id,origin_revision,owner_id) REFERENCES schedule_revisions(schedule_id,revision,owner_id) ON DELETE RESTRICT
);
CREATE INDEX occurrences_owner_window ON scheduled_occurrences(owner_id,start_ms);
CREATE INDEX occurrences_owner_civil ON scheduled_occurrences(owner_id,civil_day) WHERE shape='date';
-- A skip or replacement is durable by original identity and compare-and-swap
-- version. Replacement intent survives even if timed projections are refreshed.
CREATE TABLE schedule_exceptions (
  schedule_id TEXT NOT NULL,
  nominal_key TEXT NOT NULL,
  owner_id TEXT NOT NULL,
  version INTEGER NOT NULL CHECK(version>0),
  kind TEXT NOT NULL CHECK(kind IN ('skip','move')),
  replacement_date TEXT,
  replacement_calendar TEXT CHECK(replacement_calendar IN ('gregorian','jalali')),
  minute_of_day INTEGER CHECK(minute_of_day BETWEEN 0 AND 1439),
  end_minute INTEGER CHECK(end_minute BETWEEN 0 AND 1439),
  end_day_offset INTEGER CHECK(end_day_offset IN (0,1)),
  timezone_mode TEXT CHECK(timezone_mode IN ('fixed','device')),
  timezone_id TEXT,
  CHECK((kind='move') = (replacement_date IS NOT NULL)),
  CHECK((replacement_date IS NULL) = (replacement_calendar IS NULL)),
  CHECK((minute_of_day IS NULL) = (timezone_mode IS NULL)),
  CHECK(replacement_date IS NOT NULL OR minute_of_day IS NULL),
  CHECK(CASE WHEN timezone_mode='fixed' THEN timezone_id IS NOT NULL ELSE timezone_id IS NULL END),
  CHECK((end_minute IS NULL AND end_day_offset IS NULL)
    OR (end_minute IS NOT NULL AND end_day_offset IS NOT NULL AND minute_of_day IS NOT NULL
      AND end_minute+end_day_offset*1440>minute_of_day)),
  PRIMARY KEY(schedule_id,nominal_key),
  FOREIGN KEY(schedule_id,nominal_key,owner_id) REFERENCES scheduled_occurrences(schedule_id,nominal_key,owner_id) ON DELETE RESTRICT
);
-- Associated timers and completed manual records share session identity.
-- Schema v3 permits a null target only for a stopped manual entry without an
-- occurrence. Uniqueness still enforces a single running timer per local owner.
CREATE TABLE time_sessions (
  id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT,
  task_id TEXT,
  subtask_id TEXT,
  occurrence_id TEXT,
  state TEXT NOT NULL CHECK(state IN ('running','paused','stopped')),
  source TEXT NOT NULL CHECK(source IN ('timer','manual')),
  created_at_ms INTEGER NOT NULL,
  CHECK((task_id IS NOT NULL AND subtask_id IS NULL) OR (task_id IS NULL AND subtask_id IS NOT NULL)
    OR (task_id IS NULL AND subtask_id IS NULL AND source='manual' AND state='stopped' AND occurrence_id IS NULL)),
  UNIQUE(id,owner_id),
  FOREIGN KEY(task_id,owner_id) REFERENCES tasks(id,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(subtask_id,owner_id) REFERENCES subtasks(id,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(occurrence_id,owner_id) REFERENCES scheduled_occurrences(id,owner_id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX one_active_timer ON time_sessions(owner_id) WHERE state='running';
-- Original intervals remain the audit source. Null end means an open timer
-- segment; uniqueness prevents competing open segments for the same owner.
CREATE TABLE time_segments (
  id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL,
  session_id TEXT NOT NULL,
  started_at_ms INTEGER NOT NULL,
  ended_at_ms INTEGER CHECK(ended_at_ms IS NULL OR ended_at_ms>=started_at_ms),
  FOREIGN KEY(session_id,owner_id) REFERENCES time_sessions(id,owner_id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX one_active_segment ON time_segments(owner_id) WHERE ended_at_ms IS NULL;
CREATE INDEX time_history_window ON time_segments(owner_id,started_at_ms,ended_at_ms);
-- Append-only revisions keep original segments untouched. Repository validation
-- requires a stopped owned session, a reason, and a positive effective interval.
CREATE TABLE time_corrections (
  segment_id TEXT NOT NULL REFERENCES time_segments(id) ON DELETE RESTRICT,
  revision INTEGER NOT NULL CHECK(revision>0),
  started_at_ms INTEGER NOT NULL,
  ended_at_ms INTEGER NOT NULL CHECK(ended_at_ms>started_at_ms),
  reason TEXT NOT NULL CHECK(length(trim(reason))>0),
  created_at_ms INTEGER NOT NULL,
  PRIMARY KEY(segment_id,revision)
);
-- Select only the last correction for effective reads; do not erase older rows.
-- This projection updates duration goals without maintaining a second counter.
CREATE VIEW effective_time_segments AS
SELECT s.id,s.owner_id,s.session_id,
       coalesce(c.started_at_ms,s.started_at_ms) AS started_at_ms,
       coalesce(c.ended_at_ms,s.ended_at_ms) AS ended_at_ms
FROM time_segments s LEFT JOIN time_corrections c ON c.segment_id=s.id
 AND c.revision=(SELECT max(prior.revision) FROM time_corrections prior WHERE prior.segment_id=s.id);
-- Quantity progress is independent of duration/time records. Each entry retains
-- its original target revision/scope; negative changes reference a prior entry.
CREATE TABLE goal_progress (
  id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL,
  goal_id TEXT NOT NULL,
  goal_revision INTEGER NOT NULL,
  occurrence_id TEXT,
  delta_value INTEGER NOT NULL CHECK(delta_value!=0),
  correction_of TEXT REFERENCES goal_progress(id) ON DELETE RESTRICT,
  recorded_at_ms INTEGER NOT NULL,
  FOREIGN KEY(goal_id,owner_id) REFERENCES task_goals(id,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(goal_id,goal_revision) REFERENCES goal_revisions(goal_id,revision) ON DELETE RESTRICT,
  FOREIGN KEY(occurrence_id,owner_id) REFERENCES scheduled_occurrences(id,owner_id) ON DELETE RESTRICT
);
CREATE INDEX progress_owner_scope ON goal_progress(owner_id,goal_id,occurrence_id);
-- Indexed activity lookups keep schedule protection checks proportional to the
-- affected slots rather than all of the profile's activity.
CREATE INDEX progress_occurrence_history ON goal_progress(owner_id,occurrence_id) WHERE occurrence_id IS NOT NULL;
CREATE INDEX sessions_occurrence_history ON time_sessions(owner_id,occurrence_id) WHERE occurrence_id IS NOT NULL;

-- S8: one immutable historical target per occurrence and goal. The repository
-- validates exact target/scope and writes this together with first activity.
-- The migration intentionally leaves existing activity without a binding.
CREATE TABLE occurrence_goal_bindings (
  owner_id TEXT NOT NULL,
  goal_id TEXT NOT NULL,
  occurrence_id TEXT NOT NULL,
  goal_revision INTEGER NOT NULL CHECK(goal_revision>0),
  bound_at_ms INTEGER NOT NULL,
  binding_source TEXT NOT NULL CHECK(binding_source IN ('firstActivity','historicalAssignment')),
  PRIMARY KEY(goal_id,occurrence_id),
  FOREIGN KEY(goal_id,owner_id) REFERENCES task_goals(id,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(goal_id,goal_revision) REFERENCES goal_revisions(goal_id,revision) ON DELETE RESTRICT,
  FOREIGN KEY(occurrence_id,owner_id) REFERENCES scheduled_occurrences(id,owner_id) ON DELETE RESTRICT
);

-- Empty settings are represented by no row. The configuration is a canonical
-- versioned application value; the schedule FK also proves exact target ownership.
CREATE TABLE reminder_schedule_settings (
  schedule_id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL,
  configuration TEXT NOT NULL CHECK(length(configuration)>0),
  FOREIGN KEY(schedule_id,owner_id) REFERENCES schedules(id,owner_id) ON DELETE RESTRICT
);

-- Inheritance has no row. An explicit disable has an empty definition set;
-- replacement has its own full set. Moves and restorations keep the same FK.
CREATE TABLE reminder_occurrence_settings (
  occurrence_id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL,
  mode TEXT NOT NULL CHECK(mode IN ('disabled','replace')),
  configuration TEXT NOT NULL CHECK(length(configuration)>0),
  FOREIGN KEY(occurrence_id,owner_id) REFERENCES scheduled_occurrences(id,owner_id) ON DELETE RESTRICT
);

-- Device-only journal excluded from portable intent. Keep the mapping after
-- cancellation to reuse its identity and never allocate an old ID to another
-- request. A non-null fingerprint represents possible platform side effects.
CREATE TABLE device_reminder_requests (
  id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT CHECK(id BETWEEN 1 AND 2147483647),
  owner_id TEXT NOT NULL,
  occurrence_id TEXT NOT NULL,
  trigger_key TEXT NOT NULL,
  fingerprint TEXT,
  acknowledged INTEGER NOT NULL DEFAULT 0 CHECK(acknowledged IN (0,1)),
  CHECK(fingerprint IS NOT NULL OR acknowledged=0),
  UNIQUE(owner_id,occurrence_id,trigger_key)
);
CREATE INDEX device_reminders_with_effect ON device_reminder_requests(id) WHERE fingerprint IS NOT NULL;
