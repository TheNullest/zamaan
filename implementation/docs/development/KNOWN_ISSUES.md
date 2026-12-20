# Outstanding evidence and engineering issues

## Phase 7.8-E release gates

- No physical Android device was attached. Minimum API 24 compatibility,
  representative floor and modern hardware, reminders under platform lifecycle
  and permission changes, closed-app delivery, and physical recovery memory
  and latency remain unqualified.
- Local Android Files checks ran on API 34. Cloud and interrupted providers,
  cloud backup/restore, device-to-device migration and OEM transfer still
  require supported devices and synthetic account/provider setup.
- Three fresh APKs passed packaging checks using cached, verified dependencies.
  The primary Google Maven probe still returned HTTP 404. A reliable uncached
  build path and managed production signing remain open.
- The evaluation envelope and Unicode test evidence are ready for security
  review. Production dependency, cryptographic parameters, version and
  compatibility policy, capacity and activation still require approval.

[Current qualification evidence](milestones/7.8-E.md)

## Phase 7.8-D release gates

- The host's primary Google download endpoints returned HTTP 404. All three
  APKs built in isolation using verified pinned artifacts. Routine developer
  builds still need reliable Google Maven and Android SDK access. Flutter
  warns about future tool minimums and built-in Kotlin migration.
- Windows profile measurements cover the 500-task workload and an added
  45,000 time-history records. Android floor-device duration, working set,
  responsiveness and accessibility still require native measurements.
- The independent archive vector covers the evaluation framing and exact
  Unicode password bytes. Retain the dependency sign-off, production format
  and resource approval gates. The emulator's Android Files provider and
  ASCII cross-platform exchange passed. Alternate providers, Unicode input
  on Android, physical-device cloud backup and OEM transfer remain open.
- The headless API 34 emulator exited during some release launches. A cold
  restart without snapshots and with Vulkan emulation disabled recovered
  access and reproduced reminder reconciliation on reopen. The release
  posted one exact reminder and registered an approximate alarm. Confirm
  release startup, approximate delivery and extended closed-app behavior on
  supported hardware.

[Current qualification evidence](milestones/7.8-D.md)

## Phase 7.8-C bilingual recovery

- Resolved in independent review. An unchanged-looking safety success could
  describe an older snapshot after a destination edit during publication.
  The engine verifies coverage and the UI requires retry or deliberate waiver.
- The Windows evaluation app exercised installation-wide export, onboarding
  restore, fixed-ownership retry and committed workspace restart. The
  instrumented same-ID replacement and safety export ran in a native Flutter
  debug app. The 500-task measurement and 7.8-B CLI ceiling measurement do
  not establish native release responsiveness or capacity limits.
- Android's isolated release build still stops resolving AGP 9.1.1 for the
  Flutter included build. The separate installed evaluation ID, merged
  manifest and recovery exclusions, SAF lifecycle/readback, notification
  delivery, OS backup/transfer and encrypted interchange require native builds
  and supported devices.
- Independent security and format sign-off, representative floor-device
  measurements, screen-reader verification on supported devices and PR8
  browser durability remain open. The evaluation archive framing and limits
  remain provisional.

[Current app evidence and gates](milestones/7.8-C.md)

## Phase 7.8-B portable recovery engine

- The internal framing, implementation parameters and budgets remain
  provisional. The high-load Windows JIT run is a native engineering
  measurement. The supported Android floor, native AES backend suitability,
  release memory and responsiveness, and Android–Windows interchange remain
  unverified. Keep the candidate format behind the engine boundary.
- APK generation failed resolving `com.android.tools.build:gradle:9.1.1`
  for Flutter's included Gradle build. Both Google Maven paths returned 404
  on this host for the published artifact. Android validation needs working
  artifact access for the supported toolchain. The local SDK lacks Android
  API 36 and Build Tools 35/36, and ADB listed no devices. The source
  manifest and exclusions were linked with standalone
  Android tools. The real merged manifest, packaged scoped-document bridge,
  cancellation/provider behavior, cloud and device transfer, legacy incoming
  restore and native reminder alarms still require supported devices.
- Windows ownership is verified for concurrent launches using the new native
  opener. External or older programs that bypass the installation lock are
  outside that ownership proof. Process interruption tests establish SQLite
  rollback/commit on the running host. Hardware power interruption remains
  unmeasured.
- At the 7.8-B checkpoint, Android release acceptance and browser recovery
  remained gated. Settings, onboarding recovery and integrated usability
  acceptance entered the separate Phase 7.8-C assignment.

[Engine verification and limitations](milestones/7.8-B.md)

