# Zamaan engineering instructions

## Working scope
- This directory is the canonical Flutter application. Run package commands here,
  not against the historical manifest in the parent directory.
- Read [requirements](docs/REQUIREMENTS.md), [architecture](docs/ARCHITECTURE.md),
  the current [roadmap](docs/ROADMAP.md), [handoff](docs/HANDOFF.md), and
  [product vision](docs/PRODUCT_VISION.md) before substantial changes.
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
- Treat the approved FV capability families as long-term product scope, not
  current implementation instructions. Do not implement focus sessions, custom
  metrics, behavioral challenges, time banking, gamification, advanced analytics
  or AI-assisted planning before a bounded assignment and detailed policies are
  approved. Preserve extensibility through
  existing boundaries, not speculative frameworks or schema changes.
- Protect sustainable productivity and user agency. Future motivation features
  must remain optional, non-punitive and independent of authoritative completion,
  time and goal records. Do not invent scoring, earning or aggregation rules.
- Future behavioral challenges must distinguish missing evidence from success;
  no passive device monitoring, app blocking or additional permissions without
  separately approved privacy and platform policies.

- FV-AI-01 is optional future scope for the second major release or later.
  Preserve ordinary offline operation and deterministic domain/application
  authority. Treat AI output as untrusted proposals, never direct persistence
  or authorization. Prefer offline deterministic NLP and optional on-device
  evaluation; remote/hybrid use requires separate affordability, suitability,
  privacy, consent and authorization decisions. No speculative AI infrastructure,
  unrestricted autonomy or implementation before a separately approved assignment.
  Follow [product vision](docs/PRODUCT_VISION.md), [requirements](docs/REQUIREMENTS.md)
  and [architecture](docs/ARCHITECTURE.md) for details.

## Validation and reporting
- Add behavior-focused tests for constraints, rollback, lifecycle, mapping, and recovery.
- Generate only the intended persistence artifacts. Never hand-edit generated files.
- Check formatting, static analysis, and relevant tests for each implementation increment.
- A compiling schema does not establish migration correctness or platform durability.
- Clearly distinguish executed verification from pending tests and platform prerequisites.
- Prefer cohesive user-facing increments, combining implementation, relevant tests
  and documentation where practical; retain separate correctness/acceptance
  and Git authorization gates. Report visible functionality, executed validation,
  material risks, blockers and required decisions; do not measure progress by test
  counts alone.

## Documentation ownership
- Product vision owns long-term capability direction; requirements own approved
  product behavior and policy status. Neither vision nor roadmap alone authorizes
  implementing a future capability.
- Architecture owns current component responsibilities and dependency direction.
- ADRs own consequential decisions and rationale; roadmap owns implementation status.
- Historical scenario/UML material is evidence, not an override of approved requirements.

## Mandatory source documentation and Definition of Done
- Document all new and modified handwritten code in every implementation,
  refactoring and bug-fixing assignment. Review affected existing comments too.
  Undocumented implementation is incomplete, even when tests pass.
- Use standard Dart `///` comments for declarations and valid `[symbol]`
  references. Document responsibilities, constructor inputs, fields, enum cases,
  parameters/results, invariants, failures, side effects and lifecycle ownership.
  Document private code where its behavior or interaction needs explanation.
- Explain non-obvious algorithms, transactions/rollback, concurrency guards,
  asynchronous state transitions and platform limits with inline comments;
  use line-by-line explanations where needed to understand complex logic.
- Prefer accurate behavioral explanations over repetitive narration. Preserve
  useful comments and correct outdated claims. Clearly distinguish legacy drafts,
  unimplemented features and executed platform verification from future intent.
- Document behavior-focused test setup, actions, expected results and isolation.
  Use the appropriate syntax for handwritten SQL and native/build sources.
- Never hand-edit generated files, generated plugin registrants or managed Flutter
  build files. Frozen migration fixtures remain immutable historical evidence.
- Definition of Done includes documentation coverage/accuracy review, formatting,
  static analysis, relevant regressions and updated handoff/roadmap. For a
  documentation-only change, verify executable-token/behavior preservation.
  Record discovered defects in HANDOFF.md rather than silently changing behavior.

## Permanent milestone evidence
- Read [development evidence](docs/development/README.md) and the [milestone index](docs/development/MILESTONE_INDEX.md) when continuing a milestone. Maintain the record, validation history, known-issue index and integrity manifest for each validated increment, using the existing template.
- Record approved scope, intended paths, baseline, exact test commands/results and evidence limits. Distinguish independently inspected Git/archived bytes, developer-reported executions, reconstructed history, pending checks and actual executions. Counts of defined cases are not executed test results.
- Preserve historic records and blockers; append or explicitly supersede evidence. Link published commits after remote verification, without claiming a self-referential commit hash. Keep Git object IDs distinct from reviewed raw-byte SHA-256 hashes.
- Never invent missing logs or acceptance; keep secrets, personal diagnostic content, live databases, backup copies, installers and duplicate source out of permanent evidence. Store only reviewed, relevant metadata.
- For installer preflight, check Git checkpoint/object IDs separately from local file content. Compare audited UTF-8 documentation to the committed blob using ordinal CRLF-to-LF normalization only; preserve original line endings and all other characters. Never normalize reviewed raw-byte SHA-256 source manifests. Diagnose expected/actual IDs and content differences separately; stop on genuine edits, do not bypass or alter global Git configuration.
- Every future implementation prompt must include the mandatory source documentation standard and this milestone evidence standard. Update handoff/roadmap and affected architecture, requirements or ADRs, and keep publication separately authorized.

## Git milestone checkpoints
- Review tracked modifications, deletions and untracked files after each validated
  milestone. Separate completed implementation from unrelated/unfinished changes.
- Inspect the proposed staged content for credentials, private keys, databases,
  backups and diagnostic artifacts; review ignore rules and required generated
  source, lockfiles and migration fixtures before staging.
- Propose logical Conventional Commit messages. Obtain explicit approval before
  staging, committing or pushing unless the current assignment already grants it.
- Push only to the authorized branch, establish/check its upstream when needed,
  and verify the remote commit after pushing. Never force-push, reset, discard
  unrelated work, rewrite history or merge into main without explicit authorization.
- Preserve the repository's lowercase `implementation/` index paths on Windows;
  do not introduce a second tree because the working folder uses different casing.
