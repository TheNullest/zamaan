# Goals and progress workspace redesign

## Scope and baseline

Prepared 2026-12-13 against the observed remote checkpoint
`13fb3fe8a4a0825a16adcefb8999c8504913affa` on
`feature/presentation-layer` and the archived local presentation sources.
Time History R3 developer-host validation was reported successful (47 focused
executions); its files and prior UI work are not replaced. This assignment
covers the existing per-task/subtask goal route and shared revision/meter
presentation, not a new global goal manager or new goal types.

## Implementation and policy

- Bounded adaptive workspace with separate configured goals and creation
  panels, localized English/Persian UI labels and matte semantic surfaces.
- Existing view-owned controllers, Cubit, revision token, unit precision,
  scope choices and command ownership are retained. The same Flex children
  survive resize. Committed goals alone determine which creation panels appear.
- Exact integer progress comparisons and retained occurrence verdicts remain
  unchanged. The meter displays accessible status and the exact integer percentage (truncated, not rounded up); bar visual fill and progress semantics are clamped to 0–100%. The visible percentage and verdict are unchanged.
- No new storage, dependencies, target conversion, quantity/history mutation,
  completion rule, or attribution policy. Repository errors and the rest of
  the occurrence activity screen are not translated by this increment.

## Intended source paths

- `implementation/lib/features/task_center/presentation/goals/task_goals_view.dart`
- `implementation/lib/features/task_center/presentation/goals/goal_details.dart`
- `implementation/test/features/task_center/task_goals_workflow_test.dart`
- `implementation/test/widget_test.dart` (R2: route heading assertion only)

Also add this record and the local exact-byte manifest, and append the scoped
validation supplement to HANDOFF, ROADMAP, ARCHITECTURE, MILESTONE_INDEX,
VALIDATION_HISTORY and KNOWN_ISSUES. Earlier evidence remains intact.

## Validation plan and evidence limits

Format the external candidate and verify no-write formatting after installing;
run `flutter analyze --no-pub` and the existing goal workflow, occurrence goal
attribution, occurrence activity workflow, routed calendar and smoke suites.
The updated goal widget suite also exercises a real Persian dark host,
responsive resize and draft preservation through commit. The existing
revision, precise quantity, failure, stale profile and explicit historical
assignment checks remain in place. The new source is prepared and statically
inspected only; no Flutter or Windows PowerShell execution was available in
the preparation environment. Native visual review, full consolidated
regression, platform release gates and Git authorization remain open.

## R1 remediation (developer-host evidence)

The initial candidate passed formatting and static analysis, then failed three
of seven goal workflow tests. The supplied JSON runner log records the
ExpansionTile ink/Material assertion and the out-of-range 120% progress
semantics assertion. The installer reported rollback of all three Dart paths.
R1 places a transparent Material inside the decorated creation panel, clamps
only the progress indicator semantics, and strengthens the existing
overachievement regression. Revalidation is pending; no goal authority or
persistence behavior is changed.

## R2 smoke-test alignment

The supplied R1 app-smoke JSON shows three successful visible tests and a
failure in the onboarding/task editing test: the Goals page assertion still
expects the previous heading `Cumulative goals`, which the redesigned page
replaces with `Goal workspace`. The other smoke assertions, including the
actual route navigation and subsequent timer/profile checks, remain intact.
The log ends without a runner completion event; it is not acceptance evidence.
R2 updates only this assertion using the Organization R3 source, whose
installed digest must match its prior acceptance manifest before installation.
R1 goal production bytes and goal-specific tests are unchanged. The smoke
suite runs first to surface further integration failures promptly. All scoped
commands must pass before local acceptance; rollback remains in place.

## Developer-host validation supplement

Local execution date: 2026-12-13.

All commands below exited 0 on the developer host. Native manual and physical-device checks were not run by this script.

- `dart format <external candidate> [lib/features/task_center/presentation/goals/task_goals_view.dart, lib/features/task_center/presentation/goals/goal_details.dart, test/features/task_center/task_goals_workflow_test.dart, test/widget_test.dart]`: exit 0; 0.834 s; stdout SHA-256 `dce2e0503c020b258ba1255ebbc9d0730eff6b8400368f593571a44cd978d529`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `dart format --output=none --set-exit-if-changed lib/features/task_center/presentation/goals/task_goals_view.dart lib/features/task_center/presentation/goals/goal_details.dart test/features/task_center/task_goals_workflow_test.dart test/widget_test.dart`: exit 0; 0.895 s; stdout SHA-256 `7bb8050e41a39a859547048f7bd721bbcc6d4f7b14270a6854deddb3516f15cf`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `flutter analyze --no-pub`: exit 0; 3.66 s; stdout SHA-256 `a3f904a547cd289b2d56f3e56f53ffb9e9e80b342a82dcda8ea3413d22332de6`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/widget_test.dart`: exit 0; 7.842 s; stdout SHA-256 `6ee5749c60b62571ca2b7048ccf480172fb2645d2af8185df7dd418520d29a4c`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/task_center/task_goals_workflow_test.dart`: exit 0; 6.162 s; stdout SHA-256 `2185689fdb9c59ae814ef3b17fa0d358007cfc8f4efdcfe59f9bd3a67cbeaa4d`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/task_center/occurrence_goal_attribution_test.dart`: exit 0; 4.356 s; stdout SHA-256 `5c1490ad13661d6e6fad5b73dd09882cb5e6d6a6a4195359f04af2b1ce7d9f0c`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/task_center/occurrence_activity_workflows_test.dart`: exit 0; 3.957 s; stdout SHA-256 `b0d090210b93476b99a0e03b31ddc737c95862fe7253de209dc4bca35a0815a3`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/task_center/calendar_workspace_test.dart`: exit 0; 25.514 s; stdout SHA-256 `c7e1b97680fb2e540465002c4c7a50fcefd1a820203404c379078d368970e335`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.

Full regression was not requested; run it before consolidated publication.
Test counts are retained in the external logs; no count is inferred here. The exact local payload inventory is in [the manifest](../manifests/goals-workspace-redesign.json). Publication remains unauthorized.
