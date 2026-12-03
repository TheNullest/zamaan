# AD-24 — Schedule intent, projection and execution

Phase 7.4-A design accepted; S1, S2, S3 and S6 approved in Phase 7.4-B.
S4 finalized in Phase 7.5-B.
[Requirements](../REQUIREMENTS.md) own product policy and pending choices;
[roadmap](../ROADMAP.md) owns delivery status. AD-08, AD-10 and AD-23 remain
in force. Phase 7.5-A implements nominal calculation; Phase 7.5-B implements
temporal resolution. Phase 7.5-C implements revision/exception orchestration
and bounded materialization; future UI and background integrations remain separate.

## What persists, and who may change it

| Record | Identity, cardinality and lifecycle |
|---|---|
| Work target | Within one local profile, a task has zero or more single-level subtasks. Each saved task **or** subtask has zero or more schedules. Exactly one of the two target references is set; never infer a child schedule, timer, goal or completion from the parent. Agenda organization filters join a subtask through its parent. A deadline is a property of the work, not an occurrence generator. |
| Schedule | Stable ID and owner/target throughout its life; the current pointer identifies the latest edit, not necessarily the rule applicable to every slot. No retargeting or cascading deletes. |
| Schedule revision | One or more immutable numbered snapshots per schedule. Each holds calendar, nominal anchor, temporal shape and zone intent; once has no repeating rule, recurring has exactly one. A positive recurrence step, selectors, invalid-date policy and termination belong to this snapshot, not to the task. |
| Scheduled occurrence | Use the active **ScheduleOccurrence** model, not the legacy ScheduledOccurrence draft. Zero or more materialized slots per schedule; each has its own persistent ID and references exactly one source revision. Original nominal slot, effective placement and execution state are distinct. A once-only schedule yields one slot, not one slot per query. |
| Exception | At most one effective override per original slot: suppress it or replace its placement. Keep the original key even if moved to another day/window. Skipping is an explicit user action; rescheduling is not a completion state. Preserve the suppression when refreshing or rebuilding projections. |
| TimeSession | A session belongs to one profile and at most one matching occurrence; one occurrence may have many sessions. Standalone manual time stays unlinked. Actual segments/corrections are UTC history, never inferred from planned length. Starting/stopping time does not change occurrence or task status. |
| TaskGoal | At most one goal of each kind per exact target, independently scoped and revisioned. Many occurrence buckets can belong to one goal; this is not a new goal per slot. Quantity deltas retain goal revision and explicit occurrence ID; duration is summed from effective, closed associated segments. No inferred links by date, no progress counter on the occurrence and no automatic completion in either direction. |

Protect completed slots **and slots with activity** (including paused/running
sessions, corrections and quantity entries): preserve ID, key, revision, effective
placement and resolved zone on projection/series edits. Protection does not
prevent recording subsequent execution or an explicit completion. A user
command that conflicts with protected history fails rather than moving its
activity. No completion propagation or archival policy is implied.

## Generate in civil order; project only when necessary

1. Pick the effective revision for the requested original slots. Start at its
   anchor, not today's device date, the previous clamped date or the viewport.
   Enumerate once, daily by calendar day, weekly by selected weekdays in active
   weeks, monthly by original day, yearly by original month/day, or by explicit
   interval step. Keep calendar identity even when UI language/calendar changes.
   In particular, adding a Jalali year is not adding 365 days to a Gregorian
   timestamp. Use a tested bidirectional day-number conversion for ordering
   across calendars; reject unsupported years, never reinterpret them.
2. Keep the candidate's **original** calendar coordinates before SKIP/CLAMP:
   monthly January 31 clamped to February's last day still targets March 31.
   Date-only is a civil day (no synthetic midnight); a point has a wall minute;
   a range has two civil endpoints. Validate actual dates on one-time entry.
   For timed slots resolve each effective endpoint using a named zone's offline
   transition rules, not a numeric offset or the locale. Fixed retains its zone;
   device mode takes a named-zone snapshot for the batch. Reject unknown zones
   or unresolved device identity visibly. S4 shifts nonexistent wall times
   forward by the actual increase in UTC offset, not to the first valid wall
   time. Choose the earlier UTC instant on overlap. A resolved range that
   collapses or reverses is an error.
3. Keep the public occurrence ID opaque. Use a versioned original-slot key for
   lookup (e.g. segment origin + calendar + nominal Y/M/D + wall minute or
   date-only marker). Segment origin is stable across re-projection; do not
   include the current revision, UTC offset, current device zone, clamped
   day or exception destination as an identity component. Two original slots
   moved to the same instant remain distinct. Preserve pre-v4 opaque keys.
