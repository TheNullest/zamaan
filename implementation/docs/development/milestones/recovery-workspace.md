# Recovery workspace refinement — 7.11

Baseline: `13fb3fe8a4a0825a16adcefb8999c8504913affa`, branch `feature/presentation-layer`, plus the locally validated Settings Workspace R2 and preceding UI work. Remote identity inspected; local acceptance requires the installer checks.

## Scope

Separate backup creation and restoration into their respective explanatory panels, preserving the existing English/Persian strings, responsive stacking and the startup-owned access decision. Fresh onboarding still cannot export. Gated/unsupported builds expose no file actions. Passwords, archive format, destructive confirmation, timer resolution, data verification and reminder recovery are unchanged. No activation, dependencies, storage or native configuration changes.

## Intended paths

- `implementation/lib/features/recovery/recovery_screen.dart`: guarded replacement of the overview method on the verified published source.
- `implementation/test/features/recovery/recovery_widgets_test.dart`: existing desktop, gated and compact Persian scenarios additionally verify action ownership and absence of export where prohibited.
- This record, append-only handoff/roadmap/architecture/index/validation history/known-issues supplements and generated exact local manifest.

## Acceptance

Required: formatting, static analysis, recovery widget suite, settings workspace and application smoke tests. Full unit/widget suite may be requested separately. Candidate prepared and source/patch reviewed; no Flutter or PowerShell execution in the authoring environment. Native visual review, independent crypto/format/capacity approval, physical-device and Android release gates, production recovery activation and publication remain pending. Preserve all earlier qualification evidence.

## Developer-host validation supplement

Local execution date: 2026-12-13.

All commands below exited 0 on the developer host. Native manual and physical-device checks were not run by this script.

- `dart format <external candidate> [lib/features/recovery/recovery_screen.dart, test/features/recovery/recovery_widgets_test.dart]`: exit 0; 0.823 s; stdout SHA-256 `f65d390208c6751b4aac3e52b9fc6302ce63844b1e027652adbca806aeb0557c`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `dart format --output=none --set-exit-if-changed lib/features/recovery/recovery_screen.dart test/features/recovery/recovery_widgets_test.dart`: exit 0; 0.818 s; stdout SHA-256 `496e595f1c6c48775fe87dc8f716b26746dc64a8405f3168ac13bf5d14248b1a`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `flutter analyze --no-pub`: exit 0; 5.249 s; stdout SHA-256 `3d8f19a7575776e6944e60fa543ca44318a574b329992a259e9aa4547533ee73`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/recovery/recovery_widgets_test.dart`: exit 0; 45.126 s; stdout SHA-256 `bea08b91833b06c7475da78be5301d189f049c232df4b9ac9f8cbf3c01fc09d4`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/auth/settings_workspace_test.dart`: exit 0; 6.011 s; stdout SHA-256 `958bd8bbc5ecf5ba3788968aeafd934f235484bb2b609278f1f7934745df604a`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/widget_test.dart`: exit 0; 10.44 s; stdout SHA-256 `dc851cd0a5572c5ab8a75970c7ea99f58886012f4b4cb58cd43c2e60c8be23ac`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.

Full regression was not requested; run it before consolidated publication.
Test counts are retained in the external logs; no count is inferred here. The exact local payload inventory is in [the manifest](../manifests/recovery-workspace.json). Publication remains unauthorized.
