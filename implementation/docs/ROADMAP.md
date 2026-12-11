# Implementation roadmap

Current execution checkpoint and next bounded increment: [HANDOFF](HANDOFF.md).
Long-term capability scope: [PRODUCT_VISION](PRODUCT_VISION.md).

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

- [x] Phase 7.4-A: baseline v3 fit, temporal design, decision register and
  execution gates documented; no scheduling behavior or migration shipped.
- [x] Phase 7.4-B: scheduling domain and v4 persistence validated.
- [x] Phase 7.4-C: saved-target definition editors and Simple/Advanced presentation
  validated with 90 unit/widget tests, native Windows preference reopening
  and real mobile/desktop editor captures.
- [x] Phase 7.5-A: pure Gregorian/Jalali calendar arithmetic and nominal
  recurrence validated with 17 focused tests and 107 full regression tests.
- [x] Phase 7.5-B: offline named-zone and DST resolution using finalized S4.
  Accepted with 124 unit/widget tests (including 17 temporal tests) and four
  additional Windows integration tests.
  Platform zone discovery and occurrence materialization are not part of this phase.
- [x] Phase 7.5-C: bounded, atomic occurrence materialization and named
  device-zone refresh. Verified with 138 unit/widget tests and five Windows
  integration scenarios, including real zone capture and native SQLite reopen.
  Android discovery is implemented but not runtime-verified.
- [x] Phase 7.5-D: accepted revision-aware schedule edits, including R1-R3.
  Frozen nominal cuts and retained effective placements survive clock reversal
  and SQLite reopen. Four acceptance regressions and the protection matrix
  passed. See [handoff](HANDOFF.md) for validation and checkpoint scope.
- [x] Phase 7.5-E1: owner-scoped reactive calendar queries, bounded navigation,
  and a minimal routed query host. E2 layouts are now implemented and published;
  formal E2 acceptance and E3 editing remain pending.

## Scheduling implementation order

Use [AD-24](adr/024-scheduling-temporal-model.md) and the numbered
[policy register](REQUIREMENTS.md). Do not infer approval from this plan.

