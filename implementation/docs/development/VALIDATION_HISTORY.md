# Validation history

Counts below are historical recorded or developer-reported evidence, not reruns. Null/unknown is not zero. Native and unit/widget suites are separate; focused subsets overlap totals.

| Phase | Full unit/widget | Windows scenarios | Evidence status |
|---|---:|---:|---|
| [7.5-E3-4](milestones/7.5-E3-4.md) | 329 | Pending | R5 accepted locally on reviewed bytes and developer-executed logs; no independent SDK rerun |
| [7.5-E3-5](milestones/7.5-E3-5.md) | Not run (focused failure) | Not run | Initial developer execution: format and analysis clean; calendar 21/22, series 36, definition 10, series Cubit 25, materialization 75. Verified archive bytes; R1/full/visual acceptance pending |
| [7.5-E3-5 R1](milestones/7.5-E3-5.md) | 331 | Not run | Developer execution: 22 calendar, 36 series, 10 definition, 25 series Cubit, 75 materialization; clean analysis/format; 4 capture scenarios, 18 reviewed widget images. Independent archive-byte review, no independent SDK rerun. Local source/widget accepted; native/manual pending |
| [7.3](milestones/7.3.md) | 72 | 2 | Accepted and published |
| [7.4-B](milestones/7.4-B.md) | 83 | 3 | Accepted and published |
| [7.4-C](milestones/7.4-C.md) | 90 | 4 | Accepted and published |
| [7.5-A](milestones/7.5-A.md) | 107 | Not exact / N/A | Accepted and published |
| [7.5-B](milestones/7.5-B.md) | 124 | 4 | Accepted and published |
| [7.5-C](milestones/7.5-C.md) | 138 | 5 | Accepted and published |
| [7.5-D](milestones/7.5-D.md) | 175 | 5 | R3 accepted and published; D/R1/R2 intermediate baselines blocked |
| [7.5-E1](milestones/7.5-E1.md) | 185 | 5 | Accepted and published |
| [7.5-E2](milestones/7.5-E2.md) | Not recorded | Not exact / N/A | Published; formal acceptance pending |
| [7.5-E3-1](milestones/7.5-E3-1.md) | 208 | Not exact / N/A | Published |
| [7.5-E3-2](milestones/7.5-E3-2.md) | 242 | Not exact / N/A | Accepted and published |
| [7.5-E3-3A](milestones/7.5-E3-3A.md) | 258 | Not exact / N/A | Locally validated; unpublished |
| [7.5-E3-3B](milestones/7.5-E3-3B.md) | 283 | Not run | Locally validated; unpublished; 25 focused passes reported |

### Independent local runs, 2026-12-10

The [acceptance and remediation record](milestones/7.5-E3-3AB-R1.md) supersedes the earlier lack of an independent run, not the historical results: A/B baseline 283 passed (conditional); corrected A/B 284 passed (accepted locally). Native/manual not run. Focused counts overlap. The earlier table preserves statuses at the time of those reports; publication is now verified in the linked record. Reconciliation ran no new tests.

**E3-3C1 local candidate:** [Shared recurrence fields](milestones/7.5-E3-3C1.md) passed 286 unit/widget tests and clean analysis. The definition editor passed 7 before and 9 after extraction. These are local implementation executions; independent acceptance and publication are pending. Native/manual checks were not run.

D intermediate full totals: 149 (D), 156 (R1), 167 (R2), all blocked before publication; final R3 175. E3-2 local intermediate totals: 230, 235, 242. E3-2D developer reported Windows integration passed, not an exact count; eight manual checks passed. E3-3A initially reported 258 before the final brace correction; the developer reported clean analysis (4.8 s) and 258 passing tests (18 s) after correction and governance installation on 2026-12-09. No independent rerun or native acceptance is claimed. See the linked records for exact distinctions.

### E3-3C1 closeout and E3-3C2 local validation (2026-12-10)

Approved independent C1 report: 286 full, clean analysis, no medium or higher findings.
The separate [C1 closeout](milestones/7.5-E3-3C1.md) passed 10 definition tests.
[C2 candidate](milestones/7.5-E3-3C2.md): 10 standalone, 10 definition, 27
occurrence/calendar, 25 workflow, 75 materialization, 34 recurrence/temporal;
**297 full-suite passes**, clean analysis and formatting. These focused results
overlap the full suite. Local executions only; no independent C2, visual or
native acceptance. Both C1 and C2 remain unpublished.

