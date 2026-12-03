# AD-10 — Drift/SQLite primary persistence

Status: ACCEPTED by the user in Phase 6.

## Decision
Use Drift/SQLite as the primary local persistence technology, replacing Hive CE
incrementally. A fresh SQLite development database is approved. Preserve all old
Hive files and verified backups; do not build an importer unless requested.

## Reason
Approved task/subtask relationships, goal history, timer transitions, occurrence
queries, portable recovery and production migrations require reliable multi-record
consistency and relational querying. Phase 5 validated these database capabilities
with synthetic data on Windows, including process-kill recovery.

## Alternatives and consequences
Retaining Hive would preserve more storage code but require additional application
coordination for related writes and relational queries. Drift introduces schema,
generation and migration responsibilities, plus native/WASM deployment requirements.
Existing domain/presentation code should be preserved where suitable; database
replacement does not justify a full rewrite.

## Implementation constraints
- Pure Dart domain; generated rows and database exceptions remain in data/infrastructure.
- Explicit database lifecycle, short transactions and post-commit reactive updates.
- Background-isolate errors must be classified at the infrastructure boundary.
- Every production migration needs fixture-based tests. Do not copy the harness
  schema or its experimental restore policy as if they were approved product design.
- Android/web runtime evidence remains outstanding. Do not change global SDK/mirror
  settings or install platform tooling without the required authorization.

Reconsider only if measured platform reliability, deployment feasibility or actual
workload limitations materially contradict the validated direction.
