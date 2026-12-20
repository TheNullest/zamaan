# Milestone index

## Phase 7.8-E Physical Device & Production Recovery Qualification (2026-12-13)

[Qualification record](milestones/7.8-E.md) ·
[Evidence manifest](manifests/7.8-E-qualification.json)

Based on the hash-verified local 7.8-D candidate. Host validation, Android
packaging checks and emulator–Windows exchange ran. Engineering qualification
closeout is **BLOCKED** on physical and external release gates. Android release
acceptance is **OPEN**. Production recovery is **GATED** and disabled.

## Phase 7.8-D Android readiness and recovery qualification (2026-12-12 to 2026-12-13)

[Qualification record](milestones/7.8-D.md) ·
[Candidate integrity manifest](manifests/7.8-D-candidate.json)

Phase 7.8-C publication verified at `13fb3fe8a4a0825a16adcefb8999c8504913affa`.
Local 7.8-D evidence adds an independent Unicode archive vector, two Windows
profile workloads, three Android APK builds and API 34 emulator interchange
in both directions. Engineering **CONDITIONAL PASS**. Android release
acceptance is **OPEN** and production recovery remains **GATED**.

## Phase 7.8-C bilingual recovery (2026-12-12)

[Consolidated independent acceptance](milestones/7.8-C.md#consolidated-independent-acceptance) ·
[Reviewed publication inventory](manifests/7.8-C-reviewed.json) ·
[Original candidate raw-byte manifest](manifests/7.8-C-candidate.json)

Independent engineering CONDITIONAL PASS on the published 7.8-B checkpoint.
Git publication, production activation and Android release acceptance remain
separate gates.

## Phase 7.8-B portable recovery engine (2026-12-12)

[Consolidated independent acceptance](milestones/7.8-B.md#consolidated-independent-acceptance) ·
[Reviewed publication inventory](manifests/7.8-B-reviewed.json) ·
[Original candidate raw-byte manifest](manifests/7.8-B-candidate.json)

## Phase 7.8-A portable recovery design (2026-12-12)

[Approval and closeout](milestones/7.8-A.md) and [accepted AD-27](../adr/027-portable-recovery.md)
on the verified published 7.7 integrated checkpoint. PR1–PR8 are approved. Engine
implementation and publication require separate authorizations.
[Approval inventory](manifests/7.8-A-approved.json)

## Phase 7.7 Integrated Acceptance (2026-12-12)

**PASS for local integrated engineering** on published 7.7-A and 7.7-B.
The [integrated review](milestones/7.7-IA.md) resolves both validator findings,
records the permission-loss reporting correction and retains all native
Android release gates. The [reviewed inventory](manifests/7.7-IA-reviewed.json)
is published at `4d04ba22d0b46c0f597662718bd448cbfe8dbc88`.

## Phase 7.7-B bilingual reminder management (2026-12-12)

The independently reviewed [local implementation candidate](milestones/7.7-B.md)
received a **CONDITIONAL PASS**. It includes English and
Persian schedule and occurrence reminder editing, calendar markers, calculated
trigger previews and contextual permission actions. See the [reviewed file
inventory](manifests/7.7-B-reviewed.json) for exact working-byte identities. Native
Android release gates and publication remain pending.

## Phase 7.7-A reminder engine (2026-12-12)

Phase 7.7-A has a **CONDITIONAL PASS** recommendation for local source on the published Phase 7.6 closeout. The [acceptance review](milestones/7.7-A.md#consolidated-acceptance-review) and [final reviewed file inventory](manifests/7.7-A-acceptance-reviewed.json) record the corrections, executed tests and platform gates. The [original candidate manifest](manifests/7.7-A-reviewed.json) preserves the initial identities and results.

Reconstructed on 2026-12-09 from the published handoff, roadmap, ADRs, GitHub commit history and available review archives. Status is evidence-specific, not a new acceptance decision.

| Record | Status | Checkpoint(s) |
|---|---|---|
| [7.5-E3-4 responsive integration](milestones/7.5-E3-4.md) | R5 accepted locally on reviewed bytes and execution evidence; 329 full passes; published | [32688d1](https://github.com/TheNullest/zamaan/commit/32688d16b4539e67bdb87e7c9e68abb23d65841f) |
| [7.5-E3-5 final acceptance](milestones/7.5-E3-5.md) | R1 accepted locally for source/widget evidence: 331 full passes; 18 reviewed captures; native/manual pending; published | [32688d1](https://github.com/TheNullest/zamaan/commit/32688d16b4539e67bdb87e7c9e68abb23d65841f) |
| [7.5-G extended timezone coverage](milestones/7.5-G.md) | R2 accepted on reviewed source and developer-executed evidence (339 full, 159 focused passes; clean analysis); published | [e7974478](https://github.com/TheNullest/zamaan/commit/e7974478cf06c5ac4ce853720ed7b117f63b0195) |
| [7.5-F integrated temporal correctness audit](milestones/7.5-F.md) | Independently accepted locally: 364 full, 265 focused, 10 serial audit passes reported; unpublished | Base [e7974478](https://github.com/TheNullest/zamaan/commit/e7974478cf06c5ac4ce853720ed7b117f63b0195) |
| [7.5-F-R1 nominal range projection](milestones/7.5-F-R1.md) | Independently accepted locally: 354 full, 255 focused passes; unpublished | Base [e7974478](https://github.com/TheNullest/zamaan/commit/e7974478cf06c5ac4ce853720ed7b117f63b0195) |
| [7.5-F-R2 integrated temporal audit](milestones/7.5-F-R2.md) | Independently accepted locally: 364 full, 265 focused; 10 serial passes reported; unpublished | Base `e7974478` plus accepted R1 local bytes |
| [Early foundation and phases 5–7.2](milestones/early-foundation.md) | Published foundation; individual early phase mapping incomplete | `9a6a436`, `0494cee`, `8b40849`, `8e8ecfb` |
| [Source documentation standard (7.2 follow-up)](milestones/documentation-standard.md) | Published | `02b911d` |
| [7.3 Persistent timer workflows](milestones/7.3.md) | Accepted and published | `b50bd05` |
| [7.4-A Scheduling temporal design](milestones/7.4-A.md) | Accepted design; no isolated publication identified | No separate commit |
| [7.4-B Scheduling domain and persistence](milestones/7.4-B.md) | Accepted and published | `c0bc636` |
| [7.4-C Definition editor and adaptive presentation](milestones/7.4-C.md) | Accepted and published | `4cc240b` |
| [7.5-A Calendar arithmetic and recurrence](milestones/7.5-A.md) | Accepted and published | `d094c5c` |
| [7.5-B Offline temporal resolution](milestones/7.5-B.md) | Accepted and published | `bccad37` |
| [7.5-C Occurrence materialization](milestones/7.5-C.md) | Accepted and published | `1d61f23` |
| [7.5-D / R1 / R2 / R3 Revision-aware editing](milestones/7.5-D.md) | R3 accepted and published; D/R1/R2 intermediate baselines blocked | `c215f68` |
| [7.5-E1 Reactive calendar foundation](milestones/7.5-E1.md) | Accepted and published | `90db885` |
| [7.5-E2 Responsive calendar and agenda](milestones/7.5-E2.md) | Published; formal acceptance pending | `d702a72`, `a7b9506` |
| [Long-term product vision and behavioral challenges](milestones/product-vision.md) | Published documentation only | `c03fd47`, `50aba9e` |
| [7.5-E3-1 Single-occurrence edit workflow](milestones/7.5-E3-1.md) | Published | `ab95f9b` |
| [7.5-E3-2A/B/C/D Occurrence interfaces and recovery](milestones/7.5-E3-2.md) | Accepted and published | `50c841f` |
| [7.5-E3-3A Whole-series preview and confirmation](milestones/7.5-E3-3A.md) | Accepted and published together | `38d64f3` |
| [7.5-E3-3B Series edit workflow](milestones/7.5-E3-3B.md) | Accepted and published together | `38d64f3` |
| [7.5-E3-3AB-R1 Suffix confirmation integrity](milestones/7.5-E3-3AB-R1.md) | Accepted and published together | `38d64f3` |
| [Documentation governance](manifests/git/186d552ba03be7ae0f6aa5f6eaa9b1d1ddb0a930.json) | Published | `186d552` |
| [7.5-E3-3C1 Shared recurrence fields](milestones/7.5-E3-3C1.md) | Independently accepted locally; low findings closed; published | [`0a1ddc1`](https://github.com/TheNullest/zamaan/commit/0a1ddc16ac9f104cc15026867595fb0ebfa0ee08) |
| [7.5-E3-3C2 Standalone series editor](milestones/7.5-E3-3C2.md) | Accepted locally at [R3](milestones/7.5-E3-3C2-R3.md); published | [`0a1ddc1`](https://github.com/TheNullest/zamaan/commit/0a1ddc16ac9f104cc15026867595fb0ebfa0ee08) |
| [7.5-E3-3C2-R1 Editing context integrity](milestones/7.5-E3-3C2-R1.md) | Independently reviewed (311 full passes); conditional, see R2 | [`0a1ddc1`](https://github.com/TheNullest/zamaan/commit/0a1ddc16ac9f104cc15026867595fb0ebfa0ee08) |
| [7.5-E3-3C2-R2 Input authority and route lifecycle](milestones/7.5-E3-3C2-R2.md) | Independently reviewed (319 full passes); conditional, see R3 | [`0a1ddc1`](https://github.com/TheNullest/zamaan/commit/0a1ddc16ac9f104cc15026867595fb0ebfa0ee08) |
| [7.5-E3-3C2-R3 Input consistency](milestones/7.5-E3-3C2-R3.md) | Independently accepted locally (321 full passes); both findings closed | [`0a1ddc1`](https://github.com/TheNullest/zamaan/commit/0a1ddc16ac9f104cc15026867595fb0ebfa0ee08) |
| [7.5-E3-3C3 Calendar entry](milestones/7.5-E3-3C3.md) | Accepted on source review and local execution evidence (327 full passes); published; no independent SDK rerun | [`0a1ddc1`](https://github.com/TheNullest/zamaan/commit/0a1ddc16ac9f104cc15026867595fb0ebfa0ee08) |
| [FV-AI-01 future capability documentation](milestones/FV-AI-01-documentation.md) | Documentation candidate; no AI implementation; local verification and separate publication required | Base `0a1ddc1` |

[Complete Git history catalog](manifests/checkpoint-catalog.json) covers all 36 commits reachable through the E3-3A/B/R1 implementation checkpoint. Older bootstrap commits have no invented phase mapping. D/R1/R2 and E3-2A/B/C are not separate published commits.

## Current status supplement (2026-12-11)

7.5-F/R1/R2 consolidated publication is verified at [959c28a](https://github.com/TheNullest/zamaan/commit/959c28a58ec119de4b4f4da83ecdcb952b4aca2b).
Earlier unpublished rows are historical, not current status.

| Record | Status | Baseline |
|---|---|---|
| [7.6-A historical goal attribution](milestones/7.6-A.md) | R1 accepted and published: 377 full, 143 focused, clean analysis/format; recovery verified | `4a813e8f0a93f042255e91db9c63864b42839b34` |


## 7.6-B candidate supplement

A-R1 publication observed at `4a813e8f0a93f042255e91db9c63864b42839b34`. [7.6-B](milestones/7.6-B.md) candidate: validation and independent acceptance pending; no new publication.


### 7.6-B-R1

[7.6-B record](milestones/7.6-B.md): initial candidate failed analysis; analyzer-only R1 candidate pending isolated verification, full B completion and independent acceptance. No new publication.


### 7.6-B-R2 test synchronization supplement

[7.6-B record](milestones/7.6-B.md): R1 reported clean analysis and focused execution at +61; final outcome unverified. R2 test-only synchronization candidate pending isolated validation and full B completion.


### 7.6-B-R3/R4 diagnostic evidence and R5 candidate (2026-12-11)

7.6-B-R5: partial candidate, pending targeted validation and full B completion. R3/R4 diagnostics are failed probes, not accepted regression passes. See `milestones/7.6-B.md` and `VALIDATION_HISTORY.md`.


### 7.6-B-R6 — navigation assertion identity remediation (2026-12-11)

7.6-B-R6: R5 targeted regression failed (exit 1, no timeout). Stable destination identity remediation proposed. See `milestones/7.6-B.md` and `VALIDATION_HISTORY.md`. No accepted pass or publication.


## 7.6-B-R7 — consolidated activity workflow completion (2026-12-11)

[7.6-B record](milestones/7.6-B.md): R6 independently reviewed partial candidate, 383 full, 80 focused and 1 targeted pass; exact [R6 evidence manifest](manifests/7.6-B-R6-reviewed.json). R7 consolidated completion candidate extends direct entry, history references and atomic selection checks. R7 validation/independent acceptance and publication pending.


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

| Milestone | Current status | Baseline |
|---|---|---|
| [7.6-B occurrence activity](milestones/7.6-B.md) | R10 locally accepted; 392 full, 89 focused, six targeted, one native Windows pass; guarded recovery verified; publication pending | `4a813e8f0a93f042255e91db9c63864b42839b34` |

See [frozen R10 execution review](manifests/7.6-B-R10-validated.json) and [final reviewed closeout](manifests/7.6-B-R10-reviewed.json). Earlier candidate and pending records above are historical; this entry supersedes their current-status statements.

## 7.6-C | Goal management and historical targets | 2026-12-12

B-R10 publication verified at 90d5c2287032ae2787722ede7c2584cf23523710. C1–C5 are a local candidate for independent acceptance. Git publication remains separately authorized.

See the [local candidate record](milestones/7.6-C.md) for scope, verification and remaining gates.

## 7.6-C-R1 | C-01 | 2026-12-12

Local R1 candidate for C-01, based on the verified C candidate over B-R10. Original C evidence is preserved. Independent review and Git publication remain separate gates.

See [R1 evidence](milestones/7.6-C-R1.md).

## 7.6-C-R1 | Historical local acceptance before publication | 2026-12-12

[Phase 7.6-C](milestones/7.6-C.md) and [R1](milestones/7.6-C-R1.md) are independently accepted locally at the source, integrity and reviewed execution-evidence levels. C-01 is resolved and accepted. This entry supersedes the pending-review status in both frozen records. The verified published branch remains at B-R10, 90d5c2287032ae2787722ede7c2584cf23523710. See [validation history](VALIDATION_HISTORY.md) and [known issues](KNOWN_ISSUES.md).

[Reviewed integrity manifest](manifests/7.6-C-R1-reviewed.json). Publication remains pending.

## Phase 7.6 Integrated Acceptance (2026-12-12)

Phase 7.6 Integrated Acceptance is approved as **PASS** at published C-R1 [66fd7a0](https://github.com/TheNullest/zamaan/commit/66fd7a01cec20eb67b888e6246b17bded83eb9ad) on `feature/presentation-layer`. This supersedes the earlier B-R10 latest-checkpoint and C-R1 publication-pending statements. See the [milestone record](milestones/7.6-IA.md) and [reviewed integrity manifest](manifests/7.6-IA-reviewed.json). The documentation closeout is local and awaits separate publication authorization.

## Task and subtask visual refresh (2026-12-13)

[Local implementation and validation record](milestones/task-editor-redesign.md).

## Adaptive home navigation — local presentation candidate

[Milestone and local validation](milestones/adaptive-home-navigation.md) ·
[Exact local inventory](manifests/adaptive-home-navigation.json). Scoped source
and widget gates passed on the developer host; separate visual review and
publication remain pending. Recovery and physical-device gates are unchanged.

## Organization workspace redesign

[Milestone and local validation](milestones/organization-workspace-redesign.md) ·
[Exact local inventory](manifests/organization-workspace-redesign.json).
Native visual review and publication remain pending.

## Time tracking and history workspace redesign

[Milestone and local validation](milestones/time-history-redesign.md) ·
[Exact local inventory](manifests/time-history-redesign.json).
Native visual review and publication remain pending.

## Goals and progress workspace redesign

[Milestone and local validation](milestones/goals-workspace-redesign.md) ·
[Exact local inventory](manifests/goals-workspace-redesign.json).
Native visual review and publication remain pending.

## Basic reports workspace

[Milestone and local validation](milestones/reports-workspace.md) ·
[Exact local inventory](manifests/reports-workspace.json).
Native visual review and publication remain pending.

## Settings workspace redesign

[Milestone and local validation](milestones/settings-workspace.md) ·
[Exact local inventory](manifests/settings-workspace.json).
Native visual review and publication remain pending.

## Recovery workspace refinement

[Milestone and validation](milestones/recovery-workspace.md) ·
[Exact local inventory](manifests/recovery-workspace.json).
Native visual acceptance and publication remain pending.

## Integrated UI regression localization correction

[Milestone](milestones/ui-integrated-regression.md) and [local inventory](manifests/ui-integrated-regression.json). Full regression passed on developer host; native visual and release acceptance pending.

## Phase 7.11 consolidated local acceptance (2026-12-13)

[Consolidated record](milestones/7.11.md) ·
[Reviewed working-byte inventory](manifests/7.11-reviewed.json).
UI engineering PASS, 498 developer-host unit/widget passes (recovery-native
excluded); current visual quality accepted by user. Includes earlier local
7.8-D/E toolchain and qualification evidence in the proposed consolidated
publication scope. Android release OPEN; production recovery GATED; Git
publication not yet authorized.


## Phase 7.13-A candidate — Task and subtask lifecycle

[Candidate scope and validation](milestones/7.13-A.md). Not yet accepted or published.


## Phase 7.13-A R1 — local conditional engineering acceptance

[Milestone evidence](milestones/7.13-A.md) · [Reviewed inventory](manifests/7.13-A-reviewed.json). 505 full unit/widget passes, 28 focused (included), zero analyzer issues; recovery-native excluded. Publication not authorized; native release gates open.


## Phase 7.13-B candidate

[Checked organization commands](milestones/7.13-B.md): source candidate; host execution and acceptance pending. Phase 7.13-A R1 published at `cecc3baaf464a517d594b8ff42373d95df1f0da7`.

## Phase 7.13-B R1 — local conditional engineering acceptance

[Milestone evidence](milestones/7.13-B.md) · [Reviewed inventory](manifests/7.13-B-reviewed.json). 509 full unit/widget passes, 36 focused (included), zero analyzer issues; recovery-native excluded. Scoped checked organization workflow acceptance only. Publication not authorized; native release gates open.


- [7.14-A — Checked occurrence execution and missed presentation](milestones/7.14-A.md): source candidate; host validation pending. P01–P16 approved. Deadline and explicit missed-skip implementation remain open.

- **7.14-A R2:** [Reviewed local engineering acceptance](milestones/7.14-A.md) — CONDITIONAL PASS, 515 full unit/widget passes (175 focused included), zero analyzer issues. [Reviewed manifest](manifests/7.14-A-reviewed.json). Earlier pending candidate entry is historical; publication and 7.14-B remain separate.


## Phase 7.14-B1 — explicit missed suppression and stored restoration

[7.14-B1](milestones/7.14-B1.md): candidate, explicit missed suppression and stored restoration; host validation pending.


## Phase 7.14-B1 — reviewed local engineering acceptance (2026-12-15)

[7.14-B1](milestones/7.14-B1.md) — **CONDITIONAL PASS** (local engineering):
520 full unit/widget passes, 180 focused included, zero analyzer issues;
recovery-native excluded. [Reviewed manifest](manifests/7.14-B1-reviewed.json).
Earlier pending wording is historical. Publication and 7.14-B2 remain separate.

- [7.14-B2 — Independent deadlines](milestones/7.14-B2.md): implementation candidate from published B1; v9 migration, recovery v2, saved target controls and overdue presentation; generation and host validation pending.

## Phase 7.14-B2 R3 — reviewed local engineering acceptance (2026-12-15)

[7.14-B2](milestones/7.14-B2.md) — **CONDITIONAL PASS**, 258 focused and 526
full unit/widget passes, zero analyzer issues, recovery-native excluded.
[Reviewed inventory](manifests/7.14-B2-reviewed.json). Earlier pending wording
is historical. Publication and integrated 7.14 acceptance remain separate.

## Phase 7.14 — integrated scheduling acceptance (2026-12-15)

[7.14-IA](milestones/7.14-IA.md) — **CONDITIONAL PASS** for integrated host
engineering: 147 fresh focused tests, zero analyzer issues, 526 prior full
B2 R3 tests inherited (not rerun; recovery-native excluded). [Reviewed
inventory](manifests/7.14-IA-reviewed.json). No production source changes.
Next: separate publication, then Phase 7.15. Release gates unchanged.

## Phase 7.15-A1 — candidate

[7.15-A1](milestones/7.15-A1.md): original segment resume fence, saved-only
clock warning display and read-only recheck. Host validation and review pending;
full A clock recovery, B reporting and integrated acceptance remain open.

## Phase 7.15-A1 R4 — reviewed local engineering acceptance

[7.15-A1](milestones/7.15-A1.md) — **CONDITIONAL PASS**, 17 focused timer
and 532 full developer-host unit/widget passes (focused included), zero analyzer
issues, `recovery-native` excluded. [Reviewed inventory](manifests/7.15-A1-R4-reviewed.json).
Publication requires separate authorization. A2, B and IA remain outstanding.

## Phase 7.15-A2 — durable clock recovery

[7.15-A2](milestones/7.15-A2.md): implementation candidate from published A1;
schema v10, archive v3, original-anchor checks and explicit resolution. Host
generation, validation and review pending; no new publication authorization.


## Phase 7.15-A2 R3 — reviewed local engineering acceptance (2026-12-16)

[7.15-A2](milestones/7.15-A2.md) — **CONDITIONAL PASS**, 67 focused and
538 full serial developer-host unit/widget passes (focused included),
zero analyzer issues, `recovery-native` excluded. Schema v10; archive v3.
[Reviewed inventory](manifests/7.15-A2-R3-reviewed.json).
Earlier pending wording is historical; publication and B/IA remain separate.


## Phase 7.15-B — historical accounting candidate (2026-12-16)

[7.15-B candidate](milestones/7.15-B.md): period accounting, overlap coverage,
relative date refresh, bilingual report/history updates. Host validation and
independent acceptance pending; no reviewed manifest yet.


## Phase 7.15-B — reviewed local engineering acceptance (2026-12-16)

[7.15-B reviewed local engineering acceptance](milestones/7.15-B.md) —
CONDITIONAL PASS, 541 full unit/widget passes (23 focused included), zero
analyzer issues; `recovery-native` excluded. [Reviewed inventory](manifests/7.15-B-reviewed.json).
Earlier B candidate pending text is historical. Publication requires separate
authorization; native and production qualification remain open.


## Phase 7.15-IA — integrated engineering acceptance (2026-12-16)

**7.15-IA — CONDITIONAL PASS**: published B `d774278e903797e09ebd8641d81f26bf5c961401`,
541 final full host passes (23 focused included), clean analysis/format; no
new SDK run. [Milestone](milestones/7.15-IA.md) ·
[Git/evidence manifest](manifests/7.15-IA-evidence.json). Documentation-only
publication separately authorized; native and production gates remain.


- **7.16-A:** [Goal history and localized entry candidate](milestones/7.16-A.md)
  — host validation and independent review pending; schema v10/archive v3 unchanged.


## Phase 7.16-A R1 — reviewed local engineering acceptance (2026-12-16)

[7.16-A R1 reviewed engineering acceptance](milestones/7.16-A.md) —
CONDITIONAL PASS, 543 full unit/widget passes (22 focused included), zero
analyzer issues; recovery-native excluded. [Reviewed inventory](manifests/7.16-A-R1-reviewed.json).
Earlier A failure evidence is retained. Publication requires separate
authorization; 7.16-B and integrated acceptance remain pending.


## Phase 7.16-B — regional presentation preferences (2026-12-16)

[7.16-B candidate](milestones/7.16-B.md): regional language and calendar display
preferences, scoped implementation and tests. Published A/R1 `dd83ef872e59ff40e01f2a4d0167d500856df7af`;
validation and independent review pending; no reviewed manifest yet.


## Phase 7.16-B R2 — reviewed local engineering acceptance (2026-12-16)

[7.16-B R2 reviewed engineering acceptance](milestones/7.16-B.md) —
CONDITIONAL PASS, 545 full unit/widget passes (53 focused included), zero
analyzer issues; recovery-native excluded. [Reviewed inventory](manifests/7.16-B-R2-reviewed.json).
Earlier B/R1 failure evidence remains historical. Publication requires
separate authorization; integrated acceptance remains pending.


## Phase 7.16-IA — integrated engineering acceptance (2026-12-16)

**7.16-IA — CONDITIONAL PASS**: A/R1 and B/R2 published, 545 full serial developer-host passes including 53 focused; no new SDK run. [Milestone](milestones/7.16-IA.md) · [Evidence manifest](manifests/7.16-IA-evidence.json). Documentation-only closeout and separate publication; 7.17 next.


## Phase 7.17-A — candidate (2026-12-16)

[7.17-A candidate](milestones/7.17-A.md): scoped history integrity and representative workload. Implementation and regression candidate only; host validation, reviewed inventory and publication pending. [Evidence](milestones/7.17-A.md).


## Phase 7.17-A — reviewed local engineering acceptance (2026-12-16)

**CONDITIONAL PASS** on reviewed developer-host execution: 44 focused and 547 full serial unit/widget passes (focused included; `recovery-native` excluded), zero analyzer issues, and no-write format of both Dart files. The full command took 187.97 seconds. This supersedes candidate status, not historical evidence. No independent Flutter rerun. [7.17-A milestone](milestones/7.17-A.md) · [reviewed inventory](manifests/7.17-A-reviewed.json). Publication separately authorized.


## Phase 7.17-B — bounded cumulative quantity audit (candidate)

[7.17-B candidate](milestones/7.17-B.md): bounded cumulative audit history; host evidence and publication pending.


## Phase 7.17-B — reviewed local engineering acceptance (2026-12-16)

**CONDITIONAL PASS** on reviewed developer-host execution: 46 focused and 549 full serial unit/widget passes (focused included; `recovery-native` excluded), zero analyzer issues, and no-write format of four Dart files. The full command took 185.48 seconds. This supersedes candidate status, not historical evidence. No independent Flutter rerun. [7.17-B milestone](milestones/7.17-B.md) · [reviewed inventory](manifests/7.17-B-reviewed.json). Publication separately authorized; 7.18 next.


## Phase 7.18 — integrated functional acceptance candidate (2026-12-16)

[7.18 integrated functional acceptance](milestones/7.18.md) — candidate, fresh host validation and independent review pending. No production changes. After accepted and separately published 7.18, Phase 8.0 begins guided hands-on development.


## Phase 7.18 — reviewed integrated engineering acceptance (2026-12-16)

**CONDITIONAL PASS** for the scoped integrated developer-host engineering acceptance. The named integrated test passed, and the fresh full serial unit/widget suite passed all 550 tests (one focused case included; `recovery-native` excluded). One Dart test file formatted; no-write format reported zero changes; `flutter analyze --no-pub` found zero issues. Full command elapsed 185.64 seconds. No independent SDK rerun is claimed. [7.18 milestone](milestones/7.18.md) · [reviewed inventory](manifests/7.18-reviewed.json). Publication separately authorized; Phase 8.0 begins only after publication.


## Phase 8.0-A — Android build stabilization and physical-device qualification (2026-12-17)

[Host build and physical-device smoke evidence](milestones/8.0-A.md) · [Local working-byte manifest](manifests/8.0-A-local.json). The host debug build passed. Physical qualification is limited to the recorded isolated Android 13 smoke. Android release and production recovery gates remain outstanding.


## Phase 8.0-A R1 — reminder time entry and Android qualification

[Local R1 milestone](milestones/8.0-A-R1.md) · [working-byte inventory](manifests/8.0-A-R1-local.json). The original seven-path 8.0-A documentation checkpoint is published at `ae017756adca11ae2f93ab74937df477084f0726`. R1 source and evidence require separate publication authorization.


## Phase 8.0-A — Android qualification continuation

[Local qualification record](milestones/8.0-A-qualification.md) · [working-byte inventory](manifests/8.0-A-qualification-local.json). R1 is published at `4ed44e7c80660e81341ef3261d0dc02cfd0309dc`. The record distinguishes physical Android 13, API 34 emulator, and host packaging evidence. Publication of the continuation requires separate authorization.

## Phase 8.0-B — Scheduling workflow and regional presentation

[Local acceptance](milestones/8.0-B.md) and [Cloud and local working-byte inventory](manifests/8.0-B-cloud-candidate.json). The 23-path candidate passed scoped local engineering acceptance at baseline `d8195ee3cda46b824965024e36de27b149ca1edc`. Published to `feature/presentation-layer` and verified at `08afd90c4899cb0bb8548624ee2ffa0aee96f9b9`.

## Phase 8.0-C - Task, Subtask & Organization Experience

[Local candidate and validation](milestones/8.0-C.md) and [raw-byte inventory](manifests/8.0-C-local.json). Published at `2baace1230500a8f8aed04f259f22dbbf0e8b4b1` on the Phase 8.0-B baseline.

## Phase 8.0-D - Time Tracking, Goals, History & Reporting Experience

[Local acceptance](milestones/8.0-D.md) and [raw-byte inventory](manifests/8.0-D-local.json). Baseline is the verified Phase 8.0-C checkpoint.


## Phase 8.1 — lifecycle and product integration

[Local candidate](milestones/8.1.md) and [working-byte inventory](manifests/8.1-local.json).
Baseline is the verified Phase 8.0-D publication
`a8634ebe51775e063199920610fad7445ac95bb6`. Local acceptance and publication
require separate closeout.

## Phase 8.1-A — Android qualification and lifecycle stabilization

[Qualification record](milestones/8.1-A.md) and [working-byte inventory](manifests/8.1-A-local.json).
Continues the Phase 8.1 local candidate. Physical installation and subsequent
runtime qualification remain open.

## Combined Phase 8.1 and 8.1-A publication

[Verified publication](milestones/8.1-publication.md) at
\`5b17648223d2949a3358ed189fe31aad0c8c271f\`.
Conditional engineering acceptance.

## Phase 8.2 local increment

[Implementation and validation](milestones/8.2.md) and
[working-byte inventory](manifests/8.2-local.json).

## Phase 8.2 publication and Phase 8.3 local increment

[Verified Phase 8.2 publication](milestones/8.2-publication.md) with conditional
engineering acceptance. [Phase 8.3 validation](milestones/8.3.md) and
[local integrity manifest](manifests/8.3-local.json). Separate authorization is
required for Phase 8.3 Git publication.

## Phase 8.3 publication and Phase 8.4 stabilization

[Published Phase 8.3 checkpoint](https://github.com/TheNullest/zamaan/commit/d575fb7db2491153f9040f3b9b3021eb2a1ba980).
[Phase 8.4 scope and validation](milestones/8.4.md) and
[local integrity manifest](manifests/8.4-local.json).

## Phase 8.4 publication and Phase 9.0 local increment

[Phase 8.4 published checkpoint](milestones/8.4-publication.md), with
conditional engineering acceptance. [Phase 9.0 scope and validation](milestones/9.0.md),
[packaging procedure](milestones/9.0-android-packaging.md) and
[local inventory](manifests/9.0-local.json).

## Phase 9.1-A local increment

[Compact workspace task creation and validation](milestones/9.1-A.md).

## Phase 9.2 local candidate

[Consolidated 9.1-A/B/C and 9.2 refinement](milestones/9.2.md) · [Local inventory](manifests/9.2-local.json).

## Phase 9.3 local candidate

[Advanced workflow refinement](milestones/9.3.md) · [Delta from verified Phase 9.2 working bytes](manifests/9.3-local.json).

## Consolidated publication and Phase 9.4 local qualification

[9.1–9.3 publication and 9.4 native evidence](milestones/9.4.md) · [Local integrity inventory](manifests/9.4-local.json).