### 7.5-E3-3C2-R1 — local remediation, 2026-12-10

Independent C2 review (supplied): 297 full passes; conditional verdict, one high
and two medium findings. This supersedes the earlier pending-review status.
Three retained-callback scenarios failed on original production (exit 1);
all three passed after correction. Local corrected runs: 24 standalone,
10 definition, 27 occurrence/calendar, 25 workflow, 75 materialization,
34 recurrence/temporal; **311 full**, clean analysis, five SDK-formatted files.
See [commands, audit and evidence limits](milestones/7.5-E3-3C2-R1.md).
Independent acceptance of the replacement bytes and publication remain pending.

### 7.5-E3-3C2-R2 — local remediation, 2026-12-10

Independent R1 review (supplied): 311 full tests, 24 standalone, 10 definition,
clean analysis and six unchanged no-write format checks. All three original
historical failures reproduced against hash-verified code; all three corrected
regressions passed. R1 remained conditional on the medium same-frame authority
and low inactive-route initialization findings.

Local R2: both new regressions failed on exact R1 production (exit 1), then
passed on R2. Eight focused R2 scenarios and three original retained-control
scenarios passed. Final counts: 32 standalone, 10 definition, 27
occurrence/calendar, 25 workflow, 75 materialization, 34 recurrence/temporal;
**319 full**, clean analysis, and six unchanged no-write format checks.
Focused counts overlap. See the [R2 record](milestones/7.5-E3-3C2-R2.md)
for exact commands, provenance and known evidence limits. Independently
accepting the R2 bytes and publication remain pending.

### 7.5-E3-3C2-R3 - local remediation, 2026-12-10

Independent R2 acceptance was conditional (319 full passes): inactive-route
initialization was closed, but two input-consistency risks remained. R3 used a
real Flutter Repeat popup and test text-input client; both targeted tests failed
on unchanged R2 production and passed after the bounded shared-field fixes.
Local results: 34 standalone, 10 definition, **321 full**, clean analysis and
six unchanged no-write format checks. See the [R3 record](milestones/7.5-E3-3C2-R3.md)
for exact reproduction outcomes, commands and evidence limits. Independent R3
acceptance and publication remain pending at this local-remediation checkpoint.

### 7.5-E3-3C2-R3 - independent acceptance, 2026-12-10

Independent review of the exact R3 bytes: **321 full, 34 series editor, 10
definition editor tests passed** (focused counts overlap). Analysis was clean;
all six candidate Dart files passed no-write formatting and CRLF-aware whitespace
was clean. The reviewer verified all 14 source entries, the empty index and the
unchanged 23-path candidate inventory. Both R3 findings were closed, with no
material defects demonstrated. See the [R3 record](milestones/7.5-E3-3C2-R3.md)
and [reviewed-source manifest](manifests/7.5-E3-3C2-R3-reviewed.json).
The documentation-only closeout did not rerun tests. Publication, native
validation and production calendar integration remain open.

### 7.5-E3-3C3 - candidate preparation, 2026-12-10

Reviewed the uploaded R3 archive (24 paths, six reviewed raw-byte entries)
and published calendar integration points. The developer's preflight reported
matching branch/HEAD/upstream/live remote, empty index, 24 milestone paths,
two unchanged unrelated files and all 14 protected source entries. No new
Flutter execution is claimed. The [C3 record](milestones/7.5-E3-3C3.md)
separates candidate preparation from pending installation, formatting, analysis,
focused and full regression execution and independent acceptance.

### 7.5-E3-3C3 - local validation and archive acceptance, 2026-12-10

The developer ran the C3 validator on the exact candidate. Initial no-write
formatting reported two of four files changed (exit 1); scoped formatting
succeeded, then all four passed no-write formatting (exit 0). Analysis was
clean. Six C3 integration tests, 20 calendar tests and **327 full tests**
passed (focused counts overlap). The final validator reported matching
inventory, raw reviewed-source hashes and candidate bytes, clean whitespace
and an empty index. The reviewer recomputed ten uploaded source hashes and
lengths, compared the entire 30-path archive with the 24-path R3 archive
and original package, and inspected the changed production code and tests.
Six previous documentation paths changed, 18 prior paths were unchanged,
and six paths were added. The eight published reviewed source entries and
unrelated files are checked by the local validator, not included in the ZIP.
Acceptance is based on reviewed local execution evidence, not a separate
independent Flutter run; no SDK commands were replayed at closeout.
See [C3 record](milestones/7.5-E3-3C3.md) and [reviewed source manifest](manifests/7.5-E3-3C3-reviewed.json).
Native/platform, visual and publication gates remain separate.

