# Adaptive home navigation — scoped Phase 7.11 presentation increment

## Scope and baseline

Prepared from the developer-exported local source archive at published checkpoint
`13fb3fe8a4a0825a16adcefb8999c8504913affa`, branch `feature/presentation-layer`.
The archive reports unstaged 7.8-D/E, Dashboard, Calendar and editor work. The
candidate replaces only the home shell, navigation item and shared tab toolbar;
a new isolated indexed-router widget test covers all three layout sizes. No
schema, route graph, workflow owner, dependencies or business rules change.
Settings retains its page-toolbar entry; the desktop shortcut has a distinct
accessible tooltip. Tasks keeps the existing dashboard creation action, with
an additional desktop shortcut. The Reports placeholder is not implemented here.

## Design and verification intent

- Below 1000 logical px: non-overlapping matte bottom bar, bounded destinations.
- 1000–1199: compact rail with complete accessible names and tooltips.
- From 1200: labeled sidebar, directional placement, scrollable short-window
  navigation. Existing page layout uses the remaining content width.
- Existing theme, locale, Simple/Advanced preference and indexed branch state
  remain independent of width. No custom animation controller or blur layer.
- Test phone navigation and hit surfaces at 320 dp/1.65x text, branch draft and
  selection retention while resizing through all layouts, and Persian RTL
  placement and localized Settings/creation routes. Reuse existing production
  router, calendar, dashboard, editor, organization and history regressions.

## Evidence boundary

Archive contents and targeted source contracts were inspected during preparation.
Flutter, Dart and Windows were not executed by the preparing environment. The
installer formats the scoped Dart sources, then runs the developer-host gates.
The local execution supplement below is written only after successful validation.
Native desktop, physical mobile, keyboard/screen-reader verification and visual
acceptance remain open unless separately executed. Existing release and recovery
gates are not waived. Publication requires separate explicit authorization.

## Initial developer-host attempt and diagnostic rerun

The initial formatting and analyzer checks were reported successful. The
focused command exited 1 during the Persian shell case; the available log
ended at the framework exception banner, without the assertion or stack.
The installer reported scoped rollback of the four Dart paths. No failure
cause or engineering acceptance is inferred. This diagnostic package retains
all four Dart payloads unchanged, captures native stdout and stderr separately,
and runs the new navigation tests in isolation before the remaining six suites.

## R1 — Persian action test identification

The isolated diagnostic JSON log supplied by the developer was inspected. Two
non-hidden cases succeeded: phone destinations and resize/branch draft
retention. The Persian case failed at formatted test line 156 with a
widget-predicate finder returning zero rather than one. The runner reported
`success: false`. Loader events are excluded. The separate stderr contains
only the configured Flutter mirror notice. Exact log SHA-256 identities:

- stdout: `081b657787d22c597cf04b70671f878ef5df04f3884fb5d88423e7d369fa860a`
- stderr: `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`

The formatted candidate file was not supplied; exact mapping of line 156
to a tooltip assertion remains unverified. R1 replaces the fragile
implementation-detail tooltip lookups in the Persian test with scoped control
identity, exact localized Material tooltip properties and the explicit
sidebar Tooltip widget. It additionally exercises both Settings actions and
both creation actions, and checks branch selection after returning and
resizing. The original RTL geometry, translated labels, and exception
assertions remain. The three production Dart payloads and the other two
navigation tests are unchanged from the diagnostic package. This is a
test-identification remediation, not a confirmed application defect fix.

R1 still requires successful local execution of the three isolated navigation
cases followed by the six existing focused test files and analyzer/format
gates. Native tooltip rendering, screen reader and device verification remain
open. No acceptance or installation is claimed from package preparation.

## R2 - production-router desktop return assertion

Developer-reported R1 execution: format and full static analysis passed; all
three isolated adaptive-navigation cases passed. The six-file focused command
reported 41 passing and one unsuccessful case, `7.6-B R9 subtask timer retains
exact selected occurrence`. The supplied console stack identifies line 964 in
`calendar_occurrence_integration_cases.dart`: a `BottomAppBar` finder returned
zero. The installer reported restoring the four original Dart paths. Raw R1
command logs were not supplied for independent review.

The exported test source was inspected: `_wideOccurrenceViewport` sets DPR 1
and 1280x1000. This case checks the actual persisted child occurrence/session,
its lifecycle and independent completion before returning to the Tasks route.
The new shell deliberately uses a labeled sidebar at this width. R2 replaces
only that obsolete final bottom-bar assertion with checks for the sidebar,
absence of the compact bar, exact Tasks route, keyed Tasks destination inside
the sidebar, enabled and hit-testable InkWell, and no framework exception.
All prior persistence and activity assertions and the two genuine compact
BottomAppBar checks remain unchanged. The three production Dart files and the
three new navigation cases are identical to R1. The installer includes the
existing calendar test part as a fifth guarded Dart path.

R2 is a test compatibility correction, not a confirmed application bug fix.
Local formatting, static analysis, all three navigation cases and all six
focused files must pass before installation is accepted. Full regression is
required before consolidated publication; native visual and device checks
remain open. No SDK execution or Git writes occurred during R2 preparation.

## Developer-host validation supplement

Local execution date: 2026-12-13.

All commands below exited 0 on the developer host. Native manual and physical-device checks were not run by this script.

- `dart format <external candidate> [lib/shared/presentation/home/screens/home_screen.dart, lib/shared/presentation/home/widgets/nav_bar_item.dart, lib/shared/presentation/home/widgets/main_tab_app_bar.dart, test/shared/adaptive_home_navigation_test.dart, test/features/task_center/calendar_occurrence_integration_cases.dart]`: exit 0; 1.027 s; stdout SHA-256 `457dcf2bdcb5bb154ecc0b3b0a2b9c8be3960d0216f2ee82e82f59e7869d6651`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `dart format --output=none --set-exit-if-changed lib/shared/presentation/home/screens/home_screen.dart lib/shared/presentation/home/widgets/nav_bar_item.dart lib/shared/presentation/home/widgets/main_tab_app_bar.dart test/shared/adaptive_home_navigation_test.dart test/features/task_center/calendar_occurrence_integration_cases.dart`: exit 0; 1.017 s; stdout SHA-256 `a222e7c8eb15f9ba7436b4c3de009ba317001248477883d3e469429f62b7df59`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `flutter analyze --no-pub`: exit 0; 6.052 s; stdout SHA-256 `87ae3c27ccab67e884028ad1d3eb7222ccdea858604a14f4079b7cf6ce170637`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --concurrency=1 test/shared/adaptive_home_navigation_test.dart`: exit 0; 6.083 s; stdout SHA-256 `81f6be23c65965c2166ce1c88b4f170eadac3dd89b8865de3f9e7f8cb7c4c8c1`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json test/widget_test.dart test/features/task_center/calendar_workspace_test.dart test/features/task_center/dashboard_widgets_test.dart test/features/task_center/task_form_workspace_test.dart test/features/task_center/organization_widgets_test.dart test/features/task_center/time_history_widgets_test.dart`: exit 0; 27.274 s; stdout SHA-256 `194e7a500e1406c6c2eaff49306c279a812e7789ea28bf0d9f08b1eb9741f6d3`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.

Full regression was not requested; run it before consolidated publication.
Test counts are retained in the external logs; no count is inferred here. The exact local payload inventory is in [the manifest](../manifests/adaptive-home-navigation.json). Publication remains unauthorized.
