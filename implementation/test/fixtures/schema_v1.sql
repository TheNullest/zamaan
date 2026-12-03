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
