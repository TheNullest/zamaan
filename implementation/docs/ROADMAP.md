# Implementation roadmap

Current execution checkpoint and next bounded increment: [HANDOFF](HANDOFF.md).

## Verified foundation
- [x] Record approved requirements and accepted primary persistence decision.
- [x] Resolve dependencies on Flutter 3.50.1 / Dart 3.14.0 using configured mirrors.
- [x] Generate Drift code and retain the application lockfile.
- [x] Switch startup, local identity and dependency injection to SQLite.
- [x] Integrate project/category/tag/task/subtask repositories and an atomic editor.
- [x] Enforce one category/project per task and inherited subtask context.
- [x] Add typed TaskGoal targets, units, revisions and scoped quantity progress.
- [x] Add persistent timer lifecycle, switching, manual records and correction history.
- [x] Add schedule revisions, occurrence persistence and observable agenda queries.
- [x] Remove replaced Hive persistence/dependencies and domain framework coupling.
- [x] Validate v1-to-v2 migration, migration failure rollback and downgrade rejection.
- [x] Exercise native Windows onboarding, task persistence and database reopen.
- [x] Compile production storage and repository code for web.
- [x] Add task/subtask cumulative goal screens, exact decimal quantity entry,
  named units and reactive progress through Cubit and repository contracts.
- [x] Preserve failed goal drafts, prevent duplicate in-flight submissions, and
  keep goal attainment independent of task completion.
- [x] Phase 7.1: project/category/tag creation, editing, reactive listing and
  confirmed deletion of unassigned records; assigned records remain protected.
- [x] Assign/clear one project, one category and multiple tags in task forms,
  including reactive option updates without losing unsaved task/subtask drafts.
- [x] Validate organization CRUD, owner isolation, deletion/batch rollback,
  atomic assignments, inherited subtask context and native Windows recovery.
- [x] Phase 7.2: reactive global/task/subtask time history, standalone/associated
  manual entries, append-only corrections with reasons and stale-edit checks.
- [x] Add device-local Gregorian date/time and duration inputs, failed-draft
  preservation, overlap warnings and reactive corrected duration-goal progress.
- [x] Validate v2-to-v3 standalone-entry migration, rollback, timer preservation,
  owner isolation, correction audits and native Windows reopen through the UI.
- [x] Phase 7.2-D: publish the approved three-commit Git checkpoint on the feature
  branch with upstream/remote verification; preserve unrelated working changes.
- [x] Document 259 handwritten Dart, schema, native/build and developer utility
  files, including private lifecycle logic and retained legacy limitations.
- [x] Establish mandatory source documentation/Definition of Done and approved
  Conventional Commit checkpoint workflow in AGENTS.md.
- [x] Verify executable-token/schema/fixture preservation, unchanged generated
  source, clean analysis, 59 regressions and native Windows integration/build.
- [x] Phase 7.3: shared timer start/pause/resume/stop controls, explicit task/subtask
  switching and atomic switching back to a retained paused session.
- [x] Recover running/paused identities after native reopen; display live elapsed
  time monotonically and exclude paused time without persisting another counter.
- [x] Protect duplicate/concurrent commands, stale confirmations, stream failures,
  source-identity reuse and shutdown while an atomic transition is in flight.
- [x] Validate timer history/goal updates, clock-divergence safety and Windows UI
  restart recovery with 72 unit/widget tests and two native integration scenarios.

## Remaining increments
1. Schedule/occurrence management workflows, resolving the affected recurrence
   and temporal policies before implementing their behavior.
   Cumulative goal creation/entry is implemented; occurrence entry, correction
   and revision management UI remain.
2. Calendar-aware recurrence expansion and complete series-edit/exception workflows,
   resolving the remaining grammar and temporal policies explicitly.
3. Reminder intent, platform reconciliation and bilingual UI.
4. Production portable recovery after restore/active-timer/encryption policies are
   resolved. Phase 5 backup evidence is not a production backup feature.
5. Explicit clock-anomaly recovery policy (monotonic display is complete), history
   filtering and localized/Jalali entry beyond the completed basic workflows.
6. Android runtime once SDK 36/device prerequisites are provided; deploy web assets
   and verify browser storage, offline shell and multi-tab behavior.

## Safety and evidence
SDK readiness was confirmed by the user before execution resumed.
All automated persistence/runtime tests use in-memory or newly created temporary
SQLite databases. Existing Hive data and the Phase 4 checkpoint remain protected.
Phase 5 remains evidence, not the production schema.

Existing application compile blockers were corrected. Windows integration and
targeted persistence tests passed during development. Final diagnostic output is
kept under the sibling Zamaan-validation directory; report only executed results.
Git mutations require assignment-specific authorization under AGENTS.md. Phase
7.2-D authorizes its checkpoint/documentation commits and feature-branch pushes;
this is not blanket approval for future milestones. Hive reset/importer and
remote application integration remain outside the approved implementation scope.
