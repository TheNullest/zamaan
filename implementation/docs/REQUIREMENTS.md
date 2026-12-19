# Approved requirements

Authority: user approvals through Phase 7.5-B and subsequent documented
policy decisions. On 2026-12-07 the user approved the long-term capability
families in [PRODUCT_VISION](PRODUCT_VISION.md); on 2026-12-08 the user also
approved behavioral challenges as a future capability; on 2026-12-10 the user
confirmed AI-assisted conversational planning for the second major release or
later. Product approval does not
prescribe a particular class/table layout. Historical material is retained in
[Documentation](../../Documentation).

| ID | Approved behavior | Delivery / source |
|---|---|---|
| FR-TASK-01 | Personal tasks, explicit completion and reopening; completion is independent of goal achievement. | First release; PD-02, Phase 4 |
| FR-ORG-01 | Projects, categories and tags have distinct roles. A task has zero/one project, zero/one category, and multiple tags. Relationships have one authoritative representation. | First release; PD-02/04, Phase 4 |
| FR-SUB-01 | One subtask level; independent scheduling and time tracking. Subtasks inherit project/category context through their parent. No nested subtasks or multiple-project membership. | First release; PD-03/04, Phase 4 |
| FR-SCH-01 | Schedule tasks and subtasks; distinguish schedule definitions, occurrences, deadlines, exceptions and execution history. | First release; PD-03/05 |
| FR-DISPLAY-01 | Select Simple (default for new profiles) or Advanced mode locally. Mode changes affect presentation, density, navigation and disclosure only; they preserve unsaved input, hidden configuration and all persisted business records. Mode is independent of theme, locale, calendar and viewport. | Approved and implemented in Phase 7.4-C; [AD-25](adr/025-adaptive-presentation.md) |
| FR-REC-01 | Daily, weekly, monthly, yearly and interval recurrence in Gregorian and Jalali calendars. Calendar arithmetic is domain behavior. | First release; PD-05 |
| FR-REC-02 | Per-rule SKIP or CLAMP invalid-date policy; shift nonexistent wall times forward by the actual transition gap, select the earlier overlap instant, and never duplicate solely for timezone resolution. | First release; PD-08/09, S4 finalized in Phase 7.5-B |
| FR-REC-03 | Edit this occurrence, this-and-future, or entire series while preserving completed occurrences and associated activity history. | First release; PD-10 |
| FR-TZ-01 | Fixed named-zone and follow-device wall-clock modes. Display locale/zone changes must not rewrite completed execution history. | First release; PD-07 |
| FR-TIME-01 | Start/pause/resume/stop and restart recovery. At most one active timer per local profile/device across tasks and subtasks. Switching must be explicit. | First release; PD-06 |
| FR-TIME-02 | Standalone manual entries, corrections, persistent history and visible overlap warnings. Never silently remove or adjust overlaps. | First release; PD-12 |
| FR-HIST-01 | Basic time/progress history and totals, distinct from advanced analytics. | First release; PD-12/18 |
| FR-GOAL-01 | Independent task/subtask goals; at most one duration and one quantity target per owner. Support cumulative and per-occurrence progress. | First release; PD-21, Phase 4 |
| FR-GOAL-02 | Duration progress derives from associated time records; quantity is recorded independently. Basic units and simple named custom units; no arbitrary conversion formulas. | First release; Phase 4 |
| FR-GOAL-03 | Preserve historical targets and progress when goals change. Goal attainment does not automatically complete a task. | First release; Phase 4 |
| FR-NOT-01 | Minute-level selection; closed-app reminders where supported. Expose capability/permission failures and separate reminder intent from OS scheduling. Actual delivery depends on the platform. | First release; PD-13/14 |
| FR-LOCAL-01 | Core use requires neither an account nor connectivity. Local identity is independent of future remote authentication. | First release; PD-16 |
| FR-LOC-01 | English/Persian UI, LTR/RTL, Gregorian/Jalali selection and display; localization is distinct from recurrence/calendar semantics. | First release; preceding approvals |
| FR-RECOVERY-01 | Portable local backup/restore preserving identities, relationships, rules, goal revisions and history. Validate before publication; failure must not destroy the live dataset. Do not include credentials/keys/platform notification IDs by default. | First release; PD-15 |
| NFR-PLAT-01 | Android first, Windows validation, early web feasibility; retain architectural compatibility with iOS/macOS/Linux. Capabilities need not be identical. | PD-01 |
| NFR-DATA-01 | Atomic or explicitly recoverable mutations, referential integrity, deliberate production migrations. Fresh SQLite development data is allowed; existing Hive data/backups remain untouched. | Phase 6 |
| NFR-ARCH-01 | Feature-first, pure Dart domain, explicit dependencies, clear state ownership, pragmatic abstractions and incremental validation. | Phase 6 |
| NFR-SEC-01 | Threat model and recovery requirements precede encryption selection. Never activate unsafe legacy key rotation. | PD-20 |
| NFR-QUAL-01 | Meaningful automated tests for integrity, repositories, reactive updates, timers, goals and migrations; separately validate platform runtimes. | Phase 6 |

## Scheduling decision register

The FR rows above remain authoritative. **S1, S2, S3 and S6 were approved for
Phase 7.4-B.** Phase 7.4-C approves the same independent schedule definition
capability for saved subtasks as for tasks (S7); no inheritance is introduced.
Phase 7.5-B finalizes S4: shift by the actual gap length and retain the earlier
overlap instant. S5 occurrence-action remains proposed except where it
restates existing approvals; S8 was approved on 2026-12-11 (see below). B/C/5/6 denote
phases 7.4-B, 7.4-C, 7.5 and 7.6.
Architectural mechanics and migration limits are in [AD-24](adr/024-scheduling-temporal-model.md).

