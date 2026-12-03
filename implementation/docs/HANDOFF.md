# Zamaan implementation handoff

Updated: 2026-12-04. Canonical application: [Implementation](..).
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

## Phase 7.4-C — implemented and validated

Phase 7.4-C was accepted and published at `4cc240b` on
`feature/presentation-layer`. No migration or dependency change.

- **Implemented:** saved tasks and subtasks have independent reactive schedule
  lists and a shared create/edit form. It handles Gregorian and Jalali civil
  inputs, date-only/point/range timing, overnight ranges, recurrence and
  termination, and fixed/follow-device zone intent. The Cubit saves through
  the existing repository, retaining failed drafts and rejecting duplicate
  submissions. No schema migration was introduced.
- **Implemented:** Simple is the default profile preference; Advanced
  discloses more controls without changing drafts or business records.
  The mode selector is available in settings and the editor. The shared
  dark tokens, light theme and adaptive layout are documented in
  [AD-25](adr/025-adaptive-presentation.md).
- **History regression:** the test tapped a laid-out child below the viewport,
  where the fixed Save bar intercepted the tap. Centering the action in the
  scrolling body, settling the frame, and asserting hit-testability confirms
  that it is reachable. No production layout or navigation change was required;
  the test retains its task/subtask record isolation assertions.
- **Validation:** 15 changed Dart files passed formatting; static analysis
  reported no issues after brace-only lint fixes. All **90 unit/widget tests**
  passed. The three existing Windows scenarios and the affected schedule editor
  scenario passed (the latter on a focused rerun after waiting for the menu
  callback). The editor scenario used the real Windows secure-storage adapter:
  a fresh profile started in Simple, the Advanced selection was read back from
  the native store, and a recreated DI graph restored it. The test removed and
  verified deletion of only its disposable profile key. Android/web runtime
  persistence was not verified here.
- **Actual Flutter captures:** `mobile-simple.png`, `mobile-advanced.png`,
  `desktop-simple.png`, and `desktop-advanced.png` are in
  `E:/Flutter.Dart/Zamaan-validation/phase74c-final-screenshots`.
  The dark editor was captured at 390 × 844 and 1440 × 1060 logical pixels
  with app icons and without the debug banner. These are rendered UI, not mockups.
- **Approved checkpoint:** `feat(scheduling): add adaptive schedule editors`.

## Phase 7.5-A — calendar arithmetic and nominal recurrence

- Added bidirectional Gregorian/Jalali civil day ordinals, leap-year checks
  and month lengths without changing the existing supported calendar ranges.
  Daily, ISO weekly, monthly, yearly and single-unit intervals use the original
  anchor. Clamping affects civil placement, not nominal identity; invalid
  SKIP candidates do not consume count. Inclusive end dates include all
  nominal start minutes on the effective civil day.
- The [pure engine](../lib/features/task_center/domain/services/recurrence_engine.dart)
  returns existing original-slot values in half-open windows. Each page
  examines at most 512 candidates. Cursor progress includes omitted candidates
  and any prefix needed for exact valid-slot counts. No clock, timezone,
  database, UI, new dependency or migration is involved.
- Verified: Dart formatting on all three touched source/test files, clean
  static analysis, **17 focused recurrence tests**, the domain isolation test,
  and **107 total regression tests**. Tests include overlapping and dense
  windows, leap/month boundaries, invalid input and overflow-safe progression.
  No platform integration was run for this pure domain increment.
- Accepted and published at `d094c5c` on `origin/feature/presentation-layer`:
  `feat(scheduling): calculate nominal recurrence windows`.

## Phase 7.5-B — offline temporal resolution (accepted)

- Finalized S4 in [requirements](REQUIREMENTS.md) and
  [AD-24](adr/024-scheduling-temporal-model.md). The pure Dart resolver
  projects an existing nominal slot to a floating civil day or timed UTC
  placement without altering its original coordinates or allocating an ID.
  Fixed rules use the exact named zone; follow-device takes one explicit
  zone snapshot. Unknown or absent identities fail without substitution.
- Timed endpoints resolve independently, with explicit overnight intent.
  Forward gaps shift by the actual offset change; overlaps use the earlier
  instant. Equal or reversed UTC endpoints fail without writing a placement.
- Bundled `timezone` 0.11.2 / IANA 2026e needs no runtime connectivity; historic
  data can be incomplete, especially before 1970. Variable-offset zones reject
  UTC instants from 2038 onward; constant-offset names are not subject to that
  cutoff. This coverage limit blocks production release; 7.5-G must address it
  before the 7.5-F audit. Phase 7.5-B did not capture platform zones or
  refresh persisted placements.
