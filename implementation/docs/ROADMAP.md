# Implementation roadmap

## Phase 7.8 portable recovery

- **7.8-A — Policy and architecture.** PR1–PR8 approved with mandatory safeguards.
  Documentation closeout verified on the published 7.7 integrated checkpoint.
  [Approved architecture and policy register](adr/027-portable-recovery.md)
- **7.8-B — Production Backup and Restoration Engine.** Published at
  `92240e8f2e29ba99a95dc6c20ed3df4569930876` after independent engineering
  CONDITIONAL PASS. The versioned encrypted snapshot, staging validator,
  maintenance fence, atomic replacement and committed-workspace recovery are
  implemented. The format and capacity remain provisional until representative
  Android and release measurements. [Engine evidence](development/milestones/7.8-B.md)
- **7.8-C — Bilingual Recovery Interfaces and Integrated Acceptance.**
  Published at `13fb3fe8a4a0825a16adcefb8999c8504913affa` after independent
  engineering CONDITIONAL PASS with Settings and fresh-install recovery,
  startup guidance, Windows file selection and installation-scoped outcomes.
  That checkpoint left Android release, Android–Windows interchange and
  production recovery pending. Web stays a feasibility target.
  [Integrated evidence](development/milestones/7.8-C.md#consolidated-independent-acceptance)
- **7.8-D — Android readiness and recovery release qualification.**
  Local toolchain alignment, independent recovery reference vector and
  Windows profile measurements through 45,000 added history records.
  Evaluation debug and both release APKs built. Release package and backup
  rule checks passed. The API 34 emulator verified recovery through Android
  Files and synthetic Windows–Android archive interchange in both directions.
  Engineering **CONDITIONAL PASS**. Android release acceptance stays **OPEN**.
  Production activation and format approval remain gated.
  [Qualification and remaining gates](development/milestones/7.8-D.md)

- **7.8-E — Physical Device & Production Recovery Qualification.**
  **BLOCKED** for qualification closeout. Host regressions and all three APK
  builds passed. API 34 emulator and Windows checks cover exact Unicode
  exchange. Remaining gates include physical devices, reminders, cloud
  providers, backup and OEM transfer, performance, security and production
  signing. Android release acceptance stays **OPEN** and production recovery
  stays **GATED**. [Qualification record](development/milestones/7.8-E.md)

[Design review evidence](development/milestones/7.8-A.md)

## Phase 7.7 reminder management

Phase 7.7 Integrated Acceptance passed for the local engineering candidate on
published 7.7-A and 7.7-B. The permission-loss reporting correction and closeout
are published at `4d04ba22d0b46c0f597662718bd448cbfe8dbc88`. Native Android
release evidence remains open.
[Integrated evidence](development/milestones/7.7-IA.md)

Phase 7.7-B was published as a conditionally accepted engineering checkpoint at
[`efaf091`](https://github.com/TheNullest/zamaan/commit/efaf0914eebdbea28143a7bcbc034b21db5d88d7).
It adds English and Persian schedule and occurrence reminder editors,
calculated trigger previews, and calendar markers for committed configuration.
[Phase 7.7-B evidence](development/milestones/7.7-B.md)

7.7-A implements the engine, intent persistence, device reconciliation and app lifecycle on the published Phase 7.6 closeout. See the [milestone evidence](development/milestones/7.7-A.md) for verification and platform prerequisites. Phase 7.7-B covers the separately authorized bilingual editing and capability UI. Native Android notification acceptance and any supported Windows packaging remain release gates. [Approved policies](REQUIREMENTS.md#approved-phase-77-reminder-policy-2026-12-12)

Phase 7.7-A was published as a conditionally accepted engineering checkpoint at
[`2221fe1`](https://github.com/TheNullest/zamaan/commit/2221fe19625e06c41a4e43d4e41e518447517de2).
[Acceptance review](development/milestones/7.7-A.md#consolidated-acceptance-review)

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
1. Reminder intent, platform reconciliation and bilingual UI passed integrated
   engineering acceptance. Native Android release verification remains open.
2. Production portable recovery under approved PR1–PR8. Engine and interface
   implementation await their respective authorizations.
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

## Phase 7.6 milestones

This status supersedes previous pending-publication wording. Phase 7.5-F is
accepted and published at [959c28a](https://github.com/TheNullest/zamaan/commit/959c28a58ec119de4b4f4da83ecdcb952b4aca2b);
remote branch independently reverified before 7.6-A. Inherited 364 full,
265 focused, ten separately reported serial passes; clean analysis/no-write
format. No new SDK execution is implied.

| Increment | Scope | Status |
|---|---|---|
| 7.6-A | S8 binding foundation, migration, atomic writes and historical reads | R1 accepted and published at `4a813e8f0a93f042255e91db9c63864b42839b34` (377 full, 143 focused) |
| 7.6-B | Explicit occurrence selection for timer/manual/quantity activity, protected corrections | R10 accepted and published at `90d5c2287032ae2787722ede7c2584cf23523710` |
| 7.6-C | Goal scope/revision editing and progress/attainment UI | R1 accepted and published at `66fd7a01cec20eb67b888e6246b17bded83eb9ad` |
| 7.6 acceptance | Integrated review, documentation and source integrity | Approved PASS at C-R1. Documentation publication requires separate authorization. |

See [7.6-A](development/milestones/7.6-A.md). Native/manual, Android/web, E2
formal closeout and other production release gates remain open. No future
capability implementation or Git mutation authorized.

The accepted R1 source and automated evidence supersede earlier candidate
wording. Final documentation closeout does not authorize publication or 7.6-B.


## 7.6-B candidate supplement

7.6-A-R1 is published at verified checkpoint `4a813e8f0a93f042255e91db9c63864b42839b34`, superseding the earlier pending-publication status. 7.6-B implementation authorized; calendar-selected timer, manual time and quantity activity candidate prepared. Isolated validation, remaining direct picker/history UX and independent acceptance pending. 7.6-C remains deferred.


### 7.6-B-R1 remediation supplement

Initial partial B candidate analysis failed on five infos. R1 addresses the lint findings without extending behavior; isolated regression execution and full B workflow completion remain pending. A-R1 remains the accepted baseline.


### 7.6-B-R3/R4 diagnostic evidence and R5 candidate (2026-12-11)

7.6-B remains blocked on R5 targeted and regression validation and the previously recorded incomplete B interfaces. R5 repairs the shared compact navigation shell and proposes bounded fixture disposal; it is not acceptance or authorization to begin 7.6-C.


### 7.6-B-R6 — navigation assertion identity remediation (2026-12-11)

R5 targeted validation failed on the navigation lookup, without a timeout. R6 is a narrow correction within the existing partial B inventory, pending all validation gates and remaining B functionality. No phase advancement or publication.


## 7.6-B-R7 — consolidated activity workflow completion (2026-12-11)

R6 partial candidate independently validated (383 full/80 focused/1 targeted), resolving the previously observed layout, finder and teardown blockers. R7 is the consolidated implementation candidate for the outstanding direct selectors, retained labels and atomic stale-selection safeguards. R7 SDK validation, independent acceptance, broader responsive/RTL and native platform evidence, guarded installation/recovery and separate publication authorization remain pending. No new milestone or future feature implementation is authorized; 7.6-C remains deferred.


### 7.6-B-R8 — onboarding regression remediation (2026-12-11)

R7 run `Zamaan-7.6-B-R7-Validation-20261211-231148-797`: nine of ten commands reported exit 0, including 23-file format/no-write format, fatal-info analysis, both targeted production integrations and the focused suite. Independently reviewed focused stdout: 86 passes (17 seconds). Full stdout: 388 passes, one failure (26 seconds); `widget_test.dart:131:18`, `ensureVisible(find.text('Task goals'))`, `StateError: Bad state: No element`. Full stderr contains the configured Flutter asset mirror notice. All three supplied log hashes and the R7 package plan match the report. Three Drift multi-database warnings remain in the focused/full logs; no suppression. Other command logs and formatted R7 candidate bytes were not supplied; no R7 accepted payload inventory.

R8 changes only the existing onboarding test relative to R7's Dart source plan. The added activity controls can place goals beyond the lazy viewport; bounded scrolling locates the actual button, and existence/hit-testing are asserted before the existing cumulative-goal navigation and persistence checks. This is a proposed test navigation repair, not a confirmed application persistence fix. No existing test or downstream assertion is removed. Add a serial, 90-second bounded onboarding gate before the R6/R7 targeted integrations and focused/full suites. The 34-path candidate (24 Dart, 9 Markdown, 1 frozen R6 JSON) preserves all R7 production payloads/transforms, the exact R6 manifest and A-R1 protections. R8 execution and acceptance remain pending, as do explicit subtask/goal interaction, broader RTL/large-text/native checks, and separate installation/recovery/publication approval. No schema, generated source, live repository, Codex or Phase 7.6-C changes.


### 7.6-B-R9 — final activity workflow acceptance audit (2026-12-11)

R8 independently reviewed: 389 full (23 s), 86 focused (15 s), three serial targeted passes, clean fatal-info analysis, no-write formatting of 24 Dart files. All 22 command log identities and 34 validated payload identities matched. The frozen R6 manifest is unchanged. The R8 reviewed evidence is preserved verbatim as `docs/development/manifests/7.6-B-R8-reviewed.json`. The published baseline is `4a813e8f0a93f042255e91db9c63864b42839b34`; remote `feature/presentation-layer` independently confirmed identical before this audit. R8's recorded live inventory (589), protected isolated inventory (563), 73 historical manifests and 13 reviewed A-R1 raw identities remain the preflight reference. The two unrelated local paths and the 52 stable raw differences between live and isolated copies are recorded, not silently normalized. Three existing Drift multi-database warnings in each R8 suite remain documented and unsuppressed.

R9 proposes a test-only acceptance supplement. All 21 R8 production Dart files are frozen by raw SHA-256; no production, schema, generated Drift, fixture, dependency or platform runner edits are authorized. Existing R8 integration assertions remain; the calendar test library adds goal contract imports and the integration part adds three independent production-route cases: subtask timer start/pause/resume/stop with exact persisted identity and independent completion; subtask goals entry, decimal quantity, revision retention, signed correction to zero and subsequent entry with parent isolation; global history target selection, Gregorian/Jalali civil equivalence, RTL/1.5x text, compact/expanded resize and return without activity writes. A separate Windows integration test uses a newly created temporary SQLite file, real native background connection and isolated preference adapter to verify nested rollback, first binding, revision retention, graph reopen and exact historical reference. It is an optional explicit `-RunWindowsNative` gate; omission is recorded as deferred, not passed. Android, physical-device UX, Persian localization and all-platform durability are not established by these checks.

The R9 candidate has 37 paths (26 Dart, 9 Markdown, 2 frozen JSON manifests). Only the integration test part, its library imports, the new native test, active evidence documentation and the frozen R8 manifest are new to the R8 reviewed candidate. All other R8 payloads are copied exactly and checked before/after validation. Formatting writes only the three audit Dart files; no-write format checks all 26. The validator retains prior gates, adds the three-case targeted audit, and then runs focused/full suites. Expected counts (not executed) are 392 full and 89 focused. Native execution, if selected, uses an isolated build and 1200-second hard limit. Source/guard inspection is not SDK execution. R9 remains unvalidated; any observed defect blocks acceptance rather than reducing assertions. No live installation, recovery, Git mutation, Codex, or Phase 7.6-C work performed.

## 7.6-B-R10 — R9 audit import remediation

The R9 local validation on 2026-12-12 completed SDK checks, offline dependency resolution, scoped formatting and no-write format verification. Static analysis exited 1 with four errors: an ambiguous `QuantityUnit` import and consequential invocation error in each of the calendar integration part (line 788) and native audit test (line 105). The uploaded analyzer stdout/stderr hashes match the R9 validation report. No targeted, focused, full or native test gate was reached; no validated payloads were emitted.

R10 hides the generated Drift `QuantityUnit` from the database imports in `calendar_workspace_test.dart` (the containing Dart library) and `integration_test/occurrence_activity_native_test.dart`. The domain `QuantityUnit` remains the intended type. No test body or assertion changes, production changes, schema changes, or generated changes are included. Preserve all 21 R8 production Dart identities, 27 unchanged R8 payloads, both frozen reviewed manifests, 13 protected A-R1 payloads, and the original acceptance gates. Expected counts remain 392 full, 89 focused, three existing targeted tests and three audit widget cases; optional Windows native test remains unexecuted. R10 validation is pending. No live installation, recovery, Git mutation, Codex or Phase C work performed.

## 7.6-B-R10 — final local acceptance (2026-12-12)

This section supersedes earlier pending candidate and validation status; preceding entries retain historical evidence.

Accepted locally after independently reviewed execution and guarded installation/recovery. Final documentation closeout prepared; publication remains separately authorized. Published branch `feature/presentation-layer` still points to `4a813e8f0a93f042255e91db9c63864b42839b34`. Phase 7.6-C remains deferred until publication and separate approval; its scope includes occurrence goal creation/revision management, attainment and explicit retained-target reconciliation, not inferred historical attribution.

Developer-executed R10 evidence was independently reviewed: 392 full unit/widget passes (25 s), 89 focused passes (18 s), six targeted passes across four serial commands, one native Windows integration pass, zero analyzer issues, and no-write formatting of all 26 Dart files (zero changes). All 13 commands exited zero; 26 command-log hashes, seven native exit records and 37 formatted payload hashes matched. Targeted and focused counts overlap the full suite. No independent SDK rerun is claimed. The first installation guard stopped after approved new untracked paths were reported with the physical Windows `Implementation/` prefix. The corrected guard reconciles only approved aliases, without changing source bytes or weakening unrelated-path checks. The corrected local run passed disposable partial-write rehearsal, first installation, actual recovery of all 589 original identities (25 existing candidates restored, 12 new files removed), and final reinstallation of all 37 validated payloads. The 601 final live identities include 564 protected unchanged paths. All five index checkpoints match; the 73 published historical manifests, 13 A-R1 reviewed raw payloads, frozen R6/R8 manifests and both unrelated local files are preserved. Independent review matched the supplied journal and inventories; live bytes are evidenced by the local guard, not direct remote filesystem access.

Three existing Drift multi-database warnings in each focused/full log remain unsuppressed. The 52 recorded raw-hash differences between live and isolated copies are unchanged; no cause or byte-domain equivalence is inferred. Windows native evidence covers the temporary SQLite background connection, nested rollback, binding retention, reopening and retained reference, not all platform plugins. Android, physical-device UX, complete Persian localization, broader native/manual scheduling and production durability remain separate release gates. The 16-series/2,000-row one-day picker limits fail explicitly rather than truncate.

## 7.6-C | Goal management and historical targets | 2026-12-12

The published B-R10 checkpoint is 90d5c2287032ae2787722ede7c2584cf23523710 on feature/presentation-layer. This supersedes older publication-pending notes. C1–C5 are implemented locally, covering scoped creation, immutable revision review, both occurrence cards, attainment and explicit reconciliation. Independent acceptance and Git authorization remain open. No later milestone or future capability started.

See the [local candidate record](development/milestones/7.6-C.md) for scope, verification and remaining gates.

## 7.6-C-R1 | C-01 | 2026-12-12

C-01 has a local transactional correction and regression evidence for historical assignment and definition writes. R1 supersedes C for review. The original C milestone and integrity manifest remain frozen. No later milestone started.

See [R1 evidence](development/milestones/7.6-C-R1.md).

## 7.6-C-R1 | Historical local acceptance before publication | 2026-12-12

Phase 7.6-C is independently accepted locally through R1. C1–C5 deliver scoped goals, immutable revision review, occurrence progress and attainment, and explicit historical reconciliation. C-01 is confirmed, remediated and accepted. Source, integrity and developer-executed evidence review are complete. Publication requires separate authorization. Earlier pending-review entries remain historical.

No later milestone was started. Release and device prerequisites remain open. FV-FOCUS-01, FV-MEASURE-01/02, FV-CHALLENGE-01, FV-GAME-01/02, FV-BANK-01, FV-ANALYTICS-01 and FV-AI-01 retain their existing scope. Optional FV-AI-01 remains for the second major release or later, with offline processing preferred and deterministic domain authority preserved.

[Reviewed integrity manifest](development/manifests/7.6-C-R1-reviewed.json). Publication remains pending.

## Phase 7.6 Integrated Acceptance (2026-12-12)

Phase 7.6 Integrated Acceptance is approved as **PASS** at published C-R1 [66fd7a0](https://github.com/TheNullest/zamaan/commit/66fd7a01cec20eb67b888e6246b17bded83eb9ad) on `feature/presentation-layer`. A-R1, B-R10 and C-R1 are published. The [integrated milestone](development/milestones/7.6-IA.md) supersedes the earlier candidate, deferral and publication-pending status. Documentation publication requires separate authorization. Production release gates and approved future scope are recorded in the integrated milestone.

## Task and subtask visual refresh

The local candidate follows the Dashboard and Calendar styling and retains
the existing task and scheduling workflows. Scoped widget and Windows
validation passed. [Milestone evidence](development/milestones/task-editor-redesign.md)

## Adaptive home navigation — scoped 7.11 presentation increment

The Dashboard, Calendar and task/subtask editor refreshes remain local. The
adaptive home navigation candidate adds shared matte mobile, rail and desktop
navigation without changing indexed route ownership. See [milestone evidence](development/milestones/adaptive-home-navigation.md)
for the execution status. Final interaction, native accessibility, page-level
refinement and publication remain separate. Phase 7.8 physical-device and
production recovery prerequisites remain open.

## Organization workspace redesign

Implemented locally with scoped developer-host verification: project/category/tag
cards, responsive organization controls and single task creation action per
workspace. [Evidence](development/milestones/organization-workspace-redesign.md).
Full consolidated and native visual acceptance remain open. Next proposed user-facing
increment: time tracking and history presentation.

## Time tracking and history workspace redesign

Implemented locally with scoped developer-host verification: responsive grouped
history, date/association filters, visible closed-record duration sum, localized
manual and correction presentation and larger retained-timer controls. Date
input remains Gregorian; Jalali is a display choice. [Evidence](development/milestones/time-history-redesign.md).
Native visual and full consolidated acceptance remain open. Next proposed
user-facing increment: Goals and Progress.

## Goals and progress workspace redesign

Implemented locally with scoped developer-host verification: adaptive goal
management, separate creation panels, localized controls and accessible
progress. [Evidence](development/milestones/goals-workspace-redesign.md).
Native visual and consolidated regression acceptance remain open. Next proposed
user-facing increment: reports and analytics within approved first-release scope.

## Basic reports workspace

Implemented locally with scoped developer-host verification: basic saved-time
reporting, English/Persian, responsive panels, date windows, exact association
links and standalone records. [Evidence](development/milestones/reports-workspace.md).
Next proposed interface increment: Settings. Advanced analytics remains future
scope; native visual and consolidated regression acceptance remain open.

## Settings workspace redesign

Implemented locally with scoped developer-host verification: profile, appearance
and data sections, adaptive layout, English/Persian settings copy and explicit
Simple/Advanced choices. [Evidence](development/milestones/settings-workspace.md).
Next: recovery interface refinement and consolidated integration acceptance.

## Recovery workspace refinement

Implemented locally with scoped developer-host verification. Backup and restore
controls now reside with their respective explanatory sections. The next step
is consolidated acceptance of the redesigned workspaces before publication.
[Evidence](development/milestones/recovery-workspace.md).

## Integrated UI regression localization correction

Full unit/widget regression passed on the locally installed UI workspaces; recovery-native excluded. Next: integrated native visual review and authorized publication. [Evidence](development/milestones/ui-integrated-regression.md).

## Phase 7.11 — consolidated UI/UX closeout (2026-12-13)

Local engineering acceptance PASS (498 unit/widget passes, recovery-native excluded,
clean static analysis); user accepted current visual quality for now. See
[7.11](development/milestones/7.11.md). Defer additional visual polish. Preserve
all previously approved first-release and future requirements. Next: separately
authorized publication of the reviewed local checkpoint, then outstanding
release preparation under the existing roadmap. Android release acceptance and
production recovery activation remain separate gates.


## Proposed functional remediation sequence (Phase 7.12 audit)

7.13-A is the current candidate: task/subtask explicit completion and safe atomic
editing. Validate before acceptance. Continue 7.13 with organisation stale-write
protection and approved lifecycle policy; then 7.14 occurrence lifecycle and
missed/deadline policies, 7.15 clock recovery and basic reporting, 7.16 goal and
localization completeness, 7.17 targeted integrity/performance, 7.18 integrated
functional acceptance, and 8.0 production qualification. These are proposed
assignments, not approval of unresolved policies. Preserve all FV capability
families and the existing Android/recovery gates.


## Phase 7.13-A R1 review

Conditional local engineering acceptance: 505 developer-host unit/widget passes, zero analyzer issues; recovery-native excluded. Next proposed increment is 7.13-B after separate publication authorization. Earlier pending candidate notes are historical. The 7.14–8.0 sequence and existing release gates remain unchanged.


## Phase 7.13-B — checked organization candidate

The published Phase 7.13-A R1 baseline was independently observed at
`cecc3baaf464a517d594b8ff42373d95df1f0da7` (505 developer-host passes, zero analyzer
issues; native recovery excluded). This candidate adds snapshot-checked project,
category and tag edit/delete commands, route-bound creation and final transactional
authority checks. Edit dialogs retain their original observation and failed text;
delete confirmation cannot silently rebase. No migration or generated source.
Host validation pending. [Milestone](development/milestones/7.13-B.md).
No new parent/child completion, timer eligibility, archival/deletion or recurring
series policy is approved by this increment. Existing assignment restrictions,
independent completion and future capability boundaries remain unchanged.

## Phase 7.13-B R1 — reviewed local engineering acceptance

Conditional PASS for checked organization editing/deletion and route authority. 509 developer-host unit/widget passes, 36 focused (included), zero analyzer issues; recovery-native excluded. The initial candidate wording above is historical. Phase 7.13-A R1 is published at `cecc3baaf464a517d594b8ff42373d95df1f0da7`. Next proposed major assignment: 7.14 occurrence lifecycle and deadlines, after authorized publication and required policy decisions. Remaining 7.13 lifecycle policies and generic mutation hardening stay open; 7.15–8.0 and native/recovery gates unchanged. [Evidence](development/milestones/7.13-B.md).


## Phase 7.14-A — approved scope and execution candidate

7.13-B R1 published at `375d5a348882929dacc68846a4d2cfe52e2cf6f9`; prior
engineering acceptance remains conditional. P01–P16 approved together.
7.14-A: checked occurrence completion/reopening, retained placement, timer
completion eligibility and derived missed presentation; source candidate,
host validation pending. 7.14-B: independent deadline migration, recovery
compatibility and bilingual editing, explicit missed-skip handling, integrated
lifecycle/reminder coverage. Preserve earlier accepted temporal/goal policies
and native/recovery gates. No future-capability work or release qualification.

## Phase 7.14-A R2 — reviewed local engineering acceptance

Conditional PASS for checked occurrence completion/reopening, retained placement, timer eligibility, derived missed presentation and reminder reconciliation. 515 developer-host unit/widget passes, 175 focused (included), zero analyzer issues; recovery-native excluded. Earlier candidate wording is historical. The 7.13-B R1 baseline is published at `375d5a348882929dacc68846a4d2cfe52e2cf6f9`. Next: 7.14-B independent deadlines, explicit missed-skip/restoration and integrated acceptance after separate publication authorization. Remaining 7.13 policies, generic concurrency, 7.15–8.0 and native/recovery gates unchanged. [Evidence](development/milestones/7.14-A.md).


## Phase 7.14-B1 — explicit missed suppression and stored restoration

The published 7.14-A R2 checkpoint is
`3125c86d6ba56e8597724ccda31cd38211104146` on `feature/presentation-layer`
(515 developer-host unit/widget passes, recovery-native excluded). Its remote
commit, parent, tree and all 21 published blob IDs matched the publication receipt.
This increment is a source candidate; SDK validation and independent acceptance
remain pending. No new native evidence or change to future release allocation.
Explicit missed-skip/restoration is now a bounded user-facing increment. Deadline
work (7.14-B2) remains pending: coordinated schema migration, recovery/archive
compatibility, calendar/timezone input and overdue presentation. No phase 7.15
work until integrated 7.14 acceptance.


## Phase 7.14-B1 — reviewed local engineering acceptance (2026-12-15)

Scoped conditional engineering acceptance: 180 focused and 520 full unit/widget
passes (focused included; recovery-native excluded), zero analyzer issues,
reviewed source and log integrity. The earlier pending candidate wording is
historical. Historical suppression/restoration is limited to verifiable base
placements without linked work; no move intent or recorded activity is erased.
Independent deadlines, migration/recovery compatibility and integrated 7.14
acceptance remain open. No schema or generated code changes, new native
qualification, future feature implementation or publication authorization.

Next: 7.14-B2, then integrated scheduling acceptance before 7.15. See
[milestone evidence](development/milestones/7.14-B1.md).

## Phase 7.14-B2 — implementation candidate
7.14-A and B1 published; 520 prior developer-host tests. Independent deadlines,
bilingual saved-target editing, overdue labels, v9 migration, recovery v1/v2
compatibility and regression cases are supplied for host validation. No SDK
execution or new release acceptance is claimed. Integrated 7.14 acceptance
follows reviewed publication. 7.15–8.0 and deferred product capability families
are unchanged.

## Phase 7.14-B2 R3 — reviewed local engineering acceptance (2026-12-15)

**CONDITIONAL PASS** for B2 local engineering: 258 focused and 526 full
unit/widget passes (focused included; recovery-native excluded), zero analyzer
issues. R1–R3 corrections reviewed. Independent deadlines, saved-target
editing, v9 migration and v1/v2 recovery scope are complete for this increment;
previous pending-candidate wording is historical. Next: separately authorized
publication, integrated 7.14 acceptance, then 7.15. Native/production release
gates and deferred product capability families remain unchanged.
[Evidence](development/milestones/7.14-B2.md).


## Phase 7.14 integrated scheduling acceptance — candidate

B2 R3 published at `36cbff8c806d04b48247d663c5707324c59747ec`
with prior conditional engineering acceptance. The integrated acceptance
candidate adds test-only cross-feature coverage for P01–P16, linked activity,
reminder eligibility and recovery graph replacement. Host execution and final
review pending. 7.15 follows accepted publication. All deferred product
capabilities and native/production gates remain unchanged.
[Integrated evidence](development/milestones/7.14-IA.md).

## Phase 7.14 — integrated scheduling acceptance (2026-12-15)

**CONDITIONAL PASS** for the scoped integrated host engineering checks. Fresh
147 focused passes and zero analyzer issues; prior B2 R3 526 full host passes
(recovery-native excluded) are inherited, not rerun. No production changes.
P01–P16 cross-feature coverage now includes linked activity, independent
deadlines, recurrence continuity, future-only reminder reconciliation and
recovery graph replacement. Earlier pending IA wording is historical.
Next: separate publication, then Phase 7.15 time accounting and clock recovery.
All existing native/recovery, unresolved lifecycle and future-scope gates remain.
[Evidence](development/milestones/7.14-IA.md).

## Phase 7.15 — initiated (2026-12-15)

TA-P01–TA-P18 are the time-accounting decision register. The published 7.14-IA
checkpoint is `b6618e5836b03a14e854e92fd0d3dc31592813f1` (conditional host
engineering acceptance). A1 is the v9 original-segment fence and clock review
candidate, pending host validation. Complete A with durable anomalies, explicit
uncertain-interval resolution, restart provenance and coordinated portable
recovery compatibility. B delivers typed effective-interval reporting and
relative civil-period refresh; IA follows both. Preserve 7.16–8.0 sequence,
existing release gates and all deferred FV families. A1 is not A acceptance.

## Phase 7.15-A1 R4 correction candidate

R3 focused regression validation failed on one widget timeout; R4 narrows
clock recheck to a synchronous existing-anchor sample. A1 remains pending
host validation and independent acceptance; subsequent A2, B, IA and existing
release gates are unchanged. [Evidence](development/milestones/7.15-A1.md).

## Phase 7.15-A1 R4 — reviewed local engineering acceptance

Conditional PASS: original segment chronology and read-only clock recheck;
17 focused timer and 532 full host unit/widget passes (focused included;
`recovery-native` excluded), zero analyzer issues. Schema v9 unchanged.
A2 durable anomaly recovery follows separately authorized A1 publication;
B historical accounting/reporting and IA remain planned. Existing release
gates and future capability boundaries remain unchanged.
[Evidence](development/milestones/7.15-A1.md).

## Phase 7.15-A2 — implementation candidate

A1 published at `3057b120a563e0123daf8ec1b1e06e43a49e56e0` (conditional host
engineering acceptance). A2 combines schema v10, durable clock observations,
checked boundaries, explicit bilingual recovery and archive v3 compatibility;
host generation and acceptance pending. B accounting/reporting and IA remain
separate. No release-gate or future-capability changes.
[Evidence](development/milestones/7.15-A2.md).


## Phase 7.15-A2 R3 — reviewed local engineering acceptance

Conditional PASS for durable anomaly evidence, explicit interval resolution,
checked clock boundaries, reconstructed provenance and v10/v3 recovery
compatibility: 67 focused tests and 538 full serial host unit/widget passes
(focused included; `recovery-native` excluded), zero analyzer issues.
Earlier pending wording is historical. Next: separately authorized publication,
7.15-B historical accounting/reporting, then integrated 7.15 acceptance.
All subsequent milestones, native and production qualification gates and
deferred product capabilities remain unchanged.
[Evidence](development/milestones/7.15-A2.md).


## Phase 7.15-B — historical accounting candidate (2026-12-16)

A2 is published at `17fcc4ed6c713bc5aaf217837ec9f6c7f8a1e0d7`.
B interval accounting and reporting candidate is prepared, pending host
validation and review. Schema v10 and archive v3 unchanged; no additional A2
validation gate. Integrated 7.15 acceptance follows B; Android, recovery and
other previously recorded gates remain. No deferred capability implemented.


## Phase 7.15-B — reviewed local engineering acceptance (2026-12-16)

B is conditionally accepted on developer-host engineering evidence: 541
full unit/widget passes, including 23 focused cases, clean analysis and format
verification. Publication remains separately gated. Next: 7.15 integrated
acceptance, then 7.16 goal and localization completeness. Schema v10 and
archive v3 unchanged; no deferred capability implemented. Native Android,
production recovery and representative performance gates remain open.
[Milestone](development/milestones/7.15-B.md).


## Phase 7.15-IA — integrated engineering acceptance (2026-12-16)

Phase 7.15-A1, A2 and B are published. Integrated time-accounting and
clock-recovery engineering acceptance: CONDITIONAL PASS on final B
541-test host evidence (23 included focused, recovery-native excluded);
no new SDK run or native release qualification. Next after separately
authorized IA documentation publication: 7.16 goal and localization
completeness. Preserve 7.17, 7.18, 8.0 and all existing release gates. [7.15-IA evidence](development/milestones/7.15-IA.md).


## Phase 7.16-A — goal history and localized entry (candidate)

7.15-IA is published at `bd9c6431c15d8c5f133c8e0d3e051cb94ba209f7`.
A closes the missing cumulative correction surface and improves localized goal
workflows under existing first-release policy, pending host validation/review.
Next: remaining 7.16 localization and calendar preference completeness, then
7.17 targeted integrity/performance, 7.18 integrated functional acceptance and
8.0 production qualification. No future-feature or release-gate change.
[Evidence](development/milestones/7.16-A.md).


## Phase 7.16-A R1 — reviewed local engineering acceptance (2026-12-16)

Conditional PASS for 7.16-A through R1: cumulative quantity history and
signed correction UX, checked goal writes and bilingual goal/occurrence
activity. 543 full host unit/widget passes (22 focused included), clean
analysis and format verification; recovery-native excluded. Next after
separately authorized publication: 7.16-B language and calendar preference
completeness, then 7.16 integrated acceptance. Existing schema v10/archive v3,
future capability boundaries and all release gates remain unchanged.
[Milestone](development/milestones/7.16-A.md).


## Phase 7.16-B — regional presentation preferences (2026-12-16)

7.16-A R1 published at `dd83ef872e59ff40e01f2a4d0167d500856df7af`. 7.16-B implements regional preference selection
and coherent display defaults; developer-host validation and independent
acceptance pending. Integrated 7.16 review follows B publication. Full
translation audit, native date-entry/accessibility and other release gates
remain open; 7.17, 7.18 and 8.0 sequence unchanged. [Milestone](development/milestones/7.16-B.md).


## Phase 7.16-B R2 — reviewed local engineering acceptance (2026-12-16)

Conditional PASS for 7.16-B through R2: explicit language and shared display
calendar settings, retained locale/calendar navigation state and preference
failure/owner isolation. 545 full host unit/widget passes (53 focused
included), clean analysis and format verification; recovery-native excluded.
Next after separately authorized publication: 7.16 integrated acceptance,
then 7.17 targeted integrity/performance, 7.18 integrated functional acceptance
and 8.0 production qualification. No future-capability or release-gate change.
[Milestone](development/milestones/7.16-B.md).


## Phase 7.16-IA — integrated engineering acceptance (2026-12-16)

7.16-A and B published; 7.16-IA scoped CONDITIONAL PASS on existing 545-test host evidence. Next after authorized IA publication: 7.17 targeted integrity and performance; investigate six Drift warnings and measure representative profiles before broader acceptance. Retain unresolved localization requirements, 7.18, 8.0 and all native and production gates. No deferred capability implemented. [Evidence](development/milestones/7.16-IA.md).


## Phase 7.17-A — candidate (2026-12-16)

Start 7.17-A at published 7.16-IA: scoped history reads, queued owner protection and representative synthetic workload. Reuse earlier acceptance evidence only as baseline; validate this changed source. Next 7.17 integrity/performance work and then 7.18 integrated functional acceptance and 8.0 production qualification. All deferred families remain deferred. [Evidence](development/milestones/7.17-A.md).


## Phase 7.17-A — reviewed local engineering acceptance (2026-12-16)

**CONDITIONAL PASS** on reviewed developer-host execution: 44 focused and 547 full serial unit/widget passes (focused included; `recovery-native` excluded), zero analyzer issues, and no-write format of both Dart files. The full command took 187.97 seconds. This supersedes candidate status, not historical evidence. No independent Flutter rerun. 7.17-A is ready for separately authorized publication. Continue the remaining 7.17 integrity/performance work and 7.18 integrated functional acceptance with the existing assistant-led implementation and guarded installation/validation workflow. Switch to developer-led coding and assistant guidance upon entry into Phase 8.0, not before. No automatic progression or release approval. Six Drift warnings remain in the full log; separate test databases were identified, not shared-executor corruption. Global History/Reports and quantity history remain unpaginated; generic profile ABA and lifecycle limits, full localization, native Android/accessibility and production recovery/capacity remain open. Schema v10 and archive v3 unchanged. [Evidence](development/milestones/7.17-A.md).


## Phase 7.17-B — bounded cumulative quantity audit (candidate)

7.17-B candidate: bounded quantity audit loading and keyset navigation. After reviewed validation and authorized publication, proceed to 7.18 integrated functional acceptance. Phase 8.0 starts guided development; release gates remain independent.


## Phase 7.17-B — reviewed local engineering acceptance (2026-12-16)

**CONDITIONAL PASS** on reviewed developer-host execution: 46 focused and 549 full serial unit/widget passes (focused included; `recovery-native` excluded), zero analyzer issues, and no-write format of four Dart files. The full command took 185.48 seconds. This supersedes candidate status, not historical evidence. No independent Flutter rerun. The reduced 10,000-row SQLite smoke test measures transfer bounds, not native latency or sorting cost. Pages are live reads, not a frozen multi-page snapshot; arbitrary intervening insertions may shift later page membership. Global History/Reports and occurrence quantity history remain unbounded. Generic profile ABA, complete localization, native accessibility, Android, and production recovery/capacity remain open. Six existing Drift warnings remain unsuppressed in the full log. Schema v10 and logical archive v3 unchanged. Complete Phase 7.18 integrated functional acceptance before entering Phase 8.0. Continue the existing assistant-implemented workflow through 7.18; switch to guided, hands-on development only on entry to 8.0, as requested. No production or future-capability authorization is inferred. Publication is separately authorized. [Evidence](development/milestones/7.17-B.md).


## Phase 7.18 — integrated functional acceptance candidate (2026-12-16)

7.17-A/B published. Phase 7.18 is an integrated acceptance candidate; test-only supplement, first-release traceability and a fresh full engineering regression. Complete reviewed acceptance and separate publication before entry into Phase 8.0. At Phase 8.0 switch from assistant-built installation packages to developer-led implementation, exact code guidance, review and testing. Begin with Android build and device qualification, then close confirmed functional, localization/accessibility, capacity and production recovery gates. No deferred capability may start solely because a new phase begins. [Milestone and acceptance matrix](development/milestones/7.18.md).


## Phase 7.18 — reviewed integrated engineering acceptance (2026-12-16)

**CONDITIONAL PASS** for the scoped integrated developer-host engineering acceptance. The named integrated test passed, and the fresh full serial unit/widget suite passed all 550 tests (one focused case included; `recovery-native` excluded). One Dart test file formatted; no-write format reported zero changes; `flutter analyze --no-pub` found zero issues. Full command elapsed 185.64 seconds. No independent SDK rerun is claimed.

After separately authorized successful publication, Phase 7 engineering work closes at this conditional acceptance boundary and Phase 8.0 begins. As requested by the developer, switch then to developer-led hands-on implementation with assistant code guidance, explanations, technical review, test design and roadmap management. First assignment: verify Android build/toolchain and establish physical-device qualification with disposable data. Prioritize outstanding release blockers rather than adding deferred feature families. Preserve all requirements, including FV-AI-01 as optional second-major-release-or-later scope.

Production code, schema v10, logical archive v3 and approved product policies remain unchanged. Global History/Reports and occurrence quantity audit capacity, generic profile/route ABA and prior lifecycle limits, full Persian localization, custom Jalali range entry, native preferences/accessibility, Android physical-device qualification, production recovery/security/provider/format/capacity and web feasibility remain open. Six existing Drift multiple-database warnings remain unsuppressed; prior separate-fixture diagnoses are retained. No release approval or future-capability authorization is inferred. [Milestone](development/milestones/7.18.md).


## Phase 8.0-A — Android build stabilization and physical-device qualification (2026-12-17)

**In progress.** Host debug packaging passed and an isolated physical Android 13 smoke baseline was exercised. Continue from the [device results and outstanding checks](development/milestones/8.0-A.md), including the reproduced reminder time-picker text-entry defect. Android release remains open and production recovery remains gated.


## Phase 8.0-A R1 — reminder picker and physical Android checks

**Local candidate.** The time-entry layout remedy and targeted device qualification are recorded in [8.0-A R1](development/milestones/8.0-A-R1.md). Android release qualification remains open and production recovery remains gated.


## Phase 8.0-A — Android qualification continuation

**In progress.** R1 is published. The [qualification continuation](development/milestones/8.0-A-qualification.md) records retained-permission reboot recovery, closed-activity approximate delivery, physical screen-off light-idle delivery, compact Persian and TalkBack coverage, representative workload observations, and local debug-signed release packaging. Compact navigation label sizing has a validated local candidate. Production signing and Android release qualification remain open. Production recovery remains separately gated.

## Phase 8.0-B — scheduling workflow and regional presentation

**Published at `08afd90c4899cb0bb8548624ee2ffa0aee96f9b9`.** Bilingual task and subtask schedule editing, occurrence moves, skipped recovery and series review include localized numerals, validated Gregorian picker inputs and calendar-consistent placement labels. Native qualification remains open. See the [milestone](development/milestones/8.0-B.md).

## Phase 8.0-C - Task, Subtask & Organization Experience

Locally accepted. This increment includes task discovery and quick lifecycle actions, child metadata and progress, protected removal feedback, and create-and-assign organization workflows. See the [milestone](development/milestones/8.0-C.md). Published at `2baace1230500a8f8aed04f259f22dbbf0e8b4b1`. Platform qualification remains open.

## Phase 8.0-D - Time Tracking, Goals, History & Reporting Experience

Locally accepted. Shared timers, Gregorian/Jalali report periods, daily breakdowns and exact history drill-down are ready for review. Physical Android qualification remains open within this assignment. See the [milestone](development/milestones/8.0-D.md).


## Phase 8.1 — lifecycle, product integration and workspace refinement

Local candidate based on verified, published Phase 8.0-D
`a8634ebe51775e063199920610fad7445ac95bb6`. The candidate adds explicit
task/subtask cancellation, task archive and restore, independent schedule
retirement and reminder cleanup, time attribution and historical correction,
and exact-target estimated versus recorded effort. The archive payload adds
portable records for these features. [Evidence and remaining gates](development/milestones/8.1.md).

## Phase 8.1-A — Android qualification and lifecycle stabilization

Local stabilization candidate. Lifecycle review authority is bound to the exact
reviewed work item. The isolated APKs built and the API 34 emulator ran the task
lifecycle and persistence smoke. Physical Android qualification awaits an
authorized device connection and successful installation. See the
[qualification record](development/milestones/8.1-A.md).

## Phase 8.2 — first-release functionality and performance

Combined 8.1/8.1-A is published at
\`5b17648223d2949a3358ed189fe31aad0c8c271f\` with conditional engineering
acceptance. The [local 8.2 increment](development/milestones/8.2.md) delivers
independent subtask archive, History paging, scoped report reads, and bilingual
occurrence activity discovery. Remaining work includes all-dates report and
per-occurrence audit capacity, localization and native accessibility coverage.
Production signing, physical Android qualification and production recovery
approval are outstanding.

## Phase 8.3 — prospective effort and reporting

[Phase 8.2 publication](development/milestones/8.2-publication.md) is verified.
The [local Phase 8.3 increment](development/milestones/8.3.md) adds explicit
effort revisions and allocations, exact report aggregates, bounded quantity
audit reads and bilingual workspace refinements. Host validation, current
limitations and the next qualification gates are in the milestone record.

## Phase 8.4 — Integrated First-Release Acceptance and Release-Critical Stabilization

Phase 8.3 is published at
[d575fb7](https://github.com/TheNullest/zamaan/commit/d575fb7db2491153f9040f3b9b3021eb2a1ba980).
The [local Phase 8.4 increment](development/milestones/8.4.md) covers onboarding,
compact display selection, saved occurrence plans and migration rollback.
The native Windows v6 recovery route passed. Physical Android, remaining
end-to-end bilingual and accessibility coverage, and production gates are
outstanding.

## Phase 9.0 — Production readiness and release qualification

[Phase 8.4 publication](development/milestones/8.4-publication.md) is verified.
The [local Phase 9.0 increment](development/milestones/9.0.md) improves task
and calendar localization, timer feedback, report presentation and Android
release preparation. Physical Android, signed distribution, recovery
approval and native performance and accessibility qualification remain open.

## Phase 9.1-A — Focused product polish

The [local increment](development/milestones/9.1-A.md) moves compact task
creation above the workspace content and verifies adaptive action ownership.

## Phase 9.2 — Product and UI/UX refinement

The [local candidate](development/milestones/9.2.md) consolidates 9.1-A/B/C and improves task creation, calendar navigation and work summaries. The next refinement continues saved-task and subtask management, then covers the remaining bilingual visual and accessibility checks before release qualification.

## Phase 9.3 — Advanced workflow and functional refinement

The [local candidate](development/milestones/9.3.md) refines saved work planning, lifecycle review, time entry and correction, effort and goal workflows. The next verification increment covers representative native keyboard, screen-reader, reminder and release cases.

## Phase 9.4 — Native UX and release readiness

Phases 9.1-A/B/C, 9.2 and 9.3 are published. The [local 9.4 increment](development/milestones/9.4.md) validates physical Android exact delivery, approximate alarm dispatch and lifecycle reconciliation, and representative Windows editing and persistence. It fixes onboarding contrast and Calendar editor scope. Release remains gated on pending native and signed qualification.
