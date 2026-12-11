# Offline timezone data — 7.5-G candidate workflow

## Decision and scope

The accepted 7.5-B historical bundle uses Dart `timezone` 0.11.2 / IANA
2026e. Its full-name dataset is retained before 2038-01-01 UTC. The candidate
supplements it with exact future offset periods derived from the same IANA
release, not from an extrapolated final offset. The R2 offline data and unit/widget acceptance gate is satisfied on reviewed source and developer-executed evidence; publication is verified at [e7974478](https://github.com/TheNullest/zamaan/commit/e7974478cf06c5ac4ce853720ed7b117f63b0195). Native/platform release validation remains separate.

Alternatives evaluated:

| Approach | Decision |
|---|---|
| Remove existing cutoff or repeat the final offset | Rejected: silently incorrect DST and future legal transitions |
| Upgrade the Dart package without verified future rules | Insufficient: the bundle format/coverage must actually be verified |
| Runtime TZif/POSIX parser in Dart | Viable but introduces a parser and runtime complexity; not needed here |
| Compile official IANA sources with `zic -R` and parse explicit tables | Viable; requires a compiler/build environment on Windows |
| Generate with a pinned zic-compiled TZif distribution and CPython | Selected candidate: no new runtime dependency, reproducible wheel checksum, direct POSIX boundary enumeration and C ZoneInfo checks |
| OS or online source | Rejected as scheduling authority: cross-platform divergence and offline availability |

## Source provenance

- IANA release: 2026e, released 2026-09-29.
- Source announcement: <https://www.iana.org/time-zones/releases>.
- Compiled distribution: Python `tzdata` 2026.5 wheel, published 2026-10-03:
  <https://pypi.org/project/tzdata/2026.5/>.
- Wheel: `tzdata-2026.5-py2.py3-none-any.whl`.
- Published SHA-256:
  `b683bd1b6659ddcd810ff02ad09ba821d4bf1065072805063eb35c49617905ac`.
- Actual wheel checksum and internal IANA version must both match. Preserve the
  wheel's license notices in [timezone-data-LICENSE.txt](timezone-data-LICENSE.txt).
  The IANA data and Python distribution have their own licensing; this workflow
  does not alter the Dart package's license.
- TZif semantics: <https://www.rfc-editor.org/rfc/rfc9636.html>.

The required 2026e wheel was not accessible to the assistant's execution
container. The available IANA 2026b fixture was exercised there; it is not
production data and must never be substituted for the pinned input.

## Build-time generation and independent checks

Use CPython 3.13 (the generator was exercised on CPython 3.13.5). No Python
package installation or WSL is required if the wheel and Python are available.
The Python standard library reads the compiled TZif data from the wheel. The
private CPython `_common.load_data` and `_zoneinfo._parse_tz_str` interfaces
are used **only at build time**; pin the major/minor toolchain, record the exact
patch version and review private API changes on every update. The public C
`ZoneInfo.from_file` implementation independently checks each explicit transition,
its preceding second, interval midpoints and final boundary offsets.

The algorithm enumerates explicit UTC transitions and exact future footer
transition candidates for each year (including adjacent-year padding). POSIX
wall-time transition scalars are transformed into UTC using the offset in effect
before each transition. This supports southern seasons, negative/non-hour DST,
Julian/calendar rule forms, leap years and signed/out-of-day transition times
through the pinned parser. A nonempty footer is required; any parse, version,
offset-envelope or verification failure stops generation. It is not safe to
pretend that an unspecified footer is a fixed offset. The generator does not
sample periodically to discover transitions.

From the canonical application, the command is equivalent to:

```powershell
py -3.13 'E:\Flutter.Dart\Zamaan\implementation\tool\generate_schedule_timezone_extension.py' `
  --wheel 'D:\OS Folders\Downloads\tzdata-2026.5-py2.py3-none-any.whl' `
  --output 'E:\Flutter.Dart\Zamaan\implementation\lib\features\task_center\data\timezone\schedule_timezone_extension.g.dart' `
  --metadata 'E:\Flutter.Dart\Zamaan\implementation\docs\development\manifests\7.5-G-timezone-data.json'
```

For initial installation use the guarded installer, which runs generation twice
in a temporary directory, compares bytes before installation, and copies license
notices. The above generator command is documented for reproducibility; do not
use it to overwrite reviewed candidate bytes. A new approved data update must
be separately scoped and validated.

Generated lists contain one initial offset in seconds followed by UTC epoch-second
and new-offset pairs, deduplicated across identical name/alias series. The
metadata records exact input provenance, artifact SHA-256, range, counts and
Python version. Generated source is not handwritten or formatter-edited.
Runtime lookup uses a binary search and converts exact seconds to milliseconds.
The historical bundle and generated name map must agree for every historical
name throughout the 2037 overlap year; every transition, not just seasonal
samples, is checked by the Dart test suite. An absent name fails explicitly
beyond the join; release acceptance requires all supported historical names.

## Coverage and limitations

- Historical source: existing behavior before 2038-01-01 UTC, including existing
  historical approximation limits. The overlap starts 2037-01-01 UTC.
- Future extension: `[2038-01-01T00:00:00Z, 2500-01-01T00:00:00Z)`.
- Variable-offset names, including historically variable names with constant
  future rules, have a bounded final period. Names proven constant across both
  datasets retain their existing calendar coverage (e.g. Etc/UTC).
- Gregorian 1–9999 and Jalali 1–3176 calendar limits are unchanged; a civil date
  can be valid while its timed projection is outside supported coverage.
- All future projections are conditional on the installed IANA rules, not a
  guarantee that future legislation will remain unchanged.
- No runtime network, filesystem timezone lookup or OS rule dependency is added.
  Existing named device discovery remains separate; unsupported platforms stay
  explicit. No native/manual, Android/web or production durability claims.

## Updating the dataset

1. Approve a bounded update assignment, obtain authoritative IANA release and a
   reviewed matching compiled input, verify release identity/checksum/license.
2. Evaluate the historical package version and extension together; keep their
   release versions compatible and verify the full overlap year. Update the
   pinned source metadata, constants and lockfile only if needed. Review any
   changed aliases, explicit rules, range and offsets. Never substitute a later
   or earlier source silently, or normalize reviewed raw bytes.
3. Generate twice using the pinned toolchain and compare artifacts. Run full
   dataset checks, reference UTC vectors, all recurrence/edit/materialization
   regressions and isolated SQLite close/reopen with intentionally changed rules.
   Review bundle size and startup/runtime cost. Preserve all old validation
   records; add a new data-version record and integrity manifest.
4. Install the immutable dataset with an application release; no in-app download
   service or runtime hot swap. Every operation uses one immutable dataset.
5. Existing protected, elapsed, started, skipped, historical and authoritative
   fixed-move rows retain their stored authority. Eligible future timed placements
   are recalculated on explicit materialization even if name and revision match;
   unchanged results cause no writes. A refresh cannot rebase into the past.
   No nominal key, opaque ID, schedule revision, session or goal association is
   changed solely by a data update. Never backfill or rewrite history eagerly.
6. Record independent acceptance and publication separately. Do not start 7.5-F
   before applicable 7.5-G acceptance gates are satisfied.

## R2 accepted data evidence

The developer generated and reproduced the actual pinned IANA 2026e wheel on CPython 3.13.17. The generated Dart source is 543,326 bytes, with SHA-256 `44e61ab1bd087cd0872c3b1ebd8eed4b75e57024ed38bacdee89f129a1ce281b`, 598 names, 63 distinct series and 25,988 offset changes. The archived table was independently checked structurally; recorded 12 public ZoneInfo vectors, full-dataset seam and boundary tests, file-backed update and full regression suite passed. No independent 2026e generation or Flutter rerun in the review environment is claimed. Raw source size is not compiled application footprint. Refer to the [R2 reviewed manifest](manifests/7.5-G-R2-reviewed.json) for exact evidence. The dataset metadata remains frozen as original generation evidence.
