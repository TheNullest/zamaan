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
change in a dateline gap). A non-sub-day range's explicit same-/next-day end is based on
the nominal start day after calendar clamping, not the DST-adjusted start.
For minute/hour intervals, translate the anchor endpoints together before zone
resolution; see the approved 7.5-F-R1 supplement. Both endpoints resolve
independently before elapsed ordering is checked.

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

### Phase 7.5-G extended timezone coverage (R2 published)

The 7.5-G implementation gate was published at [e7974478](https://github.com/TheNullest/zamaan/commit/e7974478cf06c5ac4ce853720ed7b117f63b0195) before the Phase 7.5-F audit. The 7.5-B/C cutoff statements above describe historical increments. The data adapter must use offline, versioned IANA rules and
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
  Restoration removes the active exception and reprojects that same original
  slot using its current effective segment, not the revision or zone stored
  by the previous move. It cannot change a started or otherwise protected slot.
- **This and future:** split the effective revision timeline at the selected
  **original** slot, not its moved start. Retain the old half-open prefix;
  append a revision/segment with a new anchor and close the superseded suffix.
  Prefix selectors/counts are unaffected. Distinguish the split boundary
  (old sequence) from the new segment's first civil placement. Phase 7.5-D
  previews the remaining valid count (including manual skips and moves) or
  inherits the inclusive end as an absolute civil day. An explicit new
  count applies to the suffix. If the sequence keeps its original anchor, the
  stored count includes the already consumed prefix.
- **Entire series:** replace the effective rule for editable slots, retaining
  previous revisions, protected occurrences and associations. For either bulk
  edit preserve IDs for unambiguously matched original slots; suppress obsolete
  unprotected projections. Do not create a replacement duplicate of a retained
  slot. Record segment lineage and retained-slot exclusions in the edit
  transaction; never match by projected UTC or guess across changed calendars.
  S6 is approved: reject ambiguous or destructive correspondence, identify
  the affected slot, and allow choosing a later split. Whole-series edits
  retain elapsed nominal slots under their previous revision, including slots
  for which no occurrence row has been materialized.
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
The Phase 7.5-D adapter proves retained membership by exact valid-slot ranks
in the unchanged origin, including when a count is reduced or introduced.
Ranks seek directly for fixed/CLAMP rules; invalid-date SKIP month sequences
share one ordered scan of the supported month axis per rank query. Protected
and elapsed matches remain anchored to their old source revisions; exceptions
take precedence over base reprojection. Confirmed edits resolve and update
eligible matching projections in place. Obsolete projections are retired, not
deleted; a new sequence is materialized by subsequent explicit window calls.
Reprojection of the same original key reuses its persisted ID. Bulk edits
over affected floating slots take an explicit civil “today” ordinal instead of
guessing a timezone. The timed start-window query remains available alongside
the new instant-intersection/civil-window query.

### Phase 7.5-D edit transaction and v5 delta

The [application workflow](../../lib/features/task_center/domain/usecases/schedule/schedule_edits.dart)
exposes observation, move/skip/restore, suffix preview/confirmation and
whole-series edits without new presentation state. Structured failures
distinguish stale revision/token, protection, ambiguous identity, invalid
input, unsupported timezone data, and exceeded work budgets. Late-occurrence
actions and missed-state policy (S5) are not introduced here.

Preflight reads the owned current revision, active segment(s), exception
token and affected projections; temporal resolution and named device-zone
sampling occur outside the write transaction. Confirmed edit publication
rechecks owner, revision, row state and associations and rechecks the timing
boundary. The revision pointer, segment changes, and all projection updates
commit together. Concurrent materialization or conflicting edits cannot
publish stale results; callers reload on conflict. Bulk reads are bounded
to 64 active segments and 4,096 live projections (including hidden skips);
oversized commands fail before truncating or writing. The definition editor
still uses the existing intent-save path and defers projection to materialization.

SQLite v5 adds a single default-zero restoration token to the occurrence.
Deleting an active override must not reset its optimistic version: otherwise
an old “no exception” or version-one command might become valid again after
restore. An active exception keeps its version in the existing exception row;
restoration advances the token on the occurrence and deletes the exception
in the same transaction. The additive v4 upgrade preserves active override
versions and all original keys, revisions and activity links. No third-party
dependency or timezone coverage expansion is required.

### Phase 7.5-D-R1 historical cutover and preview

A whole-series command captures one injected edit instant for timed slots
and uses the caller's explicit civil day for floating slots. Existing
started-range protection applies. It calculates an exclusive historical
fence for every editable segment and an inclusive future fence for the
replacement. The unchanged historical rule, origin, calendar and anchored
termination still generate the prefix on demand. No occurrence rows are
created just to establish that boundary. Previously frozen segments remain
unchanged through later edits, and stored placements, exceptions and
activity links retain their identities. New IDs are derived from the scoped
original key; pre-existing IDs are never changed.

Only the bounded wall-minute band in which supported offsets can cross the
edit instant requires resolution. When a DST transition interleaves started
and future nominal coordinates, a single ordered fence cannot represent the
cut faithfully; reject and allow an explicit later split. A same-origin
edit cannot replace an elapsed key with a future placement or move an
admitted, still-eligible key into the past. Calendar conversion and CLAMP
are used for chronology, never to rewrite original keys or rank.

The approved 7.5-D-R1 policy requires an explicitly supplied named IANA
timezone when an edit must resolve previously unmaterialized follow-device
history for which no historical context was recorded. Do not infer this
timezone from the current device setting or a bare offset. A stored
occurrence's placed instants and resolved zone are recorded historical
information and remain authoritative and unchanged. A supplied timezone
instead provides projection context for uncached slots; persisting it in
the frozen segment makes later reads repeatable, not evidence of which zone
the device used at the time. SQLite v6 adds a frozen-prefix marker and the
optional context to the existing segment; v5 restoration tokens and v4
migration behavior are retained. The upgrade defaults old segments to
unfrozen and cannot infer missing history.

Suffix preview uses the same deterministic plan as confirmation, including
anchor, termination, applicable temporal bounds and protected rows. A
confirmation token binds the affected projections and decisions, not just
the selected occurrence. Confirmation replans and checks that token and the
current schedule and exception versions; the SQLite transaction separately
revalidates its observed rows before publishing any change.

### Phase 7.5-D-R2 temporal validation boundary

The edit clock returns one wall-time sample: its epoch milliseconds govern
timed starts, and its civil components verify the caller's explicit day
when the edit involves floating dates. Production supplies local civil
components; fixtures inject a deterministic context. This is not a source
of historical device-zone information. A timed slot is started at its exact
resolved start, including for overnight ranges. A floating day is past only
when it precedes the verified civil day.

Preflight obtains the planned time before asynchronous timezone discovery,
resolves placements against named snapshots, and retains the exact original
and replacement scopes the edit would change. Split previews and confirmation
use the same planner, including checking that neither suffix contains an
already-started slot. Preview tokens bind the affected rows and actions,
the relevant civil day, and any live named zone in the plan. Confirmation
must agree with the preview; it cannot silently select a different plan.

The Phase 7.5-D-R2 acceptance review approved this logical timing model.
**Temporal linearization** is the fresh clock sample inside the SQLite
transaction, after the awaited owner, revision, exception and row checks
and before the first write. The remaining eligibility checks are
synchronous. Series commands look for nominal starts in the half-open
change interval `(planned, decision]` in both the old editable scopes and
the replacement. The recurrence iterator seeks within the offset envelope;
the temporal resolver checks actual starts, including DST-adjusted ones.
At most 8,192 recurrence candidates are examined per validation pass.
Protection does not depend on cached rows; cached placements are checked
separately because they may carry a move or a different recorded zone.
Individual moves, skips and restores recheck their stored and proposed
placements at the same decision point. The direct override API with a
pre-resolved placement uses the transaction decision without zone discovery.

A relevant new start, a reversed observed clock, an expired civil date,
or an unprovable boundary rejects the edit with a structured failure.
Elapsed nominal history is never backfilled as a side effect. A clock
advance that crosses no relevant timed start does not invalidate a plan.
Decisions validate the original plan; updates remain atomic and a failed
write rolls back the complete transaction. Schema v6 is unchanged.

The sample is a temporal decision, not a guarantee about the clock at
physical SQLite commit. A slot may start after the decision while writes
finish; the edit is already ordered before it. The OS timezone recheck
occurs before opening the transaction. SQLite cannot lock the OS clock or
timezone, and samples do not reveal changes that occurred and reversed
between reads. These limits do not authorize any historical timezone guess.

### Phase 7.5-D-R3: what survives a clock reversal

Accepted at the Phase 7.5-D publication review, including the evidence limits below.

A revision cut answers **which rule owns this original key**, not **when
this override takes effect**. On January 4 a January 2 slot moved to January 3
at 09:00 has already started; a January 3 slot moved to January 7 has
not. Freezing both original keys does not make both destinations historical.

| Recorded fact | Effect on a later command |
|---|---|
| Frozen half-open nominal segment, origin, rule and any required historical zone | Protect the base, including uncached slots, suppressed slots and restored bases. Restoration cannot write back into the prefix. A new origin cannot use a rewind to regenerate an overlapping historical interval. |
| Effective placement (including a move's stored day or UTC start) and its existing SQLite `retained` bit | Within a successful series decision, retain an already-started effective exception **even if its nominal key stays in an old prefix**. Later decisions never clear retention. A future move can still move or be skipped; a later whole edit can retain it once it has started. |
| Completion, other non-planned state, owner-scoped time sessions or goal activity | Preserve the occurrence and associations independently of both clocks and cache population. Do not equate zero net quantity or a paused timer with no activity. |
| Exception or restore version | Bind edits to the observed intent and prevent replay after restoration. A version is not a date or a history of placements. Skipping keeps the row; restoring advances the token and deletes active intent atomically. |

The planner resolves cut membership by original coordinates, then classifies
effective placements separately. A suffix considers its selected nominal scope;
a whole edit includes moves in both newly and previously frozen prefixes.
An affected floating move needs a verified civil day even if its base is timed.
At preview and at the transaction decision, check the same nominal starts,
effective starts and proposed placements. If a move starts during confirmation,
reject rather than adding an unapproved retention decision. Write retention,
the revision, the segment changes and any eligible projection updates together.
A failed transaction establishes **none** of those facts. The row, segment
and recurrence budgets still apply; freezing never requires eager backfill.

Same-origin replacement fences preserve original keys. For a different origin
a lexical bound cannot be copied across calendars or zones. Check the proposed
admissions against a receded historical interval in bounded pages; a possible
overlap with no safe correspondence fails rather than silently reanchoring.
Timed checks use the frozen rule's named context; floating checks compare
civil days rather than assigning midnight UTC.

**Evidence limits.** The v6 revision timestamp is a sample for that revision,
not the time the current exception version was installed. For a valid R2
timeline there is a narrow positive proof without a retained bit: if the
immediately preceding segment is frozen, the current revision froze it. A
first-version fixed move on that prefix had to exist beforehand (R2 forbids
a first move on a frozen base) and cannot have rebased. Its recorded UTC
start can be compared with that decision; the next revision carries positive
evidence into retention even if editing a different suffix. Do not generalize
this inference to changed versions, changing device projections, floating
days or an unknown freeze revision. In particular v6 has no complete
exception audit trail for retrospective repair of development databases.

A read, a rejected edit, or an unobserved passage of time is not a successful
revision decision. A future-at-cut move can later become temporarily ineligible
without gaining a durable witness. Do not invent one after a clock correction.
A global or per-schedule maximum timestamp would incorrectly apply a bad clock
to other slots, newly created exception versions or unrelated profiles; a UTC
maximum also cannot establish a past local date after travel. The existing
retention bit records the decision on the affected identity, without a new
column, schema migration, timezone guess or change to the commit boundary.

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

## 7.5-G decision — reproducible future offset tables

Retain the 7.5-B package data for pre-2038 UTC to avoid historical drift. Generate a deduplicated future extension from the hash-pinned Python tzdata 2026.5 wheel (IANA 2026e, zic-compiled TZif) using CPython 3.13 at development time. TZif explicit transition instants and parsed POSIX footer transition rules enumerate boundaries; public C ZoneInfo checks UTC offsets. This avoids a runtime parser, OS dependency or new Dart package. The private CPython parsing interface is limited to the pinned build toolchain and must be reviewed on update. Missing/invalid footers fail generation. The 2037 overlap year verifies the join, and the extension has an explicit exclusive 2500 UTC horizon. Fixed-offset names proven constant across both sources retain existing limits. Offset bounds include both datasets. No schema change or automatic online data update.

Apply new immutable data only with an application release. Eligible future timed projections are resolved again on explicit materialization, even with the same name/revision; unchanged placements cause no write. Preserve original keys, opaque IDs, authoritative fixed moves, protected/elapsed rows, durable skips and history. The commit-time past-placement guard applies to both fixed and device refreshes. Historical pre-2038 behavior is retained; no policy for retroactively rewriting history is introduced. Generation, seam, full regression and real isolated SQLite reopen are accepted on R2 reviewed bytes and developer-executed evidence (339 full passes). Publication, the final temporal audit and native/platform release gates remain separate. See [timezone data workflow](../development/timezone-data.md).

### Phase 7.5-F-R1 nominal range projection (approved; independently accepted locally)

For minute/hour intervals, the anchor's explicit same-/next-day end defines a positive nominal wall-minute duration. Translate both endpoints by the same nominal delta for each slot, including civil-day carry. Independently resolve both endpoints using S4; retain the explicit error on nonpositive elapsed placement. Do not treat nominal duration as elapsed UTC duration. Count and inclusive termination use the original start, and identity remains unchanged. An already permitted anchor duration over 24 hours can produce an end two civil dates after a translated start; overlap queries must include it. The standalone rule and move destination still accept only explicit same-/next-day endpoints. Report an unrepresentable move seed without guessing or truncation; arbitrary multi-day move intent is not approved by this correction.

`RecurrenceRule.nominalRangeEnd` is the pure shared arithmetic authority. The temporal resolver, repository conservative overlap filter and occurrence move seed use it. The materialization scan adds a second preceding civil day only for rules that can carry that far, without increasing the existing candidate budget. Existing stored historical placements and identity/exception/transaction rules remain authoritative. No schema, timezone-data, recurrence key or persistence format change. A DST collapse still fails explicitly; no invented fallback.

### Phase 7.5-F integrated temporal audit acceptance

The approved temporal contracts above are unchanged by R2 and documentation closeout. See [R1](../development/milestones/7.5-F-R1.md) and [R2](../development/milestones/7.5-F-R2.md) for accepted developer-executed 364 full and 265 focused tests and separately reported ten serial audit cases. Keep unsupported two-civil-day move destinations explicit; no new destination grammar or policy is authorized. Native/platform and other release gates remain open. Publication is a separate Git decision.

## S8 occurrence attribution (approved 2026-12-11)

The locally accepted 7.6-A-R1 foundation references existing stable occurrence identities and
immutable goal revisions. It adds no projection, key or placement changes.
New activity validates exact owner and work target in its transaction and
rejects skipped, cancelled and retired slots; completed slots permit explicit
late activity without changing their state. The original activity continues
to protect occurrence history (even zero net progress or open sessions).
Binding always accompanies existing or newly committed activity, so no extra
speculative occurrence protection or rebasing is introduced. Existing
corrections preserve association. See AD-23 and the approved S8 register.

The 7.6-A-R1 source and automated evidence are independently accepted locally;
377 full and 143 focused passes, clean analysis/format. Guarded recovery
preserved the tested bytes. See [7.6-A](../development/milestones/7.6-A.md).
No temporal contract or future capability change accompanies closeout.
