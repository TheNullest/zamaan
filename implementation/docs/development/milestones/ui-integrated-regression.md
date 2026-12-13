# Integrated UI regression — Persian reminder test correction

Baseline: published `13fb3fe8a4a0825a16adcefb8999c8504913affa` on
`feature/presentation-layer`, plus the locally accepted UI workspace increments
through recovery refinement. No production code change.

The developer-provided full-regression JSON capture reported 497 successful
visible tests, one unsuccessful visible test, 43 hidden successful loader events,
and runner success false. The failure was in `reminder_management_widgets_test.dart`
at the Persian desktop calendar case (line 381). The legacy test looked up the
English calendar tooltip. The archived local calendar implementation uses
Persian `نوع تقویم` and `جلالی` for the tooltip and menu choice. Update the test
to use the actual localized controls; retain all reminder state, trigger,
calendar date, persistence and audit assertions.

Intended changes: this test, this milestone, append-only handoff, roadmap,
milestone index, validation history and known issues, plus a local byte inventory.
Original full regression capture SHA-256: `2cf7aba1f8bfd07635ce9f6b5c89f938e5dcf4f172def1e3c83ebf0c949fc1b8`.
No production feature, release policy, native activation or Git write is authorized.
Local validation is pending until the installer records actual commands/results.
Native visual review, physical-device and recovery release gates are separate.

## Developer-host validation supplement

Local execution date: 2026-12-13.

All commands below exited 0 on the developer host. Native manual and physical-device checks were not run by this script.

- `dart format <external candidate> [test/features/reminders/reminder_management_widgets_test.dart]`: exit 0; 0.784 s; stdout SHA-256 `1685974b88bd671112e17334bdc2abb8ef350e01ae026547459ec7a8307375ec`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `dart format --output=none --set-exit-if-changed test/features/reminders/reminder_management_widgets_test.dart`: exit 0; 0.749 s; stdout SHA-256 `1685974b88bd671112e17334bdc2abb8ef350e01ae026547459ec7a8307375ec`; stderr SHA-256 `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.
- `flutter analyze --no-pub`: exit 0; 5.829 s; stdout SHA-256 `e5035bc41e7c93a5eeb2e930c4f8750abd0df762e72de30e64c15995efdd6c48`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 --plain-name "Persian desktop calendar shows inherited, disabled and custom Jalali previews" test/features/reminders/reminder_management_widgets_test.dart`: exit 0; 7.999 s; stdout SHA-256 `ae64dc3c63482eaba1e7bcd531c74cd96f697a3357217607b1c7127a646ae887`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --timeout 90s --concurrency=1 test/features/reminders/reminder_management_widgets_test.dart`: exit 0; 9.343 s; stdout SHA-256 `b8a1e54b8a8620e9c315753e743d30e27dffc8b9b26c9457f4e8591d019a206b`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.
- `flutter test --no-pub --reporter json --exclude-tags recovery-native`: exit 0; 60.097 s; stdout SHA-256 `8492df0caf39c60b9e79c5de6252292845baab1a445a6901e4b5bd652fedf746`; stderr SHA-256 `643ca00db20d5d5e516ab56f1a206d4f12359acd0366a351fc253923a09e2e5a`.

Counts are in the external captures. [Exact inventory](../manifests/ui-integrated-regression.json). Git publication remains unauthorized.
