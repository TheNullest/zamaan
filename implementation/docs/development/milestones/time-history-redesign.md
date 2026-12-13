# Time tracking and history workspace redesign

## Scope and baseline

Prepared for manual implementation on `feature/presentation-layer`, published
checkpoint `13fb3fe8a4a0825a16adcefb8999c8504913affa`, retaining the local Dashboard,
Calendar, task editor, adaptive navigation R2, organization R3 and Phase 7.8-D/E
work. History, timer controls and tests were read from the developer's local
source export. The remote branch was independently checked against the baseline.
No database, domain, dependency, router, recovery or production signing changes.

## User-facing increment

- Matte record cards grouped by effective local start date, with duration,
  source, correction status, explicit association and the complete original and
  correction audit. Wide layouts use a bounded activity panel and record pane;
  compact layouts use a single content scroll with an accessible action bar.
- Date presets and an inclusive custom Gregorian start-date range; task/subtask
  choices use exact observed identities. Global history can select standalone
  entries. Scoped routes retain their original scope. Filters are temporary,
  affect the list only, and do not set the write association. Today and recent
  periods are reevaluated on view rebuild/refresh. Records crossing a boundary
  are included according to their effective start; durations are not clipped.
- Display-only arithmetic sum of closed matching record durations, with overlaps
  counted separately and no claim of unique elapsed time. Open records are
  excluded; total is truncated to whole seconds once. No new overlap policy,
  interval merging, accounting or persistence is introduced (FR-HIST-01,
  FR-TIME-02, S8). Timer actions continue to use the shared TimerCubit.
- English/Persian history and editor-owned controls, directional layout, and
  optional Jalali labels using the existing civil calendar arithmetic. The
  calendar choice is local to this history route. Gregorian input and exact UTC
  preview remain authoritative; unsupported Jalali coordinates are explicitly
  labeled Gregorian. Existing repository errors, user data and retained
  occurrence reference labels are not retranslated. No new date parser.
- Manual-entry and correction dialog styling and copy preserve exact instants,
  reason, failed drafts, original associations, revision checks and overlap warnings.

## Intended source paths

- `lib/features/task_center/presentation/history/history_filters.dart` (new)
- `lib/features/task_center/presentation/history/views/history_view.dart`
- `lib/features/task_center/presentation/history/time_entry_editor.dart`
- `lib/features/task_center/presentation/tasks/views/timer_controls.dart`
- `test/features/task_center/history_filters_test.dart` (new)
- `test/features/task_center/time_history_widgets_test.dart`

## Validation and limitations

Candidate preparation and source inspection are not Flutter/Dart/PowerShell
execution. The package uses the locally successful Organization R3 process
runner with scope-specific commands, separate logs, deadlines and rollback.
New pure tests cover corrected starts, inclusive civil dates, exact target
identity, standalone rows, ordering and closed-duration arithmetic. New widget
cases cover filter application, totals, resize, saved identity preservation,
Jalali display, Persian RTL and cancellation. The existing time history, timer,
calendar/occurrence and dashboard tests remain applicable. No test result or
visual acceptance is claimed before execution. Native screenshots, physical
Android verification, representative large-history performance and consolidated
regression remain pending. Production recovery stays gated.

## R2 analyzer remediation (2026-12-13)

Developer-reported R1 execution passed native exit-code capture and both
formatting gates. Static analysis exited 1 with two informational
`curly_braces_in_flow_control_structures` findings in `history_filters.dart`
(formatted line 318) and `history_view.dart` (formatted line 201). Tests were
not reached. The installer reported rollback of all six Dart paths. R2 adds
blocks around the existing custom-range update and filter lifecycle guard;
conditions, statements, tests, and installer remain unchanged. No new
execution or acceptance is claimed.

## R3 compact-viewport test remediation (2026-12-13)

Developer-reported R2 execution passed both format gates, clean analysis and
all three history-filter tests. The supplied structured history-widget log
records five passed cases and one failed case. In the standalone manual entry,
overlap and correction audit scenario, the tap on Correct record was at
(160.7, 627.0), outside the 800 x 600 viewport. The correction editor did not
open and the subsequent Save time finder failed. The installer reported
restoring all six Dart paths; later regression commands were not reached.

R3 changes only the test's correction navigation: scope the action to the
original record identity, center it using Scrollable.ensureVisible, settle
the layout, assert hit-testability and confirm that the actual correction
editor targets the original record before saving. Existing reason validation,
overlap, original interval, correction revision and duration assertions remain.
All four production Dart files, the pure filter tests and the R2 installer are
unchanged. This is a proposed test navigation repair, not proof that all
physical-device interaction or production UI behavior is correct. The full
scoped validation remains required; no R3 execution is claimed.

## Developer-host validation supplement

Local execution date: 2026-12-13.

All commands below exited 0 on the developer host. Native manual and physical-device checks were not run by this script.

- `dart format <external candidate> [lib/features/task_center/presentation/history/history_filters.dart, lib/features/task_center/presentation/history/views/history_view.dart, lib/features/task_center/presentation/history/time_entry_editor.dart, lib/features/task_center/presentation/tasks/views/timer_controls.dart, test/features/task_center/history_filters_test.dart, test/features/task_center/time_history_widgets_test.dart]`: exit 0; 1.042 s; stdout SHA-256 `8cd50f06430eee8211efacd4a8c23359dff9f62bc82a4aaff4cb1f49803fd0c8`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `dart format --output=none --set-exit-if-changed lib/features/task_center/presentation/history/history_filters.dart lib/features/task_center/presentation/history/views/history_view.dart lib/features/task_center/presentation/history/time_entry_editor.dart lib/features/task_center/presentation/tasks/views/timer_controls.dart test/features/task_center/history_filters_test.dart test/features/task_center/time_history_widgets_test.dart`: exit 0; 1.675 s; stdout SHA-256 `0dc3fe4fc6ed80aed88931e1c82ca75702bb9ec122b7dd174384916a13e9d956`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `flutter analyze --no-pub`: exit 0; 5.74 s; stdout SHA-256 `87ae3c27ccab67e884028ad1d3eb7222ccdea858604a14f4079b7cf6ce170637`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/task_center/history_filters_test.dart`: exit 0; 4.572 s; stdout SHA-256 `c1e472ced23107598549246304426aa86da7ec520d8a0f7b3554df687da842c1`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/task_center/time_history_widgets_test.dart`: exit 0; 13.792 s; stdout SHA-256 `ac8463910fb10185f758cdc62e25ecb7eb8593cb8e57c5489f272f5d0e2bc9bb`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/task_center/timer_widgets_test.dart`: exit 0; 7.228 s; stdout SHA-256 `5a7944d6b7c84a976ac47c90a303cbe897c6ec169355ccc6d985c81f1b13ae5d`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/widget_test.dart`: exit 0; 8.567 s; stdout SHA-256 `2d1d139bf08a912b09f8a36f876edb384180370046c8b327a35bded8bfd00cba`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/task_center/calendar_workspace_test.dart`: exit 0; 24.392 s; stdout SHA-256 `0a77202c54ab3e48ac61b0efc4b7640ad4a3af3f7a462b563cffd481610fa6ab`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/task_center/dashboard_widgets_test.dart`: exit 0; 6.931 s; stdout SHA-256 `87482e9bac0d0a92451a88d8fd50dca1be9b1413f354445134b802009f9403a7`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.

Full regression was not requested; run it before consolidated publication.
Test counts are retained in the external logs; no count is inferred here. The exact local payload inventory is in [the manifest](../manifests/time-history-redesign.json). Publication remains unauthorized.