The independent review resolved the frozen-cut and timed-placement defects,
quantity-order overflow and time-session cardinality scans.
[Corrections and exact checked scope](milestones/7.8-B.md#consolidated-independent-acceptance)

## Phase 7.8-A portable recovery gates (2026-12-12)

- The v8 schema and startup/timer paths have no production
  archive reader or replacement coordinator. Inactive profiles can be stored,
  while the app manages one selected profile and lacks general profile switching.
- The destination's journal and native caches need verified cleanup before
  replacing authoritative data. Recovery needs exclusive maintenance ownership
  and same-ID stale action revocation. A failed storage open currently offers
  retry only.
- The Android application manifest has no explicit OS backup/transfer exclusions
  for portable recovery. Prove the merged release configuration and supported
  cloud, device-transfer and applicable legacy incoming restore paths cannot bypass
  archive validation. Final crypto parameters and limits require dependency review
  and representative platform benchmarks. Existing Android SDK/device,
  native notification and packaging gates remain open. Windows process fencing,
  file publication and browser durability/multi-tab checks await implementation.

[Policy choices and acceptance criteria](../adr/027-portable-recovery.md)

## Phase 7.7 Integrated Acceptance (2026-12-12)

- Resolved locally, 7.7-IA-01. A permission loss during a reconciliation pass
  left stale accepted totals after cleanup. The corrected report clears them,
  and a deterministic regression verifies intent preservation and same-ID
  recovery. Publication requires separate authorization.
- Android API 36 and Build Tools 35.0.0/36.0.0 are still absent. ADB listed no
  devices. The APK, merged manifest, delivery, permission/settings transitions,
  reboot, force-stop and extended closed-app gates remain open.

[Integrated acceptance and validator disposition](milestones/7.7-IA.md)

## Phase 7.7-B open checks (2026-12-12)

- Independent review confirmed that API 36 and Build Tools 35.0.0/36.0.0 were absent and ADB listed no devices. APK and merged-manifest checks, notification delivery, permissions and settings, reboot, force-stop and extended closed-app operation remain open.
- Windows intentionally reports unsupported reminder scheduling. The existing native Windows subtask editor hit-target defect was reproduced against the earlier baseline and was outside this execution.
- Existing surrounding schedule and calendar copy still includes English strings in the Persian locale. Phase 7.7-B localizes the reminder controls, summaries and status. Reconciliation evidence is profile-wide. It cannot confirm delivery or individual request acceptance in an occurrence preview.

[Phase 7.7-B evidence](milestones/7.7-B.md)

## Phase 7.7-A reminder platform gates (2026-12-12)

- Android API 36 and a runtime device are absent in the validation environment. Native manifest/resource compilation, release packaging, exact and approximate alarm delivery, permission changes and force-stop/reboot behavior require device acceptance.
- The unpackaged Windows executable reports scheduling unavailable. Any future Windows adapter needs a supported package identity and verified one-shot scheduling, cancellation and pending inspection.
- Android reboot and package update recovery resume when the app next runs. The foreground replenishment window is finite. Capacity and work-bound failures are surfaced by the application workflow; the bilingual surface belongs to 7.7-B.
- Profile authority handles selection loss and reselection. The existing app still has no direct profile-switch UI. Exact activation routing and descriptive copy remain deferred. [Phase 7.7-A evidence](milestones/7.7-A.md)
- The optional wider Windows persistence suite passed four cases and failed the subtask schedule editor case when its **Add schedule** tap hit the sticky action area. The isolated published baseline reproduced the missed tap and missing **Subtask schedule** editor. This leaves the native editor assertion open separately from reminder capability and persistence verification.
- The consolidated review confirmed that API 36 and AGP's default Build Tools 35.0.0 were absent. `sdkmanager` also reported duplicate `platform-tools` metadata in the existing backup and could not fetch repository source lists. ADB reported no devices. No SDK packages or mirror configuration were changed. [Android prerequisites and commands](milestones/7.7-A.md#android-installation-and-validation)
- Replacement and cancellation, failed window replay, over-budget retention, authoritative validation and permission-race findings are corrected in the reviewed candidate. Native Android behavior remains open. [Consolidated acceptance findings](milestones/7.7-A.md#consolidated-acceptance-review)

This is an index, not a replacement for the requirements register or handoff. Keep the authoritative documents updated if an item changes.

| Item | Status | Authority |
|---|---|---|
| E3-3A final analyzer/regression after brace correction | Resolved locally: clean analysis and 258 tests reported; published with A/B/R1 | [E3-3A record](milestones/7.5-E3-3A.md) |
| E3-3B workflow validation | Resolved locally: clean analysis, 25 focused and 283 full tests reported; published with A/B/R1 | [E3-3B record](milestones/7.5-E3-3B.md) |
| Suffix confirmation could accept a different adjusted count with identical cached actions | Reproduced on the inherited fingerprint; fixed and independently validated locally. Acceptance condition closed; published with A/B/R1. | [Remediation](milestones/7.5-E3-3AB-R1.md) |
| E3-3C1 shared fields | Independent C1 acceptance approved; both low findings closed; published with C3 | [C1 record](milestones/7.5-E3-3C1.md) |
| E3-3C2 standalone series editor | Conditional 297-test review: obsolete callback mutation (high), revision provenance and race evidence (medium). Independent 311-test R1 review verified the historical reproductions and corrections, then found the narrower R2 gaps below. | [C2 record](milestones/7.5-E3-3C2.md), [R1 corrections](milestones/7.5-E3-3C2-R1.md) |
| E3-3C2-R2 same-frame hidden input (medium); inactive but mounted route initialization (low) | Independent R2 review closed the inactive-route finding and the original direct-callback reproduction; broader input authority remained conditional. No unauthorized write was demonstrated. | [R2 record](milestones/7.5-E3-3C2-R2.md) |
| E3-3C2-R3 obsolete dropdown option and rejected text divergence (both medium) | Both reproduced on R2 and closed by independent R3 acceptance. Native IME remains unverified; production entry locally validated in C3. | [R3 record](milestones/7.5-E3-3C2-R3.md) |
| E3-3C3 production calendar entry | Production calendar entry locally validated, reviewed and published; native/visual accessibility gates remain open | [C3 record](milestones/7.5-E3-3C3.md) |
| E3-4 responsive and E3-5 acceptance | E3-4 R5 and E3-5 R1 source/widget acceptance published at [32688d1](https://github.com/TheNullest/zamaan/commit/32688d16b4539e67bdb87e7c9e68abb23d65841f); dense-month recovery regression closed (22/22 calendar, 331 full passes). Native/manual and platform gates unchanged | [E3-4](milestones/7.5-E3-4.md), [E3-5](milestones/7.5-E3-5.md) |
| E3-5 visual polish | Non-blocking follow-up: compact occurrence title truncation, raw technical error prefix and mixed-direction English punctuation, desktop preview scroll position. Real-device usability/accessibility not yet verified | [E3-5](milestones/7.5-E3-5.md) |
| Formal E2 visual and exact final native evidence | Pending despite publication | [E2 record](milestones/7.5-E2.md) |
| 7.5-G variable-offset coverage beyond 2038 | R2 locally accepted on reviewed source and developer-executed evidence (339 full passes); initial findings closed. Published at [e7974478](https://github.com/TheNullest/zamaan/commit/e7974478cf06c5ac4ce853720ed7b117f63b0195); CPython private build-time API and platform performance remain update/release considerations | [AD-24](../adr/024-scheduling-temporal-model.md) |
| F-01 sub-day timed range endpoints | Resolved locally in [7.5-F-R1](milestones/7.5-F-R1.md): reviewed source, 354 full and 255 focused passes. R2 integrated audit accepted locally; consolidated publication pending. | [7.5-F audit](milestones/7.5-F.md) |
| F-01 long translated range move seed | A valid generated range may end two civil dates after its start. The existing destination grammar cannot represent it; R1 reports the limitation without shortening. Full multi-day destination UX/schema is a separate policy decision before release; not resolved by the R2 audit. | [7.5-F-R1](milestones/7.5-F-R1.md) |
| Android SDK/device, web deployment and native durability | Not established by Windows results | [Roadmap](../ROADMAP.md) |
| S5 lateness and S8 historical goal attribution | S8 is approved. Remaining S5 behavior beyond existing approvals is proposed. | [Requirements](../REQUIREMENTS.md) |
| Advanced clock recovery, portable restore, encryption, overlap and goal-unit policies | Open; no silent defaults | [Handoff](../HANDOFF.md) |
| Deferred legacy code findings | Preserve original descriptions; investigate separately | [Handoff limitations](../HANDOFF.md#discovered-limitations-requiring-separate-implementation-work) |
| E3-3A conservative preview invalidation | Evaluate UX before acceptance of series interfaces | [E3-3A record](milestones/7.5-E3-3A.md) |

Do not change source behavior, implement deferred FV capabilities, or resolve product-policy questions merely to close a documentation record.

## 7.6-A attribution follow-up

S8 policy is approved; the R1 attribution foundation is independently accepted locally.
Existing unbound activity intentionally has unresolved historical attainment
until explicit target assignment. 7.6-B/C must expose occurrence selection,
draft/error handling, historical target selection and revision-aware progress
UI. Timer/manual commands without an observed target preview bind the current
revision transactionally; a later UI that promises a specific target must
reject a changed observation rather than silently choose another target.
Profile-wide overlap reporting, scope/unit conversion and historical
reassociation remain unresolved. Native/manual and platform gates unchanged.

## 7.6-A-R1 — analyzer remediation (2026-12-11)

The original isolated candidate failed analysis with five errors and three
infos. The developer's archive contains 24 failed payloads and seven command
records; all 14 stdout/stderr SHA-256 identities match the archived logs.
Local preflight, offline dependency resolution, scoped Drift generation and
both formatting commands passed; analysis exited 1. No focused or full test
execution, live installation or Git mutation occurred. The original archive
and candidate plan remain frozen outside the repository.

R1 restricts the regression test's database import to ZamaanDatabase, avoiding
collisions with domain TaskGoal and QuantityUnit, and braces three conditional
statements in the goal repository and binding store. No S8 policy, SQL schema,
generated-source inputs, test assertions, test count or candidate path scope
changes. R1 requires fresh isolated generation, format, clean analysis,
focused and full regression evidence before guarded installation and review.

## 7.6-A-R1 acceptance follow-up (2026-12-11)

The R1 analyzer import collision and three brace diagnostics are closed by clean
analysis. A post-validation installer failure (File.Replace null backup path)
was recovered by a guarded exact-byte installation. No runtime defect was
established by that failure. Multiple-Drift-instance warnings in isolated test
fixtures and the dependency mirror notice do not establish a production defect.
See [7.6-A](milestones/7.6-A.md). Publication, 7.6-B/C, native/manual, E2,
Android/web and remaining policy/production gates remain open. The previously
recorded stale preview requirement remains applicable to the presentation work.


## 7.6-B candidate — open verification

Same-target timer switch integration risk addressed in candidate, not independently accepted. Direct occurrence selectors in task-only forms, global history placement labels, selection-token race hardening and broader responsive/widget/native evidence remain open. Schema v7 and historical manifests remain unchanged. Other previously recorded product/platform gates remain open.


### 7.6-B-R1 analyzer gate

Five informational missing-brace findings blocked the initial candidate at analysis. R1 fixes those statements in the proposed source without changing behavior; closure requires a clean analyzer run. Existing B scope gaps and other open release gates are unchanged.


### 7.6-B-R2 test synchronization supplement

R1 reported a focused test stall at the new calendar integration case. R2 replaces an unbounded stream-first fixture read with a one-shot query; causality and closure require local execution. Existing B scope gaps remain open.


### 7.6-B-R3/R4 diagnostic evidence and R5 candidate (2026-12-11)

R4 confirmed a 95-pixel shared bottom-navigation overflow at 390x844 and fixture reset pending during simulated-clock-only cleanup. R5 proposes a layout fix and bounded real/fake-clock teardown. Both require local validation. Direct selectors, friendly global historical labels, atomic stale-placement checks and broader platform/responsive evidence remain open.


### 7.6-B-R6 — navigation assertion identity remediation (2026-12-11)

R5 no longer timed out, but the targeted regression stopped on the compact navigation lookup before all five destinations could be checked. R6 replaces the lookup with stable route keys and independent label, geometry and enabled tap checks. Full responsive and teardown acceptance still pending; remaining direct selectors, friendly global history labels, atomic stale-placement protection and wider platform coverage remain open.


## 7.6-B-R7 — consolidated activity workflow completion (2026-12-11)

R1–R5 observed analyzer, overflow, test identity and teardown failures are resolved in the reviewed R6 execution. R7 adds proposed direct selectors, retained history labels and atomic stale-token coordination; correctness depends on local nested-transaction/rollback and production route validation. The picker fails visibly for more than 16 current structured series or 2,000 returned rows; Calendar remains the fallback. Native Android/Windows device behavior, wider RTL and text scaling, and explicit production subtask/goal navigation coverage remain unverified. R6 focused/full tests retained three multi-database Drift warnings each; do not suppress without investigating their fixture/executor context. No acceptance or installation yet.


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

The R1–R10 observed validation blockers and the initial Windows installation guard casing mismatch are resolved for the accepted candidate. The existing onboarding assertions were retained; R9 import ambiguity was corrected in the test libraries only. R10 executed successfully and corrected installation/recovery is reviewed. Three existing Drift multi-database warnings in each focused/full log remain unsuppressed. The 52 recorded raw-hash differences between live and isolated copies are unchanged; no cause or byte-domain equivalence is inferred. Windows native evidence covers the temporary SQLite background connection, nested rollback, binding retention, reopening and retained reference, not all platform plugins. Android, physical-device UX, complete Persian localization, broader native/manual scheduling and production durability remain separate release gates. The 16-series/2,000-row one-day picker limits fail explicitly rather than truncate.

Unresolved historical target assignment and full occurrence goal management remain in C; no inferred target or automatic completion is authorized. Earlier issue entries are historical and are not erased.

## 7.6-C | Goal management and historical targets | 2026-12-12

The deferred goal UI and explicit historical assignment are implemented locally. Retired, opaque legacy and unavailable references cannot be opened through the structured editor. No automatic restoration or inferred mapping is offered. Saved-history discovery reads existing target histories and deduplicates IDs in memory. Large histories have no pagination or performance acceptance. Compact RTL and expanded widget coverage do not establish device accessibility or localization acceptance. No new product policy or migration is pending.

See the [local candidate record](milestones/7.6-C.md) for scope, verification and remaining gates.

## 7.6-C-R1 | C-01 | 2026-12-12

C-01 reproduced under controlled interleaving. The original assignment retained a binding after profile return or child disposal. Definition writes also survived revocation. R1 checks permanent authorization in the write transaction and suppresses stale presentation success. The guard covers revocation observed through the final transactional check. It cannot undo a completed commit. Original C limitations remain. Independent acceptance pending.

See [R1 evidence](milestones/7.6-C-R1.md).

## 7.6-C-R1 | Historical local acceptance before publication | 2026-12-12

C-01 is confirmed, remediated and independently accepted locally in R1. Controlled SQLite tests verified rollback during revocation, including an away-and-back transition. The final guard cannot reverse an already committed operation. The controlled interleaving does not measure frequency in ordinary UI use.

Remaining limitations apply to the accepted candidate.

- Saved-history discovery reads target histories and deduplicates IDs in memory. Pagination and performance at large history sizes remain unverified. Retired, opaque legacy and unavailable references remain inaccessible through the structured editor. No schedule is implicitly restored.
- Both the focused and full R1 logs retain three Drift warnings about multiple ZamaanDatabase instances. Sharing a QueryExecutor across instances risks races. The warnings alone do not establish that the executor was shared or that corruption occurred.
- Manual keyboard, screen-reader, physical-device and broader RTL and large-text checks remain open. Complete Persian localization and Android device validation remain release prerequisites.
- Windows evidence covers an isolated temporary SQLite database and reopening. Broader native plugin, scheduling and production durability checks remain open. No live C/R1 installation or recovery exercise occurred.

[Reviewed integrity manifest](manifests/7.6-C-R1-reviewed.json). Publication remains pending.

## Phase 7.6 Integrated Acceptance (2026-12-12)

Phase 7.6 Integrated Acceptance is approved as **PASS** at published C-R1 [66fd7a0](https://github.com/TheNullest/zamaan/commit/66fd7a01cec20eb67b888e6246b17bded83eb9ad) on `feature/presentation-layer`. C-01 is resolved at the published checkpoint. No confirmed implementation defect was found within the approved Phase 7.6 scope.

- All three warnings in each reviewed C-R1 focused and full log trace to the migration and reopening fixtures in `test/features/task_center/occurrence_goal_attribution_test.dart` at lines 610, 680 and 729. The fixtures use separate executors. Production creates one application database. The audit found no evidence of shared-executor races or corruption. Exact B-R10 warning stack locations were not independently rechecked. The warnings and historical evidence are retained.
- Saved-history discovery reads target histories and deduplicates IDs in memory. Large-history performance is unmeasured. Retired, opaque legacy and unavailable references fail visibly at the structured editor. The one-day picker reports its 16-series and 2,000-row limits and directs the user to Calendar.
- The 52 historical live-versus-isolated raw-hash differences remain recorded. Their cause and cross-copy equivalence remain unverified. The current published source identity checks are separate.
- Deferred comment corrections in `lib/features/task_center/domain/repositories/task_goal_repository.dart` (`create` describes a nullable standalone target) and `lib/features/task_center/data/repositories/work_record_access.dart` (`validateOccurrence` could state retired-row rejection explicitly) require no source change for this closeout.

The [integrated milestone](milestones/7.6-IA.md) records the controlled concurrency evidence boundary, open policies and release prerequisites.

## Task editor follow-up (2026-12-13)

The earlier Windows child Add schedule miss passed the targeted native
regression after the viewport and control placement changes. Physical
mobile acceptance remains open. [Evidence](milestones/task-editor-redesign.md)

## Adaptive home navigation — outstanding checks

Real desktop visual/keyboard and screen-reader operation, physical mobile
rendering and release testing remain open. The Reports route is still a
placeholder. No recovery activation or release prerequisite is waived by the
navigation candidate. See [milestone](milestones/adaptive-home-navigation.md).

## Organization workspace redesign

Native visual and accessibility checks, full consolidated regression, and
physical-device release gates remain open as applicable. Existing repository
error copy is unchanged. Organization search and Settings action ownership
were not expanded in this milestone.

## Time tracking and history workspace redesign

Native visual and accessibility checks, representative large-history
performance, full consolidated regression, and physical-device release gates
remain open. History filters are transient and select effective starts rather
than clipping durations. No unique-time aggregation or profile-wide overlap
policy is introduced. Gregorian date input is retained; Jalali previews are
read-only. Existing repository errors and occurrence reference labels are
unchanged.

## Goals and progress workspace redesign

Native visual and accessibility checks, full consolidated regression and
physical-device release gates remain open. The existing goal route is scoped
to the selected task/subtask; no global goal management or new aggregation
is introduced. Repository errors and remaining occurrence page labels retain
their existing language behavior.

## Basic reports workspace

Native visual/accessibility and full consolidated regression remain open.
Full history observation capacity and scheduled midnight refresh have not been
qualified. The report sums closed records with overlaps separately; it is not
a unique elapsed-time or cross-goal achievement report. Release and recovery
activation restrictions remain unchanged.

## Settings workspace redesign

Native visual/accessibility and full consolidated regression remain open.
Theme and locale follow the existing app/platform configuration; no new
selection preference is implemented. Repository error localization remains
outside this increment. Release and recovery activation
restrictions remain unchanged.

## Recovery workspace refinement

All independent release/crypto/capacity/Android physical-device gates and
production recovery restrictions remain open. Native visual review and
consolidated regression remain separate acceptance evidence.

## Integrated UI regression localization correction

The stale English calendar finder in the Persian reminder regression is resolved by the developer-host rerun. Native visual acceptance and all existing recovery, security and Android release restrictions remain open.

## Phase 7.11 consolidated disposition (2026-12-13)

The earlier pending integrated unit/widget regression entries are resolved
for the tested scope (498 passes; recovery-native excluded). The current
visual quality was accepted by the user; further visual refinement is
deferred. Exhaustive native accessibility, physical-device and release
qualification are not implied. Preserve the 7.8-E gates: physical API
coverage and performance, longer reminder operation and approximate
delivery, cloud/provider and OEM transfer, reliable dependency reproduction,
independent security and production framing/compatibility/capacity approval,
managed signing and production activation. No changes to these policies.
Basic history/report aggregation, Gregorian date entry, system-controlled
theme/locale and remaining localization limitations retain their earlier
scope. Publication remains pending.


## Phase 7.13-A candidate

Stale full-draft write protection and task/subtask completion interfaces are
proposed corrections, pending developer-host verification. Exact-value ABA and
generic single-record/organisation repository update protection remain outside
this snapshot-based candidate. Complete/reopen changes status only; special
active-timer, parent/child, archival, deletion and recurring-work policies require
explicit decisions. Retain all 7.8-E and 7.11 gates. No production recovery activation.


## Phase 7.13-A R1 review supplement

The stale full-draft and missing explicit task/subtask completion UI corrections have passed the scoped host regression and archive review. This supersedes their candidate-only validation status above. The ABA, generic/organization update, timer/parent/recurrence policy and release limitations remain open. Production recovery stays gated.


## Phase 7.13-B candidate

Checked organization routes address material stale edit and confirmation conflicts; validation pending. Generic writes, identical-value ABA, parent/child and timer completion rules, archive/deletion policies and native qualification remain open. No prior blocker is closed by candidate creation.

## Phase 7.13-B R1 review supplement

Material stale organization edits and deletion confirmations are guarded in production routes; the R1 disposal regression correction passed the scoped and full host suite. This supersedes their candidate-only validation status above. Identical-value ABA, generic mutations, unresolved active-timer, parent/child, archive/delete and recurrence policies remain open. No native qualification or production recovery approval. [Evidence](milestones/7.13-B.md).


### 7.14-A candidate boundaries

Independent task/subtask deadlines need schema/recovery/migration/UI work in
7.14-B. Explicit missed skip must preserve elapsed placement and reject linked
history; existing placement skip restrictions remain unchanged in 7.14-A.
Identical-value lifecycle ABA and generic command concurrency remain open.
The dashboard only labels missed records in its existing preview window, not
all historical missed work. No new native reminder, Android or recovery approval.

### 7.14-A R2 review

The initial progress-reporting script failure was corrected outside the repository. The reminder regression failure was closed by retaining the required historical slot and independently testing unprotected retirement; no production change in R2. Deadline schema/recovery/UI, explicit missed-skip/restoration, integrated lifecycle acceptance, identical-value ABA, generic mutation authority, and earlier 7.13 lifecycle policies remain open. The mounted missed labels refresh every 30 seconds; Dashboard is not an exhaustive historical missed-work view. Native reminder/Android qualification and production recovery approval remain open. See [7.14-A](milestones/7.14-A.md).


## Phase 7.14-B1 — explicit missed suppression and stored restoration

Historical suppression is deliberately limited to base placements with no linked
activity. If an earlier skip discarded move intent or the current offline zone
release cannot prove the original placement, restoration is rejected rather than
rebasing history. Deadline persistence, migration and recovery are open in
7.14-B2; generic ABA, native and other prior gates unchanged.


## Phase 7.14-B1 — reviewed local engineering acceptance (2026-12-15)

The scoped missed base-slot skip and stored restoration gap is conditionally
accepted; earlier references to its pending implementation are superseded for
that scope. Moved missed occurrences and activity-linked occurrences remain
ineligible, and unverifiable historical restoration fails explicitly. Deadline
persistence/UI/migration/recovery, integrated scheduling acceptance, generic
mutation concurrency/ABA and prior lifecycle policies remain open. Native
Android and production recovery remain gated. See [7.14-B1](milestones/7.14-B1.md).

## 7.14-B2 candidate limits
The deadline candidate uses exact snapshot comparison, not a monotonic revision
or ABA detection. Deadline editing requires a saved target and explicit Save;
no deadline-triggered notifications, auto-completion, or global deadline report.
Timed deadlines retain fixed UTC resolution; they do not follow the device zone.
Old readers reject v2 payloads; the new reader must prove exact v1 compatibility.
Schema v9 generation, migration and full recovery checks are pending. Native
Android and production recovery qualification remain open.

## Phase 7.14-B2 R3 — reviewed local engineering acceptance (2026-12-15)

The scoped deadline migration, persistence, saved-target UI and archive
compatibility gap is conditionally accepted. Native qualification remains open;
fixed-zone and saved-target limits, no deadline reminders/global report,
periodic overdue presentation, generic ABA and full-profile deadline query
capacity remain as described above. Old readers reject new v2 payloads; do not
downgrade a migrated v9 database. Integrated 7.14 acceptance remains open.
The previous pending validation wording is historical.
[Evidence](milestones/7.14-B2.md).

## Phase 7.14 — integrated scheduling acceptance (2026-12-15)

The pending host integrated scheduling acceptance is superseded by scoped
CONDITIONAL PASS. No new blocking defect in the tested scenarios. This does
not resolve generic concurrency/identical-value ABA, parent/task/child
lifecycle policy, restricted historical skip/restore, fixed-zone saved-target
deadlines, periodic temporal labels or full-profile query capacity. Existing
three Drift debug warnings from isolated recovery fixtures are retained as
reported test evidence, not proof of production corruption. Native Android,
production recovery security/format/capacity approval and other release gates
remain open. [Evidence](milestones/7.14-IA.md).

## Phase 7.15-A1 candidate limits

Ordinary paused-session resume rejects a start before the greatest original
end; candidate host validation is pending. Legacy overlap and all originals
are preserved. Recheck does not persist an anomaly or resolve uncertain time.
A fresh process cannot infer unobserved wall-clock changes, and a clock change
between Cubit sampling and the repository boundary is not fully covered.
An already overlapping legacy open segment is not repaired by A1. Generic
concurrency/ABA, Android native qualification, production recovery approval and
all prior gates remain open. No schema migration or reporting change in A1.

## Phase 7.15-A1 R4 — reviewed limits

The scoped original resume chronology and clock-review candidate is conditionally
accepted; the earlier pending wording is historical. R3's widget timeout did
not recur in the R4 timer or full suite, but its exact suspended await remains
unproven. Durable anomaly evidence, explicit uncertain-interval resolution,
restart provenance, sampling-to-write race, legacy overlapping open segments,
reporting semantics, generic concurrency/ABA and prior lifecycle policies remain
open. Android and production recovery qualification are unchanged.
[Evidence](milestones/7.15-A1.md).

## Phase 7.15-A2 — candidate limits

The proposed durable review survives process replacement after evidence commit;
a sudden kill before the observation is committed cannot guarantee that evidence.
UTC reconstruction before the first process anchor and while the process is
absent cannot independently verify elapsed work. Unobserved changes are not
invented or repaired. Native Android lifecycle, process and production archive
qualification remain open. No unique-coverage or civil-period reporting change;
7.15-B remains pending. Earlier generic concurrency/ABA and lifecycle issues
remain open. Host generation/validation and independent review are pending.


## Phase 7.15-A2 R3 — reviewed limits

The scoped durable-clock candidate passed developer-host engineering checks.
A recovered wall interval remains reconstructed, and observations not committed
before abrupt termination cannot be guaranteed durable. Do not infer detection
of clock changes while the process is absent or before an anchor exists.
The R2 authenticated recovery test timed out at its existing 30-second limit;
R3 passed the unchanged test in a serial full run. Contention is plausible,
not established; retain the failed execution as evidence. Serial validation
is not a capacity measurement. Legacy overlaps are not silently repaired.
B reporting, generic concurrency/ABA, prior lifecycle issues, Android and
production recovery gates remain open. No downgrade of v10 or v3 support in
old readers. [Evidence](milestones/7.15-A2.md).


## Phase 7.15-B — historical accounting candidate (2026-12-16)

B candidate replaces effective-start filtering in History and Reports with
intersection accounting, and adds exact unique/duplicated coverage. Pending
host validation, including widget lifecycle and regression review. Date range
entry remains Gregorian with equivalent Jalali display, not a separate Jalali
picker. Actual native timezone-change behavior and representative workload
performance are not established by synthetic short/long interval vectors.
Previous A2 recovery limitations, generic concurrency/ABA, prior lifecycle
limits and native/production gates remain open.


## Phase 7.15-B — reviewed local engineering acceptance (2026-12-16)

The B reporting scope has passed developer-host engineering validation; older
start-date-only reporting and arithmetic-only report limitations are
superseded for this scope. Actual native timezone/DST transitions, native
Android, production recovery and representative workload performance remain
unqualified. Gregorian date entry with equivalent Jalali display remains the
current boundary. Display truncation can make independently formatted totals
differ by one second from the displayed arithmetic identity; exact BigInt
values satisfy the identity. Prior concurrency/ABA and lifecycle limitations
remain. [Milestone](milestones/7.15-B.md).


## Phase 7.15-IA — integrated engineering acceptance (2026-12-16)

Phase 7.15 engineering acceptance does not close native Android, actual device
timezone/DST transitions, production backup/recovery, native process or large
profile performance gates. Unobserved clock time and pre-commit observations
remain uncertain. A dedicated combined timer/recovery/report end-to-end test
was not executed; individual final-suite evidence is retained. Gregorian
custom date entry/Jalali display, independent second truncation, prior
lifecycle/concurrency/ABA limits remain. Wireless development Gradle changes
are outside publication and unqualified. [Evidence](milestones/7.15-IA.md).


## Phase 7.16-A — candidate limits

Cumulative quantity history was missing a user-facing correction surface, and
localized numeric input was rejected. This candidate addresses those gaps with
retained-revision correction and route-guard tests. History reads are lazy but
unpaginated; representative large-profile performance remains open. Known
validation messages and the occurrence activity/goal copy are localized; unknown
sanitized repository errors may remain English. Locale/calendar preferences and
broader localization are separate remaining work. No new native or production
recovery qualification. [Evidence](milestones/7.16-A.md).


## Phase 7.16-A R1 — reviewed local engineering acceptance (2026-12-16)

The initial A widget failures are superseded by R1 passing both affected
scenarios. Keep machine-readable range semantics canonical while localizing
visible amounts. Lazy cumulative quantity history remains unpaginated;
large-profile performance is unqualified. Unknown repository errors may
remain English. Full application localization, preference selection, native
accessibility and Android/production recovery qualification remain open.
Existing generic concurrency/ABA and lifecycle issues are not closed by this
assignment. Drift multiple-database warnings remain in the test logs; the
warnings alone do not prove a shared executor or data corruption.
[Milestone](milestones/7.16-A.md).


## Phase 7.16-B — regional presentation preferences (2026-12-16)

Candidate retains system locale before a profile is selected and system theme.
Profile regional preferences are device-local presentation values, not portable
archive business records. In-flight platform preference writes cannot be
cancelled; they are confined to the original namespace and subsequent reads are
serialized within the workspace generation. Storage failure is visible. An
unrepresentable civil selection retains its ordinal with Gregorian fallback.
History/Reports custom range entry still uses the Gregorian picker. Other
editors retain their existing calendar-entry semantics. Unknown repository copy,
full Persian translation, native preference/plugin behavior, accessibility,
recovery and performance gates remain open. [Milestone](milestones/7.16-B.md).


## Phase 7.16-B R2 — reviewed local engineering acceptance (2026-12-16)

Initial analyzer findings and R1 routed chip hit-test failure are superseded
by R2 passing the same functional scenario. Deferred focus/scroll work was a
suspected cause, not independently established. Native preference persistence,
complete Persian translation, custom Jalali range entry, native accessibility
and production recovery/performance qualification remain open. Prior lifecycle
and ABA limits remain. Full logs retain six Drift multiple-database warnings;
these alone do not establish shared executor use or corruption. The focused
run uses synthetic storage, not native secure-storage durability evidence.
[Milestone](milestones/7.16-B.md).


## Phase 7.16-IA — integrated engineering acceptance (2026-12-16)

Scoped goal and regional preference engineering acceptance does not qualify full translation, custom Jalali range entry, native preference persistence/accessibility or quantity-history pagination. Six Drift multiple-database warnings remain in the latest full log; investigate fixture/executor ownership without suppressing warnings or inferring corruption. Prior lifecycle/ABA, Android, production recovery and representative capacity gates remain. [Evidence](milestones/7.16-IA.md).


## Phase 7.17-A — candidate (2026-12-16)

Six warnings from prior B/R2 full log trace to three independent source/destination recovery pairs and three temporary migration opens alongside the suite memory database. No shared executor was found at these sites; warnings remain enabled. The scoped history and queued-owner fixes are unvalidated candidates. Global history/report memory and latency, occurrence-level query scope, quantity pagination, generic ABA, native and production qualification remain open. [Evidence](milestones/7.17-A.md).


## Phase 7.17-A — reviewed local engineering acceptance (2026-12-16)

**CONDITIONAL PASS** on reviewed developer-host execution: 44 focused and 547 full serial unit/widget passes (focused included; `recovery-native` excluded), zero analyzer issues, and no-write format of both Dart files. The full command took 187.97 seconds. This supersedes candidate status, not historical evidence. No independent Flutter rerun. Six Drift warnings remain in the full log; separate test databases were identified, not shared-executor corruption. Global History/Reports and quantity history remain unpaginated; generic profile ABA and lifecycle limits, full localization, native Android/accessibility and production recovery/capacity remain open. Schema v10 and archive v3 unchanged. The 5,000-segment synthetic measurement is not a production benchmark. [Evidence](milestones/7.17-A.md).


## Phase 7.17-B — bounded cumulative quantity audit (candidate)

The candidate bounds transferred and rendered cumulative audit rows, not SQLite sort work. Global History, Reports and occurrence audit loading remain unbounded or separately limited. Generic ABA, complete localization, native qualification and representative device capacity remain open. No Drift warning suppression.


## Phase 7.17-B — reviewed local engineering acceptance (2026-12-16)

**CONDITIONAL PASS** on reviewed developer-host execution: 46 focused and 549 full serial unit/widget passes (focused included; `recovery-native` excluded), zero analyzer issues, and no-write format of four Dart files. The full command took 185.48 seconds. This supersedes candidate status, not historical evidence. No independent Flutter rerun. The earlier unpaginated cumulative quantity history limitation is addressed for the displayed audit only; existing full-history readers are retained. The reduced 10,000-row SQLite smoke test measures transfer bounds, not native latency or sorting cost. Pages are live reads, not a frozen multi-page snapshot; arbitrary intervening insertions may shift later page membership. Global History/Reports and occurrence quantity history remain unbounded. Generic profile ABA, complete localization, native accessibility, Android, and production recovery/capacity remain open. Six existing Drift warnings remain unsuppressed in the full log. Schema v10 and logical archive v3 unchanged. [Evidence](milestones/7.17-B.md).


## Phase 7.18 — integrated functional acceptance candidate (2026-12-16)

The new combined test is pending. Carry forward complete Persian localization and custom Jalali range entry; native locale persistence/accessibility; Android actual delivery, reboot, force-stop and permission behavior; earlier lifecycle/ABA limitations; global History/Reports and occurrence-history capacity; representative device profiling; production archive/security, provider and physical-device approval. The six previously traced Drift warnings remain unsuppressed. No release gate is closed by test preparation. [Evidence](milestones/7.18.md).


## Phase 7.18 — reviewed integrated engineering acceptance (2026-12-16)

**CONDITIONAL PASS** for the scoped integrated developer-host engineering acceptance. The named integrated test passed, and the fresh full serial unit/widget suite passed all 550 tests (one focused case included; `recovery-native` excluded). One Dart test file formatted; no-write format reported zero changes; `flutter analyze --no-pub` found zero issues. Full command elapsed 185.64 seconds. No independent SDK rerun is claimed. Production code, schema v10, logical archive v3 and approved product policies remain unchanged. Global History/Reports and occurrence quantity audit capacity, generic profile/route ABA and prior lifecycle limits, full Persian localization, custom Jalali range entry, native preferences/accessibility, Android physical-device qualification, production recovery/security/provider/format/capacity and web feasibility remain open. Six existing Drift multiple-database warnings remain unsuppressed; prior separate-fixture diagnoses are retained. No release approval or future-capability authorization is inferred. [Evidence](milestones/7.18.md).


## Phase 8.0-A — Android smoke findings (2026-12-17)

**Confirmed on the physical Android 13 phone:** New schedule → Add reminder → At a local time → Choose time → Switch to text input mode produced a Flutter error surface. The reported height limits were min 216.0 and max 204.1. Back dismissed the failed picker and the dial accepted a time. Text entry requires a focused layout follow-up and native retest. The [milestone](milestones/8.0-A.md) records the current smoke, the remaining notification/lifecycle/accessibility/performance matrix and the production recovery gate.


## Phase 8.0-A R1 — reminder qualification boundaries

The reminder time-entry failure was reproduced at the phone's reduced text scale as well as with a short keyboard viewport. The local candidate addresses both constraints and passed typed reminder time entry on the physical phone. Android reported notification permission denied after the observed reboot. Explicit regrant recovered both pending reminders. The cause and reboot behavior with a retained grant remain open. See [R1 physical results and remaining checks](milestones/8.0-A-R1.md) for native status, including delivery and recovery scope. Release signing, broader Android coverage, accessibility, performance and production recovery remain gated or open.


## Phase 8.0-A — Android qualification continuation

The earlier post-reboot denial cause remains undetermined. Active-user notification permission survived the repeat physical reboot and startup reinstalled the future alarm. The physical OS applied a separate delay policy, then posted the approximate reminder after a screen wake. Avoidable clipping of Calendar and Organize at large text size was corrected in the local candidate. Extremely narrow viewports can still truncate the visible label when aggregate space is insufficient. Some scheduling and occurrence controls still display English when Persian is selected. Physical light-idle delivery passed in the observed interval. A 30-minute continuous physical idle trial, full physical TalkBack coverage, representative hardware performance, production Android signing, and production recovery remain open. [Direct results and limitations](milestones/8.0-A-qualification.md)

## Phase 8.0-B scheduling candidate

Local Flutter analysis and focused widget and SQLite coverage are complete. Jalali schedule entry uses typed civil dates. Physical-device checks for Persian keyboard input, RTL ordering, constrained layouts and large text remain open, along with full application localization, Android release, signing and production recovery. See the [milestone](milestones/8.0-B.md).

## Phase 8.0-C task and organization limits

Task/subtask cancellation, archive and historical reassociation still need approved policies. Generic snapshot ABA, native Android and accessibility qualification, production signing and production recovery remain open. See the [milestone](milestones/8.0-C.md).

## Phase 8.0-D time and reporting limits

Custom Jalali range entry and explicit civil-month presets passed focused host tests. Physical Android keyboard, timer recovery, accessibility and offline checks remain pending. Historical organization grouping and reassociation require an attribution decision. Global History and Reports still read the existing unpaginated observation. Carry forward cancellation/archive policy, native release, signing and production recovery gates. [Milestone](milestones/8.0-D.md).


## Phase 8.1 candidate boundaries

The lifecycle review implements task archive and task/subtask cancellation.
Physical Android did not accept the isolated APK installation and the
connection subsequently went offline. Runtime qualifications remain open.
Historical organization reporting covers time records. Earlier and backdated
manual records have unknown original attribution. Estimate comparisons use
the current exact-target lifetime estimate. Global history/report capacity,
full application translation and native accessibility, production Android
signing and production recovery approval remain open.
[Phase 8.1 evidence](milestones/8.1.md).

## Phase 8.1-A Android installation and release gates

The previous phone installer returned `INSTALL_FAILED_USER_RESTRICTED: Install canceled by user`.
The exact device-side decision is unresolved until a connected retry can
inspect the install prompt and policy state. Phase 8.1-A has emulator smoke and
host functional evidence. Physical migration, Persian IME, TalkBack, native
reminder delivery and representative performance remain unverified. Production
Android signing and recovery approval remain open. The cross-target lifecycle
review defect is fixed in the [local stabilization candidate](milestones/8.1-A.md).

## Phase 8.2 remaining release and capacity work

Paged History bounds the number of segments per read. A single record can
still carry arbitrarily many retained audit revisions. Reports reduces
transferred audit rows and scopes selected periods, while all-dates
coverage still requires matching effective intervals in Dart. Saved occurrence
discovery reads distinct associated IDs, and occurrence quantity audits still
need their own capacity review. Full English/Persian coverage, physical Persian
keyboard and TalkBack, device performance, production signing and recovery
approval remain open. The previous isolated Android install returned
\`INSTALL_FAILED_USER_RESTRICTED\`. ADB saw no physical transport during 8.2.

## Phase 8.3 remaining first-release work

The Phase 8.2 all-dates interval-transfer issue is addressed by complete SQLite
aggregation. Result transfer now scales with exact association and organization
cardinality and the number of overflow-safe aggregate blocks. Large sorts and
repeated daily joins still require database work. History's per-record revision
trail and the association-choice list retain their prior capacity limits.

Current planned-effort comparisons support explicit dates and exact occurrences.
Combined rollups, multi-day budget allocation rules and historical as-of queries
need product decisions. Full bilingual and native accessibility coverage across
scheduling, reminder permissions, timer recovery, goals and portable recovery
still needs end-to-end review. Generic profile/route ABA limitations from
earlier phases remain open. Physical Android, representative device capacity,
production signing and production recovery remain separate gates.

## Phase 8.4 stabilization limits

The archive-plan discovery issue is closed for the exercised saved subtask
route. The v13 collision guard and earlier-step rollback passed on host. The
Windows application case verified v6 export, replacement and close/reopen
with lifetime revisions and a dated allocation. A stale desktop Settings
locator and a teardown assertion that masked early failures were fixed in the
native test fixture.

Physical Android remained unavailable. Real Persian IME, TalkBack, delivered
reminders, native timer recovery, offline restart, migration and archive
exchange on that device remain open. Other cross-route ownership issues and
application-wide translation coverage need scoped evidence. Production Android
signing and production recovery approval are outstanding.

## Phase 9.0 release gates

The isolated phone passed v11/v12 to v13, portable v6 exchange, timer
process recovery, closed-process reminder delivery, permission
changes, subtask reminder retirement and Persian keyboard navigation.
Clean install, other Android upgrade cases, reboot recovery, offline cold
start, device-clock anomalies and TalkBack remain open. Production signing,
system-transfer exclusion, recovery approval, dependency and notice review,
signed split verification and representative device performance remain due.
See [Phase 9.0](milestones/9.0.md).

## Phase 9.2 continuation and qualification

Compact saved-item planning and lifecycle action hierarchy, correction-form review, and broader bilingual and accessibility coverage remain pending. Signed distribution, physical Android release qualification and production recovery approval remain open. [Phase 9.2 scope](milestones/9.2.md)

## Phase 9.3 qualification

The compact saved-work and time correction workflows have local host evidence. Native bilingual keyboard, TalkBack and other screen-reader checks, signed distribution and production recovery approval remain open. [Validation scope](milestones/9.3.md)

The opt-in reminder screenshot fixture with an evidence font assumes that MyApp builds MaterialApp directly. It currently builds RegionalLocaleBuilder, so the font override fails before rendering. Reminder widget behavior passes with ordinary settings.

## Phase 9.4 open native and release gates

Approximate alarm dispatch had OS accounting evidence after wireless ADB reconnected. The approximate notification post was outside live observation. TalkBack, phone-wide reboot, offline network changes, clock anomalies and 16 KiB runtime remain unqualified. The Windows quantity-goal and onboarding fixtures need a native follow-up. Signed stores, production certificate continuity, dependency review and production recovery approval remain open. [Phase 9.4 evidence](milestones/9.4.md)
