# AD-27 — Production portable recovery

**Accepted in Phase 7.8-A on 2026-12-12.** The user approved PR1–PR8 with the
mandatory safeguards below. Implementation and publication require separate
authorization. This decision addresses
[FR-RECOVERY-01, NFR-DATA-01 and NFR-SEC-01](../REQUIREMENTS.md) and follows
[the first-release platform order](../PRODUCT_VISION.md#first-release-foundation-existing-approved-scope).

## Approved policy register

Existing scheduling, time, goal and reminder policy continues to govern
recovered records.

| Decision | Approved policy and consequences | Alternative considered |
|---|---|---|
| PR1 · Scope and replacement | One user-initiated offline backup of all local profiles and authoritative records in an installation. Restore replaces the entire destination dataset or populates a fresh install. Show the scope on export and confirm loss of all current profiles and changes on replacement. Offer a separate encrypted destination backup before confirmation. Defer merge, selective restore and automatic backup. | Profile-by-profile transfer or merge requires collision, missing-reference and reconciliation policies. Automatic rollback copies add retention and password decisions. |
| PR2 · Identity and preferences | Keep profile IDs, owner IDs and record IDs exact. Restore the source selection by default, with an explicit choice among validated source profiles at restore if needed. No replacement by matching names or email. Keep destination presentation preferences local, with normal defaults for unfamiliar IDs. Preserve profile names, stored optional email and identity timestamps. Exclude local avatar paths and files. | A destination-owner remap breaks historical identity. A portable preferences or avatar section adds cross-store consistency, privacy and asset handling. |
| PR3 · Active time | Require an explicit pause or stop in the ordinary timer workflow before exporting or replacing if any affected profile has a running timer. Preserve paused sessions and closed segments. Resuming a paused import requires a normal explicit action. Reject sources with running sessions or open segments. A blocked or inaccessible timer blocks the operation. | A portable interrupted-session state could preserve the open marker but requires policy and storage for an unknown end. Automated close at export or restore would assert elapsed time that the archive cannot establish. |
| PR4 · Confidentiality and passwords | Require password-protected authenticated encryption for v1. No plaintext export, password storage, escrow or bypass. An unreadable password-protected file requires the original password or another backup. While the source data is accessible, users can export again with a new password. | A separately approved plaintext mode would make personal data readable to anyone with the file and require distinct consent, handling and tests. A recovery key adds key custody and an alternate unlock path. |
| PR5 · Compatibility and limits | Start with one envelope and one logical data version. Support archives from migrated SQLite data through the v8 exporter. Preserve valid legacy and unresolved history. Reject unknown versions, incompatible data and out-of-budget files explicitly. Defer Hive/Phase 5 and raw SQLite import. | Accepting unknown sections, defaulting versions or opening foreign databases can silently drop data or bypass domain checks. |
| PR6 · Damaged installation | Offer restore before profile creation on a fresh store and from Settings on a healthy store. If startup cannot open, migrate or validate an existing store, preserve it for repair and offer a retry and recovery guidance. Restore the backup in a separate clean installation or on another supported device. Defer same-install quarantine/reset until the database, sidecars and platform effects can be preserved and independently recovered. | A guided same-install recovery could quarantine all original storage and publish a new database with a durable cutover protocol. This would add a second, platform-specific restoration path. |
| PR7 · Device effects and OS backups | Authenticate and semantically validate the entire archive before canceling native reminders. Record cancellation uncertainty durably. Recover eligible original reminders on rollback and reconcile the restored owner's eligible future intent after commit. Report post-commit reminder problems independently of restore success. Android system backup/restore and device transfer must exclude the authoritative store, SQLite sidecars, secure storage, reminder metadata and recovery temporary files. Release requires evidence that system restore cannot bypass the approved recovery boundary. Zamaan processes recovery locally. A user-selected provider can move the encrypted file independently. | Allowing the operating system to copy the raw installation can bypass the portable format, carry device metadata and restore data without the explicit replacement workflow. [Android backup and transfer rules](https://developer.android.com/identity/data/autobackup) |
| PR8 · Delivery | Target Android first and Windows second, with cross-platform interoperability for the same file. Keep web as feasibility until offline app assets, durable storage, file access and concurrent-tab exclusion are verified. | Shipping web restoration alongside native requires a browser durability and concurrency release gate of its own. |

The v8 schema permits more than one profile while the current UI manages the
selected one and offers no general profile switching. A full backup can
therefore include profiles beyond the one on screen. Access to an unlocked
installation or a decrypted archive is the local trust boundary. A profile
selector is an ownership boundary for workflows, and supplies no independent
authentication. Restore selection is limited to the validated archive and
commits with the replacement. If the archive lacks a saved selection, require
an explicit landing profile before confirming. Reject profile-free exports
and candidates to avoid presenting an empty archive as a way to clear a store.
Retain all other source profiles. Surface the selection limitation and an
installation-level blocked-timer message for an inaccessible profile. Leave
those records intact. General profile switching and exceptional resolution for
an inaccessible or clock-blocked timer need separate policy and scope.

## Existing implementation and reuse

| Repository boundary | Reuse and limits |
|---|---|
| [Database and SQL store](../../lib/core/data/database/) | Reuse v8 schema, fixture-tested SQLite v1–v7 migrations at normal startup, native WAL/FULL, bound statements, short Drift transactions and declared post-commit table invalidation. Use a disposable current-schema database to validate relational input. Migrations convert existing local stores and are independent of portable file versions. Keep foreign keys on for import. `SqlStore.attempt` surfaces some exception text. The recovery boundary needs its own closed, sanitized failure mapping. |
| [Identity](../../lib/shared/data/repositories/drift_local_identity.dart), [composition](../../lib/core/di/init_dependencies.dart) and [startup](../../lib/main.dart) | Reuse persisted selection/owner records, graph ownership and safe startup retry. `load()` hydrates the cache without publishing, and `setCurrentUser()` enforces normal selection rules. Recovery needs an explicit graph lifetime change even for an identical selected ID. Startup currently opens storage before routing and exposes retry on failure. Fresh-store recovery must be available before onboarding. |
| [Tasks, organization and scheduling](../../lib/features/task_center/data/repositories/) | Reuse record codecs and pure calendar/scheduling rules where they match durable semantics, plus pinned legacy migration fixtures. Task forms and ordinary write methods generate IDs, advance revisions or authorize a current interaction and therefore cannot replay a historical dataset. Materialization remains bounded by the existing scheduling authority. |
| [Time tracking](../../lib/features/task_center/data/repositories/drift_time_tracking_repository.dart) and [timer workflow](../../lib/features/task_center/presentation/tasks/bloc/timer_cubit.dart) | Use the existing explicit pause/stop path for the selected destination owner, including its clock checks. Persisted startup recovery treats a running row as a live timer, so v1 must exclude running state by rejecting the snapshot/candidate. No transfer of process-local monotonic anchors. Paused sessions retain their closed intervals and normal resume behavior. |
| [Goal history](../../lib/features/task_center/data/repositories/drift_task_goal_repository.dart) and [AD-23](023-task-goal-history.md) | Preserve each definition, current pointer, revision, signed progress/correction, and historical occurrence binding or its deliberate absence. Reuse typed goal semantics. Calling current goal commands during import could assign a current target to old activity. |
| [Reminders](../../lib/features/reminders/) and [AD-26](026-reminder-reconciliation.md) | Reuse the versioned settings codec, saved-shape checks, app-owned coordinator, bounded planner, capability status and journal-before-effect discipline. Replacement needs a quiescence and cleanup path covering every destination owner and uncertain operation. An ordinary reconciliation pass can authorize the outgoing reminders and is insufficient for this step. |
| [Display](../../lib/shared/presentation/preferences/display_preferences.dart) and [calendar preferences](../../lib/features/task_center/presentation/calendar/calendar_navigation.dart) | `display-mode.v1.<owner>` and `calendar-display.v1.<owner>` live in the platform string store. Locale and theme resolve through current device/application settings. Keep the store outside the transactional archive. Never enumerate or export secure storage values. |

The [Phase 5 evidence](../development/milestones/7.8-A.md#phase-5-evidence)
supports transactional snapshot, structural checks before deletion, relational
rollback and process-kill tests on synthetic Windows data. It checked constraints
in the replacement transaction after deletion. Production adds independent
relational and semantic staging before confirmation. Its experimental tables,
dynamic field mapping and unkeyed digest do not establish a production format.

## Logical format and consistent export

| Approach | Benefits | Costs and release consequences |
|---|---|---|
| Logical export with explicit sections | Shared across native and browser storage layouts. Keeps typed historical values and permits specific exclusions. File compatibility evolves independently from SQLite. Validation can exercise both domain rules and relational constraints. | Requires deliberate mappings and golden fixtures. Parsing, two-pass validation and table inserts cost time and memory. A coverage test must classify every persisted table and field. |
| Native SQLite snapshot | SQLite's Online Backup API can take a consistent snapshot of a live database. Preserves raw histories and is efficient for copying many rows. | Carries the database schema and device-local state. A safe shareable copy still needs scrubbing, encryption and validation. Opening a supplied SQLite file broadens the parser and schema trust boundary. Closed-handle/WAL and filesystem cutover differ by platform. [SQLite Backup API](https://sqlite.org/backup.html) · [SQLite WAL](https://sqlite.org/wal.html) |

Use the logical format. Keep Drift and SQL in a data adapter with explicit
read/write mappings. A small application coordinator owns the workflow, accepts
explicit dependencies and exchanges typed results with presentation. File I/O
and cryptography are boundary adapters. The existing composition root owns the
live graph and its write barrier. Use a closed schema-owned manifest of portable
record families in code. Keep one export encryption suite and one validator.

| Data family | v1 treatment |
|---|---|
| `local_profiles`, `local_profile_selection` | Include stable identity and selected source profile, with the PR2 exclusions. Store the selection as an optional authenticated profile ID, independent of the SQL singleton representation. |
| `projects`, `categories`, `tags`, `tasks`, `subtasks`, `task_tags` | Include all rows and relationship IDs, optional fields, status, ordering, timestamps and archived state. Keep membership and inheritance as stored. |
| `schedules`, `schedule_revisions`, `schedule_segments`, `scheduled_occurrences`, `schedule_exceptions` | Include all rows. Occurrence rows mix projection with authority, including original/nominal keys, committed placement, completion, retirement, retention, restore token, exception links and legacy unknowns. Keep every v1 row, including otherwise regenerable future rows, until a safely derivable subset is established. Preserve frozen historical zone, origin and revision lineage, versioned skip/move and effective placement. Future unprotected follow-device placement refreshes only through normal materialization. Store floating dates without inferred instants. Preserve fixed zone names and historic UTC placements. |
| `time_sessions`, `time_segments`, `time_corrections` | Include paused and stopped sessions, standalone manual entries, IDs, target and occurrence links, exact closed originals, all correction revisions and their reasons. Running/open state is a typed blocker. |
| `quantity_units`, `task_goals`, `goal_revisions`, `goal_progress`, `occurrence_goal_bindings` | Include units and precision, immutable revisions, current pointers, correction links and recorded bindings with source and timestamp. Preserve unresolved legacy attribution and valid pre-v7 mixed revisions. |
| `reminder_schedule_settings`, `reminder_occurrence_settings` | Include schedule defaults and occurrence disable/replace intent. Absence of an override retains inheritance. Preserve explicit wall-time zones. |
| `device_reminder_requests`, `sqlite_sequence`, `effective_time_segments`, schema and indexes | Omit device IDs, native cache, local journal, counters, view and schema. The destination SQLite store owns its schema, indexes and derived views. Destination reminder cleanup retains its local identity mappings. |
| Outside SQLite | Omit passwords, platform keys, credential storage, avatar paths/files, native permissions, app settings, display preference keys, drafts, diagnostics and caches. |

Acquire export data in one short, bounded transaction. Run encoding, KDF and
file writes after releasing it. Query all portable sections in stable key order, with
limits on rows, scalar widths and captured bytes. Inspect running sessions and
open segments in that same snapshot. A single supported connection/transaction
is the initial approach. Normal Drift transactions may reserve the writer,
so benchmark the competing write delay on the supported device floor. A separate
read-only WAL snapshot connection is a measured native fallback if the common
approach fails the latency target. It must pin one read transaction for the
whole capture. Multiple independently committed pages can mix snapshots.
Keep uploads outside the application. Bound file bytes, total rows, per-field
lengths, nesting, KDF work, memory and restore write time. Agree the published
limits using measured Android/Windows workloads before freezing v1. If a valid
supported workload exceeds them, revisit the implementation before release.
[Drift transactions](https://drift.simonbinder.eu/dart_api/transactions/)

Use a small binary envelope with magic, framing version, suite ID, salt, nonce
and bounded ciphertext length. Authenticate the exact header bytes as associated
data. Encrypt the content version, section directory/counts, selected profile,
and record payload. A UTC snapshot label, if present, is informational and is
never historical evidence. Use strict UTF-8 JSON with stable names and typed
nullable values. Encode exact 64-bit quantities and epoch milliseconds as
canonical decimal strings and validate before conversion, including on web.
Encode civil dates, wall minutes, zone names, revisions and opaque nominal keys
with their specified meanings. Reject duplicate/unknown fields or sections,
unexpected data types, missing required values, length/count mismatch and trailing
data. Freeze v1 with byte-level golden vectors and an explicit compatibility
table. A future reader can migrate a supported older authenticated logical
payload through explicit, fixture-tested transforms before validation. A newer
unknown format gets a clear update/compatibility result. Schema v8 and the
portable format version convey different contracts.

## Security and candidate validation

Treat files and storage providers as untrusted. Password-based authenticated
encryption protects a copied or altered archive against disclosure and undetected
modification subject to password strength, implementation and verified bounds.
An attacker with a copy can guess passwords offline. A valid tag shows possession
of the password. It conveys neither provenance nor permission to replace data.
Encryption leaves the filename and approximate size visible and does not protect
an unlocked or compromised device, plaintext live SQLite or an already disclosed
password. App-owned file handling must use a neutral default filename and avoid
logging content, names, file paths, passwords or keys.

The first release requires password-based authenticated encryption from an
established cryptographic library. Plaintext exports are excluded. Export and
unlock interfaces explicitly explain that a forgotten password cannot be
recovered. The candidate suite for evaluation is AES-256-GCM with a full 128-bit tag, fresh CSPRNG
96-bit nonce and Argon2id with a fresh 128-bit salt. Start evaluation with the
RFC 9106 memory-constrained recommendation (64 MiB, three iterations, four lanes,
32-byte output). Pin one approved parameter set to the v1 suite ID. Validate
framing, length and recognized suite before the KDF. Reject attacker-selected
costs and silent downshifts. Encode password input as the exact UTF-8 sequence,
with a documented input limit and no implicit trim, case or language transform.
Verify Unicode parity and malformed input. Use a passphrase-oriented UI, double
entry on export and no password/passphrase telemetry, clipboard automation or
persistent state. Close and clear inputs, worker buffers and keys where possible.
Managed runtime copies preclude guaranteed erasure. Defer cloud key services and
custom encryption or chunk authentication. [Argon2id RFC](https://www.rfc-editor.org/rfc/rfc9106.html#section-4) · [NIST AES-GCM](https://csrc.nist.gov/pubs/sp/800/38/d/final)

`package:cryptography` is a candidate for both primitives. Its documented Argon2id
default is pure Dart, so platform badges do not establish latency, memory use or
worker behavior. Phase 7.8-B should review pinned source, advisory history,
license, transitive dependencies, mirror availability, RNG/backend selection,
known-answer vectors and Android/Windows interoperability. Keep KDF work off the
UI execution path. Verify cancellation semantics, worst-case memory including
staging and AEAD copies, and representative release builds. Adopt the smallest
verified distribution. If it cannot meet the device floor, return with a measured
alternative and format implications before freezing a suite. Use an existing
scoped file picker if adequate, or a narrow platform adapter. [Package metadata](https://pub.dev/packages/cryptography) · [Argon2id implementation](https://pub.dev/documentation/cryptography/latest/cryptography/Argon2id-class.html)

Freeze the cryptographic parameters and resource limits only after dependency
evaluation and representative supported Android and Windows benchmarks. Record
device and build details, peak memory, KDF latency, UI responsiveness, export
lock duration, and validation and replacement time at the supported workload
ceiling. Validate web parameters on supported browsers before enabling recovery.

Before presenting a destructive confirmation, authenticate the exact bytes,
parse all sections with bounded decoding, and validate the entire graph against
a disposable in-memory v8 database with foreign keys on. Keep staging ownership
private and hand off only an immutable validated candidate to the coordinator.
Validate explicit relationships, duplicates and units, valid enum/shape/date
codes and ordered revisions. Check application contracts the SQL schema allows
through, including live revision pointers, segment predecessor graphs and slot
ranges, stable occurrence/target agreement, exception/version rules, time/session
state and correction chains, goal unit/kind, progress correction ownership/scope,
binding target/revision, and reminder shape/override consistency. Precompute
dependency orders for replacement, including self-references. Validate the
persisted format using existing semantics and frozen migrations. Preserve accepted
legacy `null` values, missing old segment/attribution evidence and allowed time
overlaps. Do not apply current command permissions, current time eligibility,
or current zone offsets as historical predicates. Treat a meaningful destination
zone capability gap explicitly without substituting a zone or changing known
history. Treat unsupported archive semantics as incompatible. Never turn a
failed validation into a partial restore, eager materialization, timestamp repair
or a synthetic historical binding.

Publish only completed, verified export bytes. Stage only encrypted output if an
I/O adapter needs a temporary file. On Windows, use an adjacent temporary file,
flush and publish a new file on the same volume where supported. Avoid replacing
a previous good backup. On Android document providers, a selected URI may not
support atomic publish or cleanup and cancellation may leave a partial file.
Close and verify the saved bytes where supported before reporting success. Report
an unverified or partial write separately and advise that it needs a retry.
Delete only operation-owned temporary data, including at the next startup when
possible. Use the same candidate validation for export before producing bytes.
[Android Storage Access Framework](https://developer.android.com/training/data-storage/shared/documents-files)

## Replacement, interruption and restart

1. **Prepare.** Read the selected file once into bounded storage and keep the
   authenticated, validated candidate private. Bind confirmation to that candidate,
   the destination lifetime and the displayed replacement scope. Only after
   authentication show the source snapshot label, profile count, landing profile,
   high-level data summary and replacement consequences. Resolve destination
   running timers explicitly. If a separate safety export is requested, complete
   it independently before the final confirmation. Bind the capture to the
   reviewed destination. On renewed review, identify an older verified copy
   and require retry or an explicit waiver if it omits destination changes.
   Data in the separate archive can be recovered using the normal restore workflow.
2. **Fence the destination.** Take exclusive maintenance ownership of the live
   installation for the confirmed attempt. Block new mutations, profile changes,
   timer commands, schedule/materializer commits and reminder/lifecycle work.
   Drain in-flight operations and close or invalidate old routes, subscriptions,
   cached results and drafts. Any discarded unsaved draft is covered by the
   confirmation. Recheck the confirmed destination under the fence using a
   bounded canonical fingerprint of its authoritative rows and selection, or
   a proven equivalent mutation generation. If they changed or a new timer
   appears, release the fence and require review again. Use a small application
   lifecycle or generation mechanism at the composition and write boundaries.
   Revoke the old generation before replacement. Every pre-restoration command,
   draft, subscription and async continuation that can mutate records must be
   drained or permanently revoked. Fence both the final write admission and
   async result publication. Identical profile IDs, entity IDs and revisions
   confer no authority across generations. Rebuild under a fresh generation
   even after rollback once revocation has occurred. Prove
   exclusive process access on native platforms, including a second Windows
   launch. If the running app cannot prove it, add only the narrow installation
   ownership guard needed for restore. Keep web disabled until equivalent
   multi-tab exclusion is verified.
3. **Clear outgoing reminder effects.** While reconciliation remains suspended,
   begin cleanup only after complete authentication and semantic validation,
   confirmed replacement and acquisition of the maintenance fence. Enumerate
   the union of destination journal entries with possible effects and
   app-owned pending native entries, across all owners. Use the existing
   mark-uncertain/cancel/acknowledge discipline and bound the work. Preserve
   local mappings and the sequence. Resolve cancellation uncertainty before the
   replacement, including when a native ID or logical key also exists on the
   incoming side. If cleanup cannot be confirmed, abort replacement and resume
   normal, retryable reconciliation of the original dataset. Preserve uncertain
   or failed cancellation evidence until platform acknowledgement. On a target with
   unavailable delivery, proceed only when it has no tracked or possible native
   effects. The native plugin's cache is evidence of pending requests, with the
   device-specific limits in AD-26. Already delivered alerts and delivery while
   a cancellation is racing are outside SQLite's atomic boundary. This phase
   makes no permission prompts.
4. **Commit once.** Recheck destination identity/lifetime, absence of running
   sessions/open segments and journal cleanup before the first delete. In one
   transaction over the existing live database, delete portable rows in reverse
   dependency order and insert validated rows in forward order. Handle segment
   predecessor and goal correction self-links explicitly, with reverse/forward
   topological order as needed. Set singleton selection in that commit. Use bound
   SQL, foreign keys on, row/count checks, and final relational checks. All writes
   declare the affected tables. Any failure escapes the transaction and rolls
   back. Keep the destination journal, schema, file and native SQLite sidecars in
   place. Perform no picker, encryption, prompt, or native notification work
   inside this transaction. SQLite is the durable commit boundary for records.
5. **Reopen the workspace.** Rehydrate identity from the committed selection and
   rebuild the composition-owned workflows before exposing routed data. Retained
   views, timer tickers and reminder passes from the old lifetime must stay
   revoked even if a restored owner or an edit token has the same value. On
   rollback, recreate from the original committed data. Reconcile only the new
   selected owner after a successful commit using current permissions and zone
   capabilities. Refresh eligible future placements through scheduling, keep
   protected/frozen or elapsed history, and never catch up missed reminders.
   Report a successful database restoration even if reconciliation fails or
   delivery is unavailable. A retry in this state retries reminders only.

Termination during validation leaves the workspace intact. Termination during
outgoing cancellation leaves the old dataset and the existing uncertain-operation
journal. Normal startup reconciles the old population. Termination before the
SQLite commit leaves the old dataset. Termination after it leaves the new data
and its selection. In both cases reload from SQLite before exposing application
services. Keep the workspace gated if the driver loses the commit response.
Reopen and verify the authoritative rows against the candidate and original
destination state while the operation is still in memory. An indeterminate
result offers retry of storage opening or review of current data, with no
automatic replay of replacement. After a restart, startup shows the committed
workspace and makes no unsupported claim about a lost acknowledgement. With
this ordering, an external publication marker or database-file swap is unnecessary
for a healthy store. Native tests must verify that the existing WAL/FULL
configuration, chosen SQLite binary and filesystem satisfy this boundary.

## Platforms and recovery states

| Target | Feasibility and release gate |
|---|---|
| Android | Primary. Use scoped offline document access. Verify provider cancellation, interrupted writes, lifecycle termination, process reopen and cross-device restore including alarms. The current source manifest lacks explicit recovery exclusions. Inspect the merged release manifest and applicable rules for older and newer Android versions. Test cloud backup/restore and direct device transfer on supported configurations, including legacy/raw incoming restore where applicable. `allowBackup` alone is insufficient on some devices. Block release on configurations where protected data can bypass archive authentication, validation or explicit restore. Existing SDK/device and 7.7 notification gates remain open. [Android document access](https://developer.android.com/training/data-storage/shared/documents-files) · [Android backup rules](https://developer.android.com/identity/data/autobackup) |
| Windows | Secondary. Use local open/save, adjacent encrypted temporary output and same-volume publication where supported. Verify locked files, disk-full/write failure, native exit/reopen, competing process fencing and Android file interoperability. Current Windows delivery is unsupported, so show the capability and retain reminder intent. |
| Web | File input and download are feasible candidates. Drift already rejects volatile/unsafe modes and needs matching WASM and worker assets. Deployment must support offline launch, durable storage/quota behavior, key derivation in a worker, interoperable bytes and a demonstrably exclusive restore across all tabs. Browser download acknowledgement and persistence guarantees need separate evidence. Hide or disable unsupported recovery actions with a clear reason. [Drift web storage](https://drift.simonbinder.eu/platforms/web/) |

The engine returns typed outcomes with safe parameters, never SQL/provider
exception text. Use the application's locale resolution and Material direction
for English/Persian UI. Startup recovery needs its own localized shell because
the normal routed graph may be unavailable. Directionally isolate user-provided
names and filenames and preserve password Unicode independently of locale. The
following describes user-visible states and representative copy for review.

| State or failure | English | فارسی |
|---|---|---|
| `validating` | Checking the backup… | در حال بررسی نسخهٔ پشتیبان… |
| `readyToReplace` | Replace all local profiles and data with this backup? | همهٔ نمایه‌ها و داده‌های محلی با این نسخهٔ پشتیبان جایگزین شوند؟ |
| `runningTimer` | Pause or stop the running timer to continue. | برای ادامه، زمان‌سنج در حال اجرا را مکث یا متوقف کنید. |
| `authenticationFailed` | The password may be incorrect or the file may be damaged. | ممکن است گذرواژه نادرست باشد یا فایل آسیب دیده باشد. |
| Password guidance | If you forget the backup password, it cannot be recovered. | اگر گذرواژهٔ نسخهٔ پشتیبان را فراموش کنید، بازیابی آن ممکن نیست. |
| `invalidBackup` / `incompatibleBackup` | The backup is invalid / This version of Zamaan cannot read this backup. | نسخهٔ پشتیبان نامعتبر است / این نسخهٔ زمان نمی‌تواند این نسخهٔ پشتیبان را بخواند. |
| `limitExceeded` | This backup exceeds the supported size or data limits. | اندازه یا حجم داده‌های این نسخهٔ پشتیبان بیش از حد پشتیبانی‌شده است. |
| `fileReadFailed` | Unable to read this file. Select it again or choose another backup. | خواندن این فایل ممکن نشد. دوباره آن را انتخاب کنید یا نسخهٔ پشتیبان دیگری را باز کنید. |
| `fileWriteFailed` / `exportUnverified` | The backup file could not be verified. Choose a destination and try again. | تأیید فایل پشتیبان ممکن نشد. محلی را انتخاب کنید و دوباره تلاش کنید. |
| `exported` | Backup saved and verified. | نسخهٔ پشتیبان ذخیره و تأیید شد. |
| `destinationChanged` / `storageBusy` | Review the current data and try again. | داده‌های فعلی را بررسی کنید و دوباره تلاش کنید. |
| `unsupportedRuntime` | Recovery is unavailable on this device or browser. | بازیابی در این دستگاه یا مرورگر در دسترس نیست. |
| `reminderCleanupBlocked` | Replacement paused while existing reminders are cleared. | جایگزینی تا لغو یادآورهای فعلی متوقف شده است. |
| `restoring` | Restoring data… | در حال بازیابی داده‌ها… |
| `rolledBack` | Restore did not finish. Your local data is intact. | بازیابی کامل نشد. داده‌های محلی شما حفظ شده‌اند. |
| `storageUnavailable` / `outcomeUnknown` | Unable to verify local storage. Retry opening it. | بررسی حافظهٔ محلی ممکن نشد. برای باز کردن آن دوباره تلاش کنید. |
| `restoredReminderPending` | Data restored. Reminder setup is pending. | داده‌ها بازیابی شدند. راه‌اندازی یادآورها هنوز کامل نشده است. |
| `restored` | Backup restored. | نسخهٔ پشتیبان بازیابی شد. |

Selection cancellation, password-entry cancellation and validation cancellation
return to the original workspace. After entering the commit stage, resolve the
outcome before changing routes or reporting cancellation. Distinguish invalid
framing, authenticated content errors, incompatible versions, resource limits,
unsupported runtime, storage failure, and both pre- and post-commit reminder
failures in presentation. A mistyped password and an invalid authentication tag
share one message. Provide specific retry actions for local read/write failures
and the damaged-store route. Provide distinct success copy for a verified export.

## Implementation and acceptance

### Phase 7.8-B — Production Backup and Restoration Engine

1. After implementation authorization, freeze the field allowlist, logical v1 compatibility contract,
   resource budgets and dependency decision using bounded measurements and
   interoperable golden vectors. Classify every v8 table and column, including
   deliberate exclusions. Maintain a dependency order for both writes and deletes.
2. Implement the consistent export, offline file boundary, authenticated envelope,
   full validation and typed failures. Add a v8 round-trip using real SQLite and
   targeted older store fixtures upgraded by the ordinary migration path. Ship
   no production replacement entry point before the workflow is assembled.
3. Implement the maintenance fence, explicit timer blockers, outgoing reminder
   cleanup, atomic replacement and committed-graph reload. Use test-injected I/O,
   fault/kill boundaries and notification gateway behavior. Cover existing entry
   point races and startup on a fresh and unreadable installation. Review the
   Android OS-backup policy and native packaging before enabling recovery.

#### 7.8-B evaluation contract

The internal candidate frame starts with ASCII `ZMNB`, framing byte
`0x81` and suite byte `0x01`. A 16-byte salt, 12-byte nonce and unsigned
big-endian 32-bit ciphertext length complete the 38-byte header. All header
bytes are AES-GCM associated data. Exactly the declared ciphertext and a
16-byte authentication tag follow. There are no archive fields for Argon2id
parameters. The evaluation byte keeps this format distinct until production
interoperability is approved.

Logical version 1 encodes the tuple
`[version,utcCaptureMillis,sourceProfileOrNull,sections]` as canonical UTF-8
JSON. Each section is `[name,rowCount,rows]`, with positional row arrays and
exact schema-owned column and primary-key order. The
[v8 allowlist](../../lib/features/recovery/recovery_schema.dart) owns the section
order, integer/text types and nullability. JSON object syntax, unexpected
sections, trailing bytes, noncanonical numbers and malformed UTF-8 are
rejected. Selection is an authenticated profile ID, while SQLite owns its
singleton key. The worker allows up to 8 MiB authenticated payload, 50,000 rows,
64 KiB per text field and 1,024 exact UTF-8 bytes per nonempty password. These
ceilings can be tightened or revised before format freeze.

The candidate pins Apache-2.0 `cryptography` 2.9.0 from the configured mirror.
Its Dart AES-GCM and Argon2id backends run in an isolated worker, using
`Random.secure()` for fresh salt and nonce. Argon2id uses version 19,
64 MiB, three iterations, four lanes and a 32-byte key. One worker evaluates
the four lanes without spawning additional Argon2 isolates. The native
Windows publication boundary uses the existing resolved `ffi` 2.2.0 as a
direct dependency for a create-only same-volume Win32 move. Passwords and keys
remain in operation memory. The worker clears its owned buffers where the
library permits and leaves managed-runtime erasure unclaimed.

Windows measurement, known-answer vectors, dependency review and remaining
Android gates are recorded in the [engine milestone](../development/milestones/7.8-B.md).
The candidate format remains internal until the supported Android floor,
release memory use, provider behavior and cross-platform interchange are
verified. Recovery has no production presentation entry point in 7.8-B.

### Phase 7.8-C — Bilingual Recovery Interfaces and Integrated Acceptance

The local 7.8-C implementation uses startup-level composition for the
fresh-install exception. Profile redirects retain their normal rules. An
explicit native build-time slot grants evaluation access to isolated
storage, and the Android build additionally requires an evaluation-only
application ID. Production builds and web remain gated. The application's
release-gate explanation makes no production guarantee for the evaluation
envelope. [7.8-C implementation and validation](../development/milestones/7.8-C.md)

1. Expose backup/restore through Settings and restore before onboarding. Add the
   bilingual unavailable-storage guidance. Implement passphrase entry, progress,
   candidate review, explicit scope and replacement confirmation, timer retry,
   safety export and separate data/reminder status. Test compact/wide layouts,
   large text, focus, keyboard, screen reader semantics, and Persian RTL. Render
   and inspect the key English and Persian states.
2. Run integrated restore through normal app entry points on Android and Windows
   using disposable synthetic stores and release-appropriate builds. Exercise
   Android-to-Windows and Windows-to-Android files. Record native counts separately
   from Dart/widget tests and verify release prerequisites separately. Web feature
   enablement remains gated by the PR8 evidence.

| Acceptance focus | Required evidence |
|---|---|
| Snapshot and output | Race an independent write across section reads and a timer start at snapshot acquisition. Result is one complete snapshot or a visible blocker. Record maximum write delay, memory and restore duration at the supported workload ceiling. Simulate picker cancellation, source mutation after selection, insufficient space, truncation and readback failure. Preserve a previous good archive and every local record. |
| Corruption and versioning | Known-answer crypto vectors across supported runtimes. Reject wrong passwords, header/ciphertext/tag changes, unsupported versions, malformed UTF-8/JSON, duplicates, unknown sections and malicious lengths before any destructive operation. Validate body changes made by a party who knows the password. Retain supported v1 goldens and migrated source fixtures. |
| Ownership and durable history | Restore into a different owner/workspace and one with identical IDs. Reject dangling/cross-owner joins, conflicting current pointers and cyclic or invalid correction/segment chains. Compare all portable records and normal feature reads, including legacy no-segment occurrences, Jalali/Gregorian floating dates, fixed/undiscoverable zones, frozen device-zone segments, moved/skipped/restored and retired occurrences, one-off and recurring rules, manual corrections and goal bindings with unresolved attribution. |
| Atomicity and stale work | Inject failure after deletes and between inserts, kill during replacement before commit and after commit before reload, and restart on the production platform executors. Verifiably old or new complete state and selection, with no mixed observer reads. Attempt writes from retained routes, late async timer/materializer work, a second process and same-ID owner sessions. |
| Timers and reminders | Block a timer on any profile at export and restore. Reject imported active state. Preserve paused/stopped originals, and validate no fabricated elapsed time. Exercise reminder cleanup failures, crashes before and after cancellation acknowledgement, same-key/same-ID replay, permission loss, unsupported delivery, no past catch-up, and post-commit reconciliation retries without a second data restore. |
| Startup and privacy | Recover a fresh offline install before onboarding. An unreadable or migration-failed database and its sidecars remain intact. Inspect archives and temporary paths for private exclusions, verify the OS transfer rules, and confirm diagnostics and UI errors contain no secrets or raw database content. |

Every future implementation assignment must include the mandatory source
documentation and milestone evidence standards in [AGENTS.md](../../AGENTS.md).
Document all handwritten declarations and lifecycle, validation and rollback
invariants. Record exact scope, raw hashes, tests and provenance in the milestone
record, handoff and roadmap with targeted formatting, static analysis and
regression evidence. Record any new policy decision before implementing it.
Git publication remains separately authorized.

## Phase 7.15-A2 compatibility candidate

The evaluation envelope and cryptographic parameters are unchanged. Logical v3
appends the required timer_clock_events section to the v2 positional manifest.
Authenticate and check the exact canonical version-specific section list before
mapping legacy v1/v2 to empty newer sections. Existing goldens remain immutable;
older readers explicitly reject v3. PR3 still rejects any running/open timer,
including a clock-blocked timer. Resolved clock evidence must reference an
original closed timer segment; terminal credit matches its original stopped
interval, not a later correction. No new restore capability or production
format/security/capacity approval. Migration and compatibility require host tests.


## Phase 7.15-A2 R3 — clock-evidence compatibility (2026-12-16)

Scoped conditional engineering acceptance: schema v10 and logical payload v3
carry the retained timer clock observations and decisions. Canonical v1/v2
input maps absent newer sections to empty lists; old readers cannot read v3.
PR3 remains unchanged: unresolved running/open intervals block backup and
replacement, and imported active state is rejected. Explicit resolution must
occur in the normal timer workflow. No production encryption parameters,
format freeze, resource limits or native interoperability qualification are
approved by this host evidence. See [A2 evidence](../development/milestones/7.15-A2.md).
