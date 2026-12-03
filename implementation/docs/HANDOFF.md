# Zamaan implementation handoff

Updated: 2026-12-03. Canonical application: [Implementation](..).
Authority: [requirements](REQUIREMENTS.md), [architecture](ARCHITECTURE.md),
[roadmap](ROADMAP.md), [engineering standards](../AGENTS.md).
Phase 7.2-D completes documentation/checkpoint work only; Phase 7.3 has not started.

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

## Validation and integrity
- Executable Dart token sequences match the pre-documentation snapshot (ignoring
  comments, formatting commas and line-ending spelling); native/build/script code,
  SQL definitions, generated Drift source and migration fixtures are unchanged.
- Coverage audit found no undocumented declarations/local helpers in the selected
  handwritten Dart scope. Formatting and static analysis passed.
- **59 unit/widget tests passed; one native Windows integration passed; normal
  Windows debug build passed.** Platform integration covers task/organization/goal
  creation, manual/corrected/overlapping time and temporary SQLite reopening.
- `dart doc --dry-run`: zero errors and no handwritten-reference warnings. Three
  warnings remain in inherited Drift manager documentation; dependency/generated
  code was not modified to suppress them.
- Diagnostics/snapshots: `E:/Flutter.Dart/Zamaan-validation/phase72d-documentation`.
  They remain outside Git. Existing Hive data/verified checkpoints are preserved.
- Unrelated parent manifest, bulk-replacement configuration and unused collection
  naming edits remain uncommitted. Existing line-ending differences may still
  appear in Git status; do not reset or normalize unrelated working files.

## Discovered limitations requiring separate implementation work
No defects were silently fixed in this documentation milestone:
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

## Remaining work / next step
Schedule/occurrence workflows and recurrence policies remain pending, along with
reminders, localization/Jalali entry, advanced clock recovery, goal revision UI and
portable restore/encryption decisions. Android SDK 36/device and browser durability
prerequisites remain unverified; Windows results do not establish those guarantees.
Stop after Phase 7.2-D. A future Phase 7.3 should resolve affected temporal policies
before schedule/occurrence implementation. No authentication, sync or collaboration
was added. Preserve Hive files, backups, configured mirrors and unrelated Git work.