### E3-3C publication reconciliation and FV-AI-01 documentation, 2026-12-10

Git observed: [E3-3C publication](https://github.com/TheNullest/zamaan/commit/0a1ddc16ac9f104cc15026867595fb0ebfa0ee08) on `feature/presentation-layer`,
parent `bc818ce62e88bb034fd2992dd67f036c55df29dd`, with exactly 31 milestone paths
(10 Dart and 21 documentation/evidence). This supersedes historical local-
unpublished status, not the original test evidence or review provenance.
The prior 327 full / 20 calendar / six C3 passes remain developer-executed
local results reviewed by the candidate author. Native/visual/platform gates
remain open. FV-AI-01 is documentation only, not implemented. No SDK tests
were replayed. See the [documentation record](milestones/FV-AI-01-documentation.md)
and local documentation manifest for scoped validation; no AI test execution
or new product acceptance is claimed.

## 7.5-G candidate preparation and prior publication reconciliation

E3-4 R5 and E3-5 R1 are published together at [32688d1](https://github.com/TheNullest/zamaan/commit/32688d16b4539e67bdb87e7c9e68abb23d65841f). Inherited evidence: 331 full unit/widget passes, clean analysis, 18 reviewed widget captures, six reviewed Dart files and an exact 18-path commit inventory. No independent SDK rerun is implied.
Candidate generation was exercised against the available IANA 2026b fixture only in the assistant environment (598 names, 64 unique offset series, 26,092 offset changes). Ten representative zones matched glibc zdump exactly through 2499 on that fixture. No Dart/Flutter/Windows execution here. Production 2026e generation and all Flutter validation must be recorded from the local runner; no new passing test count is claimed.

## 7.5-G initial local validation (developer-reported)

R1 installation and six-file format passed. Analysis: one warning. Focused 158/159; full 338/339; timezone-only rerun 5/6. Whitespace failed. Production dataset reproduced. See [7.5-G remediation](milestones/7.5-G.md) for evidence limitations and rationale. No R2 Flutter results are claimed.

## 7.5-G-R2 local validation and review (2026-12-10 UTC)

Developer-executed on Dart 3.14.0, Flutter 3.50.1, CPython 3.13.17: six handwritten Dart paths unchanged by no-write format, analysis clean, 159 focused and 339 full unit/widget passes; tracked Git whitespace clean, data reproduction passed. Eight commands exited zero; all 16 archived output streams and 29 payloads plus the candidate manifest were independently byte-verified. Twelve Casablanca/El Aaiun vectors matched the recorded public ZoneInfo reference. Generated data has 598 names, 63 distinct series and 25,988 offset changes. See [reviewed manifest](manifests/7.5-G-R2-reviewed.json) for exact identities and commands. No independent SDK rerun, native/manual closure or publication is claimed.


## 7.5-G publication and 7.5-F audit entry (2026-12-11)

GitHub live ref and 31 published Git blob identities independently checked at [e7974478](https://github.com/TheNullest/zamaan/commit/e7974478cf06c5ac4ce853720ed7b117f63b0195). The prior local publication report records 62 protected historical identities and no new SDK execution. Inherited 339 full and 159 focused passes remain developer-executed, reviewed evidence. 7.5-F diagnostic probes are prepared, not executed or accepted at this audit-entry revision. See [audit](milestones/7.5-F.md).

## 7.5-F initial diagnostic review and R1 approval (2026-12-11)

Initial diagnostic evidence reviewed on 2026-12-11: six developer-executed tests passed (one expected-bug reproduction and five correctness cases), exit 0. F-01 reproduced non-DST range failure, later narrow-query omission and atomic cold/partial rollback. F-02 verified distinct nominal IDs at a coincident 2040 New York gap instant. F-03 verified counted monthly Gregorian/Jalali SKIP and CLAMP, one-candidate pagination, ranks, partial/warm persistence and watched membership. Actual formatted probe source and log streams inspected; stdout/stderr SHA-256 match the execution record. Eight recorded isolated/live index checks and the developer recovery check preserve the index; all 15 audit-entry files and both unrelated local file identities were verified by the reported recovery. The R2 final scope guard misclassified four approved untracked files due to the Windows `Implementation/` prefix. Do not count this as a runtime failure or claim a new full-suite run. Earlier audit-entry descriptions are historical. The original candidate manifest and external audit archive remain frozen.

The test command was `flutter test --no-pub --reporter expanded test/features/task_center/phase_7_5_f_audit_probe_test.dart` (absolute path supplied by installer). Developer-executed 6/6 in-memory tests, 2026-12-11 13:11:50–13:11:55 UTC. R1 source/test preparation is not an SDK execution. See [R1 record](milestones/7.5-F-R1.md) for archived hashes, planned commands and pending evidence.


## 7.5-F-R1 independent acceptance (2026-12-11)

Developer-executed Dart 3.14.0 / Flutter 3.50.1: scoped format, no-write format, `flutter analyze --no-pub`, 255 focused and 354 full unit/widget passes. All seven command exit codes 0; 14 exact log hashes, 23 candidate identities and ten index checkpoints independently reviewed. The full command and focus path inventory are recorded in [reviewed manifest](manifests/7.5-F-R1-reviewed.json). No assistant SDK rerun. R1 candidate and original audit manifests remain frozen; documentation statuses are superseded explicitly. F-01 closed for approved projection behavior. R2 additional ten defined tests are pending execution; do not count them as passes.

## 7.5-F-R2 independent acceptance and final audit closeout (2026-12-11)

Developer-executed R2: seven commands exit 0; clean `flutter analyze --no-pub`; scoped format and no-write format (six files, zero changed); 265 focused and 364 full unit/widget passes. Independent archive review verified 27 candidate identities, 26 frozen manifest payloads, 14 raw log hashes and eleven unchanged live/private index checkpoints. Parallel expanded output did not individually name all ten new cases. The separate developer console transcript from `flutter test --no-pub --concurrency=1 --reporter expanded test/features/task_center/phase_7_5_f_final_audit_test.dart` shows all ten named cases and `+10: All tests passed!`; this is reported transcript evidence, not an independently hashed raw log, and does not increase the aggregate count. Exact original commands, source hashes and provenance: [R2 reviewed manifest](manifests/7.5-F-R2-reviewed.json). No assistant SDK rerun. R1/R2 accepted locally within the approved audit scope; documentation-only closeout and separate Git publication. Native/platform and product-policy gates remain open.

## 7.6-A — prepared candidate (2026-12-11)

Inherited accepted 7.5-F evidence: 364 full, 265 focused and ten separately
reported serial passes; clean analysis/no-write format. Remote publication
reverified at `959c28a58ec119de4b4f4da83ecdcb952b4aca2b`. No new Flutter or Dart
execution claimed by candidate preparation. Local offline dependency setup,
scoped Drift generation, formatting, analysis, focused tests and full suite
are guarded validation steps. Native migration/reopen tests are synthetic
database tests, not platform acceptance. Exact local logs and raw candidate
identities must be independently reviewed before acceptance.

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

## 7.6-A-R1 independent acceptance and guarded recovery (2026-12-11)

Accepted locally on independently reviewed source and developer-executed
verification: 377 full and 143 focused unit/widget tests, clean static analysis,
and no-write formatting of ten handwritten Dart files (zero changed). Counts
are overlapping, not additive. Nine SDK commands exited zero (Flutter 3.50.1,
Dart 3.14.0); 18 exact stdout/stderr SHA-256 identities and 24 original candidate
payload identities match. The initial candidate analyzer failure remains
historical evidence. R1 passed validation but Windows PowerShell rejected the
null backup path in File.Replace during live installation. The guarded recovery
used a valid backup path and installed the exact already-tested 24 payloads,
without any SDK rerun, source changes or Git mutations. The recovery record
reports unchanged index and unrelated bytes. Independent archive inspection
matched 47 shared failure/recovery entries byte-for-byte, the original failure
archive hash and the frozen v6 schema fixture to its recorded baseline raw hash.
See [reviewed manifest](manifests/7.6-A-R1-reviewed.json) for exact identities,
command arguments and provenance. The manifest describes the original tested
snapshot; documentation closeout explicitly supersedes its Markdown statuses.

The closeout is documentation-only; preserve all 13 non-Markdown candidate
payloads (10 handwritten Dart files, generated Drift file, schema and fixture).
The intended final publication inventory is 25 paths: the original 24 plus
one reviewed manifest. Publication remains separately authorized. No new SDK
execution, native/manual UI acceptance, production migration, Android/web
storage durability or 7.6-B/C implementation is implied. Other open product
policies, E2 formal closeout and future capability boundaries remain unchanged.