- Verified formatting, clean static analysis, **17 focused temporal tests**,
  **35 targeted tests** including recurrence and domain isolation, and
  **124 unit/widget regression tests**. The VS Code run also passed four
  Windows persistence integration tests and counted `tearDownAll` as a
  separate result, not a test. Vectors include New York, Lord Howe, Kathmandu,
  historical Paris and Apia's skipped day. No schema, generated source, Hive,
  backup or configured mirror changes.
- Published checkpoint `bccad374d93eb469622514ccfc797725eb23023e` on
  `origin/feature/presentation-layer`:
  `feat(scheduling): resolve nominal slots with offline timezone rules`.

## Phase 7.5-C — occurrence materialization (accepted)

- The [repository command](../lib/features/task_center/domain/repositories/schedule_repository.dart)
  projects an explicitly bounded effective window for one observed, owned
  task/subtask schedule. It selects active revision segments, walks bounded
  Gregorian/Jalali recurrence pages and retains original keys and opaque IDs.
  It applies durable skips and finds moved-in/out placements even when nominal
  coordinates are outside the requested window.
- Planning and platform calls run outside SQLite. All successful pages publish
  atomically after optimistic rechecks of the owner, revision, exceptions and
  activity. Replays are no-ops; conflicts replan within a fixed budget. Derived
  placements never rewrite completed, linked, retained or started records.
  Ambiguous legacy identities, oversized requests and unsupported projections
  fail explicitly without partial success. No schema, generated source or
  dependency change was needed.
- Re-requesting the same window resamples the named device zone for pending
  follow-device slots and destinations. Fixed and floating rules need no device
  lookup. Windows uses system ICU/CLDR mapping; the Android host exposes the OS
  ID but runtime remains unverified. Web, iOS, macOS and Linux explicitly
  report unsupported discovery when needed. There is no background refresh.
- **Verified:** formatting for ten touched Dart files, clean static analysis,
  **49 targeted tests** (14 new materialization regressions) and **138 total
  unit/widget tests**. The late-page failure test injects a SQLite error after
  inserts from an earlier page, verifies zero rows, and observes only the full
  committed result on retry. Travel, completion races and the 2038 rollback
  use injected zone snapshots.
- **Five Windows integration scenarios passed** (excluding `tearDownAll`).
  The new production-channel test read `Asia/Tehran` from the host's
  `Iran Standard Time` key, materialized a follow-device slot and checked its
  identity, placement and zone after closing and reopening disposable native
  SQLite. No OS timezone setting was changed. Android SDK 36 and an attached
  Android device were absent; Android build/runtime discovery was not verified.
- Authorized checkpoint on `origin/feature/presentation-layer`:
  `feat(scheduling): materialize bounded occurrence windows`. Final review
  confirmed the existing uniqueness and activity guards and clarified the
  source comments without changing executable code or rerunning the accepted
  validation baseline. The checkpoint uses the lowercase `implementation/`
  index paths.

## Continuation after Phase 7.5-C

Stop at the accepted checkpoint; 7.5-D is not part of this change. Follow the
[phase gates](ROADMAP.md) and [AD-24](adr/024-scheduling-temporal-model.md).

Phase 7.5-G must deliver offline, versioned IANA data, TZif POSIX footer
interpretation or an equivalent reliable solution, and a documented update
strategy. Close the release blocker with verified extended future coverage,
explicit rejection when rules are unavailable, and preservation of historical
IDs, nominal keys, and placements after a data update. Complete 7.5-G before
the final temporal correctness audit (7.5-F); this checkpoint implements none
of 7.5-G.

Remaining-count previews are separate. The
per-occurrence goal query can compute a bucket but does not choose the
historical target revision for the caller (S8).

Advanced clock recovery remains open: no automatic historical repair is chosen,
and changes to the device clock while the process was stopped cannot be separated
from real elapsed time using the existing persisted UTC boundary alone. Restore,
aggregate overlap reporting, encryption and detailed goal-unit policies also remain
unresolved. Reminders, localization/Jalali entry and richer goal revision UI remain.
Android SDK 36/device and browser durability prerequisites remain unverified;
Windows results do not establish those platform guarantees. Preserve Hive files,
verified backups, mirrors and unrelated Git changes. No auth/sync/collaboration added.
