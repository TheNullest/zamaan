# Zamaan

A local-first Flutter task, scheduling and time-management application.
This directory is the canonical application package; the parent manifest is not
the application entry point.

The current implementation uses Drift/SQLite for local identity, organization,
tasks/subtasks, typed goals/progress, timer history and schedule/occurrence records.
Task editing and timer controls are wired into the application. This is an active
development increment, not a completed first release.

## Development

Validated toolchain: Flutter 3.50.1 and Dart 3.14.0. Preserve the configured package
and Flutter-asset mirrors. From this directory:

```powershell
flutter pub get
dart run build_runner build --build-filter=lib/core/data/database/zamaan_database.g.dart
flutter analyze --no-pub
flutter test --no-pub
flutter test integration_test/windows_persistence_test.dart -d windows --no-pub
flutter run -d windows
```

The native integration test creates its own temporary SQLite database.
Application startup uses a fresh SQLite file in application support storage;
it does not read or modify legacy Hive files. Do not copy test fixtures into the
live data directory or reset an existing database to work around an error.

Android runtime currently requires SDK 36 and a suitable device/emulator.
The web adapter requires matching SQLite WASM and Drift worker deployment assets,
plus browser runtime validation; compilation alone is not a durability guarantee.

## Project sources of truth

- [Agent/workflow instructions](AGENTS.md)
- [Approved requirements and unresolved policies](docs/REQUIREMENTS.md)
- [Architecture and data ownership](docs/ARCHITECTURE.md)
- [Implemented and remaining work](docs/ROADMAP.md)
- [Current implementation handoff](docs/HANDOFF.md)
- [Persistence decision](docs/adr/010-drift-primary-persistence.md)
- [Product vision](docs/PRODUCT_VISION.md)
- [Development evidence and milestone index](docs/development/README.md)

Historical scenario/UML material remains in [Documentation](../Documentation).
Accounts, synchronization and collaboration are deferred. Portable production
restore and encryption policies remain unresolved; no Hive importer is included.
