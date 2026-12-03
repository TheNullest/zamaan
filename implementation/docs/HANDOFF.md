# Zamaan implementation handoff

Updated: 2026-12-03. Canonical application: [Implementation](..).
Authority: [requirements](REQUIREMENTS.md), [architecture](ARCHITECTURE.md),
[roadmap](ROADMAP.md), [engineering standards](../AGENTS.md).
Phase 7.3 was accepted and published at `b50bd05` on
`feature/presentation-layer`. Phases 7.4-A and 7.4-B were accepted; Phase 7.4-B
implements approved S1–S3 and S6.

## Completed work and publication
- Phases 6-7.2 remain intact: Drift schema v3, local identity/startup/DI,
  transactional task/organization/goal/timer/history workflows and tested migrations.
- Approved checkpoint commits were pushed and independently matched against GitHub:
  `0494cee` chore(repo): protect local data and validation artifacts;
  `8b40849` feat: checkpoint Drift persistence and local task workflows;
  `8e8ecfb` docs: record approved architecture and implementation status.
- Remote: `https://github.com/TheNullest/zamaan.git`; authorized branch/upstream:
  `feature/presentation-layer` / `origin/feature/presentation-layer`.
- Source documentation covers **259 files**: 225 handwritten Dart files (1,906
  declarations plus local helpers), one SQL schema, 26 native/build files and seven
  developer utilities. Includes constructors/parameters, values, failure behavior,
  ownership, transactions, revisions, concurrency, lifecycle and test isolation.
- Corrected obsolete Hive, validation, example and API-reference claims. Generated
  Dart/plugin/resource sources and Flutter-managed build files were excluded;
  frozen migration fixtures were not edited. Utility scripts were documented,
  never executed. No dependencies or behavioral fixes were introduced.
- AGENTS.md now requires source documentation in the Definition of Done and explicit
  approved Conventional Commit checkpoints. Final documentation publication uses
  `docs: establish comprehensive code documentation standards` on the same branch;
  its identity/remote match is verified in the execution result and Git history.

## Phase 7.3 completed work and verification
- One composition-owned lazy TimerCubit shares authoritative running/paused state
  across task lists, saved task/subtask controls and time history. Views do not
  close it or maintain independent timer counters.
- Start/pause/resume/stop and explicit switches work across tasks/subtasks. Resume
  can pause another explicitly confirmed timer atomically at the same boundary.
  Paused session identities and recorded intervals survive navigation/restart.
- Fixed false-success reuse of manual/paused identities during starts/switches,
  stale switch confirmations, stream-error busy unlocking and profile edits that
  unnecessarily replaced timer observations. Shutdown drains pending transitions.
- Live display uses a monotonic anchor plus saved UTC boundaries. Paused time is
  excluded. Pausing/stopping reactively updates history and duration goals;
  attaining a goal never completes a task. Significant clock divergence is
  surfaced and blocks commands without rewriting history or guessing a repair.
- No schema, generated code, fixture, dependency or global configuration changes.
  Task-form Save remains accessible while timer/organization sections scroll.
- **72 unit/widget tests passed; static analysis and formatting clean. Two native
  Windows integration scenarios passed; normal Windows debug build passed.**
  New scenarios cover concurrency, duplicate replay, rollback, scoped ownership,
  failures, monotonic display, paused exclusion, goal/history updates, restart
  recovery and closing during an in-flight write.
- Evidence: `E:/Flutter.Dart/Zamaan-validation/phase73-tests.jsonl`,
  `phase73-windows-runtime.txt`, `phase73-windows-build.txt`.
- Prior checkpoint: `02b911d`. Approved Phase 7.3 publication includes only its
  implementation, tests and documentation under
  `feat(timer): complete persistent timer workflows`, on `feature/presentation-layer`
  with upstream `origin/feature/presentation-layer`. Verify the publication hash
  against GitHub; obtain the exact commit from Git history/execution results.
- Preservation rechecked: all 41 development-data files and the Phase 4 checkpoint
  archive still match their recorded hashes. Schema, generated source, lockfile
  and quantity input helper remain unchanged; the sensitive-token scan is clean.
- Preserve unrelated parent manifest, bulk-replacement configuration and unused
  collection-name edits. Existing line-ending differences may appear in status.

## Discovered limitations requiring separate implementation work
Deferred findings from Phase 7.2-D, outside the timer workflow scope:
- Dormant TaskListViewModel simulates a delay, reads no tasks and lacks a delayed
  notification disposal guard; active task UI uses repository streams instead.
- Legacy email domain checking always returns true, without DNS/MX verification.
- justDateUTC converts local midnight to UTC; it does not construct UTC midnight.
- Legacy TimeRange constructors inconsistently assert bounds; the old occurrence
  draft does not enforce its previously documented window/percentage constraints.
- foldEitherJob ignores its callback and synchronously unwraps/casts the result.
- Windows UTF-16 conversion subtracts one from a zero API result before unsigned
  size validation; review potential underflow/allocation on invalid input.
- Legacy task attention includes exactly high priority, not critical; confirm the
  intended behavior in a later task. International name checks remain heuristics.

## Phase 7.4-B scheduling foundation

- Typed floating dates, wall-clock points and explicit same-/next-day ranges.
  Once, unlimited recurrence, valid-slot counts and inclusive civil end dates
  retain the original Gregorian/Jalali anchor. Suppression preserves valid slot
  identity; invalid dates are not treated as manually skipped slots.
- Effective segments, immutable rule snapshots and versioned skip/move overrides
  use original coordinates. Owner-scoped commands and reactive queries share the
  existing composition wiring. Protected and elapsed matches keep their source
  revision, placement and associations. Unprovable remapping fails atomically.
- Drift schema v4 copies v2/v3 occurrence keys, placements, state and links as
  stored. The [frozen v3 fixture](../test/fixtures/schema_v3.sql) records the
  exact pre-upgrade schema. Legacy series without reliable original coordinates
  remain readable, but edits/expansion require separate reconciliation.
- Verified: formatting on all nine changed handwritten Dart files, static
  analysis, **83 unit/widget tests** and **three Windows integration scenarios**.
  Migration tests exercised v1/v2/v3 to v4, a populated opaque-key upgrade,
  foreign keys, rollback and reopening. The Windows debug runner reopened a
  temporary database through production DI and recovered a moved slot, a skip
  and their rule revision. Android/web durability was not tested.
- Approved checkpoint: `feat(scheduling): add revisioned schedule persistence`
  on `origin/feature/presentation-layer`. Scope includes the generated Drift
  source and frozen fixture and excludes pre-existing unrelated changes.

## Remaining work / next step

Follow the [phase gates](ROADMAP.md) and [AD-24](adr/024-scheduling-temporal-model.md).
7.4-C is not started. The recurrence/zone engine is deferred to 7.5; slot
enumeration, remaining-count previews and DST resolution are not performed by
the repository. The per-occurrence goal query can compute a bucket but does not
choose the historical target revision for the caller (S8).

Advanced clock recovery remains open: no automatic historical repair is chosen,
and changes to the device clock while the process was stopped cannot be separated
from real elapsed time using the existing persisted UTC boundary alone. Restore,
aggregate overlap reporting, encryption and detailed goal-unit policies also remain
unresolved. Reminders, localization/Jalali entry and richer goal revision UI remain.
Android SDK 36/device and browser durability prerequisites remain unverified;
Windows results do not establish those platform guarantees. Preserve Hive files,
verified backups, mirrors and unrelated Git changes. No auth/sync/collaboration added.
