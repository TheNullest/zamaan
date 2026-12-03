-- Initial production persistence increment: local identity and task organization.
-- Historical Hive schemas and data files are not read by this database.

CREATE TABLE local_profiles (
  id TEXT NOT NULL PRIMARY KEY CHECK(length(id) > 0),
  display_name TEXT NOT NULL CHECK(length(trim(display_name)) > 0),
  email TEXT,
  avatar_path TEXT,
  created_at_ms INTEGER NOT NULL,
  updated_at_ms INTEGER
);

CREATE TABLE local_profile_selection (
  singleton_id INTEGER NOT NULL PRIMARY KEY DEFAULT 1 CHECK(singleton_id = 1),
  profile_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT
);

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

CREATE TABLE task_tags (
  task_id TEXT NOT NULL,
  tag_id TEXT NOT NULL,
  owner_id TEXT NOT NULL,
  PRIMARY KEY(task_id, tag_id),
  FOREIGN KEY(task_id, owner_id) REFERENCES tasks(id, owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(tag_id, owner_id) REFERENCES tags(id, owner_id) ON DELETE RESTRICT
);
CREATE INDEX task_tags_owner_tag ON task_tags(owner_id, tag_id);

CREATE TABLE quantity_units (
  id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT,
  label TEXT NOT NULL CHECK(length(trim(label))>0),
  decimal_places INTEGER NOT NULL CHECK(decimal_places BETWEEN 0 AND 6),
  UNIQUE(id,owner_id)
);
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
CREATE TABLE schedule_revisions (
  schedule_id TEXT NOT NULL,
  owner_id TEXT NOT NULL,
  revision INTEGER NOT NULL CHECK(revision>0),
  calendar_code TEXT NOT NULL CHECK(calendar_code IN ('gregorian','jalali')),
  frequency_code TEXT NOT NULL CHECK(frequency_code IN ('daily','weekly','monthly','yearly','interval')),
  interval_count INTEGER NOT NULL CHECK(interval_count>0),
  interval_unit TEXT CHECK(interval_unit IN ('minutes','hours','days','weeks','months','years')),
  anchor_date TEXT NOT NULL,
  minute_of_day INTEGER NOT NULL CHECK(minute_of_day BETWEEN 0 AND 1439),
  weekdays_mask INTEGER NOT NULL CHECK(weekdays_mask BETWEEN 0 AND 127),
  timezone_mode TEXT NOT NULL CHECK(timezone_mode IN ('fixed','device')),
  timezone_id TEXT,
  invalid_date_policy TEXT NOT NULL CHECK(invalid_date_policy IN ('skip','clamp')),
  occurrence_limit INTEGER CHECK(occurrence_limit>0),
  created_at_ms INTEGER NOT NULL,
  CHECK((timezone_mode='fixed' AND timezone_id IS NOT NULL) OR (timezone_mode='device' AND timezone_id IS NULL)),
  CHECK((frequency_code='interval' AND interval_unit IS NOT NULL) OR (frequency_code!='interval' AND interval_unit IS NULL)),
  PRIMARY KEY(schedule_id,revision),
  FOREIGN KEY(schedule_id,owner_id) REFERENCES schedules(id,owner_id) ON DELETE RESTRICT
);
CREATE TABLE scheduled_occurrences (
  id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL,
  schedule_id TEXT NOT NULL,
  schedule_revision INTEGER NOT NULL,
  nominal_key TEXT NOT NULL CHECK(length(nominal_key)>0),
  start_ms INTEGER NOT NULL,
  end_ms INTEGER CHECK(end_ms IS NULL OR end_ms>=start_ms),
  resolved_timezone TEXT NOT NULL,
  status TEXT NOT NULL CHECK(status IN ('planned','completed','cancelled')),
  UNIQUE(schedule_id,nominal_key),
  UNIQUE(id,owner_id),
  FOREIGN KEY(schedule_id,owner_id) REFERENCES schedules(id,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(schedule_id,schedule_revision) REFERENCES schedule_revisions(schedule_id,revision) ON DELETE RESTRICT
);
CREATE INDEX occurrences_owner_window ON scheduled_occurrences(owner_id,start_ms);
CREATE TABLE time_sessions (
  id TEXT NOT NULL PRIMARY KEY,
  owner_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE RESTRICT,
  task_id TEXT,
  subtask_id TEXT,
  occurrence_id TEXT,
  state TEXT NOT NULL CHECK(state IN ('running','paused','stopped')),
  source TEXT NOT NULL CHECK(source IN ('timer','manual')),
  created_at_ms INTEGER NOT NULL,
  CHECK((task_id IS NOT NULL AND subtask_id IS NULL) OR (task_id IS NULL AND subtask_id IS NOT NULL)),
  UNIQUE(id,owner_id),
  FOREIGN KEY(task_id,owner_id) REFERENCES tasks(id,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(subtask_id,owner_id) REFERENCES subtasks(id,owner_id) ON DELETE RESTRICT,
  FOREIGN KEY(occurrence_id,owner_id) REFERENCES scheduled_occurrences(id,owner_id) ON DELETE RESTRICT
);
CREATE UNIQUE INDEX one_active_timer ON time_sessions(owner_id) WHERE state='running';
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
CREATE TABLE time_corrections (
  segment_id TEXT NOT NULL REFERENCES time_segments(id) ON DELETE RESTRICT,
  revision INTEGER NOT NULL CHECK(revision>0),
  started_at_ms INTEGER NOT NULL,
  ended_at_ms INTEGER NOT NULL CHECK(ended_at_ms>started_at_ms),
  reason TEXT NOT NULL CHECK(length(trim(reason))>0),
  created_at_ms INTEGER NOT NULL,
  PRIMARY KEY(segment_id,revision)
);
CREATE VIEW effective_time_segments AS
SELECT s.id,s.owner_id,s.session_id,
       coalesce(c.started_at_ms,s.started_at_ms) AS started_at_ms,
       coalesce(c.ended_at_ms,s.ended_at_ms) AS ended_at_ms
FROM time_segments s LEFT JOIN time_corrections c ON c.segment_id=s.id
 AND c.revision=(SELECT max(prior.revision) FROM time_corrections prior WHERE prior.segment_id=s.id);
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
