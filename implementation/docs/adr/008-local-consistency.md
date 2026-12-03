# AD-08 — Local consistency boundaries

Status: Implemented within the Phase 6 authorization.

Task/subtask draft saves, timer transitions, goal revisions and progress corrections
use explicit transactions. Composite owner-aware foreign keys prevent cross-profile
references. Unique indexes enforce one active timer/segment and one goal of each
kind per task/subtask.

Reads that assemble task records, tags and time totals share a short snapshot.
Observable queries refresh after commit. A command acknowledgement is distinct from
its subsequent query-stream update. SQLite constraints remain the final guard
against concurrent writers.

Do not await platform notification work or a competing database writer from a
transaction. The normal Drift transaction reserves a writer; keep its lifetime
bounded. Native database exceptions may arrive wrapped across an isolate and are
classified at the data boundary without exposing SQL or private values.

Deletion is restricted when related history exists. This is a safe failure
boundary, not approval of a destructive cascade or a final archival policy.
Unknown schema versions fail safely instead of resetting local data.

Validation includes rollback after child failure, migration failure after partial
DDL, reactive updates, ownership rejection and persistent timer recovery.