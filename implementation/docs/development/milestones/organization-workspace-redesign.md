# Organization workspace redesign and creation-action ownership

Status: proposed implementation, awaiting developer-host execution. Published baseline `13fb3fe8a4a0825a16adcefb8999c8504913affa` plus installed adaptive navigation R2 and exported local redesigns.

## Scope

- Present projects, categories and tags in theme-aware cards, with a bounded responsive workspace, explicit counts, empty states and contextual create/edit/delete actions. Localize presentation labels in English and Persian; existing repository error text is unchanged.
- Keep existing Cubit and persistence authority, restricted deletion confirmation, failed-draft retention and existing route contracts. No schema, domain policy or new dependencies. Search/filtering is deferred.
- The shell owns global creation on the rail/sidebar and on narrow non-Tasks branches. Narrow Tasks retains its own New task control. A presentation-only inherited scope communicates the actual shell layout, without remounting the router. Standalone dashboards retain their action.
- Retain all Phase 7.8-D/E gates, prior dashboard/calendar/task UI work and R2 acceptance evidence. The Settings shortcut duplication is outside this increment.

## Validation plan

Run format, static analysis, existing navigation and relevant widget regression suites. New cases cover production-router action ownership on phone, rail and sidebar and Persian organization creation, layout and persistence after resizing. Native visuals, keyboard/accessibility, physical mobile and full regression remain separate checks. No execution or acceptance is claimed by this candidate record alone.

## R1 test lifecycle remediation

The initial developer execution reported a 600-second timeout for test ID 25,
followed by `Bad state: Application already initialized` in the onboarding
smoke case. The supplied log tail does not identify ID 25 by name. The new
production-router creation-ownership fixture is a likely source, not a
confirmed root cause. The R1 test uses a fixed clock, bounded real/fake-clock
disposal patterned on the existing occurrence integration fixture, explicit
route return, and phase diagnostics. The earlier calendar smoke fixture uses
the same disposal helper. The onboarding test identifies the actual dashboard
creation control by its stable key; downstream persistence assertions remain.
All four production Dart payloads and organization-specific tests are unchanged.
The installer isolates the ownership and app-smoke checks before the remaining
regressions, adds per-test timeouts, live progress and command deadlines. R1 is
prepared, not executed or accepted. A cleanup failure remains a failed gate.

## R2 installer exit-status remediation

The R1 developer-host formatting command reported six formatted files but the
installer rejected a blank exit status (`exit `). This occurred before writing
any candidate source to the repository. No R1 analyzer or widget gate was
reached in that run. The null exit status is an installer observation, not an
established Dart formatting failure. R2 replaces the PowerShell Start-Process
exit-status path with the .NET process API and confirms success/failure status
with a local 0/7 preflight probe. It preserves live progress, timeouts, separate
raw output, exact payload guards and rollback protection. All six Dart payloads
(including the R1 test changes) remain byte-identical. R2 execution and acceptance
remain pending; no earlier test timeout is claimed resolved.

## R3 analyzer remediation

The R2 developer-host run verified native exit-code capture (0 and 7),
formatted six Dart files, and passed the no-write format check. Analysis
exited 1 on the single informational `unnecessary_import` diagnostic in
`test/widget_test.dart`: material_ui already exports `debugPrint`. All six
installed source/test paths were reported restored. No widget tests were
reached. R3 removes only the redundant foundation import; all four
production Dart files, the organization test file, all test assertions,
and the R2 installer are unchanged. No timeout or functional acceptance
is claimed. Run the existing validation sequence with rollback protection.

## Developer-host validation supplement

Local execution date: 2026-12-13.

All commands below exited 0 on the developer host. Native manual and physical-device checks were not run by this script.

- `dart format <external candidate> [lib/features/task_center/presentation/organization/organization_view.dart, lib/shared/presentation/home/widgets/task_creation_scope.dart, lib/shared/presentation/home/screens/home_screen.dart, lib/features/task_center/presentation/tasks/views/today_tasks_view.dart, test/widget_test.dart, test/features/task_center/organization_widgets_test.dart]`: exit 0; 0.848 s; stdout SHA-256 `6c038507804965b41a5bf632256d5d5ea98bd131668530b5c7e73e5c6e8b7f04`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `dart format --output=none --set-exit-if-changed lib/features/task_center/presentation/organization/organization_view.dart lib/shared/presentation/home/widgets/task_creation_scope.dart lib/shared/presentation/home/screens/home_screen.dart lib/features/task_center/presentation/tasks/views/today_tasks_view.dart test/widget_test.dart test/features/task_center/organization_widgets_test.dart`: exit 0; 0.93 s; stdout SHA-256 `e7ef019decd411c978bd04811872b0dc34136161a3c7f441020b882f9e7526d7`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `flutter analyze --no-pub`: exit 0; 3.755 s; stdout SHA-256 `a3f904a547cd289b2d56f3e56f53ffb9e9e80b342a82dcda8ea3413d22332de6`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 --plain-name "task creation has one owner across adaptive layouts" test/widget_test.dart`: exit 0; 6.248 s; stdout SHA-256 `657b3779de50fe0343cbfc884ef77ff6f98dfd7f53d1f5afad1e809a247432f4`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/widget_test.dart`: exit 0; 7.973 s; stdout SHA-256 `47eede2c9ec1bf2cbea40173483051c83240579ea8b583ccf63e35318f71b0e8`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/shared/adaptive_home_navigation_test.dart`: exit 0; 6.082 s; stdout SHA-256 `38ad76d09c8c590ce69522eb9051d3d592171315465e675223ba2865b1f1ba0b`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s test/features/task_center/calendar_workspace_test.dart test/features/task_center/dashboard_widgets_test.dart test/features/task_center/task_form_workspace_test.dart test/features/task_center/organization_widgets_test.dart test/features/task_center/time_history_widgets_test.dart`: exit 0; 25.81 s; stdout SHA-256 `8f379e87aef193395fffb233494ae9e1d63a5a00e9882f5edbc1ab47d8c6f1a4`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.

Full regression was not requested; run it before consolidated publication.
Test counts are retained in the external logs; no count is inferred here. The exact local payload inventory is in [the manifest](../manifests/organization-workspace-redesign.json). Publication remains unauthorized.
