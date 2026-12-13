# Dashboard visual redesign

Status: locally validated on 2026-12-13.

## Approved scope and decisions

The existing Tasks branch is the dashboard. The implementation uses the
active theme, a flat navigation bar on the dashboard, a two-column desktop
layout and a single scroll on phones. Simple mode shows task status and
time. Advanced mode also shows priority. English and Persian use inherited
locale and directionality.

The completion indicator counts explicit on-time and late completions
among non-archived tasks. Logged time uses saved task totals. Calendar
previews show up to three placements starting today and three planned
placements starting in the next six civil days. The calendar remains the
entry point for the complete schedule. The dashboard delegates commands
to the existing task, calendar and timer workflows.

Baseline: `13fb3fe8a4a0825a16adcefb8999c8504913affa` on
`feature/presentation-layer`.

## Implementation and source integrity

The [local source manifest](../manifests/dashboard-redesign.json) lists
the nine production Dart files and two widget-test Dart files in scope,
with raw working-file SHA-256 values. The shared handoff, roadmap,
milestone index, validation history and known-issue files are covered by
the local Phase 7.8-E qualification manifest. This standalone record
preserves those files and their existing raw-byte evidence.

## Validation

- Local Flutter 3.50.1 and Dart 3.14.0.
- `dart format --output=none --set-exit-if-changed` on the 11 Dart paths
  in the source manifest. Zero changes.
- `flutter analyze --no-pub --fatal-infos`. No issues.
- Focused unit/widget run below. 52 passed, zero failed.
- Dashboard screenshot run passed its one case, also covered by the
  focused run. Inspected before and after Flutter widget renders at
  1440 × 900 and 390 × 844 plus Persian RTL and a running timer. Teardown
  entries do not count as executed cases.
- `git -c core.whitespace=cr-at-eol diff --check` passed. No staged files.

```text
flutter test --no-pub --timeout 45s test/features/task_center/dashboard_widgets_test.dart test/widget_test.dart test/features/task_center/calendar_workspace_test.dart test/features/task_center/organization_widgets_test.dart test/features/recovery/recovery_widgets_test.dart
flutter test --no-pub --timeout 20s --dart-define="ZAMAAN_DASHBOARD_SCREENSHOTS=<local-evidence-directory>/after" test/features/task_center/dashboard_widgets_test.dart
```

## Evidence limits

Screenshots and test logs are local, outside the repository. The legacy
navigation text in before captures uses the widget engine's fallback
glyphs. Native device and desktop runner acceptance, the full historical
suite and publication were outside this increment.