4. Apply exceptions by original key before filtering effective placements.
   Query both overrides moved into a window and originals moved out. Timed point
   membership uses [from, until); ranges intersect if start < until and end >
   from; date-only uses civil bounds, independent of display-zone midnight.
   Keep the existing start-window query contract for existing callers; add an
   agenda selection accepting civil **and** instant bounds for these semantics.
5. Generate on demand for the visible window, optionally prefetching adjacent
   windows. The horizon limits **work**, never eligibility or count. Page dense
   minute rules in bounded calculation pages (512 examined candidates per page);
   seek/count from the actual anchor, continuing via the last examined candidate
   even when all were suppressed. No infinite upfront expansion, permanent
   cutoff or deletion of history on cache eviction. Handle zone changes on
   resume/window refresh: recompute eligible pending projections, never actuals.
6. Calculate outside SQLite; capture owner, revision/segment, exceptions and
   zone snapshot. In a short transaction recheck the inputs, protected status
   and activity; discard stale work. Use the existing unique schedule/key index
   to retrieve the winning ID on retry/concurrent inserts, not blind replace.
   Matching replay is a no-op; conflicting identity fails. Commit before query
   notifications/command success. Refresh if device context changed mid-batch.
   Future reminder intent consumes committed occurrence ID + effective placement;
   permission checks, reconciliation and OS calls stay outside the transaction.
   Date-only reminder time, inheritance and catch-up are not inferred.

### Phase 7.5-A nominal engine

The [pure engine](../../lib/features/task_center/domain/services/recurrence_engine.dart)
accepts one saved rule and stable origin revision. Its half-open window uses
absolute civil day ordinals and, for timed slots, optional wall-minute bounds.
Membership uses the candidate's civil start after clamping. The result remains
an original slot: a February candidate clamped to the last actual day retains
its nominal day in the key. An inclusive end extends through the entire civil
date. Calendar conversion reuses the supported Gregorian and Jalali ranges
and supports conversion back to actual dates from absolute day ordinals.

Fixed steps and ISO weekly selectors seek directly from the original anchor.
Month/year steps use indexed months so a clamped date never becomes the next
anchor. When validity can change the rank of a count-limited SKIP rule, the
engine scans the relevant prefix in bounded pages rather than guessing rank.
Each page examines at most 512 candidates; the cursor advances past examined
candidates even if nothing is returned. Exceptions are not applied here, so
manual skips/moves still count as valid slots. The caller will select effective
segments and handle temporal resolution and materialization separately.

### Phase 7.5-B temporal resolution

The [pure resolver](../../lib/features/task_center/domain/services/schedule_temporal_resolver.dart)
accepts a nominal slot plus its effective rule and returns only a placement.
It reuses the Gregorian (1–9999) and Jalali (1–3176) day axis without
reconstructing an original key or assigning an occurrence ID. A floating
placement uses only its civil ordinal; timed placements carry UTC instants,
the exact resolved zone name and the effective local start day (which can
change in a dateline gap). A range's explicit same-/next-day end is based on
the nominal start day after calendar clamping, not the DST-adjusted start.
Both endpoints resolve independently before elapsed ordering is checked.

The domain scans offset periods in increasing UTC order over the finite set
of possible UTC instants for a wall coordinate. The first valid match wins
an overlap. A forward jump defines a half-open local gap; add the complete
offset difference, preserving the requested position in that gap. Neither
policy uses the device clock or assumes a transition is DST or lasts an hour.
The caller supplies one exact device zone name for the batch. Missing names,
platform-specific IDs without IANA mappings, and unknown names fail explicitly;
fixed inputs do not depend on the device snapshot.

Existing Dart calendar code suffices for civil conversion; Dart's local
`DateTime` and the existing dependencies do not supply named IANA transitions.
The [infrastructure adapter](../../lib/features/task_center/data/timezone/iana_schedule_timezones.dart)
uses the maintained Dart-team `timezone` package (pinned 0.11.2, IANA 2026e).
Its embedded `latest_all` variant contains 598 locations and names including
aliases and available historical data. Native and web use the same embedded
rules without HTTP, file loading, or an OS timezone database. As with IANA
data generally, pre-1970 history can be incomplete or approximate; an initial
offset is applied before the first recorded transition. The bundle does not
expand POSIX future rules. For zones with varying recorded offsets the adapter
rejects UTC instants from 2038-01-01 onward rather than silently freezing
the latest offset indefinitely. Constant-offset names are not subject to
that transition cutoff. This is a production release blocker, not a permanent
scheduling limit. Until Phase 7.5-G, a pinned package update must be accompanied
by its lockfile update and a review of the cutoff against transition vectors;
previously persisted occurrences are not changed by this service.

