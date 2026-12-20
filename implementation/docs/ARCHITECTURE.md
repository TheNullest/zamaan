# Architecture

## Phase 7.8 portable recovery

[AD-27](adr/027-portable-recovery.md) defines a versioned logical
archive, authenticated offline validation and replacement in the existing
SQLite store. A composition-owned lifecycle revokes pre-restore work even
when restored IDs and revisions match. Full validation precedes outgoing
reminder cleanup. SQLite commit determines data success and reconciliation
reports its outcome independently. The portable and device boundaries follow
AD-23, AD-24 and AD-26.

The 7.8-B candidate uses a closed v8 field allowlist, one indexed SQLite
snapshot and an authenticated evaluation envelope. The recovery worker owns
encoding, cryptography and disposable in-memory SQLite staging. Native file
adapters own encrypted document I/O and byte-for-byte readback. The engine is
available to composition after a healthy storage open, including before local
onboarding. The evaluation format remains internal pending platform acceptance.

The native opener holds an installation file lock before opening SQLite and
through any driver reopen. Ordinary stores use workspace-scoped admission.
Navigation and deferred factories retain their originating registry, and
revocation ends its query subscriptions. Composition gates routing through
reminder cleanup, replacement, rollback and identity rehydration. After a lost
commit response, it reopens the same database under the same lock and verifies
the durable dataset against the retained evidence. [7.8-B evidence](development/milestones/7.8-B.md)

Phase 7.8-C exposes recovery from Settings and from onboarding through an
outer, startup-owned navigator. GoRouter keeps its profile redirects and each
successor workspace gets a newly hydrated route graph. The recovery route
retains the installation engine, scoped file factories and its transient
Cubit across disposal of the outgoing graph. Back navigation checks operation
ownership synchronously. An uncertain result holds the scene until the storage
resolver verifies the installation. Recovery resolves lost acknowledgements
without replaying replacement.

Password fields clear before file selection and remain outside route and Cubit
state. The candidate confirms an exact engine review after any separate
destination safety export. The engine binds the safety snapshot to the
review that requested it. If renewed review finds different portable rows
or selection, the scene identifies the verified copy as older and requires
another backup or a deliberate waiver. Timer actions invoke the current
profile's ordinary Cubit, and reminder retry reconciles committed intent
independently.

The evaluation build requires an explicit compile-time sandbox slot and
supported, exclusively owned native storage. Android additionally uses a
different application ID and its own notification authority. Windows uses a
separate SQLite directory and built-in Common Item Dialogs with verified,
create-only publication. Evaluation preferences are process-local. Ordinary
builds show a release-gate explanation, and web shows a runtime limitation.
[7.8-C evidence](development/milestones/7.8-C.md)

Phase 7.8-D aligns the Android runner with Flutter 3.50's minimum Android
toolchain and Java/Kotlin 17 bytecode. Android evaluation still requires both
the distinct package ID and the compile-time slot. The Windows profile probe
uses the native recovery boundaries and a disposable installation to measure
the existing workflow with linked time history. [7.8-D evidence](development/milestones/7.8-D.md)

## Phase 7.7 reminder management

Schedule forms keep reminder drafts alongside the rule. An explicit reminder
change runs a compare-and-swap inside the existing schedule transaction. The
schedule repository completes temporal preflight before writing and validates
replacement defaults against the final segments and inherited moves before
commit. The occurrence editor uses the saved occurrence token and scheduling's
read-only guard. Its preview applies the shared reminder definition to the
committed effective placement, then formats the result in the selected display
calendar. A move changes the placement used by the preview while preserving the
stable occurrence's override.

The calendar reads reminder markers for IDs in its accepted query window. The
marker stream has no materialization side effects. The application-owned
`ReminderCubit` coordinates ordinary device operations. Recovery drains it
before canceling outgoing effects under exclusive maintenance. Editors
surface localized capability and profile-wide reconciliation results. Platform
settings open only through explicit user actions. If ordinary permission is
revoked during a pass, the worker clears accepted totals and reports cleanup
failures as retryable work. [AD-26](adr/026-reminder-reconciliation.md)

## Phase 7.7-A reminder engine

The reminder feature writes portable schedule defaults and exact occurrence overrides through `ReminderRepository`. Schema v8 adds these two owned tables and a separate device journal. The materialization path reuses scheduling for recurrence, timezone refresh and effective placement. The reminder planner consumes those committed facts and the shared wall-minute resolver. The application-owned `ReminderCubit` serializes platform effects, revalidates the selected profile and occurrence snapshot, and compensates stale requests. Inputs and committed placements independently signal reconciliation; only input changes and lifecycle refresh request new materialization. [AD-26](adr/026-reminder-reconciliation.md)

