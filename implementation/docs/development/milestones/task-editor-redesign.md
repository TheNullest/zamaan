# Task and subtask visual refresh

Locally validated on 2026-12-13 at `13fb3fe8a4a0825a16adcefb8999c8504913affa`
on `feature/presentation-layer`, over the local Dashboard and Calendar
refreshes and Phase 7.8-D/E changes.

The editor groups task details, organization, saved-target actions and
schedules. Subtask cards separate each child's draft, status, timer, history,
goals and schedules. Advanced mode adds existing priority information. Task
rows retain their order and actions with clearer status. Completion status
is informational in these forms. Existing task, timer and schedule commands
remain authoritative.

The Save footer now reserves space outside the form's scroll viewport.
The exact-target Add schedule button stays above the schedule query results.
A short-viewport widget case verifies its hit area above the footer, saves a
child schedule and checks that the unsaved parent draft survives. The native
Windows case revealed and tapped the same child action, saved and reopened
its independent rule, and round-tripped the display preference.

## Validation

- Local Flutter 3.50.1 and Dart 3.14.0.
- No-write Dart format passed on the eight presentation and widget-test paths.
  The modified native test hunk follows formatter output, preserving existing
  formatting elsewhere in that file.
- Scoped `dart analyze --fatal-infos` reported zero issues on all nine paths.
- The focused run passed 25 widget cases. Three additional child timer and
  goal route cases passed. One targeted native Windows integration case
  passed, excluding teardown.
- The pre-change widget fixture passed once. Inspected before/after Flutter
  renders at 1440 × 1000 and 390 × 844 plus Persian RTL at 320 dp and 1.5×
  text scale. Captures are out of tree. Physical mobile and the historical
  full suite were outside this validation.

```text
flutter test --no-pub --timeout 45s --dart-define="ZAMAAN_TASK_FORM_CAPTURES=<local-evidence-directory>/after" test/features/task_center/task_form_workspace_test.dart test/widget_test.dart test/features/task_center/organization_widgets_test.dart test/features/task_center/timer_widgets_test.dart test/features/task_center/time_history_widgets_test.dart test/features/task_center/schedule_editor_test.dart test/features/task_center/dashboard_widgets_test.dart
flutter test --no-pub --timeout 35s --name "subtask timer retains exact selected occurrence|subtask goals record and correct retained quantity|saved child duration requires explicit historical review" test/features/task_center/calendar_workspace_test.dart
flutter test --no-pub -d windows --timeout 60s --plain-name "native schedule editor saves an independent subtask rule and reopens its display mode" integration_test/windows_persistence_test.dart
```

## Source integrity

Local raw working-file bytes for this increment.

| Path relative to implementation | SHA-256 |
| --- | --- |
| `lib/features/task_center/presentation/tasks/views/task_form_view.dart` | `6108b5ec8c655e1ead75ef63b6a540211c603e43f17c3ec28524952dca8edb45` |
| `lib/features/task_center/presentation/tasks/views/today_tasks_view.dart` | `c6a3bdefa85babb6b56315c53933aed94aaddf59b5133a79aeda51db3ba8edd3` |
| `lib/features/task_center/presentation/tasks/views/timer_controls.dart` | `f29a33533f569844798aee051a8507b6d57d5e237ed5493d7ce20fbc8735bb01` |
| `lib/features/task_center/presentation/scheduling/schedule_section.dart` | `66feca612dd4daf0bc20177960891b648f122f532cde71eb47d818f0b6084700` |
| `lib/features/task_center/presentation/organization/task_assignments.dart` | `00d9aee964c89e30da7f9d97fbc95635d285d7e5a6a495ab7a3715755cff88d8` |
| `test/features/task_center/task_form_workspace_test.dart` | `42deffacf8cbdcdc46134c14991f7a8721cc3d1fa7955012ac9cfe07d73bd9c5` |
| `test/features/task_center/organization_widgets_test.dart` | `9219be14176da7edbc3060995d4633deca37097e2ea3ca649c8407f166f335dd` |
| `test/features/task_center/time_history_widgets_test.dart` | `c2fc151ce4df073c1d5a191e5e76ce527d4ef3c9ac46eacefe2dd1f3cd5a2521` |
| `integration_test/windows_persistence_test.dart` | `403caf90adf685f42d004b43221469bbdd5c101655bd82b05e448b054e62d46e` |