Phase 7.5-D-R1 approves requiring an explicit named historical timezone
when an edit must resolve previously unmaterialized follow-device history
without a recorded zone. Do not infer that zone from the current device.
Preserve stored historical placements and distinguish recorded placement
information from explicitly supplied projection context.

| ID / first dependent work | Approved policy or proposed default | Alternative and consequence |
|---|---|---|
| S1 Shape / B | Once or repeating; date-only is a floating civil day, point is a local minute, range has explicit local end on same or following day, strictly positive after resolution. Disallow sub-day steps for date-only. Show a projection error if a DST adjustment collapses/reverses a range. Minute/hour ranges preserve nominal wall duration; see the approved 7.5-F-R1 clarification below. | Elapsed-duration ranges preserve minutes across DST but move the displayed end; arbitrary multi-day ranges need a wider editing/query contract. |
| S2 Grammar / B | Every N days/weeks/months/years from anchor. Weekly uses ISO Monday-based weeks and nonempty weekday set (editor initializes anchor weekday); no dates before anchor. Monthly/yearly use original anchor components, no nth-weekday selectors. Interval = positive N plus one unit; minutes/hours advance nominal wall minutes, larger units use calendar steps (weeks on anchor weekday). No mixed units/selectors. | Elapsed sub-day steps keep exact spacing across DST/travel but not wall time; configurable week origin or compound rules change which slots exist. |
| S3 Termination / B | Unbounded, positive count **or** inclusive last civil date in the rule calendar, never before anchor. Count valid nominal slots before manual skips/moves; invalid SKIP dates do not consume count. A valid anchor matching selectors counts. A split defaults to remaining count (prefix slots already consumed) or retains original end; show new limit before save. | Counting attempted or actually performed events changes end date after invalid days/skips; allowing both limits needs an earliest-limit rule. |
| S4 Calendar/zone edges / C,5 | Offer SKIP initially, always persist the explicit per-rule choice; CLAMP means last valid day of that month. Shift by the actual gap length (02:30 → 03:30 for a one-hour gap). Choose the earlier UTC instant on overlap; do not generate an extra slot. Distinct nominal slots that project together stay distinct. | First-valid-minute gap handling was rejected because it bunches events at the transition. Do not assume one-hour changes. |
| S5 Lateness / C,5 | Derive missed for still-planned slots after point start, range end, or end of civil day in the effective zone for a date-only slot. Allow late completion or explicit skip. Never auto-complete, auto-skip or manufacture time. Freeze elapsed placements when reevaluating follow-device rules; only future unprotected placements move. | Persist automatic missed transitions or rebase past unattended slots: results depend on wake/travel history and require recovery rules. For reminders later, default no retroactive delivery; catch-up would need age/dedup limits. |
| S6 Bulk edits / B,C | Keep completed/activity-linked slots and explicit exceptions. Match unchanged original slots only; when a change removes an overridden slot or correspondence with retained history is ambiguous, block the edit and identify conflicts; allow choosing a later split. No silent discard. For whole-series edits preserve elapsed slots, change current/future editable slots only. | Let users explicitly reconcile each conflict, or rewrite unattended past slots: more UI or a different historical agenda. |
| S7 Subtasks / C | A saved child can have its own full schedule rules, independently of its parent. A parent edit does not reschedule the child. No inheritance is introduced in 7.4-C. | Restrict children to once-only, or introduce explicit inherited defaults; neither was selected. |
| S8 Goal target attribution / 6 (approved) | Bind an occurrence-scoped goal revision on first relevant associated activity for that goal/slot; until then show the current target as a preview. Persist binding atomically with first quantity/time activity. Retain the binding through corrections. Existing activity without a binding requires explicit historical target selection before reporting attainment. See the approved clarifications below. | Binding on materialization, screen read or by inferred date is not approved. All actual progress is retained and never implies completion. |

## Other unresolved policies
- Reporting semantics for overlapping time (resolved by the Phase 7.15 decision
  register below; implementation remains pending).
- Goal unit changes, scope conversion and revision policies outside approved S8.
- Destructive deletion cascades remain deferred. Phase 8.1 adopts the bounded
  lifecycle, attribution and estimate rules below. Reminder-specific decisions
  need not block schedule storage.

These do not block unrelated foundation work. Implementations must not silently
turn proposals into product requirements or perform destructive cascades.

## Phase 8.1 work lifecycle, attribution and effort

| ID | Behavior |
|---|---|
| FR-LIFE-01 | Cancel and explicitly reopen an exact task or subtask. Cancellation blocks new timers, schedule execution and new goal activity. Stop every running or paused timer for that exact target using the clock-aware timer workflow before committing. A parent review presents independent subtask consequences, and those children retain their separate execution. Completion, linked occurrences, time and goal revisions remain available. Reopening returns cancelled work to Pending. |
| FR-LIFE-02 | Archive a task without changing its completion status. Archived tasks are accessible in the dedicated list filter and from historical records. Archive and unarchive require explicit review. Retire existing schedules and future reminders for the affected target on the recorded boundary. Reopening or unarchiving restores task eligibility. An explicit new schedule is required to resume scheduled execution. Preserve the old rule and recorded placement evidence. |
| FR-HIST-02 | Capture project, category and tag identities and labels at the start of each new timer segment, including resumed segments. Subtasks use their parent membership at that instant. Legacy and retrospectively recorded manual entries have unknown original attribution. Associated stopped time may be explicitly reassociated to the target’s current membership with a reason, timestamp and retained original and prior revisions. Use the resulting attribution for time reports, separately from live organization filters. |
| FR-EFFORT-01 | Estimate optional positive minutes for an exact saved work target. The current estimate is a lifetime budget for all directly associated work, recurring or unscheduled. Apply it once to the target. Child comparisons use their own estimates and effective closed time. Exclude children from the parent and standalone records from all targets. Use the canonical additive time sum with corrections. A missing estimate stays unknown. Period reports retain clipped actuals and show the lifetime comparison separately when the user chooses an exact target. Versioned occurrence budgets and historical period plans remain outside this increment. |