Reminder mutations validate persisted schedule shape and exact occurrence authority. The reconciliation repository tracks failed authoritative window refreshes for the current profile so projection-only commits cannot revive a failed sample. The journal stores uncertainty before installation or cancellation. The worker preserves verified existing requests during global planning overflow while canceling those whose authority has changed. [Acceptance review](development/milestones/7.7-A.md#consolidated-acceptance-review)

Primary persistence is Drift/SQLite ([AD-10](adr/010-drift-primary-persistence.md)).
Product authority is [REQUIREMENTS](REQUIREMENTS.md); delivery status is [ROADMAP](ROADMAP.md).
Approved long-term capability scope is in [PRODUCT_VISION](PRODUCT_VISION.md).

## Running application
The composition root in [init_dependencies.dart](../lib/core/di/init_dependencies.dart)
opens and validates the database, loads local identity, then registers repositories
and navigation. Startup exposes loading/retry states and never resets an unreadable
database. GetIt owns disposal; tests dispose the graph after unmounting the UI.

Native data lives in application support storage under `persistence/zamaan.sqlite`,
separate from legacy Documents Hive files. Native SQLite runs in a background
isolate with foreign keys, WAL, FULL synchronization and a bounded busy timeout.
The web adapter is separate and refuses volatile or unsafe storage fallbacks.
Its WASM/worker assets and browser runtime still need deployment validation.

## Boundaries and ownership
Domain code and its transitive local dependencies are pure Dart, checked by an
architecture test. Generated Drift rows, SQL and platform APIs stay in data/core
infrastructure. View construction resolves dependencies; Cubits receive contracts.
Local identity is not authentication. One component owns its persisted selection,
cache and post-commit change stream.

Tasks alone own optional project/category references. Tags are reusable labels
linked through task_tags. Subtasks inherit context through their parent.
Foreign keys include owner identity; destructive cascades are not enabled.
The task editor applies a task draft and child changes in one transaction.
Task, timer and agenda query streams observe committed persistence.

OrganizationCubit observes owner-scoped project/category/tag repository streams
and owns their create/edit/delete workflows. Management forms own text drafts;
task assignment drafts remain in TaskFormCubit and persist through the existing
atomic task editor. Renamed options retain their IDs; missing unsaved selections
remain visible until explicitly cleared. Deletion requires confirmation and is
rejected while assigned, with foreign keys as the final consistency guard.

The composition-owned display preference notifier uses the existing local
platform string store, with a key per profile. Its inherited scope provides
Simple/Advanced presentation disclosure without changing navigation state,
repositories, rules or drafts. Layout responds independently to width and text
scale; theme responds independently to system brightness. See
[AD-25](adr/025-adaptive-presentation.md) for shared dark tokens, light theme
compatibility and adaptive component conventions.

## Goals, schedules and time

For scheduling decisions, original-slot identity, revision cuts and migration
compatibility see [AD-24](adr/024-scheduling-temporal-model.md). Phase 7.4-B
provides the domain and SQLite foundation; 7.4-C adds definition editors.
Phase 7.5-A adds nominal recurrence calculation. Phase 7.5-B separately
resolves those slots into temporal placements. Phase 7.5-C composes both
services in an explicit repository materialization command.

- TaskGoal uses typed duration/quantity targets, explicit cumulative/occurrence
  scope, one goal per kind/target, quantity-unit identities and immutable revisions.
- Quantity entries and corrections retain their original revision and scope.
  Duration progress derives from effective recorded time rather than a second counter.
- TaskGoalsCubit owns cumulative goal creation and quantity-entry workflows for
  saved tasks/subtasks. Repository streams supply goals and committed progress;
  the screen keeps only input drafts. Decimal quantities are parsed into exact
  minor units. Timer progress excludes an open segment until it is saved.
- Named measurement units can be created with explicit decimal precision. This
  screen does not edit goal revisions, change units or choose occurrence policies.
- The existing composition root injects the schedule repository. Immutable rule
  revisions hold civil anchors, wall timing, recurrence grammar and termination.
  Effective segments retain half-open original-coordinate boundaries and lineage
  independently of the current revision pointer.
- Occurrence ID and original slot are independent of effective placement.
  Floating dates have no UTC instant. A versioned skip or move applies to the
  original slot without changing completion, time or goal state.
- The Drift adapter atomically applies scoped changes and only emits committed
  query results. Completed slots, linked activity, retained elapsed placements
  and durable exceptions are preserved; unprovable remapping fails.
- The [schedule edit workflow](../lib/features/task_center/domain/usecases/schedule/schedule_edits.dart)
  supplies observed occurrence tokens, single-slot edits, suffix termination
  previews and confirmed whole-series edits. The Drift adapter resolves pending
  replacements before its transaction and revalidates owner, revision, timing,
  exceptions and activity before publishing. The same original-slot identity
  survives restoration or eligible reprojection.
- Whole-series edits freeze the old original-coordinate prefixes and their
  named follow-device context in the segment timeline. Historical expansion
  uses the retained rule and anchored limits; the replacement uses its own
  future fence. A caller-supplied zone for uncached history is not a recorded
  historical device setting and cannot replace stored placements. A timed
  transaction checks bounded old and replacement nominal starts against a
  fresh decision sample before writing, independently of cached projections.
  Floating edits revalidate their explicit civil day. Preview and confirmation
  share the split planner and recheck affected-state tokens before publication.
- The edit adapter evaluates the original-key fence independently of the stored
  placement. At a successful series decision it records known elapsed moves
  with the existing occurrence retention bit, including moves whose base is
  already frozen. Materialization and both exception writers respect that bit.
  Restore tokens order commands; revision timestamps are not exception timestamps.
  The clock alone cannot undo retention or establish unrecorded history. See
  [AD-24](adr/024-scheduling-temporal-model.md) for positive evidence and limits.
- SQLite v4 copies v2/v3 keys, UTC values and links unchanged and does not
  construct inferred legacy segments. Such series remain readable but blocked
  for expansion and schedule edits until explicitly reconciled.
- Saved task and subtask forms observe exact-target schedule streams. One
  schedule editor owns raw text/selection drafts across disclosure changes;
  its route-owned Cubit commits validated definition commands with the observed
  revision and surfaces rejections without clearing input or projecting occurrences.
- The [recurrence engine](../lib/features/task_center/domain/services/recurrence_engine.dart)
  calculates original slots in bounded civil windows using pure Gregorian/Jalali
  arithmetic. Cursors continue the anchored sequence and valid-slot count.
  The engine does not read a clock, select effective revisions, resolve zones,
  apply exceptions or write projections.
- The [temporal resolver](../lib/features/task_center/domain/services/schedule_temporal_resolver.dart)
  projects a nominal slot using injected offline offset rules and a captured
  device-zone name. Only the data adapter imports the IANA database package;
  the pure domain owns gap/overlap policy and range ordering. The resolver
  returns a placement, never a new nominal key or persisted occurrence ID.
  The Drift materializer selects effective segments, applies durable overrides,
  and plans outside SQLite. It rechecks owner, observed revision, exceptions and
  protected rows before publishing all bounded pages in one transaction. The
  existing unique original-slot and nominal-key constraints protect stable IDs.
- Follow-device materialization snapshots the OS's named zone through an
  injected adapter. Re-requesting a window checks the name again and refreshes
  eligible future placements, including moved destinations, without modifying
  protected or started occurrences. There is no background refresh or agenda UI
  in this increment. Android supplies its OS name; Windows maps its active key
  with system ICU/CLDR. Unsupported platforms and unknown names fail explicitly
  when discovery is needed, without affecting fixed or floating schedules.
- Timer transitions and explicit switching are transactional. One running session
  and one open segment per profile are database-enforced. Switching explicitly
  pauses the previous session. Restart recovery reads persisted state.
- Phase 7.3 uses one composition-owned lazy TimerCubit across task, subtask and
  history views. It serializes commands independently of stream errors, reads the
  persisted outcome before unlocking the next command, and drains in-flight
  writes before SQLite disposal. Paused sessions retain identity and remain
  resumable after navigation/restart; resuming while another timer runs requires
  confirmation and an atomic pause/resume at one shared boundary.
- TimerSnapshot queries expose saved session time and the open segment separately.
  Live display anchors the stored UTC boundary to a process-local monotonic clock;
  paused intervals never accumulate time. Pausing/stopping updates existing
  history and duration-goal streams without a second persisted elapsed counter.
- Manual time entries return overlap information. Corrections preserve original
  segments and add a revision with a reason. No profile-wide overlap policy is
  silently chosen. Clock reversal rejects a stop without destroying the session;
  detected wall/monotonic divergence also blocks timer commands without adjusting
  timestamps. The two-second sampling tolerance is a detection guard, not a
  historical repair policy. After process restart UTC boundaries are the available
  recovery evidence; clock changes while the process was stopped cannot be inferred.
  Advanced clock-anomaly recovery remains unresolved.
- TimeHistoryCubit observes owner-scoped history, including original segments and
  ordered corrections. Global history includes standalone manual entries; task
  and subtask history remain separate. Only stopped sessions can be corrected.
  The editor submits its observed revision to reject stale corrections and keeps
  failed drafts. Successful overlapping writes remain allowed and show a warning.
- Manual inputs use a clearly labelled Gregorian picker in the device timezone,
  locale-aware date/time display, explicit offsets/UTC previews and duration input.
  Nonexistent local times are rejected. Named-zone/Jalali entry and bilingual UI
  remain separate work; saved UTC history is independent of later display changes.

Stored execution timestamps use UTC epoch milliseconds; civil dates and wall-clock
times are not interchangeable with them. No remote DTOs, authentication, outbox,
sync processor or collaboration permissions have been introduced.

## Schema and verification
The v3 migration allows an unassigned session only when it is stopped, manual and
has no occurrence. Timer associations and single-active-timer indexes remain.
Frozen version-1/version-2 fixtures validate direct upgrades to v3. The v2 upgrade
transactionally rebuilds time_sessions with references checked before commit;
foreign-key enforcement is suspended only during startup migration and restored
on success or failure. Unknown upgrades/downgrades remain rejected.
Schema v5 adds only a durable restoration token to existing occurrences so a
removed exception cannot make an earlier edit token valid again. Existing
override versions and links survive the additive v4 upgrade.
Schema v6 adds historical segment metadata without changing the v5 restore
token or existing occurrence IDs. Uncached past slots retain their applicable
revision without eager backfill.
Tests cover migration success, failure rollback, native reopen, ownership, goals,
timers, reactive updates and task UI workflows. A native Windows integration test
uses a newly created temporary SQLite file, never application or Hive data.

SQLite replacement removed Hive dependencies and obsolete storage implementations.
Useful legacy domain drafts/use cases remain; first-release services use the typed
contracts registered in the composition root. Historical Hive files and verified
backups remain untouched. No importer exists.

## E3-5 compact calendar presentation (R1 published; native/manual pending)

The calendar-only date matrix keeps 48 dp-wide targets by allowing horizontal
scroll when its usable width is below 336 dp; the surrounding navigation and
agenda retain vertical scrolling. A local transparent Material surface makes
occurrence focus/hover/ink feedback visible above the existing decorated panel.
The picker arrow uses a Material icon. These are presentation-only changes to
E3-4 R5; the same navigation, committed query snapshot, guarded sibling routes
and route-owned editor input/proposals remain authoritative. E3-5 R1 places
failed-query recovery before the date matrix rather than in the lazy agenda
header. The original refresh and day-narrowing commands remain authoritative;
no scheduling budget or membership rule changes. R1 source and widget evidence
are accepted and published at [32688d1](https://github.com/TheNullest/zamaan/commit/32688d16b4539e67bdb87e7c9e68abb23d65841f); native/manual verification remains pending.

## Reactive calendar and agenda (7.5-E1/E2)

### E3-4 responsive integration (R5 published)

The calendar uses a wider bounded desktop workspace and evaluates the split
against its padded usable width and text scale. Today is distinct from the
selected civil date; agenda counts are disclosed only for a committed row
snapshot. Both occurrence details and series actions are labeled in both modes;
separate stable action keys, captured snapshots and route guards remain intact.
The series route uses the shared bounded editor width, separate scope, rule and
review panels, and a single adaptive Wrap so resize does not replace route-owned
controllers or command state. The original immutable proposal, revision and
input-authority checks continue to govern preview and confirmation. Responsive
layout does not add a persistence command or change scheduling semantics.
The 1440 dp calendar cap and tile-local 520 dp split are candidate layout
choices, not approved application-wide navigation breakpoints. E3-4 R5 was
accepted on reviewed source and execution evidence and published at [32688d1](https://github.com/TheNullest/zamaan/commit/32688d16b4539e67bdb87e7c9e68abb23d65841f); E3-5 has its own R1 source/widget acceptance. Formal E2 evidence and native checks remain open.

The existing GoRouter calendar branch creates a route-owned [CalendarCubit](../lib/features/task_center/presentation/calendar/calendar_cubit.dart)
through GetIt. Its [navigation model](../lib/features/task_center/presentation/calendar/calendar_navigation.dart)
owns civil selection, window size, organization filters, sort direction and profile-local calendar/view preferences.
The selected ordinal survives a representation switch; timed boundaries use device-local civil midnights, not 24-hour increments.
The routed workspace defaults to a month in Simple mode; Advanced exposes day,
week, month and agenda pages. The low-level E1 span API remains available.
The existing materializer's stricter candidate and row limits still apply.

The [repository](../lib/features/task_center/data/repositories/drift_schedule_repository.dart) watches
owned source revisions, exceptions and target membership independently of projection writes.
A single worker coalesces pending requests, uses the existing materializer per eligible schedule,
and subscribes to committed effective placements only after successful materialization.
The read includes persisted opaque legacy placements without attempting legacy expansion.
Tokens invalidate both late input events and late output/error callbacks on navigation, owner change or disposal.
Sort changes do not issue another query. Representation and mode changes refresh only when effective query inputs change. App resume or explicit refresh recaptures device context;
there is no background projection service. Simple and Advanced use this same route and workflow.

The read-only calendar workspace uses the shared design components, stacks its
panes at narrow widths and separates calendar and agenda at wider widths,
accounting for text scale. Month/week indicators use effective civil placement
bounds; the day view summarizes timed occurrences in four six-hour bands.
Agenda rows use committed task/subtask titles and occurrence metadata, not
regenerated recurrence data. Date-only rows remain floating; timed labels use
device-local coordinates. A failed dense window offers a selected-day recovery
without raising materialization budgets. The global navigation shell is unchanged.

## Occurrence edit workflow (7.5-E3-1)

The presentation-only [ScheduleEditCubit](../lib/features/task_center/presentation/scheduling/schedule_edit_cubit.dart)
coordinates observation, immutable proposals, explicit confirmation and
move/skip/restore through the existing ScheduleEdits service. A route pins its
schedule, owner, target and occurrence identity; an explicit reload obtains
current tokens without silently rebasing a rejected mutation. A proposal captures
the observed revision/exception state and civil day. Only the exact pending
proposal is confirmable. Duplicate submissions and superseded read results are
ignored; disposal suppresses late callbacks without claiming to cancel storage.
Typed rejections retain failed proposal context until explicit recovery. Raw form
input belongs to the future route, not the Cubit; the repository remains the
authority for persistence and temporal/historical protection. No calendar UI,
series editing workflow, skipped-slot discovery, schema or dependency changes
are introduced by E3-1. UI integration must invalidate pending confirmations when
input changes and preserve raw drafts through reload and display-mode changes.

## Single-occurrence interfaces and skipped recovery (7.5-E3-2)

The [OccurrenceEditor](../lib/features/task_center/presentation/scheduling/occurrence_editor.dart)
uses the existing route-owned ScheduleEditCubit and ScheduleEdits workflow.
The destination draft owns raw form values and validates the applicable date,
shape, calendar and timezone inputs before proposing a move. Calendar tiles
open structured occurrence details with captured identity and source metadata;
legacy rows remain read-only. Stale activation, duplicate editor opens and
profile changes invalidate the route's authority. Confirmation is explicit;
repository revision, exception-token and historical checks remain authoritative.
The calendar continues to derive membership from committed placement streams,
not editor return values, preserving the selected day and display preferences.

[SkippedOccurrencesView](../lib/features/task_center/presentation/calendar/views/skipped_occurrences_view.dart)
is a separate recovery route. It captures the current owner, selected civil day
and effective organization filters, then observes active skipped records using
ScheduleRepository.watchSkippedPlacements. The Drift query uses last stored
placement (including timed overlap), joins current structured schedule metadata,
and applies inherited parent-task filters. It excludes retired and opaque legacy
rows and never materializes recurrence. Pages use an exclusive occurrence-ID
cursor, a maximum of 100 displayed records and one look-ahead row. Pages are
reactive, not a frozen chronological snapshot; result size is bounded, not SQL
scan time. Normal agenda membership and counts still exclude skipped records.

Recovery opens the existing editor in restore-only mode. An already restored
or otherwise changed record cannot turn this entry point into ordinary move or
skip controls. Restoration delegates to the existing atomic edit transaction,
which may return a previously moved and skipped record to its applicable base
placement on a different day. No schema, dependency, generated-file or series
editing changes are introduced. Native and broader responsive acceptance remain
separate evidence gates (see [handoff](HANDOFF.md)).

## Whole-series confirmation (7.5-E3-3A published)

E3-3A adds `ScheduleWholePreview` and `ScheduleEdits`
`previewAll` / `applyAllConfirmed`, backed by the existing bounded repository
planner and atomic edit transaction. The token binds replacement intent,
revision, effective segments, stored row state, planned row actions, historical
fences, explicit civil/historical-zone context and live zone. Replanning checks
uncached nominal starts and clock rewind before the existing final transaction
guards. Counts describe stored projection actions, not total recurrence size.
Existing direct whole-series and suffix APIs remain available. No new UI,
schema or dependencies are part of E3-3A. The conservative fence comparison
can require renewed preview even without a nominal start; evaluate in later UI.
See [local evidence](development/milestones/7.5-E3-3A.md) for the reported clean
analysis and 258 passing tests after final correction. The accepted A/B/R1 implementation is published; see the
[R1 publication evidence](development/milestones/7.5-E3-3AB-R1.md).

## Series edit presentation workflow (7.5-E3-3B published)

The route-owned `SeriesEditCubit` pins schedule, owner, target and optional
original cut identity. Load checks the opening revision; explicit reload alone
accepts a newer owned revision. The caller retains raw form input. Suffix and
whole-series proposals retain the exact read-only planner results and civil day;
whole-series historical zone context is explicit. Only the exact current proposal
may be confirmed, once, through `ScheduleEdits.applyFuture` or
`applyAllConfirmed`. A replaced, discarded or stale proposal cannot write.
Typed rejections require reload, fresh preview and explicit confirmation.
Generation guards suppress obsolete reads/previews and callbacks after disposal;
a submitted transaction remains repository-owned. No UI, domain/data contracts,
schema or dependencies change. Developer-reported clean analysis and 283 passing full tests; see the
[E3-3B record](development/milestones/7.5-E3-3B.md).

### Suffix confirmation integrity (E3-3A/B remediation)

The repository's v2 suffix fingerprint includes the same canonical replacement definition used by whole-series confirmation, after suffix termination is adjusted to its stored anchor. It also includes the cut's original slot key, the applicable day and live zone, and affected rows and actions. Two rules need not produce different cached rows to require separate confirmations. A mismatch fails as stale before the write transaction; owner, revision and historical protections still apply independently. Tokens are transient optimistic checks, not credentials. The whole-series encoding is unchanged. See [acceptance evidence](development/milestones/7.5-E3-3AB-R1.md).

### Shared recurrence fields (E3-3C1 accepted and published with C3)

The definition editor composes the essentials and details of
[RecurrenceFields](../lib/features/task_center/presentation/scheduling/recurrence_fields.dart)
around one route-owned draft and controller map. A field edit notifies the host
after updating raw input, including incomplete text. Disclosure, layout and
focus changes do not notify. The host owns picker navigation and reports
accepted picker edits through the same change handler. The existing draft
still validates and converts the rule, and the definition command Cubit still
owns saving. These controls own no series workflow.

### Series editor (E3-3C2-R3 independently accepted locally; published with C3)

[SeriesEditor](../lib/features/task_center/presentation/scheduling/series_editor.dart)
pins its opening owner, target, series revision and optional original cut. Its
one route-owned Cubit owns read, preview, confirm and committed states. An
owner change revokes the route permanently. Whole and suffix controllers have
separate lifetimes from the displayed fields: neither switching scope nor
changing disclosure normalizes unsaved input. A suffix seed brackets the
effective-segment lookup with two observations of the persisted cut. It uses
original-slot membership, never a moved placement or the latest definition as
a substitute. Inherited ending validation ignores inactive raw ending values.
Only the repository computes remaining and adjusted counts.

The two reads are a consistency check, not an atomic snapshot. Retained
forms distinguish effective rule source, observation at initialization and
current observation. Reload never replaces a retained draft.
Rendered controls ask the host for synchronous permission before applying any
raw mutation and only then notify it. Shared recurrence text checks authority
in Flutter's formatter before the retained controller changes, and checks it
again before updating the draft. Rejection keeps the previous editing value
without a controller writeback. Dropdown results must still be in the rebuilt
button's options; an older popup can outlive a change in those options.
The standalone host binds inputs to the
render, live owner, opening route, scope, form, editing epoch and observed
definition. A change to applicable input branches, including Details or display
mode, retires the rendered input token synchronously. Ordinary text edits
leave that token live until rebuild; disclosure alone does not discard the
proposal or invalidate an already-open picker. Seed continuations require the
opening route to be active before another observation or controller allocation.
A route covered by a modal is still active; an outgoing route can still be
mounted. These checks do not cancel already-issued reads or writes.
Edits discard pending and completed previews. Inline confirmation uses the
exact returned proposal; typed failure requires reload, preview and consent.
C3 adds a secondary calendar-row action alongside the existing
occurrence entry. Both use a shared navigation latch, the captured current
snapshot, owner, target and persisted row identity. A read-only effective
segment lookup selects whole-only routing for a known once-only or frozen
segment; unavailable/ambiguous context retains the original cut for the
editor's authoritative reads. The lookup does not authorize an edit or rebase a
revision. Profile revocation and stale calendar context suppress the pending
launch. The route receives the existing service and civil clock; its own Cubit
and drafts remain unchanged. Returning to the calendar never patches rows or
requests an extra refresh: committed streams remain authoritative. No new task
or subtask form launcher. C3 local integration validation passed and E3-3C was
published at [verified checkpoint](https://github.com/TheNullest/zamaan/commit/0a1ddc16ac9f104cc15026867595fb0ebfa0ee08). See the
[milestone record](development/milestones/7.5-E3-3C3.md) for evidence limits.

## Future capability integration boundaries (not implemented)

The approved long-term vision adds focus sessions, measurements, performance
metrics, behavioral challenges, time banking, personal/collaborative gamification,
advanced analytics and AI-assisted conversational planning.
The following are architectural guardrails and design considerations, not
approved class layouts, schemas, algorithms or implementation commitments.

- Focus workflows should reuse the composition-owned timer authority and existing
  time-record contracts. Define phase/cycle identity, work/rest classification,
  persistence, restart reconciliation and transitions without introducing a second
  competing running timer. Break attribution and notification policy need approval.
- Separate goal targets, recorded observations and derived metrics. Existing
  TaskGoal quantity units are not a general measurement registry. Reuse committed
  task/subtask/occurrence and time evidence; do not persist a duplicate authoritative
  counter for derived values. New observation types, precision, versioning and
  aggregation require a concrete use case and approved policy.
- Planned effort, schedule range duration and actual elapsed work are different
  concepts. Define their relationship before calculating efficiency. Missing data,
  overlap policy and subjective ratings must not be silently converted into facts.
- Behavioral challenges evaluate user-defined commitments over explicit windows,
  including upper limits, abstinence and consistency rather than only minimum
  targets. Keep observations, evidence provenance, rule evaluation and resulting
  status distinct. Do not equate no record with successful avoidance. Preserve
  check-in and correction history, and define civil-calendar/timezone boundaries,
  exceptions, unknown evidence and rule revisions before implementation.
  Reuse measurement and goal evaluation contracts where they fit; do not broaden
  current TaskGoal semantics or assume a separate engine/table layout. Personal
  challenges must work without rewards, connectivity or passive observation.
  Optional device usage integrations require separate consent, permission,
  data-minimization and platform validation; no automatic monitoring or blocking
  is authorized by the approved capability scope.
- Rewards/gamification must consume committed evidence without changing completion,
  goal progress or historical placements. Define stable evidence identities,
  eligibility, rule revisions and idempotent correction/replay behavior. Prefer
  recoverable, auditable adjustments over destructive recalculation. A separate
  credit ledger is a candidate for time banking; its invariants and storage design
  require approval. No generic event bus or ledger is introduced by this document.
- Keep analytics read-oriented and derived from authoritative records where possible.
  Any cached aggregates must have documented invalidation and correction semantics.
  Bound workload and preserve profile isolation, civil-calendar/timezone correctness
  and explicit unavailable-data states.
- Personal features remain offline-first and optional in presentation. Future group
  features require a separate approved remote architecture, consent, authorization,
  sharing boundaries and conflict resolution. Local identity is not authentication.

Maintain pure Dart domain boundaries, explicit dependencies and existing transaction
ownership. Only add abstractions, packages, tables or background workers when a
specific approved increment demonstrates the need. Preserve current SQLite v6,
existing recurrence identities and history during unrelated development.

### Future AI integration (FV-AI-01; not implemented)

AI is an optional interpretation, reasoning and recommendation layer. Existing
Clean Architecture, feature-first application/domain authority and offline-first
local persistence remain the source of truth. No AI-specific implementation,
class/interface layout, schema, package, provider or framework is selected here.

Conceptual flow (future guidance): natural-language request -> context
interpretation -> structured action proposal -> deterministic validation ->
conflict/consequence analysis -> user preview and confirmation -> existing
application/domain use cases -> repository transaction -> committed result and
reactive UI update. Proposals are editable and discardable; generated model output
or external conversational content is untrusted input, never persisted truth or
execution authorization. Use the existing deterministic recurrence/calendar,
occurrence-editing and timezone rules, timer authority, goal computation,
repository ownership constraints and transactions. Do not create a parallel
scheduler, duplicate arithmetic/timer/goal authority, emit AI-generated SQL or
allow arbitrary database writes, bypass ownership or transactions, or synthesize
recorded evidence. Preserve stable occurrence identities, revision tokens,
historical records and correction history. Revalidate stale proposals; prevent
duplicate/unauthorized commands; report actual committed or failed outcomes,
not model assumptions. Define partial failure and recovery policy before
multi-record execution. Autonomous/background execution or unrestricted control
requires separately approved authorization, delegation, audit, confirmation,
cancellation and recovery rules.

Separate context access, interpretation and proposal generation from validated
execution. Scope access to the authorized operation and current owner. Design for
prompt injection, invalid identifiers, malformed structured output, excessive
permissions, partial execution failure and unauthorized data access. Define
consent, inspection/correction/deletion and sensitive-data handling before use.
Future remote providers require transparency about what leaves the device, why,
where and by whom it is processed, retention/training, opt-out and cost limits.
No assumed full-database access, persistent AI memory, conversation retention,
embeddings, retrieval store or remote account. The application dataset remains
local-first and authoritative; providers must not own it exclusively.

Preferred evaluation: deterministic offline natural-language interpretation and
local NLP, then optional on-device inference, and only later optional hybrid or
online processing when suitability, accessibility, affordability, privacy and
user consent justify it. Keep provider independence and cost controls; no chosen
model, inference framework, hardware minimum or fixed deployment strategy.
Core workflows, startup, local identity, persistence, backups and recovery must
function without AI, remote identity or connectivity. AI outages and opt-out
must leave conventional workflows usable. Keep business behavior identical
across Simple/Advanced modes, localization, calendars and responsive layouts.
The four capability maturity levels in [PRODUCT_VISION](PRODUCT_VISION.md) are
conceptual, not a technology stack or implementation sequence. Do not add
speculative adapters, agents, background services, vector stores or persistence.

## Outstanding product/platform gates
Phase 7.5-G R2 is accepted at source and unit/widget evidence level and published at [e7974478](https://github.com/TheNullest/zamaan/commit/e7974478cf06c5ac4ce853720ed7b117f63b0195). It replaces the
2038 variable-offset cutoff with generated, version-matched offline coverage
through 2499 UTC. Native/platform release gates remain open. The provider
must use versioned rules, interpret TZif POSIX footers or supply an equivalent
long-term solution, and reject unsupported projections. Updating its data
must not rewrite historical occurrence identities or placements. The 7.5-G implementation gate is satisfied; 7.5-F integrated temporal correctness is accepted locally at source and unit/widget evidence level; see
[AD-24](adr/024-scheduling-temporal-model.md) for the architecture contract.

Occurrence-editing UI, reminders, localization UI, portable production restore,
encryption and advanced clock recovery require their own increments and the
remaining product policies. E2 calendar layout acceptance is pending. Detailed
interactive timeline and application-wide adaptive navigation are future 7.11
presentation work. Android SDK 36 is missing on this machine. Production
storage code compiles for web, but browser durability/multi-tab behavior is not
runtime-verified. These limits must not be described as completed functionality.


## Phase 7.5-G architecture (R2 published)

The existing `IanaScheduleTimezones` adapter retains the pinned `timezone` 0.11.2 full bundle before 2038. A generated immutable IANA 2026e offset table supplies future periods through 2499 UTC. The 2037 overlap year is independently verified at every boundary; unsupported names and horizons fail rather than extrapolate. Proven constant-offset names retain their existing calendar coverage. The domain resolver and recurrence engine are unchanged. Explicit materialization recalculates eligible timed placements even when name/revision match, compares results for write-free replay, and guards both fixed and device refreshes against moving into the past. Historical, protected and fixed-move authority remains unchanged. See [AD-24](adr/024-scheduling-temporal-model.md) and [generation workflow](development/timezone-data.md).

## Phase 7.5-F-R1 sub-day range remediation (locally accepted)

The domain rule computes a slot-relative nominal endpoint; resolver, bounded overlap planning and move seed share the calculation. Civil-day carry and independent DST resolution are separate from persisted UTC history. Per-rule scan padding covers long ranges without raising work budgets. Explicit moves retain once-only same-/next-day intent; an unrepresentable two-day seed is reported rather than silently shortened. Revision-aware edits and restoration reuse the corrected resolver. See [AD-24](adr/024-scheduling-temporal-model.md), [requirements](REQUIREMENTS.md) and [R1 evidence](development/milestones/7.5-F-R1.md). No schema, dependency, generated-file or platform change. Independent source and developer-execution evidence accepted locally: 354 full and 255 focused passes. R2 integrated validation and independent local acceptance are complete.


## 7.5-F-R2 final audit evidence

No runtime contract, schema, timezone dataset or dependency change is proposed by R2. The new tests exercise the existing domain authority and repository transaction decision, including clock crossings and competing completion, with immutable synthetic dataset releases and actual IANA historic/horizon vectors. Calendar recovery uses the real worker and committed query, not fabricated UI rows. See [R2 audit](development/milestones/7.5-F-R2.md) for inherited and accepted execution evidence and open policy/platform gates. The reviewed R2 archive establishes 364 full and 265 focused passes, clean analysis and no-write format; ten serial cases were separately reported passed. No runtime contract changes during closeout. Native/platform gates remain open.

## Phase 7.6-A — occurrence goal attribution (locally accepted)

The additive schema v7 introduces `occurrence_goal_bindings`, keyed by goal
and occurrence with owner-scoped references and an immutable goal revision.
`OccurrenceGoalBindingStore` is a shared data-layer helper on the existing
`WorkRecordAccess` connection. It does not own transactions or progress.
Goal and time repositories insert a binding inside the qualifying activity
transaction. Pre-existing unbound activity is never backfilled. Historical
reconciliation references a retained revision and leaves original records
unchanged. `OccurrenceGoalRepository` resolves preview/bound/unresolved state,
exact effective progress and attainment in one read transaction; both goal
interfaces share one registered implementation. See AD-23 and AD-24.
Existing cumulative and raw progress contracts remain available; occurrence
attainment must use the resolved snapshot. No new UI or temporal engine change.
R1 is independently accepted locally: 377 full and 143 focused passes, clean
analysis and no-write format. Exact tested source recovered without SDK rerun.
See [7.6-A evidence](development/milestones/7.6-A.md). Publication is pending;
UI and platform gates remain open.


## 7.6-B candidate — calendar-selected activity

The candidate introduces a route-owned explicit occurrence selection and uses the existing timer, time-history and goal Cubits. The selection rechecks the observed slot before new activity; ownership and eligibility remain repository-validated. Timer switch identity includes target and occurrence. History and quantity use the selected stable ID, with original correction associations retained. The candidate does not change schema v7, the recurrence engine or S8 binding storage. Global history labels retain stable IDs; the selected calendar surface supplies the placement label. Direct target-screen pickers and full historical target reconciliation are not included. Validation and independent review remain pending.


### 7.6-B-R3/R4 diagnostic evidence and R5 candidate (2026-12-11)

R5 proposes bounded equal-width navigation destinations, preserving accessible labels and exact router identities. The production integration test separately interleaves real event-loop work with simulated widget-clock frames until dependency disposal finishes. No persistence or production Cubit shutdown contract changes. See the 7.6-B milestone and validation history for evidence; local validation is pending.


### 7.6-B-R6 — navigation assertion identity remediation (2026-12-11)

R6 adds a route-path-based widget key at the existing home navigation composition boundary. The compact navigation regression locates the actual destination and independently checks its visible label, enabled tap surface, bounding rectangle and hit testing. No router path, display layout policy, persistence or Cubit ownership changes relative to R5. The test-only cleanup from R5 is unchanged.


## 7.6-B-R7 — consolidated activity workflow completion (2026-12-11)

R6 is independently reviewed on archived execution and exact payload evidence (383 full, 80 focused and 1 targeted pass). R7 proposes target-first discovery shared by the task list, saved task/subtask timer controls, target/global history and target goals. The picker uses explicit Gregorian/Jalali civil input, independent device-local midnight bounds, existing bounded materialization, stable series/slot identity and a route-owned profile revocation guard. It never implicitly selects by date or time overlap. Search limits are 16 series and 2,000 returned rows; denser requests fail visibly and direct the user to Calendar. No activity binding is created by discovery.

`OccurrenceActivityAuthority` is a pure contract; its Drift adapter shares the existing `SqlStore` and schedule repository. Each explicitly selected new timer start/switch, manual record or quantity append is enclosed by a transaction that rechecks current owner, series revision, exact placement, original identity, execution state and durable exception version. Existing repository write operations run inside that transaction. A rejected nested result or revoked route escapes as a failure and rolls back the enclosing transaction. No schema, generated code, migration fixture or accepted S8 repository implementation changes. Corrections and resume/pause/stop keep the original association; they do not rebind. A read-only owner/target/occurrence reference lookup supplies stored civil coordinates, UTC boundaries, zone, nominal identity and move evidence to history and retained timer displays; unavailable/legacy data are explicit. Native platform durability and broader responsive/RTL checks remain separate evidence gates. R7 has not yet been executed.

## 7.6-B-R10 — final local acceptance (2026-12-12)

This section supersedes earlier pending candidate and validation status; preceding entries retain historical evidence.

Explicit target/occurrence selection is available from Calendar, task and subtask controls, target/global history and target goals. The selected owner, target, series revision, original identity, placement, execution state and durable exception version are checked within the enclosing transaction for new activity. Timer identity includes the occurrence; manual records retain their independent actual interval; quantity records use the retained revision and exact minor units. Corrections and timer transitions preserve the original association. Owner-scoped retained reference labels show stored placement and move evidence, with explicit unavailable states. Task-only and standalone paths remain supported; activity or attainment never implies completion. No schema v7, generated Drift, recurrence engine or existing S8 binding repository changes.

Developer-executed R10 evidence was independently reviewed: 392 full unit/widget passes (25 s), 89 focused passes (18 s), six targeted passes across four serial commands, one native Windows integration pass, zero analyzer issues, and no-write formatting of all 26 Dart files (zero changes). All 13 commands exited zero; 26 command-log hashes, seven native exit records and 37 formatted payload hashes matched. Targeted and focused counts overlap the full suite. No independent SDK rerun is claimed. Accepted locally after independently reviewed execution and guarded installation/recovery. Final documentation closeout prepared; publication remains separately authorized. Published branch `feature/presentation-layer` still points to `4a813e8f0a93f042255e91db9c63864b42839b34`. Phase 7.6-C remains deferred until publication and separate approval; its scope includes occurrence goal creation/revision management, attainment and explicit retained-target reconciliation, not inferred historical attribution.

## 7.6-C | Goal management and historical targets | 2026-12-12

The saved-target TaskGoalsCubit observes definitions and cumulative progress, serializes writes and permanently revokes its production route on a profile transition. The occurrence subtree uses its parent selection guard. GoalDetails owns only draft input, an immutable edit token and a finite retained-revisions read. Confirmation submits that token to revise or the explicit retained revision to assignHistoricalTarget. Competing edits require review again.

OccurrenceActivityPage observes watchOccurrenceProgress per exact goal and slot. The snapshot supplies target, actual and attained. Quantity history supplies correction identities only. Integer percentages truncate for display and only the bar caps at 100%. Committed intervals remain the sole duration input. Global and target pickers can list saved IDs from target time history, active sessions and quantity entries. An exact owned reference resolves its series and occurrenceForEdit token without materialization. A history-only selection disables new activity even on an eligible slot. Reconciliation and corrections retain their independent repository checks. Date discovery, timer authority, scheduling, completion and SQLite v7 are unchanged.

See the [local candidate record](development/milestones/7.6-C.md) for scope, verification and remaining gates.

## 7.6-C-R1 | C-01 | 2026-12-12

For goal creation, revision and historical assignment, TaskGoalsCubit passes a live authorization callback into the existing Drift transaction. The saved-target Cubit permanently closes its command gate on profile change. An occurrence child additionally checks its parent's selection. The repository captures the original owner before connection wait, then checks owner and supplied authority at transaction entry and after the awaited write and readback. Throwing inside the transaction rolls back the entire operation. Non-route callers retain ownership validation. No new-activity check applies to historical reconciliation.

See [R1 evidence](development/milestones/7.6-C-R1.md).

## 7.6-C-R1 | Historical local acceptance before publication | 2026-12-12

Independent local acceptance covers Phase 7.6-C as corrected by R1, including C-01. Goal creation, revision and historical assignment use the existing Drift transaction. The initiating route can permanently revoke a pending write even if the same profile returns. The final authorization check occurs inside the transaction. Once committed, a write cannot be undone by closing a route.

Historical reconciliation remains independent of new-activity eligibility. A retained skipped or cancelled slot can receive an explicit target where the repository permits it. The operation preserves the occurrence, progress and completion state. Schema v7 and the scheduling and timer authorities remain unchanged.

[Reviewed integrity manifest](development/manifests/7.6-C-R1-reviewed.json). Publication remains pending.

## Phase 7.6 Integrated Acceptance (2026-12-12)

Phase 7.6 Integrated Acceptance is approved as **PASS** at published C-R1 [66fd7a0](https://github.com/TheNullest/zamaan/commit/66fd7a01cec20eb67b888e6246b17bded83eb9ad) on `feature/presentation-layer`. The [integrated traceability and review](development/milestones/7.6-IA.md) confirms exact occurrence identity, committed progress authority and independent completion. It confirms the single application database, route-owned occurrence selection and final transactional revocation checks for goal definition writes and historical assignment. Earlier publication-pending notes describe the local review stage.

## Adaptive home navigation — presentation candidate (2026-12-13)

The shared HomeScreen selects bottom navigation, an icon rail or a labeled
sidebar from its available width. The existing GoRouter indexed shell remains
in one stable body slot across viewport changes. The navigation item and toolbar
own localized labels, focusable controls and semantic colors only. Routes,
branch state, workflow ownership and persistence continue to belong to the
existing composition. The breakpoints are candidate presentation choices;
no domain or platform-release contract changes. [Scope and validation](development/milestones/adaptive-home-navigation.md).

Compact navigation reserves minimum touch widths and allocates extra width using localized label measurements. It reserves selected-weight text width so route selection does not shift neighboring targets. The existing semantic destination names and router-owned branch identity still apply. [Android qualification evidence](development/milestones/8.0-A-qualification.md).

## Organization workspace redesign

TaskCreationScope is an inherited presentation-only value from HomeScreen's
actual adaptive layout. The Tasks branch uses it to suppress its contextual
creation control when the shell owns the same route. Retained navigators are
not remounted. OrganizationView continues to delegate reads and writes to
OrganizationCubit; cards, translations and layout do not change persistence.

## Time tracking and history workspace redesign

HistoryFilter is a route-local view-only restriction over the immutable observed
TimeHistoryCubit snapshot, keyed by effective local start date and exact
WorkTarget identity. Sorting and grouping never alter records. The arithmetic
sum is labeled as closed matching records with overlaps counted, not unique
elapsed time. HistoryView retains one existing Cubit and delegates timer actions,
manual entry and correction to their existing authorities. The opt-in prominent
TimerOverview layout does not add a counter or change timer semantics.

## Goals and progress workspace redesign

TaskGoalsView retains its route-owned TaskGoalsCubit and draft controllers.
A stable Flex with bounded panels changes direction at the responsive
breakpoint without introducing a second state owner. GoalDetails retains
revision review and explicit historical selection; the shared meter uses
existing exact comparison and snapshot verdicts. Locale and styling are
presentation-only. No schema, write authority or completion policy changes.

## Basic reports workspace

The existing Reports branch receives the workspace TimeTrackingRepository and
CurrentUserProvider at composition. A read-only observation and pure
presentation projection reuse History date and duration helpers. Identity
revocation removes old rows; retry replaces the stream. No new persistence,
write authority, unique elapsed-time rule or goal calculation.

## Settings workspace redesign

The existing LocalProfileScreen retains its own draft and delegates profile
writes to UserRepository. DisplayModeScope remains the presentation preference
source; settings mode choices commit through DisplayPreferences. Theme and
locale are informational; startup retains recovery navigation and access policy.
SettingsActionScope shares the actual shell-side ownership decision with both
page toolbars, keeping compact and standalone Settings access. No new
persistence, permission or remote-account authority.

## Recovery workspace refinement

RecoveryScreen groups the existing overview actions in separate EditorSections,
using the existing responsive column layout. Startup and RecoveryCubit retain
all availability and workflow authority; no new state, data, route or capability.

## Phase 7.11 presentation integration closeout (2026-12-13)

The adaptive HomeScreen keeps one stable indexed navigation shell. Task and
Settings action scopes are presentation-only ownership signals. The dashboard,
calendar, editors, organization, history, goal, report, settings and recovery
workspace changes preserve existing workflow/persistence authority. Report and
history totals remain arithmetic sums of closed records, not unique elapsed
time. See [7.11 acceptance](development/milestones/7.11.md). The earlier Android
toolchain changes retain their Phase 7.8-D/E provenance and conditional
qualification; this presentation closeout does not qualify production recovery.


## 7.13-A candidate — checked task editor authority

`CheckedTaskEditor` reads the parent and complete child collection in one SQLite
transaction. `TaskDraftSnapshot` compares all persisted editable metadata,
observed timestamps and exact tag/child membership, excluding derived time totals.
`saveChecked` checks the baseline before any existing-task mutation and checks
route authority again before commit. Legacy `TaskEditor.save` accepts creation
only. The existing restriction on referenced child deletion remains authoritative.
`TaskFormCubit` pins the owner and invalidates obsolete requests; draft completion
is explicit and persists only on Save. `done` and retained `doneLate` share a
completion predicate. Reopening selects pending and has no implicit side effects.
This is snapshot comparison, not a monotonic revision migration. Generic standalone
repository updates and organisation editing still require scoped hardening.
Validation and acceptance remain pending.


### Phase 7.13-A R1 validation supplement

The checked editor architecture described above received scoped conditional local engineering acceptance. The 505-test developer-host run (recovery-native excluded) and clean analysis support the reviewed implementation; no broader concurrency, native platform or production-recovery acceptance is implied. See [milestone](development/milestones/7.13-A.md).


## Checked organization commands (7.13-B candidate)

`OrganizationEditor<T>` is the pure observed-value command contract. The production
Drift repositories compare the complete hydrated row inside an outer transaction,
reuse existing restricted mutation logic and verify route/cache/persisted selection
authority before and after writes. A nested failure escapes the transaction to
roll back all changes. The Cubit permanently revokes its original owner and clears
lists; dialogs retain the original record rather than replacing it with a newer
observation. Generic repository operations remain separate; this is snapshot
comparison, not a durable unique revision. Host validation pending.


### Phase 7.13-B R1 validation supplement

The checked organization contract and existing restricted mutation logic described above received scoped conditional local engineering acceptance. The route owner and persisted selection are checked inside the encompassing transaction; R1 starts query and profile subscription cancellation concurrently before awaiting cleanup. Snapshot equality does not replace a durable revision; generic operations remain outside this protection. The developer-host regression suite passed 509 (recovery-native excluded), with clean analysis. No schema or generated source changes. See [milestone](development/milestones/7.13-B.md).


## Checked occurrence execution (7.14-A candidate)

The pure optional `OccurrenceLifecycleRepository` contract uses the existing
`OccurrenceEditState` observation; `ScheduleEdits` and the route-owned Cubit
retain a separate execution proposal from placement proposals. The Drift
implementation compares revision, original ID, placement, status, exception
version and protection in a short SQLite transaction. Owner selection and
route lifetime are checked before mutation and before commit. Completing a
slot checks associated running/paused sessions atomically; completion and
reopening write status and retention only. Retention uses the existing schema
v8 field to keep a completed placement even after reopening. No migration,
new dependency, timer/goal mutation or platform effect in the transaction.
Existing reminder table-update observations reconcile committed status changes.
`isMissedAt` is a pure derived query using the injected clock; presentation
refresh timers do not write or rematerialize data and are canceled on disposal.
Generic ID-only completion remains for compatibility and now shares timer and
owner guards. Snapshot comparison cannot detect every identical-value ABA.
No deadline schema, late skip policy implementation, or SDK execution yet.

### Phase 7.14-A R2 validation supplement

The checked execution contract above received scoped conditional local engineering acceptance. The production occurrence editor keeps execution confirmations separate from placement proposals. Existing retained evidence protects even an early-completed/reopened occurrence; the status/retention write does not mutate activity or rules. R2 separates retained-history rejection from legitimate unprotected retirement in the reminder tests. 515 host unit/widget passes (recovery-native excluded), clean analysis; no new native evidence. No deadline persistence or missed-skip implementation is implied. [Milestone](development/milestones/7.14-A.md).


## Phase 7.14-B1 — explicit missed suppression and stored restoration

Explicit suppression is permitted for an owned structured planned missed slot
without an active override or linked activity. Completion and cancellation are
not converted to skips. A retained but reopened planned base slot can be
suppressed without erasing history. Restoration of an elapsed or retained skip
reveals only the exact stored base placement, after checking the source revision
and its stored named zone against the available offline rules. No live-device
reprojection or automatic reminder catch-up. Retain the placement and advance
the exception token on both actions. This interpretation preserves S6 and the
P01–P16 approval; ambiguous prior moves, unavailable historical zone data and
activity-linked slots remain blocked. Earlier future move/skip/restore commands
and their existing protections are unchanged. No policy for hiding linked work
or reconstructing lost move intent is approved or implied.
The optional historical suppression contract reuses the owner-scoped schedule
transaction, stored projection and durable exception version. Existing committed
changes feed reminder reconciliation. Route proposals distinguish stored-placement
commands from future placement edits; no second state owner or schema change.


## Phase 7.14-B1 — reviewed local engineering acceptance (2026-12-15)

Scoped conditional engineering acceptance: 180 focused and 520 full unit/widget
passes (focused included; recovery-native excluded), zero analyzer issues,
reviewed source and log integrity. The earlier pending candidate wording is
historical. Historical suppression/restoration is limited to verifiable base
placements without linked work; no move intent or recorded activity is erased.
Independent deadlines, migration/recovery compatibility and integrated 7.14
acceptance remain open. No schema or generated code changes, new native
qualification, future feature implementation or publication authorization.

The checked historical command uses the existing schema-v8 retention flag and
exception version, validates exact observed slot and source projection, checks
persisted selection and route lifetime inside the transaction, and preserves
all placement fields. Existing committed changes drive reminder reconciliation.

## Independent deadlines (7.14-B2 candidate)
Schema v9 adds `work_deadlines`, keyed by target kind and ID, with exclusive
same-owner task/subtask foreign keys and a strict date/timed shape. Startup
upgrades v1–v8 transactionally, adding empty intent without guessing deadlines;
`schema_v8.sql` is an exact copy of the previous committed schema blob.
`DeadlineRepository` owns exact observed compare-and-replace commands, profile
selection, workspace generation fencing, route lifetime, fixed UTC resolution
and readback. Snapshot equality does not solve identical-value ABA. One selected-
owner query feeds the lazy task list; the editor has an explicit reload boundary.
Derived overdue labels use the injected clock; no clock-triggered writes.
Recovery adds authenticated positional payload v2, appending one required
portable section while keeping the envelope cryptography unchanged. Canonical v1
archives decode to an empty deadline section; version 2 never accepts an absent
section. New v2 exports are incompatible with older readers. Staging and live
replacement use the full v9 graph; malformed values and cross-owner links fail.
Retained zone intent is validated without reprojection; unknown named zones are
reported. Production archive qualification remains gated.


## Phase 7.14-B2 R3 — reviewed local engineering acceptance (2026-12-15)

The B2 candidate architecture above is now reviewed: active SQLite schema v9
adds `work_deadlines`; the current portable payload v2 includes that required
section and imports canonical authenticated v1 with empty deadline data. The
earlier v8 descriptions record the historical 7.7/7.8 baseline, not the current
schema. The exact v8 fixture is retained. The generated Drift output was host-
produced; migration, recovery and unit/widget regressions passed. No manual
generated-code edit, crypto framing change, or native qualification is implied.
[Evidence](development/milestones/7.14-B2.md).

## Phase 7.15-A1 — original segment fence and clock review candidate

The ordinary resume transaction checks the greatest original closing boundary
of the exact owned paused session before changing either side of a switch.
Missing/open segment inconsistencies fail closed. Existing historical overlaps
remain untouched, and equality at the half-open boundary is permitted. No
schema or effective-correction/goal calculation changes. The timer Cubit hides
untrusted open elapsed credit by exposing only its saved duration; R4 recheck
samples the existing process-local anchor synchronously without replacing the
repository observation. Unavailable observations still use the separate reload
workflow. It is not durable anomaly recovery. No new elapsed counter, clock inference or archive format is introduced.
TA-P05, full TA-P07/08 and reporting TA-P11/12/14–16 remain implementation work.

## Phase 7.15-A1 R4 — reviewed source and host execution

The reviewed resume guard compares a single transaction boundary with the
maximum original closed end in the paused session and rejects missing/open
segment state before touching the switch source. Equal boundaries are valid;
legacy intervals and correction history are retained. The clock-review action
samples the existing monotonic anchor synchronously, without replacing the
observation or writing data. During a detected anomaly only committed elapsed
time is exposed. These scoped changes are conditionally accepted; durable
anomalies, unobserved interruption changes and the sampling-to-write gap remain
A2 concerns. No schema or archive format change. [Evidence](development/milestones/7.15-A1.md).

## Phase 7.15-A2 — durable clock recovery candidate

Schema v10 adds timer_clock_events, keyed by stable observation identity and
referencing the original segment. Partial indexes retain one pending incident
and one reconstruction observation per segment; resolved incidents remain.
No elapsed counter, history rewrite or inferred migration data. Original and
effective interval accounting, goal links and correction authority stay unchanged.
The Cubit latches and drains evidence asynchronously without replacing its query;
normal pause/stop/explicit switch use a synchronous original-anchor sample at the
repository transaction decision. The sample is the shared boundary, not a
second clock read. A rejected transition rolls back before recording the
observed fault; if an enclosing occurrence transaction rolls back the evidence,
the Cubit retains the exact sample for retry after that command. Durable blockers
are also checked by direct repository transitions. Explicit resolution validates
the owned open segment and incident ID, then records the disposition with any
terminal stop in one transaction. Retry, owner change and shutdown retain the
existing observation/command ownership; no second timer authority is introduced.
History displays provenance and resolution separately from corrected intervals.
Recovery adds authenticated logical v3 with a required clock-evidence section;
v1/v2 decode with empty absent sections after version-specific canonical checks.
PR3 still blocks running/open timers across all profiles. Archived evidence must
refer to a timer original; terminal decisions must match its stopped original end.
Unobserved clock changes before the first anchor or while the process is absent,
and termination before a pending evidence write commits, remain limits. Host
generation, formatting, analysis, regressions and independent review are pending.


## Phase 7.15-A2 R3 — reviewed local engineering acceptance

Schema v10 adds clock evidence without migrating or inferring old elapsed
work. The original-anchor guard samples inside ordinary closing/switching
transactions; exact owned segment/event resolution retains observations.
Revalidation keeps the open interval; terminal recovery stops it with a
positive confirmed boundary and reason or a zero-credit end. Reconstructed
wall time is not independent elapsed verification. Archive v3 retains
clock evidence; authenticated canonical v1/v2 readers remain supported.
Scope is conditional host engineering acceptance, not native or production
qualification. See [evidence](development/milestones/7.15-A2.md).


## Phase 7.15-B — historical accounting candidate (2026-12-16)

The pure domain TimeAccountingWindow clips effective closed intervals to
half-open UTC bounds. TimeCoverage sums BigInt microseconds and merges sorted
positive intervals in O(n log n); repeated coverage is arithmetic minus union,
not time with at least two active records. Association and source recorded sums
use the same window, but association unions are not additive. Zero-credit
records remain visible, open records have no credited length. Presentation
resolves local civil boundaries with independent DateTime constructors, shares
one captured now per rebuild, and refreshes on resume and a bounded civil-day
check scheduled at or before midnight. The report/history observation and
owner guards remain unchanged. No persistence or generated code changes.


## Phase 7.15-B — reviewed local engineering acceptance (2026-12-16)

The B read-only window/coverage projection and bounded civil refresh are
conditionally accepted in the local engineering scope. The pure domain
aggregation, existing owner-scoped query, History and Reports remain separate
from timer, correction, occurrence and goal write authority. The serial full
suite passed; native timezone changes and representative performance are not
qualified. No schema, archive, generated-source or dependency changes.
[Milestone evidence](development/milestones/7.15-B.md).


## Phase 7.15-IA — integrated engineering acceptance (2026-12-16)

B is published at `d774278e903797e09ebd8641d81f26bf5c961401`. Integrated engineering acceptance reuses the
541-pass final B developer-host suite. Pure effective-interval accounting clips
closed records and merges their union; history retains original and correction
boundaries, and goal arithmetic remains unchanged. A2 clock evidence and v10/v3
recovery contracts are unchanged. No new runtime or schema changes. Native
qualification and representative performance remain open. [7.15-IA evidence](development/milestones/7.15-IA.md).


## Phase 7.16-A — quantity audit and bilingual goal workflows (candidate)

Cumulative quantity goals expose the existing owner-scoped append-only history
in a lazy view with explicit signed corrections. Goal revision/scope/identity and
unit precision are not reassigned. The repository owns the nonnegative aggregate,
current revision admission for new cumulative entries and in-transaction
route/owner checks for units and progress. Matching replay and retained-revision
corrections remain valid. The presentation normalizes Persian/Arabic-Indic
digits and Arabic decimal separators to the same exact positive minor-unit
parser; localization never changes stored values. The observed progress stream
remains authoritative. No SQLite schema, archive format or dependency change.


## Phase 7.16-A R1 — reviewed local engineering acceptance (2026-12-16)

The cumulative quantity audit editor reads retained records through the existing
repository and delegates signed appends to TaskGoalsCubit. No parallel progress
authority or persisted counter is introduced. Unit/progress writes reuse the
transactional goal authorization boundary; the current cumulative revision
is checked before new activity, not before historical corrections or matching
replay. Numeric localization remains presentation-only. R1 retains canonical
numeric range semantics and replaces lazy history futures in synchronous
state callbacks. Scoped host engineering acceptance is conditional. Schema
v10 and logical archive v3 are unchanged.
[Evidence](development/milestones/7.16-A.md).


## Phase 7.16-B — regional presentation preferences (2026-12-16)

Candidate workspace-owned RegionalPreferences uses existing injected string
storage, serializes preference IO across owner changes, and guards publication
by owner generation. Both MaterialApp scopes observe the effective locale
without changing their navigator/router identities. Calendar and dashboard use
the same committed calendar/page authority; dashboard retains its bounded span.
History/Reports observe the calendar default without replacing queries or civil
periods. Standalone CalendarNavigation hosts keep the existing injected storage
path; production has a single writer. Unsupported retained ordinals are shown
in Gregorian without changing the selected day or preference. No schema or
archive changes. [Milestone](development/milestones/7.16-B.md).


## Phase 7.16-B R2 — reviewed local engineering acceptance (2026-12-16)

The shared RegionalPreferences owner serializes profile-local key/value
operations, rejects obsolete generation results, and retains committed values
on failed writes. Production calendar/dashboard navigation observes the
same authority; selected ordinals and query bounds remain route-owned. The
outer startup and inner workspace locale builders retain navigation identity.
History/Reports calendar selection is display-only, including local overrides.
R1 is braces-only remediation; R2 changes the routed test interaction only.
Schema v10/archive v3 are unchanged. [Evidence](development/milestones/7.16-B.md).


## Phase 7.16-IA — integrated engineering acceptance (2026-12-16)

The published A/R1 goal history and guarded writes preserve repository authority; B/R2 regional preferences own presentation only, independently of recurrence, time accounting, and goal state. Shared calendar display and locale changes retain navigation and draft ownership. Schema v10/archive v3 unchanged. No new executable change or SDK run. [Evidence](development/milestones/7.16-IA.md).


## Phase 7.17-A — candidate (2026-12-16)

Candidate scope: one bound owner/target predicate for the scoped time-history snapshot and both scoped audit queries; global audits retain their owner-only query shape; unchanged transaction and ordered immutable audit mapping. Manual/correction admission captures the owner before waiting for SQLite and rechecks inside the transaction. This is owner identity protection, not generic ABA prevention. No schema or contract change. [Evidence](development/milestones/7.17-A.md).


## Phase 7.17-A — reviewed local engineering acceptance (2026-12-16)

Scoped history uses one bound owner/target predicate across original rows and audit reads, keeping the read transaction and full correction/clock provenance. Manual inserts and corrections capture the initiating owner before admission and check it in the transaction; overlap reads use that owner. Queued read/insert/correction rejection for a different selected owner passed. This is not a generic ABA solution. **CONDITIONAL PASS** on reviewed developer-host execution: 44 focused and 547 full serial unit/widget passes (focused included; `recovery-native` excluded), zero analyzer issues, and no-write format of both Dart files. The full command took 187.97 seconds. This supersedes candidate status, not historical evidence. No independent Flutter rerun. [Evidence](development/milestones/7.17-A.md).


## Phase 7.17-B — bounded cumulative quantity audit (candidate)

A bounded newest-first cumulative audit read uses an exclusive (recorded_at_ms, id) keyset and one lookahead row; the existing full-history contract remains available. The route retains page cursors, not all audit rows. Correction authorization and exact progress stay in the repository. No schema or generated code changes.


## Phase 7.17-B — reviewed local engineering acceptance (2026-12-16)

Cumulative quantity history uses a descending timestamp/ID cursor, 25 visible rows by default and one lookahead; older/newer navigation is bilingual, page changes are blocked while a correction is selected, and committed corrections return to the newest page. The unchanged full-history API and exact totals remain authoritative. Repository queries bind owner, goal, scope and both cursor coordinates and validate page limits. The existing progress/correction authority is unchanged. **CONDITIONAL PASS** on reviewed developer-host execution: 46 focused and 549 full serial unit/widget passes (focused included; `recovery-native` excluded), zero analyzer issues, and no-write format of four Dart files. The full command took 185.48 seconds. This supersedes candidate status, not historical evidence. No independent Flutter rerun. [Evidence](development/milestones/7.17-B.md).


## Phase 7.18 — integrated functional acceptance candidate (2026-12-16)

No production architecture or code changes. The test exercises actual schedule, timer, goal, history and recovery authority and the read-only report projection across independent disposable source and destination stores. The existing recovery test fixture provides the in-memory file and reminder-effect substitutes, not native-platform qualification. All existing generated, migration and archive identities are preserved. [Milestone and acceptance matrix](development/milestones/7.18.md).


## Phase 7.18 — reviewed integrated engineering acceptance (2026-12-16)

**CONDITIONAL PASS** for the scoped integrated developer-host engineering acceptance. The named integrated test passed, and the fresh full serial unit/widget suite passed all 550 tests (one focused case included; `recovery-native` excluded). One Dart test file formatted; no-write format reported zero changes; `flutter analyze --no-pub` found zero issues. Full command elapsed 185.64 seconds. No independent SDK rerun is claimed. The actual repository-to-authenticated-archive-to-report regression verifies retained occurrence identity, independent completion, historical goal bindings and revisions, signed quantity corrections, original timer and corrected interval, overlap warning, replaced destination owner and foreign keys. Before and after restore: 45 minutes recorded, 40 unique, 5 duplicated, 15 timer and 30 manual. Gregorian/Jalali report display selection does not change totals. Disposable stores and test file/gateway substitutes do not establish native delivery or production recovery qualification. No production architecture changes. [Evidence](development/milestones/7.18.md).

## Phase 8.0-C task and organization workflows

Dashboard filtering and sorting project the observed task list and organization catalog. List completion and reopening instantiate a route-owned TaskFormCubit, compare the displayed task to its loaded snapshot and reuse checked Save with the captured child set and live owner. Explicit removal of a subtask with schedules, goals or time records fails within the task transaction, rolling back parent edits. The organization editor returns a committed record ID. The task form uses it only while the opening draft and owner still authorize assignment, and membership commits with task Save.

## Phase 8.0-D time workspace integration

The shell timer strip observes the existing TimerCubit and reuses retained-session controls under the originating profile. History resolves civil dates and report windows through the shared filter. The report daily breakdown clips the effective closed intervals to separate local midnight bounds through TimeCoverage. Report drill-down passes absolute local dates and association to an independently owned history route. Goal history links use the same checked target routes. The projection introduces no persistence owner or accounting policy.


## Phase 8.1 work lifecycle and historical organization

The lifecycle repository compares the presented consequences in the same
owner-scoped SQLite transaction as the status and schedule cutoffs. Each
review binds the exact task or subtask identity before comparison. The timer
Cubit supplies explicit clock-guarded stop commands before that transaction.
Schedule reads keep historical evidence while schedule writes and new
occurrence activity check execution authority. The reminder worker observes
cutoffs and target changes after commit and applies its existing cancellation
journal. Independent subtasks remain separate execution targets.

Timer segments and captured organization commit together. Historical time
queries attach the immutable original and every reassociation revision in
the same read transaction. Reports group clipped, closed effective time by
captured identity and use the exact-target lifetime total for comparison with
the optional current estimate. Recovery schema v11 adds three empty tables
for cutoff, estimate and attribution evidence. The authenticated logical
payload emits v4 when those records exist. Earlier logical payloads decode
with empty new sections, and an export without the new records retains v3.

## Phase 8.2 archive and interactive time reads

SQLite v12 adds an owner-scoped subtask archive marker. The reviewed lifecycle
transaction changes the marker, child revision and existing schedule cutoffs
together. Execution reads share the exact-target predicate. The task editor
retains archived children in the checked draft baseline and groups them under
Archived subtasks. Portable logical v5 appends archive membership. Payloads
with no marker continue to use v3 or v4 as appropriate, and older readable
payloads leave the new section empty. Existing v11 status, estimate and
attribution rows need no backfill.

History reads the effective SQL window, counts and clipped integer sums in
the same read transaction as its 25-row page and audit details. SQLite sums
batches of up to 256 intervals and Dart combines them with BigInt. The
absolute civil boundaries come from the shared Gregorian/Jalali filter.
Reports uses the same predicate and transfers the matching effective intervals
with their latest correction and attribution for exact coverage and daily
breakdowns. All-dates reports still transfer every matching interval.
Saved occurrence discovery projects distinct IDs from linked time and quantity
records. Selection still revalidates the concrete slot before activity.

## Phase 8.3 effort revisions and aggregate reports

The v13 effort revision table is keyed by local owner, exact work identity,
scope and revision. It retains previous and new values and the save instant.
Lifetime edits update the v11 projection in the same transaction. The additive
migration creates no revision for legacy values. Occurrence edits validate the
observed slot through the occurrence activity authority and retain its stable
identity before transaction commit. The v6 logical archive adds one section.
Staging checks revision continuity, the current lifetime projection and exact
retained occurrence ownership. Earlier logical versions fill that section with
an empty list. Recovery framing and the established evaluation implementation
are reused.

Reports scopes effective time through the same owner and filter as History.
SQLite clips and aggregates complete results inside one read transaction.
A running maximum of earlier interval ends accounts for unique coverage within
each partition, including nested and coincident intervals. Exact integer batches
are reduced to BigInt in Dart. Historical attribution resolves the latest
immutable revision and stable organization identities. Daily buckets use actual
local midnights. History retains full correction and attribution audits on its
own pages. Occurrence quantity audit uses an exact-slot timestamp/ID keyset and
a single lookahead row. Page contents never determine attainment.

## Phase 8.4 release stabilization

Saved-occurrence discovery returns one owner-scoped identity per linked
occurrence across timer, quantity and effort records. An earlier effort
revision still contributes an identity after the current allocation is
cleared. The existing history route uses the exact retained placement and
keeps planning edits behind the live occurrence selection and command guard.

The v13 migration rejects an unexpected effort-log object within the upgrade
transaction. An earlier additive step and the schema version roll back
together. The Windows application recovery fixture now checks runtime
replacement and cold reopen of an archive with effort revisions.

## Phase 9.0 release preparation

Android ordinary release builds use the release operator's private signing
configuration when supplied. Explicit evaluation builds use the independent
evaluation package and debug signer. A build without a production signer
produces an unsigned ordinary bundle. The existing Dart recovery gate also
requires the isolated package and explicit evaluation slot. See the
[Android packaging procedure](development/milestones/9.0-android-packaging.md).

## Phase 9.4 workspace route ownership

Full-screen Calendar and occurrence activity routes use the workspace GoRouter navigator below the workspace reminder and regional/display scopes. The outer startup navigator owns installation-level recovery and startup. Standalone editor hosts use their local root navigator. Checked activity, recurrence and reminder authorities continue to validate the captured identities and profile lifetime.
