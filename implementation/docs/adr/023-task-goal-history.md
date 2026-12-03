# AD-23 — Typed TaskGoal and progress history

Status: Approved capability; persistence mechanics implemented in Phase 6.

Scope is defined by FR-GOAL-01 through FR-GOAL-03. Each task/subtask can have one
duration target and one quantity target, with cumulative or occurrence scope.

Duration values are positive durations at millisecond precision. Quantity values
use integer minor units with an explicitly identified measurement unit and fixed
decimal precision. No arbitrary conversion formulas are implemented.

Target revisions are immutable. Optimistic revision checks reject stale edits.
Quantity progress records retain target revision, scope and identity; corrections
reference previous entries without erasing them. Replaying a matching progress ID
does not add the amount twice. Duration progress is derived from associated time
records, including correction revisions, and is never manually incremented.

Goal attainment does not complete the task. Changing the measurement unit of an
existing goal is rejected until a conversion/history policy is approved. Historical
presentation and complete per-occurrence target-edit workflows must preserve these
references rather than reconstructing history from the latest target alone.