| Phase / prerequisite | Bounded deliverable | Acceptance evidence before advancing |
|---|---|---|
| **7.4-B — domain and persistence**. S1–S3 and S6 approved. | Implemented typed once/recurring shapes, termination, effective segments, durable overrides, protected projections, target-scoped streams and atomic scoped edits. Drift v4 upgrades v1–v3; the v3 schema is frozen as a fixture. Commands operate on known slots only. | See [handoff](HANDOFF.md) for executed validation, legacy limitations and the approved Git checkpoint. |
| **7.4-C — definition editor and adaptive presentation**. Complete and validated. | Create/view/revise definitions for saved tasks and subtasks. Share one validated draft across Simple and Advanced, with dark tokens and responsive controls. No occurrence actions, series splits or expansion-dependent previews. | See [handoff](HANDOFF.md) for the regression evidence, Windows platform storage verification and screenshot paths. |
| **7.5-A — calendar arithmetic and recurrence**. Uses approved S1–S3 and the existing original-slot model. | Pure Gregorian/Jalali arithmetic, anchored recurrence, weekday selectors, valid-slot counting and bounded pages with stable nominal coordinates. No zone or persistence integration. | See [handoff](HANDOFF.md) for focused and regression verification. |
| **7.5-B — temporal resolution**. Uses finalized S4 and 7.5-A slots. | Resolve floating days and timed points/ranges with embedded IANA rules, fixed names or an injected device-zone snapshot. Preserve nominal slots; shift by the actual gap, select the earlier overlap, and reject nonpositive UTC ranges. No persistence or OS calls. | See [handoff](HANDOFF.md) for independent transition vectors, coverage limits and executed verification. |
| **7.5-C — occurrence materialization**. Accepted; uses 7.5-A/B and existing revisioned persistence. | Implemented explicit task/subtask windows, bounded recurrence pages, effective segments, durable skips/moves, stable IDs and atomic publication. Calling the same window refreshes eligible future device-zone placements; fixed/elapsed/protected projections retain their semantics. No agenda UI or OS reminders. | See [handoff](HANDOFF.md) for rollback, overlap/concurrency, travel, cutoff, ownership and Windows recovery evidence. 7.5-D remains separate. |
| **7.5-D / R3 — series edits and occurrence exceptions**. Accepted. | Keep elapsed effective moves and frozen original history across rewinds; retain future editing, restore versions, bounded planning and atomic publication. R3 reuses SQLite v6; no new migration or UI changes. | See [handoff](HANDOFF.md) for separate regression and Windows counts. |
| **7.5-E1 — reactive calendar foundation**. Accepted. | Materialize bounded windows and observe committed placements, including task/subtask context, filters and device-zone refresh. Civil navigation is independent of locale and display mode. | See [handoff](HANDOFF.md) for stale-request, ownership, legacy-read and regression evidence. |
| **7.5-E2 — responsive calendar and agenda**. Implemented; acceptance pending. | Shared Simple and Advanced calendar workspace, civil navigation, filters, responsive panes and explicit dense-window recovery. | See [handoff](HANDOFF.md) for reported validation and outstanding evidence. |
| **7.5-E3 - occurrence and series editing interfaces**. E3-1, E3-2, E3-3A/B/R1, E3-3C, E3-4 R5 and E3-5 R1 published. | **7.5-E3-3C Series Editing Interfaces:** [C1 shared fields](development/milestones/7.5-E3-3C1.md) accepted locally with both low findings closed. [C2 standalone editor](development/milestones/7.5-E3-3C2.md) accepted locally at R3; [R1 remediation](development/milestones/7.5-E3-3C2-R1.md) independently reviewed (311 full passes), still conditional. [R2](development/milestones/7.5-E3-3C2-R2.md) was independently reviewed (319 full passes); inactive-route initialization closed, input authority remained conditional. [R3](development/milestones/7.5-E3-3C2-R3.md) was independently accepted locally (321 full passes); both input-consistency findings closed. [C3 calendar entry](development/milestones/7.5-E3-3C3.md) accepted on reviewed source and local execution evidence (327 full, six C3, 20 calendar passes; clean analysis). E3-3C published at [verified checkpoint](https://github.com/TheNullest/zamaan/commit/0a1ddc16ac9f104cc15026867595fb0ebfa0ee08); FV-AI-01 recorded separately as future scope only. See the [handoff](HANDOFF.md#75-e3-3c-series-editing-interfaces). E3-4 R5 and E3-5 R1 published at [32688d1](https://github.com/TheNullest/zamaan/commit/32688d16b4539e67bdb87e7c9e68abb23d65841f); native/manual acceptance remains open. 7.5-G subsequently published; 7.5-F audit initiated. | [R1 publication and validation](development/milestones/7.5-E3-3AB-R1.md): 284 prior independent unit/widget passes. E2 visual/native and broader platform gates remain open. |
| **7.5-G — Extended Timezone Coverage**. R2 accepted on reviewed source and developer-executed evidence; published and remotely verified at [e7974478](https://github.com/TheNullest/zamaan/commit/e7974478cf06c5ac4ce853720ed7b117f63b0195). | Use offline, versioned IANA data and interpret TZif POSIX footer rules or use an equivalent reliable solution. Extended variable-offset projections through 2499 UTC (2500 exclusive). Define how to update and validate the database. Preserve historical occurrence identities and placements; reject unsupported projections explicitly. | Verify post-cutoff gap/overlap and ordinary projections offline, failures outside supported rules, and unchanged historical keys, IDs and placements after a timezone-data update. |
| **7.5-F — final temporal correctness audit**. R1/R2 independently accepted locally (364 full, 265 focused passes; clean analysis and no-write format; 10 serial audit cases reported passed); consolidated publication pending. | Audit recurrence, temporal resolution, and materialization together, including extended coverage and update behavior. | Record the supported horizon, offline/platform evidence, and regression results before production release. |
| **7.6 — occurrence goals**. Stable 7.5 IDs/agenda; finalize S8 before implementation. | Select an explicit matching slot in goal, timer and manual-entry workflows; extend the existing goal/time repositories and Cubits. Attribute historical targets per S8 (add a minimal binding only if needed). Reuse exact minor-unit input and effective segments; no second total or completion coupling. | Two slots and two targets: isolated quantities, idempotent entry/correction, pause/reopen/stop and corrected durations update just the linked bucket; historical target survives revision/edit/restart. Reject wrong owner/target, preserve unlinked cumulative and standalone history. Attainment leaves occurrence, task and subtask states unchanged. |

For each implementation increment document changed source/tests, format, analyze,
run focused regressions and update this roadmap/handoff. Validate native reopen
on temporary SQLite; Android/web durability requires separate runtime evidence.

## Other remaining increments
1. Reminder intent, platform reconciliation and bilingual UI.
2. Production portable recovery after restore/active-timer/encryption policies are
   resolved. Phase 5 backup evidence is not a production backup feature.
3. Explicit clock-anomaly recovery policy (monotonic display is complete), history
   filtering and localized/Jalali entry beyond the completed basic workflows.
4. Android runtime once SDK 36/device prerequisites are provided; deploy web assets
   and verify browser storage, offline shell and multi-tab behavior.

## First-release sequencing and future presentation

**Current work:** [7.5-F integrated temporal correctness audit](development/milestones/7.5-F.md) on the remotely verified 7.5-G R2 checkpoint [e7974478](https://github.com/TheNullest/zamaan/commit/e7974478cf06c5ac4ce853720ed7b117f63b0195). Inherited: 339 full, 159 focused passes; clean analysis. Initial audit: six developer-executed diagnostics reviewed (F-01 reproduced, five correctness cases passed). [7.5-F-R1](development/milestones/7.5-F-R1.md) is independently accepted locally: 354 full, 255 focused passes, clean analysis and no-write format; F-01 projection defect closed. [7.5-F-R2](development/milestones/7.5-F-R2.md) is independently accepted locally: 364 full, 265 focused passes and 10 serial cases separately reported passed. See the [reviewed manifest](development/manifests/7.5-F-R2-reviewed.json). Documentation closeout precedes separately authorized consolidated publication. No 7.6 implementation authorized.
E3-4 R5 and E3-5 R1 are published together at [32688d1](https://github.com/TheNullest/zamaan/commit/32688d16b4539e67bdb87e7c9e68abb23d65841f). Inherited evidence: 331 full unit/widget passes, clean analysis, 18 reviewed widget captures, six reviewed Dart files and an exact 18-path commit inventory. No independent SDK rerun is implied.
Native/manual verification, E2 formal closeout, platform checks, and unresolved product policies remain open. 7.5-G publication is verified. 7.5-F applicable local acceptance is complete; Git publication remains separately authorized.

E3-3C and E3-4/E3-5 are published. Retain the separately verified acceptance gates and outstanding E2 evidence. 7.5-G R2 is published and its source/unit-widget evidence gate is satisfied. 7.5-F applicable local acceptance is complete; retain native/platform and product-policy gates before advancing the release. The requirements register remains the
authority for unresolved policies, including S5 and S8. Application-wide adaptive
navigation and a detailed interactive timeline remain proposed 7.11 presentation
refinement work; final interaction designs and breakpoints are not approved.

## Approved long-term capability backlog (not scheduled)

The capability families below were approved on 2026-12-07, with behavioral
challenges added on 2026-12-08 and FV-AI-01 confirmed on 2026-12-10.
They extend the product vision without adding
first-release gates or changing the active E3 scope.
Dependencies are planning guidance, not an approved execution order or phase number.

| Capability / requirement IDs | Planning dependency and acceptance focus |
|---|---|
| Focus Sessions / Pomodoro (FV-FOCUS-01) | Reuse stable timer and work associations; define work/rest states, recovery, transitions and notification behavior. |
| Custom measurements and performance metrics (FV-MEASURE-01/02) | Reuse goal/time/task evidence; define typed observations, derived values and planned-effort semantics, corrections and aggregation. |
| Personal behavioral challenges (FV-CHALLENGE-01) | Define abstinence/limit/consistency/replacement rules, civil evaluation windows, voluntary check-ins, missing evidence, corrections and non-punitive recovery. Reuse measurement and goal evaluation where appropriate; validate offline use independently of rewards. Any passive observation requires separate privacy and platform approval. |
| Personal gamification (FV-GAME-01) | Define trustworthy activity eligibility, optional rewards, flexible streaks, corrections and non-punitive behavior. |
| Time banking (FV-BANK-01) | Define credit rules, exact accounting, spending, reversals and durable history separate from recorded time. |
| Advanced analytics (FV-ANALYTICS-01) | Define consistent metrics, historical attribution, missing data and overlap behavior; validate useful summaries. |
| Collaborative gamification (FV-GAME-02) | Requires separately approved accounts/sync/collaboration, sharing consent, permissions and reconciliation policies. |
| AI-assisted conversational scheduling and natural language planning (FV-AI-01) | Second major release or later; approved future family only, not implemented or scheduled. Prefer deterministic offline NLP, then optional on-device AI; evaluate suitable affordable optional hybrid/remote AI later. No first-release AI gate. |

FV-AI-01 maturity dependencies (conceptual, not phases or estimates):

- Natural Language Input: stable task, schedule and command/form interfaces.
- Intelligent Scheduling and Planning Assistant: approved availability, priority,
  constraint, goal and conflict policies in addition to those interfaces.
- Personal Productivity Intelligence: explicitly authorized historical evidence
  and, where applicable, mature focus, measurement, challenge and analytics.
- Advanced Planning Agent: separate authorization, delegation, confirmation,
  audit, cancellation, recovery, privacy/security and, for collaboration,
  approved synchronization/permission foundations.

Do not make basic natural-language input depend on all future capability
families. Define a detailed roadmap only when the relevant future release is
planned. Preserve existing first-release milestone IDs, sequence and blockers.

Before implementation, approve detailed requirements, architecture and a bounded
increment with verification criteria. No speculative schema, package or remote
service changes are needed now. First-release requirements and deferred remote
work retain their existing priority boundaries.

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

## Current work — Phase 7.6 (2026-12-11)

This status supersedes previous pending-publication wording. Phase 7.5-F is
accepted and published at [959c28a](https://github.com/TheNullest/zamaan/commit/959c28a58ec119de4b4f4da83ecdcb952b4aca2b);
remote branch independently reverified before 7.6-A. Inherited 364 full,
265 focused, ten separately reported serial passes; clean analysis/no-write
format. No new SDK execution is implied.

| Increment | Scope | Status |
|---|---|---|
| 7.6-A | S8 binding foundation, migration, atomic writes and historical reads | S8 approved; R1 independently accepted locally (377 full, 143 focused; clean analysis/format); exact recovery verified; publication pending |
| 7.6-B | Explicit occurrence selection for timer/manual/quantity activity, protected corrections | Planned after A publication; separate assignment |
| 7.6-C | Goal scope/revision editing and progress/attainment UI | Planned after A/B |
| 7.6 acceptance | Full integrated regression, documentation, exact integrity evidence | Separate review and publication authorization required |

See [7.6-A](development/milestones/7.6-A.md). Native/manual, Android/web, E2
formal closeout and other production release gates remain open. No future
capability implementation or Git mutation authorized.

The accepted R1 source and automated evidence supersede earlier candidate
wording. Final documentation closeout does not authorize publication or 7.6-B.
