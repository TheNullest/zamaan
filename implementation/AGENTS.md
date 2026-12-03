# Zamaan engineering instructions

## Working scope
- This directory is the canonical Flutter application. Run package commands here,
  not against the historical manifest in the parent directory.
- Read [requirements](docs/REQUIREMENTS.md), [architecture](docs/ARCHITECTURE.md),
  and the current [roadmap](docs/ROADMAP.md) before substantial changes.
- Preserve pre-existing working-tree changes. Do not stage, commit, push, reset,
  change branches, or remove development databases without explicit authorization.
- Never modify existing Hive database files or verified validation backups.
  Fresh SQLite storage is approved; a Hive importer is not.
- Preserve configured dependency/asset mirrors and global SDK configuration.
- Do not run Flutter or Dart during an SDK update or inconsistent installation.
  Resume SDK execution only after the user confirms it is operational.

## Architecture and implementation
- Drift/SQLite is the approved primary local store; see [ADR-010](docs/adr/010-drift-primary-persistence.md).
- Use feature-first Clean Architecture and pure Dart domain code. Persistence
  packages, generated rows, Flutter widgets, and platform APIs stay out of domain.
- Inject dependencies explicitly. GetIt belongs at composition boundaries.
- Cubit/BLoC owns workflows; ChangeNotifier/Provider may own distinct presentation
  state. Do not duplicate authoritative business records across state owners.
- Persist atomic workflows before reporting success. Emit observable query changes
  after commit. Keep transactions short and external side effects outside them.
- Keep useful existing implementations. Replace legacy infrastructure in verified
  increments; do not introduce general-purpose frameworks to enforce uniformity.
- Do not implement remote auth, synchronization, collaboration, or unused remote DTOs.
- Do not silently decide unresolved product policies; consult the requirement IDs.

## Validation and reporting
- Add behavior-focused tests for constraints, rollback, lifecycle, mapping, and recovery.
- Generate only the intended persistence artifacts. Never hand-edit generated files.
- Check formatting, static analysis, and relevant tests for each implementation increment.
- A compiling schema does not establish migration correctness or platform durability.
- Clearly distinguish executed verification from pending tests and platform prerequisites.
- Keep reports concise: results, material risks, blockers, and required decisions.

## Documentation ownership
- Requirements own product behavior and approval status.
- Architecture owns current component responsibilities and dependency direction.
- ADRs own consequential decisions and rationale; roadmap owns implementation status.
- Historical scenario/UML material is evidence, not an override of approved requirements.