These rules preserve the independent child, time-accounting and goal revision
contracts. A retired series keeps cached elapsed placements and linked or
completed occurrences. A cancellation or archive review retires the ongoing
range, current floating day, and future placements. Timed cutoffs use the
captured instant and floating rows use a civil day. Native reminder cleanup
follows committed eligibility through the existing reconciliation worker.

## Approved Phase 7.8 portable recovery policy (2026-12-12)

PR1–PR8 refine FR-RECOVERY-01, NFR-DATA-01 and NFR-SEC-01. The first release
supports full offline backup and replacement with stable identity and historical
records, explicit active-timer resolution and recovery on a fresh supported
installation. Require password-based authenticated encryption, exclude plaintext
exports and disclose that forgotten backup passwords cannot be recovered. Final
cryptographic parameters and resource limits require dependency evaluation and
representative platform benchmarks.

Restore revokes the authority of pre-restoration work across identical IDs and
revisions. Authenticate and semantically validate the entire archive before
canceling native reminders. Preserve durable cancellation uncertainty and
recover eligible original reminders after pre-commit failure. Reconcile imported
intent after commit under current permissions and keep reminder status separate
from data success. Android system backup, restoration and transfer must not
bypass these safeguards. [Approved policy register and release gates](adr/027-portable-recovery.md#approved-policy-register)

## Approved Phase 7.7 reminder policy (2026-12-12)

These decisions refine FR-NOT-01. [AD-26](adr/026-reminder-reconciliation.md) records the implementation boundaries and operational limits.

| Policy | Approved behavior |
|---|---|
| R1–R2 | Definitions belong to an exact saved schedule, local profile, and independently scheduled task or subtask. Allow multiple distinct definitions and reject identical configurations. |
| R3–R4 | Points support at start and before start. Ranges also support at end and before end. |
| R5–R6 | Date-only timing requires an explicit local hour and minute on the effective civil day in the authoritative named scheduling zone, with S4 gap/overlap behavior. No implicit wall time or current device zone. Relative offsets use integer elapsed minutes from resolved UTC boundaries. Invalid arithmetic or unsupported temporal limits fail explicitly. |
| R7–R8 | Defaults are disabled until configured, including on migration. Use authoritative committed effective occurrences and existing recurrence. |
| R9–R11 | Each exact stable occurrence inherits defaults, disables all, or replaces the full configuration. Moving keeps its override and recalculates from its effective placement. |
| R12–R15 | Preserve applicable defaults through revisions and splits and preserve overrides using accepted identity/correspondence rules. Block ambiguous overrides and incompatible shape changes. No parent/subtask reminder inheritance. |
| R16 | Only eligible committed planned occurrences can produce future requests. A planned active range or date-only occurrence may produce remaining triggers. Completion, skipping, cancellation and retirement remove pending requests. Restoration and reopening may regenerate future requests. Placement moves change timing. Goal attainment, activity history and timers do not independently suppress reminders. |
| R17–R18 | Install only strictly future triggers relative to the captured clock. No application catch-up. OS delivery delay is separate. |
| R19–R21 | Permission restoration, startup and resume reconcile eligible future requests and recover incomplete operations. Refresh future follow-device placements through scheduling; preserve fixed zones and protected history. |
| R22–R23 | Platform acceptance does not indicate delivery, viewing or action. Snooze and advanced actions are deferred. |
| R24 | Prefer authorized exact Android scheduling. Fall back automatically to supported inexact scheduling when ordinary notifications are allowed and exact permission/capability is unavailable. Recheck capability after exact rejection and surface approximate precision, blocked permission, unsupported capability, pending reconciliation, outside-window and failure states. Preserve intent and avoid duplicate installation during capability changes. |
| R25 | Permission requests are contextual and user-initiated. No automatic prompts or settings launches and no unrelated privileges. |
| R26–R27 | Bound horizon, work and platform capacity. Replenish within documented lifecycle limits and prioritize earliest instant with stable identity tie-breaking. |
| R28–R29 | Persist collision-safe device ID mappings and recover interrupted operations. Only the active local profile has eligible installed requests. Reject stale profile authority and reconcile previous effects while retaining all profiles' intent. |
| R30–R32 | Generic content by default; descriptive titles require future opt-in. Activation may navigate to the exact authorized occurrence after validating current authority. Stale references fail safely. Notification events never mutate completion, timers, activity, goals or historical bindings. |
| R33–R36 | Separate portable intent from device metadata, which is excluded from portable backups by default. Preserve intent and planning on unsupported targets. Commit intent before acknowledgement, keep OS effects outside transactions, and reconcile idempotently. Reminder changes never rewrite placement history, activity or goal history. |

## Approved future capability requirements (2026-12-07; updated 2026-12-10)

The user approved these capability families for future implementation. They
are not first-release acceptance criteria, detailed implementation contracts or
permission to expand the current milestone. See [PRODUCT_VISION](PRODUCT_VISION.md)
for intent, examples and policy questions. FV identifiers are introduced here
for traceability; detailed requirements and delivery allocation remain open
except the explicit second-major-release-or-later classification for FV-AI-01.

| ID | Approved future scope | Detailed decisions required before implementation |
|---|---|---|
| FV-FOCUS-01 | Configurable focus sessions, including Pomodoro, work/rest periods and cycles, integrated with existing work/time records. | Transition, pause/skip, restart, notification, work/rest attribution and timer ownership policies. |
| FV-MEASURE-01 | Workflow-specific custom measurements, units, ratings and counters beyond duration alone. | Value types, precision, scope, input frequency, revisions, historical units and missing values. |
| FV-MEASURE-02 | Performance metrics including focus quality, distractions, completed subtasks and planned-versus-actual effort. | Derived versus manual values, planned effort definition, aggregation, overlap, denominators and correction semantics. |
| FV-CHALLENGE-01 | Optional personal behavioral challenges: abstinence, upper limits, positive habits, replacement activities, consistency and gradual improvement (e.g. avoiding doomscrolling). Support self-reported check-ins and distinguish unknown evidence from success; usable without rewards or accounts. | Rule/evaluation semantics, period/calendar/zone, evidence and missing values, exceptions/rest, check-ins/corrections, lifecycle, privacy/consent, and any optional measurement or reward integration. Automatic monitoring and blocking are not authorized. |
| FV-BANK-01 | Earn, accumulate and spend configurable personal leisure/reward credits. | Eligible activity, rates, rounding, balance/spending rules, corrections, reversals and reward-rule changes. |
| FV-GAME-01 | Optional personal gamification: points/XP, levels, badges, progress, milestones, streaks and rewards. | Eligibility, thresholds, rest/flexible streak rules, recalculation, opt-out and correction behavior. |
| FV-GAME-02 | Collaborative gamification: group challenges, competitions and shared achievements. | Explicit participation, privacy, permissions, fairness, synchronization and conflict handling. |
| FV-ANALYTICS-01 | Advanced analytics and personal insights on productivity, consistency, focus and outcomes. | Metric definitions, historical attribution, time windows, overlap semantics, privacy and display. |
| FV-AI-01 | Optional AI-assisted conversational scheduling and natural language planning in English/Persian; editable structured drafts, advisory planning and later optional insights. Second major release or later; not a first-release criterion; not implemented. Four conceptual maturity levels in [PRODUCT_VISION](PRODUCT_VISION.md). Offline-first deterministic NLP preferred, then optional on-device AI; affordable, suitable hybrid/remote AI only later. | Detailed supported intents, ambiguity/availability/conflict/priority/optimization policies, permission and confirmation granularity, privacy/consent, history/personalization, model/provider evaluation, cost controls, UX/accessibility and failure/recovery policies. Autonomous or collaborative execution requires separate approval. |

Sustainable productivity is a product principle: avoid harsh streak penalties,
mandatory scoring and pressure to maximize raw hours. Rest and necessary breaks
must not depend on earning credits. Do not couple gamification to authoritative
completion or alter history through rewards. Use existing data where possible
rather than requiring duplicate manual measurements. The concrete mechanisms
for these principles remain subject to feature-level design approval.

FV-AI-01 binding future guardrails: AI is optional and disableable; core
first-release behavior remains available offline without AI, mandatory remote
identity or paid service. No AI service failure may prevent startup or core
work. Interpret ambiguous requests through clarification, not silent execution.
Use editable proposals, deterministic application validation, consequence review,
explicit user authorization/confirmation, stale revalidation and existing
transactional commands. Preserve owner scope, revision/history/correction
integrity, privacy and data minimization; users may inspect, edit, reject or
manually execute proposals. Do not equate AI output, incomplete evidence or
invented metrics with committed facts. No autonomous execution, model/provider,
new schema, data-retention default, remote processing permission or implementation
is approved by this requirement. See [ARCHITECTURE](ARCHITECTURE.md) for future
integration boundaries and [PRODUCT_VISION](PRODUCT_VISION.md) for examples and
proposed levels. The original FR/NFR register and acceptance gates are unchanged.

## Deferred and excluded
Accounts, Supabase integration, synchronization/outbox processing, multi-device
reconciliation, invitations and collaboration are later work. The FV capabilities
above are approved future scope, not current implementation. Advanced long-term
goals, journals and dashboards remain deferred; basic TaskGoal and basic history
are not. No Hive importer is authorized. No destructive data reset is authorized.

## 7.5-F-R1 approved clarification of S1/S2 (2026-12-11)

For minute/hour intervals, the anchor's explicit same-/next-day end defines a positive nominal wall-minute duration. Translate both endpoints by the same nominal delta for each slot, including civil-day carry. Independently resolve both endpoints using S4; retain the explicit error on nonpositive elapsed placement. Do not treat nominal duration as elapsed UTC duration. Count and inclusive termination use the original start, and identity remains unchanged. An already permitted anchor duration over 24 hours can produce an end two civil dates after a translated start; overlap queries must include it. The standalone rule and move destination still accept only explicit same-/next-day endpoints. Report an unrepresentable move seed without guessing or truncation; arbitrary multi-day move intent is not approved by this correction.

## Approved S8 historical goal attribution (2026-12-11)

- S8.1–2: one immutable binding per exact goal and occurrence pair; duration
  and quantity bind independently. A slot with no relevant activity and no
  binding previews the current target; reads and materialization never bind.
- S8.3–5: bind duration at committed timer start or committed manual time
  entry, including explicitly switched starts; bind quantity at first valid
  quantity entry. Binding and first activity commit or roll back together.
- S8.6–8: target revisions do not rewrite bindings. Corrections retain the
  original occurrence and entry revision, including older mixed-revision
  quantity history; zero net progress does not erase the binding.
- S8.9: activity predating the goal or binding schema has no inferred
  historical target. Expose actual progress but not attainment until the
  user selects a retained revision. New time remains recordable; new
  quantity entries for unresolved legacy buckets require reconciliation;
  historical corrections remain available. No existing records are rewritten.
- S8.10–12: attainment never completes work; no inferred attribution from
  dates, proximity, overlap or parent relationships. Stale selections and
  competing writes resolve transactionally or fail visibly. First new
  quantity uses the current observed revision; subsequent new quantity uses
  the bound revision. Timer/manual writes without a target preview bind the
  current revision inside the transaction. Existing session resumes never
  change their association. Presentation selection handling follows in 7.6-B/C.
- New explicitly associated late activity may use completed occurrences
  without changing completion. Skipped, cancelled or retired slots cannot
  receive new activity; no implicit restoration. Existing correction/history
  associations remain protected. Other S5 decisions are not finalized here.
- Continue arithmetic sums of effective recorded intervals and overlap
  warnings; profile-wide overlap reporting, unit conversion, scope conversion,
  archival/deletion and historical reassociation remain deferred. Standalone
  and unlinked cumulative workflows are preserved.

## S8 implementation evidence (2026-12-11)

The approved S8 behavior is implemented at repository and persistence level in
7.6-A-R1 and accepted locally on reviewed source and automated test evidence.
See [7.6-A](development/milestones/7.6-A.md). This status does not amend S8 or
finalize other S5, unit, scope, overlap or historical reassociation policies.
Occurrence selection and attainment presentation remain separate 7.6-B/C work.


## 7.6-B candidate evidence

The published A-R1 foundation was verified at `4a813e8f0a93f042255e91db9c63864b42839b34`. The B candidate wires explicit calendar occurrence IDs to activity commands and retains S8 authority. This is implementation evidence pending local validation, not a change to any approved policy. No goal-management scope, historical reassociation or new attainment behavior is authorized.


### 7.6-B-R3/R4 diagnostic evidence and R5 candidate (2026-12-11)

R5 preserves the accepted requirements and S8 policies. The shared compact navigation must keep all five destinations accessible without a horizontal overflow; R5 adds a production-route regression for this requirement. No new business policy or capability is introduced.


## 7.6-B-R7 — consolidated activity workflow completion (2026-12-11)

R7 proposes the remaining approved S8 workflow interfaces, without changing any policy: explicit target-first occurrence choice, task-only/standalone activity remains available, persisted placement labels are read-only, and new scoped writes compare the selected token inside their enclosing transaction. Protected historical associations, retained revisions, corrections and independent occurrence completion remain unchanged. Discovery is explicitly bounded; it never binds goals. R7 execution evidence is pending.

## 7.6-B-R10 — final local acceptance (2026-12-12)

This section supersedes earlier pending candidate and validation status; preceding entries retain historical evidence.

Explicit target/occurrence selection is available from Calendar, task and subtask controls, target/global history and target goals. The selected owner, target, series revision, original identity, placement, execution state and durable exception version are checked within the enclosing transaction for new activity. Timer identity includes the occurrence; manual records retain their independent actual interval; quantity records use the retained revision and exact minor units. Corrections and timer transitions preserve the original association. Owner-scoped retained reference labels show stored placement and move evidence, with explicit unavailable states. Task-only and standalone paths remain supported; activity or attainment never implies completion. No schema v7, generated Drift, recurrence engine or existing S8 binding repository changes.

Developer-executed R10 evidence was independently reviewed: 392 full unit/widget passes (25 s), 89 focused passes (18 s), six targeted passes across four serial commands, one native Windows integration pass, zero analyzer issues, and no-write formatting of all 26 Dart files (zero changes). All 13 commands exited zero; 26 command-log hashes, seven native exit records and 37 formatted payload hashes matched. Targeted and focused counts overlap the full suite. No independent SDK rerun is claimed.

This records implementation evidence against S8; it does not change S8 policy, approved requirements or future scope. Full goal management, attainment and historical reconciliation UI remain C.

## 7.6-C | Goal management and historical targets | 2026-12-12

Local implementation evidence for FR-GOAL-01–03 and S8. Saved tasks and subtasks expose both initial scopes, fixed-unit quantity and whole-minute duration targets, immutable revision review and current cumulative comparisons. Per-occurrence cards distinguish preview, bound and unresolved activity. A retained revision must be explicitly chosen and confirmed before unresolved attainment is available. Saved history offers a separate corrections and reconciliation route. No new eligibility, conversion, completion or attribution policy.

See the [local candidate record](development/milestones/7.6-C.md) for scope, verification and remaining gates.

## 7.6-C-R1 | Historical local acceptance before publication | 2026-12-12

Implementation evidence for FR-GOAL-01–03 and S8 is independently accepted locally for Phase 7.6-C through R1, including C-01. Saved tasks and subtasks support one duration and one quantity definition across the available scopes. Revisions preserve historical targets. Unresolved progress remains visible without an attainment verdict until explicit assignment. Returning to the original profile cannot revive a revoked assignment. The historical workflow does not restore skipped or cancelled slots or authorize new activity. Goal attainment never changes completion.

This records acceptance of existing behavior. Product policies, future capabilities and release prerequisites remain unchanged.

[Reviewed integrity manifest](development/manifests/7.6-C-R1-reviewed.json). Publication remains pending.

## Phase 7.6 Integrated Acceptance (2026-12-12)

Phase 7.6 Integrated Acceptance is approved as **PASS** at published C-R1 [66fd7a0](https://github.com/TheNullest/zamaan/commit/66fd7a01cec20eb67b888e6246b17bded83eb9ad) on `feature/presentation-layer`. The [integrated traceability](development/milestones/7.6-IA.md) covers FR-GOAL-01–03, approved S8 and the applicable cross-feature requirements. The approved portions of S5 continue to apply and its remaining proposals retain their status. The earlier C-R1 note records local acceptance before publication.


## Phase 7.14 — approved occurrence and deadline policies (2026-12-14)

The user approved P01–P16 together in the development conversation. This approval
is product scope, not an engineering or release acceptance. P03–P10 finalize the corresponding S5 lateness, early/late completion, no
automatic transitions and historical placement rules. Explicit missed-skip
eligibility and restoration still require a safe interpretation of S5/S6.

| ID | Approved behavior |
|---|---|
| P01–P02 | Explicit occurrence completion, independent of task state; reopen to planned without removing recorded activity. |
| P03–P05 | Derive missed for planned, unsuppressed slots after point start, range end, or the end of their floating civil day. |
| P06–P08 | Permit explicit late and early completion; never auto-complete or auto-skip. |
| P09 | Finish associated running or paused timer sessions before completing the occurrence. |
| P10 | Preserve elapsed placements during timezone changes. |
| P11 | Reconcile pending reminders after completion/reopening; only eligible future requests on reopening. |
| P12–P15 | One optional independent deadline per task/subtask, date-only or timed, derived overdue independent of completion, Gregorian/Jalali entry and display. |
| P16 | An occurrence completion does not terminate the recurring series. |

7.14-A is the schema-v8 execution and missed-display candidate. A completion or
reopening retains the recorded placement (including an early-completed slot),
without rewriting activity, goals, parent status, other occurrences or schedule
rules. Strictly after a timed boundary is missed; a floating date uses the current
civil day. Legacy rows remain outside the derived missed classifier. Current
manual skip protection remains unchanged in this candidate; safe explicit
missed-skip behavior and independent deadline persistence/editing are still to
be implemented in 7.14-B. No production acceptance or other unresolved policy
is implied. Generic snapshot ABA, archive/delete and cross-target completion
rules remain open.

## Phase 7.14-A R2 — scoped implementation review

The approved P01–P16 policy register above remains authoritative. Local engineering acceptance of checked occurrence completion/reopening, retained placement, timer eligibility and derived missed labels is **CONDITIONAL PASS**. This does not finalize implementation of explicit missed-skip/restoration or independent deadlines; these remain 7.14-B work. The retention of even an early-completed/reopened placement is deliberately conservative, and is verified against conflicting series edits. No new product-policy approval or native release acceptance is implied. See [7.14-A](development/milestones/7.14-A.md).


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

Independent deadline persistence, editing and migration/recovery remain pending.


## Phase 7.14-B1 — reviewed local engineering acceptance (2026-12-15)

Scoped conditional engineering acceptance: 180 focused and 520 full unit/widget
passes (focused included; recovery-native excluded), zero analyzer issues,
reviewed source and log integrity. The earlier pending candidate wording is
historical. Historical suppression/restoration is limited to verifiable base
placements without linked work; no move intent or recorded activity is erased.
Independent deadlines, migration/recovery compatibility and integrated 7.14
acceptance remain open. No schema or generated code changes, new native
qualification, future feature implementation or publication authorization.

## Phase 7.14-B2 — independent deadline candidate
P12–P15: one optional deadline per saved task/subtask, independent of recurrence,
completion, activity and goals. Date-only uses the common floating civil-day axis
and becomes overdue the next civil day; timed uses explicit fixed named-zone
wall-minute intent, resolved once via the existing offline DST policy (shift
forward through gaps, earlier overlap instant). Timed overdue is strictly after
the stored instant. Both Gregorian and Jalali input convert to the same ordinal;
UI locale chooses the displayed calendar, with Gregorian fallback outside the
supported Jalali interval. Travel and dataset updates never silently change a
stored deadline. Explicit device-zone capture selects a fixed zone, not follow-
device behavior. Clearing/deleting the deadline never changes other work; explicit
target deletion cascades only its dependent deadline. Saved-target editing is a
separate confirmed Save action, not an unsaved task draft. No automatic reminders,
missed-state writes, completion transitions or new future capability are implied.

## Phase 7.14-B2 R3 — reviewed local engineering acceptance (2026-12-15)

P12–P15 deadline behavior above is implemented and conditionally accepted for
local engineering. Date-only overdue uses the following civil day, timed uses
the stored UTC instant, independent of completion; the saved-target scope and
fixed-zone semantics remain unchanged. No notifications, auto-completion, or
future capability approval is added. Integrated scheduling and release gates
remain open. [Evidence](development/milestones/7.14-B2.md).

## Phase 7.15 time accounting and clock recovery — decision register

The Phase 7.15 continuation authorizes the following bounded policies. The
implementation status is maintained separately in ROADMAP and milestone evidence.

| ID | Policy |
|---|---|
| TA-P01 | Preserve original historical segments and append-only corrections. |
| TA-P02 | Ordinary timer transitions must not create overlapping or chronologically reversed original segments within the same session. |
| TA-P03 | Use monotonic time for live display and UTC boundaries for persisted history. |
| TA-P04 | Detect significant forward/backward clock changes; UTC-neutral timezone/DST changes are not anomalies. |
| TA-P05 | Retain detected unresolved anomalies across application restarts. |
| TA-P06 | Never automatically invent, discard, or silently correct uncertain time. |
| TA-P07 | Provide explicit recovery: restore/revalidate the clock, review and resolve the interval, or close without crediting its uncertain duration. Preserve evidence. |
| TA-P08 | Preserve normal restart continuity; distinguish reconstructed wall-clock duration from independently verified elapsed time. |
| TA-P09 | Keep manual overlaps permissible and visible as warnings. |
| TA-P10 | Preserve existing historical overlaps; do not silently repair them. |
| TA-P11 | Report arithmetic recorded duration and unique coverage separately. |
| TA-P12 | Duplicated coverage equals recorded duration minus unique coverage. |
| TA-P13 | Preserve existing duration-goal accounting and occurrence bindings; unique coverage is reporting only. |
| TA-P14 | Period reports intersect effective intervals with the selected period. |
| TA-P15 | Use device-local civil-day boundaries, respecting DST and equivalent Gregorian/Jalali periods. |
| TA-P16 | Refresh relative date filters when the civil day changes or the app resumes. |
| TA-P17 | Keep open intervals separate from authoritative historical totals. |
| TA-P18 | Preserve profile isolation, explicit switching, atomic transitions and portable recovery compatibility. |

TA-P01–TA-P18 do not authorize any future capability family. A1 is a v9
implementation candidate for the original-segment resume fence and read-only
clock review. Durable anomaly evidence, explicit uncertain-interval resolution,
and the expanded reports are not implemented by A1. Historical overlap repair
is not implied. Existing report labels and start-date filtering remain in force
until the reporting increment is implemented and reviewed.

## Phase 7.15-A1 R4 — reviewed local engineering acceptance

The bounded A1 implementation of the original resume fence and process-local
clock review is conditionally accepted. TA-P01–TA-P18 remain the approved
policy register, not a claim that every policy is implemented. Durable anomaly
resolution, restart provenance and period/overlap reporting remain outstanding.
See [milestone evidence](development/milestones/7.15-A1.md).

## Phase 7.15-A2 — durable clock review candidate

TA-P01–TA-P18 remain the approved policy register. The bounded A2 candidate
records first restart provenance and each detected unresolved anomaly on the
exact original timer segment. Revalidation requires the same live anchor that
observed the incident; an unresolved incident surviving process replacement
requires an explicit terminal decision. Terminal resolution stops the session:
zero credit closes at its original start; positive credit uses a user-confirmed
end and retained reason. Previously closed segments, goal bindings and corrections
are unchanged. Confirmed and reconstructed time are not independently verified
monotonic measurements. Historical correction and overlap warnings remain intact.
No automatic duration invention, profile switching, future capabilities or
release approval. An abrupt termination before evidence commit or an unobserved
clock change outside the process cannot be proven from SQLite alone.


## Phase 7.15-A2 R3 — reviewed local engineering acceptance

The bounded durable-clock recovery implementation under TA-P01–TA-P08 and
TA-P18 is conditionally accepted on developer-host unit/widget evidence.
Explicit resolution and provenance preserve prior originals, corrections
and goal attribution. The approved TA-P01–TA-P18 register is unchanged.
The B reporting requirements and existing release gates remain outstanding.
[Evidence](development/milestones/7.15-A2.md).


## Phase 7.15-B — historical accounting candidate (2026-12-16)

TA-P11–TA-P17 candidate: History selects effective intervals intersecting the
selected local period, retains full row/audit boundaries, and clips its closed
sum. Reports expose recorded, unique and duplicated coverage; overlap counts
remain arithmetic in goals and history records are never rewritten. Open rows
are informational, zero-credit closes remain visible, and confirmed/recovered
closed intervals retain A2 evidence. Gregorian civil range entry and Jalali
labels represent the same period. Relative periods refresh at civil-day checks
and resume. This is not new advanced analytics or a release claim.


## Phase 7.15-B — reviewed local engineering acceptance (2026-12-16)

The scoped TA-P11–TA-P17 implementation is conditionally accepted on developer-
host engineering evidence. The policy register is unchanged. History selects
intersecting effective intervals while preserving full records; closed sums
are clipped. Reports distinguish recorded, unique and repeated coverage;
open intervals remain separate, and zero-credit records remain visible.
Gregorian entry and Jalali display select the same civil dates. Whole-second
metrics truncate independently; exact arithmetic precedes display formatting.
Goal accounting and earlier lifecycle/recovery policies are unchanged.
[Evidence](development/milestones/7.15-B.md).


## Phase 7.15-IA — integrated engineering acceptance (2026-12-16)

TA-P01–TA-P18 are conditionally accepted for the scoped integrated
developer-host engineering evidence at the published B checkpoint. Policies
and future-capability approvals are unchanged. Physical timezone transitions,
native Android, production recovery and representative capacity remain
unqualified. The report union does not replace goal accounting. [7.15-IA evidence](development/milestones/7.15-IA.md).


## Phase 7.16-A — goal completeness and localized quantity input candidate

FR-GOAL-01–03 and FR-LOC-01 remain the authority. Cumulative quantity corrections
use the existing append-only signed-record policy, retaining original revision
and scope; negative aggregate is forbidden. New cumulative activity admits the
current target revision, not a stale draft; matching retry remains idempotent.
No automatic completion, conversion formula, inferred historical binding or
future family is authorized. Persian and Arabic-Indic numerals with either
period or Arabic decimal separator map to the existing exact input grammar;
no grouping or rounding. The candidate does not change application locale or
calendar preference policies. Host evidence pending.


## Phase 7.16-A R1 — reviewed local engineering acceptance (2026-12-16)

The scoped FR-GOAL-01–03, FR-HIST-01 and FR-LOC-01 candidate is
conditionally accepted on developer-host unit/widget evidence. Cumulative
quantity history exposes originals and explicit signed corrections; original
revision and scope are retained. The existing aggregate constraint and
immutable attribution remain authoritative. New cumulative activity rejects
stale revisions, and route authorization guards unit and quantity writes.
Persian and Arabic-Indic numeric input is normalized to exact minor units;
visible localized percentages are separate from canonical range semantics.
No change to completion, unit conversion, calendar semantics, or future
capability policies. Broader localization remains pending.
[Evidence](development/milestones/7.16-A.md).


## Phase 7.16-B — regional presentation preferences (2026-12-16)

FR-LOC-01 candidate: explicit local profile language (system, English, Persian)
and shared Gregorian/Jalali calendar display, independent of stored schedule
coordinates and goal/time arithmetic. Existing calendar/page keys remain
compatible. History and Reports may override the display in their own view;
changing the committed calendar resets that display override, not date filters.
No locale-dependent change to recurrence or completion policy. Native and full
translation acceptance remain open. [Milestone](development/milestones/7.16-B.md).


## Phase 7.16-B R2 — reviewed local engineering acceptance (2026-12-16)

Scoped FR-LOC-01 and FR-DISPLAY-01 engineering acceptance is CONDITIONAL
PASS. Profile-local system/English/Persian language and Gregorian/Jalali
display choices are independent of recurrence and business records. The
existing calendar/page storage key is retained. Settings and routed views
observe committed choices; History and Reports retain local overrides until
a new shared calendar is observed. Full translation completeness, native
accessibility and custom Jalali range entry remain unqualified. No change
to approved future capabilities or product rules.
[Evidence](development/milestones/7.16-B.md).


## Phase 7.16-IA — integrated engineering acceptance (2026-12-16)

Scoped FR-GOAL-01–03, FR-HIST-01, FR-LOC-01 and FR-DISPLAY-01 engineering acceptance is CONDITIONAL PASS for the implemented A/R1 and B/R2 workflows. This does not close full FR-LOC-01 translation completeness or custom Jalali range entry, nor native/production prerequisites. No product-policy or deferred-capability changes. [Evidence](development/milestones/7.16-IA.md).


## Phase 7.17-A — candidate (2026-12-16)

FR-TIME-02, FR-HIST-01 and NFR-DATA-01 retain their approved meaning. Scoped audit reads and owner checks enforce existing isolation and append-only history, without changing duration, recurrence, overlap or correction policy. No new capacity or acceptance threshold is approved. [Evidence](development/milestones/7.17-A.md).


## Phase 7.17-A — reviewed local engineering acceptance (2026-12-16)

**CONDITIONAL PASS** on reviewed developer-host execution: 44 focused and 547 full serial unit/widget passes (focused included; `recovery-native` excluded), zero analyzer issues, and no-write format of both Dart files. The full command took 187.97 seconds. This supersedes candidate status, not historical evidence. No independent Flutter rerun. Scoped history retains exact original/adjusted records and ownership checks. No change to approved time-accounting, goal, recurrence, recovery or future capability policy. Six Drift warnings remain in the full log; separate test databases were identified, not shared-executor corruption. Global History/Reports and quantity history remain unpaginated; generic profile ABA and lifecycle limits, full localization, native Android/accessibility and production recovery/capacity remain open. Schema v10 and archive v3 unchanged. [Evidence](development/milestones/7.17-A.md).


## Phase 7.17-B — bounded cumulative quantity audit (candidate)

FR-GOAL-01–03 and FR-HIST-01 retain full historical attribution and correction access. Paging changes presentation and bounded retrieval only; it does not change quantity arithmetic, revision authority, or completion policy.


## Phase 7.17-B — reviewed local engineering acceptance (2026-12-16)

**CONDITIONAL PASS** on reviewed developer-host execution: 46 focused and 549 full serial unit/widget passes (focused included; `recovery-native` excluded), zero analyzer issues, and no-write format of four Dart files. The full command took 185.48 seconds. This supersedes candidate status, not historical evidence. No independent Flutter rerun. FR-GOAL-01–03 and FR-HIST-01: bounded cumulative audit display does not change quantity arithmetic, immutable revision attribution, correction rules or independent completion. No approved product policy or future scope changes. [Evidence](development/milestones/7.17-B.md).


## Phase 7.18 — integrated functional acceptance candidate (2026-12-16)

Final first-release engineering traceability is reviewed against the approved requirement families; no product policy is changed. Add a combined FR-SCH-01, FR-TIME-01/02, FR-HIST-01, FR-GOAL-01–03 and FR-RECOVERY-01 regression with explicit completion, original activity retention and the real report projection before and after authenticated replacement. FR-LOC-01 remains incomplete; FR-NOT-01 native delivery, NFR-PLAT-01, NFR-SEC-01 and production qualification remain open. No future-capability authorization. Validation pending. [Milestone and acceptance matrix](development/milestones/7.18.md).


## Phase 7.18 — reviewed integrated engineering acceptance (2026-12-16)

**CONDITIONAL PASS** for the scoped integrated developer-host engineering acceptance. The named integrated test passed, and the fresh full serial unit/widget suite passed all 550 tests (one focused case included; `recovery-native` excluded). One Dart test file formatted; no-write format reported zero changes; `flutter analyze --no-pub` found zero issues. Full command elapsed 185.64 seconds. No independent SDK rerun is claimed. The actual repository-to-authenticated-archive-to-report regression verifies retained occurrence identity, independent completion, historical goal bindings and revisions, signed quantity corrections, original timer and corrected interval, overlap warning, replaced destination owner and foreign keys. Before and after restore: 45 minutes recorded, 40 unique, 5 duplicated, 15 timer and 30 manual. Gregorian/Jalali report display selection does not change totals. Disposable stores and test file/gateway substitutes do not establish native delivery or production recovery qualification. No requirements or policy changes; remaining release gates in [7.18](development/milestones/7.18.md) remain binding.

## Phase 8.2 independent subtask archive

FR-LIFE-03 extends reversible archive to saved subtasks. Archive and restore
are explicit actions on the exact child. The child retains its existing status,
parent, completed activity, time corrections and goal revisions. Running and
paused timers must be resolved before archive. Existing child schedules and
their future reminders retire on the established lifecycle boundary. Restoration
makes the child eligible for fresh work and requires a new schedule for
scheduled execution. Parent and sibling execution follows their own lifecycle.

FR-HIST-01 and FR-HIST-02 retain the approved accounting and attribution rules.
History pages are ordered by effective start and stable identity. Counts and
clipped additive time cover the full filter even while the list shows one page.
FR-EFFORT-01 continues to represent the current lifetime estimate for the exact
target. Historical estimate revisions and date-specific plans need separate
policy before implementation.

## Phase 8.3 prospective effort revision and allocation

FR-EFFORT-01 lifetime estimates remain exact-target budgets. A changed explicit
save records its previous value, new optional value, revision and effective UTC
instant. Earlier v11/v12 values can remain current with an unknown effective
date. Clearing preserves the prior value. An out-of-order clock reading prevents
a changed save until the clock reaches the prior effective instant.

An optional positive-minute allocation can target a civil day or one eligible
saved occurrence. A dated report displays the current explicit allocations in
its selected period beside effective closed time for the exact target. Partial
allocation is visible through its allocated-day count. Occurrence effort
compares its own plan with closed time carrying that occurrence identity. Neither
allocation adds to the lifetime estimate, and the dated comparison excludes
occurrence plans. Child and parent comparisons are independent. Missing values
remain unknown. Scheduled duration and goal duration retain their own meanings.

Define overlap and attribution policy before supporting multi-day budget
proration, combined calendar-day and occurrence rollups, parent/child portfolio
budgets or historical as-of report controls.
