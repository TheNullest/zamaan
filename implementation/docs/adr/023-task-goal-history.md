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

## S8 decision — approved 2026-12-11; 7.6-A-R1 locally accepted

Materialization and reads never freeze targets. A unique occurrence-goal
binding references an immutable retained revision and records commit-time
provenance (first activity or explicit historical assignment). Time binds at
start/manual commit, not closure; quantity binds at first valid entry. Both
writes share the activity transaction. Corrections retain original revision
and occurrence even when the historical bucket is reconciled to a different
retained target. No target is inferred for pre-existing activity; the user
selects one explicitly before attainment is reported. The effective closed
time/quantity sum remains authoritative. See REQUIREMENTS.md S8. Schema v7
adds only the new binding table; v1–v6 migrations do not backfill it. Existing
v6 schema fixture is derived from the exact published input. R1 local validation and independent archive review are complete; see
[7.6-A](../development/milestones/7.6-A.md). No goal scope/unit conversion approved.