Phase 7.5-B tested offline data and projection, not platform discovery.
The editor still stores intent only.

### Phase 7.5-C occurrence materialization

The [schedule repository](../../lib/features/task_center/domain/repositories/schedule_repository.dart)
accepts one owned observed schedule and independent half-open instant/civil
bounds. It seeks each active original sequence, intersects its unmodified
coordinates with the segment cuts, and uses the phase 7.5-B resolver on eligible
slots only. A conservative offset/overnight envelope looks behind and ahead for
timed candidates; final membership uses actual effective placement. Skip rows
stay suppressed. Existing fixed moves keep their stored placement; device-mode
moves consult destination intent even when the original slot and the old
placement both fall outside the requested window.

An engine page examines at most 512 candidates, including empty prefix pages
needed for counted SKIP. A request examines at most 8,192 candidates across
64 active segments, and caps effective/move query rows, mutations and results
at 4,096 each. The materializer computes all pages first and sends one bounded
Drift batch, rather than committing a partial prefix. Over-budget requests
fail explicitly; smaller windows help with dense requests, but do not remove a
counted prefix or segment limit. No persisted cursor, migration or schema
change is needed. The v4 unique constraints remain the final duplicate guard.
Matching replay makes no writes; a competing change to rows, activity or
exceptions causes bounded replanning. Stale schedules and opaque legacy slots
fail instead of re-keying, and transaction failures roll back every page.

When device projection is needed, capture the OS identity and resample before
publication. On a changed name discard the plan and retry. A subsequent window
request is also the explicit refresh entry point; no UI or background observer
calls it yet. The OS and SQLite do not provide a shared atomic snapshot, so a
change after resampling will be picked up by the next request. Only future,
unprotected stored placements can rebase, and never into the past. Skips,
completion, time sessions, goal records and retained placements are unchanged.
Windows maps the active key using system ICU's CLDR territory-001 representative
(not an inferred offset or regional identity); unmapped/custom settings fail.
Android reports the platform zone ID. Web, iOS, macOS and Linux explicitly lack
discovery in this increment. The offline provider still enforces the 2038
variable-offset cutoff; discovery is not extended projection coverage.

### Phase 7.5-G extended timezone coverage (planned)

Complete this release-blocking milestone before the Phase 7.5-F temporal
correctness audit. The data adapter must use offline, versioned IANA rules and
interpret TZif POSIX footers or use an equivalent reliable approach to extend
future projection. Keep the approved gap and overlap policies in the domain.
Missing or unsupported rules must fail explicitly, without using the last
offset, UTC or the device timezone as a fallback.

Document how IANA releases become validated, reproducible application data.
Record the data version and supported range and run independent future
transition and boundary vectors for each update. An update must not re-key or
rewrite historical occurrences: preserve their opaque IDs, original slot
coordinates and stored placements, even when the new rules differ. Verify
this across an update as well as an offline restart. No replacement provider
or update mechanism is implemented in Phase 7.5-B.

## Editing without rewriting history

Every command is owner/target scoped and carries the observed revision and
affected slot (where applicable). Check the exception's observed version as
well, so two single-slot edits cannot overwrite one another silently.

- **This occurrence:** upsert the exception and corresponding projection
  atomically. Do not fork the rule. A skipped slot remains suppressed on replay.
- **This and future:** split the effective revision timeline at the selected
  **original** slot, not its moved start. Retain the old half-open prefix;
  append a revision/segment with a new anchor and close the superseded suffix.
  Prefix selectors/counts are unaffected. Distinguish the split boundary
  (old sequence) from the new segment's first civil placement. Phase 7.4-B
  stores the specified replacement limit; later preview/expansion computes
  the remaining valid-slot count from the original sequence.
- **Entire series:** replace the effective rule for editable slots, retaining
  previous revisions, protected occurrences and associations. For either bulk
  edit preserve IDs for unambiguously matched original slots; suppress obsolete
  unprotected projections. Do not create a replacement duplicate of a retained
  slot. Record segment lineage and retained-slot exclusions in the edit
  transaction; never match by projected UTC or guess across changed calendars.
  S6 is approved: reject ambiguous or destructive correspondence, identify
  the affected slot, and allow choosing a later split. Whole-series edits
  retain elapsed materialized placements, not just completed ones.
- Explicit completion transitions a planned occurrence only. Do not complete
  the task, consume a goal, start/stop a timer or update siblings. A missed
  display indicator is not an implicit skip command.

