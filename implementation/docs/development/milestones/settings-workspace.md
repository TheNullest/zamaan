# Settings workspace redesign

## Scope and baseline

Prepared 2026-12-13 on published `13fb3fe8a4a0825a16adcefb8999c8504913affa`, branch `feature/presentation-layer`, plus the developer-reported validated Reports workspace. Reports execution: formatting and analysis clean; 19 focused test passes reported, not independently rerun. Existing Settings route source comes from the earlier local source export and is guarded by its exact raw SHA-256 before installation.

- `lib/features/auth/presentation/screens/local_profile_screen.dart`: responsive local profile, appearance/language and data sections; bilingual mode control using the existing DisplayPreferences notifier; preserve profile write contract and recovery route authority.
- `test/features/auth/settings_workspace_test.dart`: isolated Persian compact/wide draft, committed mode, failed preference write, explicit recovery callback and required-name verification.
- R1 adds `lib/shared/presentation/home/widgets/settings_action_scope.dart`, updates `home_screen.dart`, `main_tab_app_bar.dart`, `today_tasks_view.dart`, and extends `test/shared/adaptive_home_navigation_test.dart` and `test/widget_test.dart`. Baselines are verified using exact accepted local manifests.
- R1 responds to the reported widget failure (advanced chip not hit-testable) by releasing focus, centering the painted label and requiring a successful hit test. The wide threshold now permits a genuine two-column layout at the tested 130% scale. Existing write, failure, draft and recovery assertions are retained. The focus/scroll explanation is a hypothesis pending execution.
- Append-only evidence: handoff, roadmap, architecture, milestone index, validation history, known issues; add exact local installation manifest after validation.

Theme and locale continue to follow the current app/platform configuration; the displayed values are informational, not editable preferences. No account, sync, new schema, permission, recovery activation or release decision is introduced. Existing repository failure strings are preserved. R1 removes duplicate Settings actions: the actual shell layout supplies a single ownership decision to the dashboard and shared branch toolbar. Compact pages own Settings; rail/sidebar own it at wider widths. Standalone pages retain the toolbar. Existing task-creation ownership is independent. The localized Settings tooltip stays stable across layouts for routed and native tests. Native layout/keyboard and manual recovery checks remain open.

## Validation plan

External-candidate formatting, no-write format check, static analysis, settings widget regression, routed application smoke, existing local identity tests, recovery widget tests and adaptive navigation ownership regression. All SDK execution pending on developer host. Package source inspection and hashing are not execution evidence. Production recovery remains gated; no stage, commit or push authorized.

## R2 routed smoke fixture remediation

Developer-host R1 `app-smoke` JSON output reports two passes and two failures:
`pumpAndSettle timed out` when opening Settings in the adaptive action ownership
and persisted onboarding/task-editing scenarios. The fixture disposal messages
show that the ownership fixture completed disposal. The redesigned settings
route exposes an indeterminate indicator while the existing profile preference
read is pending. The smoke fixtures used the default platform secure-storage
adapter, unlike the already isolated calendar and reminder widget fixtures.
An unresolved preference read is the source-supported hypothesis, not a
confirmed native defect.

R2 supplies a separate in-memory `FlutterSecureStorageWrapper` to each of the
three initialized smoke-test compositions through the existing `init` parameter.
The real notifier, router, Drift store and profile operations remain in use.
Both settings entry paths must settle and show the selected Simple Mode chip.
All prior persistence, navigation, ownership and reporting assertions remain.
The production Dart payload is unchanged from R1. The installer executes the
routed smoke suite first, then all the existing required regression suites.
Formatting, analysis and R2 execution are pending on the developer host;
no timeout or acceptance threshold is weakened. Native secure-storage
behavior and manual visual checks remain separate gates.

## Developer-host validation supplement

Local execution date: 2026-12-13.

All commands below exited 0 on the developer host. Native manual and physical-device checks were not run by this script.

- `dart format <external candidate> [lib/features/auth/presentation/screens/local_profile_screen.dart, test/features/auth/settings_workspace_test.dart, lib/shared/presentation/home/screens/home_screen.dart, lib/features/task_center/presentation/tasks/views/today_tasks_view.dart, lib/shared/presentation/home/widgets/main_tab_app_bar.dart, test/shared/adaptive_home_navigation_test.dart, test/widget_test.dart, lib/shared/presentation/home/widgets/settings_action_scope.dart]`: exit 0; 0.878 s; stdout SHA-256 `38c9ef28253ef0a528b21cc926948b73d07e7409a3f1c1d62a05c1fceb0d5de3`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `dart format --output=none --set-exit-if-changed lib/features/auth/presentation/screens/local_profile_screen.dart test/features/auth/settings_workspace_test.dart lib/shared/presentation/home/screens/home_screen.dart lib/features/task_center/presentation/tasks/views/today_tasks_view.dart lib/shared/presentation/home/widgets/main_tab_app_bar.dart test/shared/adaptive_home_navigation_test.dart test/widget_test.dart lib/shared/presentation/home/widgets/settings_action_scope.dart`: exit 0; 0.857 s; stdout SHA-256 `689c95a47c976aec82a8f3dd5edddbdeb83ef5e57ea43a1288767b63077c87ed`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `flutter analyze --no-pub`: exit 0; 4.845 s; stdout SHA-256 `650d101d832bbc2db5c566a0be96370ff310f20fc341164ce4787076ed33d78c`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/widget_test.dart`: exit 0; 8.693 s; stdout SHA-256 `530332e10735fe51f2593c43c8758164949ea87402483c800be48d6146f571d4`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/auth/settings_workspace_test.dart`: exit 0; 5.469 s; stdout SHA-256 `3ec17f220796add76e548bc2b38c5159f96990c8819ba2338b5acae8b4427697`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/shared/data/drift_local_identity_test.dart`: exit 0; 3.956 s; stdout SHA-256 `273c4abfe5c3d1286c702c09335fc11d74142f2e8b1453de500a3516af1fbe4a`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/recovery/recovery_widgets_test.dart`: exit 0; 44.821 s; stdout SHA-256 `eb261f59defccabc4c5102fcfce2996ec50eae45117eff7ed87ad424d4b2ceb2`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/shared/adaptive_home_navigation_test.dart`: exit 0; 6.239 s; stdout SHA-256 `de25d949c8fdd9bce2d1168af84ece3387453a3cf99a97679199ee2f446f42aa`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.

Full regression was not requested; run it before consolidated publication.
Test counts are retained in the external logs; no count is inferred here. The exact local payload inventory is in [the manifest](../manifests/settings-workspace.json). Publication remains unauthorized.
