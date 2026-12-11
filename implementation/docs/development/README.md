# Development evidence and milestone governance

This directory is permanent, version-controlled engineering evidence, not a second product specification. Start with [milestone index](MILESTONE_INDEX.md), [validation history](VALIDATION_HISTORY.md), [known issues](KNOWN_ISSUES.md) and [audit](AUDIT-2026-12-09.md). The [handoff](../HANDOFF.md) retains its historical narrative; do not erase it. The [requirements](../REQUIREMENTS.md), [architecture](../ARCHITECTURE.md), [ADRs](../adr/), [roadmap](../ROADMAP.md) and [product vision](../PRODUCT_VISION.md) remain authoritative for their assigned responsibilities.

## Evidence conventions

- **Git observed:** a remote commit/tree/parent was inspected; verify the exact local object before generating committed metadata. Publication is not proof of test success.
- **Reconstructed Git manifest:** commit/tree/parents and changed paths with old/new Git object IDs and modes derived from existing Git objects. Changes are relative to the first parent (root is relative to the empty tree). Renames are represented as delete/add. Paths use Git's C-quoted representation if necessary. Manifests do not contain historical file bodies, and do not claim exact checkout bytes or historical acceptance.
- **Reviewed archive bytes verified:** SHA-256 calculated on exact bytes of recovered review files, before Git filters. These are separate from Git blob IDs. Never compare the two as if interchangeable.
- **Historical recorded / developer-reported:** preserve original test result, scope and limitations; no independent rerun is implied. Explicitly record unknown, pending, not run or not applicable.

Use [checkpoint catalog](manifests/checkpoint-catalog.json) and `manifests/git/<full-commit>.json` for committed-content provenance. The catalog covers 36 reachable commits at the verified implementation head. The original 34 entries retain the GitHub listing provenance; two later checkpoints have reconstructed local Git object inventories. The reconciliation commit itself is outside that audited head. The guarded installer generates per-commit raw object inventories from the local Git history, after verifying the catalog. No checkout/reset/fetch is needed. Old reviewed bytes are recoverable only when an original archive exists. SHA-256 of Git blob bytes, if later recorded, is not proof of historical Windows working bytes.

## Definition of done for evidence

At each increment, create/update the milestone record using [template](MILESTONE_TEMPLATE.md), list intended changed paths, tests actually executed and results, evidence source, open gates, baseline, and exact reviewed-source hashes when available. Record local validation before claiming acceptance; record publication only after verifying the remote commit. For a manifest describing a commit, add it in a subsequent authorized documentation checkpoint, or identify the implementation commit by its parent/tree relationship; never attempt to embed a commit's own hash into the commit that creates it. Link records in the index, update roadmap/handoff and architecture/requirements/ADRs when affected. Append or supersede evidence with provenance rather than silently rewriting history.

Review metadata for sensitive or private paths before staging. Do not copy secrets, logs with personal information, databases, private backups, installer packages or duplicate source into Git. Keep disposable packages outside the repo until accepted and published; Git plus this evidence directory is the durable reference. Follow [AGENTS.md](../../AGENTS.md) for all changes and separate Git authorization.

## Installer integrity checks

Check the pinned commit and expected Git object IDs separately from working-file content. For audited UTF-8 Markdown, compare the actual committed blob and working text using ordinal CRLF-to-LF normalization only; keep BOM, whitespace and final newlines significant. Preserve existing line endings on patching. Reviewed raw-byte source SHA-256 values must still match exactly. Report expected/actual object IDs and real working-content differences separately; do not bypass guards or change global Git settings.

## 7.5-G baseline publication supplement

The [7.5-G baseline catalog](manifests/checkpoint-catalog-7.5-G-base.json) appends Git-object evidence for the commits reachable from the verified `32688d1` checkpoint but outside the original audited head. Original catalog and reviewed manifests remain frozen; no new execution or acceptance is inferred.

## 7.5-F baseline publication supplement

The [7.5-F baseline catalog](manifests/checkpoint-catalog-7.5-F-base.json) appends the single 7.5-G publication to the existing catalog supplements. The [complete first-parent Git object inventory](manifests/git/e7974478cf06c5ac4ce853720ed7b117f63b0195.json) records 31 paths. Prior catalogs and reviewed raw-byte manifests remain frozen; no SDK rerun or new acceptance is inferred.

## 7.5-F final local review supplement

[R1 reviewed evidence](manifests/7.5-F-R1-reviewed.json) and [R2 reviewed evidence](manifests/7.5-F-R2-reviewed.json) retain the exact historical pre-closeout candidate snapshots. Explicit documentation closeout supersedes their mutable-document status text but never rewrites those manifests or any reviewed Dart identity. The guarded closeout produces an external exact final publication inventory, including the reviewed manifest itself; no self-referential hash or future commit identity is stored in the repository. The serial audit transcript is developer-reported console evidence, distinct from archived raw log hashes.