## v3 fit and v4 persistence delta for 7.4-B

Evidence: [schema](../../lib/core/data/database/schema.drift),
  [active adapter](../../lib/features/task_center/data/repositories/drift_schedule_repository.dart),
  [rule](../../lib/features/task_center/domain/entities/schedule/recurrence_rule.dart),
  [goal queries](../../lib/features/task_center/data/repositories/drift_task_goal_repository.dart)
  and [existing regressions](../../test/features/task_center/drift_productivity_test.dart).

| Keep | Extend only for the missing fact |
|---|---|
| schedules, owner-aware target FKs, revision PK and optimistic current pointer | Record effective segment origin and original-slot boundaries/lineage for edits; latest revision alone loses the active prefix. |
| Rule calendar, anchor, weekday bitmask, step/unit, zone, invalid-date policy and optional count | Discriminate once/recurring and date/point/range; make rule-only and wall-minute fields conditional, store range end and day offset, optional inclusive civil end if approved. Validate selector/frequency combinations on new writes. |
| Occurrence PK, unique (schedule_id, nominal_key), revision FK and owner/window index | Record structured civil placement for date-only queries; nullable instant/zone for date-only, enforce timed shape/end constraints. Separate original slot coordinates/segment from effective civil placement. Add owner/civil-day lookup. Store explicit exceptions with owner/schedule/key uniqueness, replacement shape/zone intent or skip, and stale-write token. |
| planned/completed/cancelled, goal revisions, goal_progress, time_sessions and effective segments | Preserve legacy cancelled as cancelled; do not reinterpret as missed or a user skip. Enforce protection against activity-linked rewrites inside the same transaction. Reuse WorkRecordAccess target matching: owner FK alone does not prove a session and occurrence target match. |

Migration is warranted for these missing facts, **not** to replace the current
repositories. Freeze a representative v3 fixture; rebuild constrained tables in
FK-safe order. Map old definitions as recurring timed starts, retaining all rule
fields; preserve existing projected ends even though old rules lack a range end.
Keep old IDs, key bytes, states, UTC values, revision numbers, goal/session FKs
and previous migration paths. v3 allowed arbitrary strings as keys and did not
record revision cutovers. Do not parse arbitrary keys, infer past timelines or
invent an end rule from a stored end. Keep legacy projections as authoritative
materialized records. Where deterministic correspondence cannot be proved,
block expansion/edit of the affected series pending explicit reconciliation;
never silently duplicate a slot. Keep previously readable legacy selector
combinations readable even if new editors reject them. Validate row/relationship
parity and foreign_key_check before commit; abort atomically on invalid input.

The v4 adapter stores effective segments with stable origin revisions,
half-open original-coordinate bounds and replacement lineage. A changed
sequence starts a new origin; the cut remains in the previous sequence.
Without enumeration, the adapter proves retained membership only for an
unchanged sequence and a termination that still admits the slot. A smaller
or newly added count cannot prove membership without slot rank. Protected
and elapsed matches remain anchored to their old source revisions; exceptions
take precedence over base reprojection. Editable matches with unchanged
timing advance in place. Obsolete projections are suppressed, not deleted;
reprojection of the same original key reuses its persisted ID. Bulk edits
over affected floating slots take an explicit civil “today” ordinal instead of
guessing a timezone. The timed start-window query remains available alongside
the new instant-intersection/civil-window query.

Keep the active task_center schedule contracts; do not register legacy CRUD or
make the calendar view a second store. Pure Dart calculates candidates with
injected calendar/zone resolution; platform device-zone lookup and database
rows stay outside domain. Inject dependencies at composition. A schedule Cubit
issues commands and observes owner/target queries; form/provider state owns only
drafts or display preferences. No network, remote IDs, outbox, background service
or notification dependency is needed. Stable IDs and immutable source revisions
remain suitable for future export without specifying synchronization semantics.

## Phase 7.4-C editor boundary

The schedule definition editor is available for saved tasks and subtasks. It
commits creates and whole-definition revisions using the existing scoped
repository and the revision observed when the user opened the editor. It
preserves hidden configuration and unapplied text across disclosure changes;
[AD-25](025-adaptive-presentation.md) defines those presentation guarantees.
Gregorian and Jalali anchors are entered as civil dates. Fixed zone names are
stored as intent only, with no lookup or DST preview. If a selected grammar can
produce an invalid date, the editor asks for an explicit policy rather than
choosing a default for that behavior. The editor does not expose occurrence
commands, series splitting or projection previews: their UI needs real slots
and the applicable unresolved policies.
