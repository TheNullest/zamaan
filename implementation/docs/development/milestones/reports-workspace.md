# Basic reports workspace

## Scope and baseline

Published branch `feature/presentation-layer`, checkpoint
`13fb3fe8a4a0825a16adcefb8999c8504913affa`. The developer reported local Goals
Workspace R2 acceptance (69 focused executions, clean analysis and formatting).
Preserve all earlier unpublished increments, recovery restrictions and native
release gates. Source review uses the earlier local source archive and the
accepted Goals R2 payload, with exact installed smoke-test identity checked on
host. Published checkpoint was independently compared to the remote branch.

Deliver FR-HIST-01 basic saved-record sums and breakdowns in the existing
Reports tab. Reuse History's effective-start selection and whole-second
arithmetic display. Today, last seven and thirty civil days, and all dates are
presentation filters. Full closed durations count even across midnight;
open segments do not count. Overlaps count separately, not as unique elapsed
time. Sources are exclusive, target grouping uses exact task/subtask identity,
and standalone rows remain separate. No aggregate goal attainment, unit
conversion, productivity scores, advanced analytics, policy decision on unique
elapsed time, or new authoritative records. The existing scoped goal and
history routes remain available through recorded associations. No schema,
dependency, command or repository behavior change.

The report subscribes to the originating workspace's history read contract,
hides rows on error, retries explicitly and revokes retained data on identity
change. English/Persian, RTL, matte theme, responsive panels and Gregorian /
Jalali window labels use existing presentation primitives. The default window
is last seven days; filters are in-memory. Window dates are recalculated on a
rebuild or repository emission, not by a scheduled midnight refresh. A full
history observation is reused; capacity profiling for very large histories
and native visual/accessibility verification are pending.

## Intended source paths

- `implementation/lib/features/task_center/presentation/reports/views/reports_view.dart`
- `implementation/lib/features/task_center/presentation/reports/report_summary.dart`
- `implementation/lib/shared/presentation/navigation/tab_config.dart`
- `implementation/test/features/task_center/reports_workspace_test.dart`
- `implementation/test/widget_test.dart`

Append the handoff, roadmap, architecture, milestone index, validation history
and known issues without replacing historical evidence. Generate the local
exact-byte inventory after successful validation.

## Verification

Prepared tests: effective corrected start, exact kind/ID grouping, open
exclusion, source arithmetic, unchanged input; responsive Persian/RTL and
live updates, retry/error and rapid identity revocation; production router
smoke extended with an actual synthetic persisted manual record. Existing
History filter/widget and adaptive navigation tests are required regressions.
No SDK execution in the assistant environment. Candidate formatting, fatal-info
analysis and scoped tests must pass on the developer host before acceptance.
Native visual, full integrated regression, physical-device release gates and
Git publication remain pending. Do not stage, commit or push.

## Developer-host validation supplement

Local execution date: 2026-12-13.

All commands below exited 0 on the developer host. Native manual and physical-device checks were not run by this script.

- `dart format <external candidate> [lib/features/task_center/presentation/reports/views/reports_view.dart, lib/features/task_center/presentation/reports/report_summary.dart, lib/shared/presentation/navigation/tab_config.dart, test/features/task_center/reports_workspace_test.dart, test/widget_test.dart]`: exit 0; 0.801 s; stdout SHA-256 `921985bc15fb707b8cf97d6d6160ff893e051692397908722ad6ae068ad9d7e1`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `dart format --output=none --set-exit-if-changed lib/features/task_center/presentation/reports/views/reports_view.dart lib/features/task_center/presentation/reports/report_summary.dart lib/shared/presentation/navigation/tab_config.dart test/features/task_center/reports_workspace_test.dart test/widget_test.dart`: exit 0; 0.778 s; stdout SHA-256 `e35cc67189067fff287814965bc8ce96608865b33292bb946adb5643de9688d0`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `flutter analyze --no-pub`: exit 0; 4.527 s; stdout SHA-256 `6d6303b6129d74897aa0ffd6dfa98cb65dfa56b25fd69dba126c2f2d258353d9`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/task_center/reports_workspace_test.dart`: exit 0; 5.341 s; stdout SHA-256 `a8a1d49f8ca05121b564dc37f6943242675e406041a952a1f5ba01ccf58fba3a`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/widget_test.dart`: exit 0; 10.538 s; stdout SHA-256 `a6bdf57a10d3857a1c24b01cc45b1733406db0c7dec6728c450c8faa0eb1bdba`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/task_center/history_filters_test.dart`: exit 0; 3.838 s; stdout SHA-256 `f21897491c18b926381d2235f0894034833c4cc099ae15eb5356d6b82e1f6d1f`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/task_center/time_history_widgets_test.dart`: exit 0; 12.299 s; stdout SHA-256 `307bb93d43f35e18519c5f19ae450fdc5f2120ce6e25918cc25cf4c3bcd793c4`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/shared/adaptive_home_navigation_test.dart`: exit 0; 6.156 s; stdout SHA-256 `ac1d1a3194b25074152478e6eae9fdadd2769b99c19e65b5775a071eff01afde`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.

Full regression was not requested; run it before consolidated publication.
Test counts are retained in the external logs; no count is inferred here. The exact local payload inventory is in [the manifest](../manifests/reports-workspace.json). Publication remains unauthorized.
