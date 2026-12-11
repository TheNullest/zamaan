# Outstanding evidence and engineering issues

This is an index, not a replacement for the requirements register or handoff. Keep the authoritative documents updated if an item changes.

| Item | Status | Authority |
|---|---|---|
| E3-3A final analyzer/regression after brace correction | Resolved locally: clean analysis and 258 tests reported; published with A/B/R1 | [E3-3A record](milestones/7.5-E3-3A.md) |
| E3-3B workflow validation | Resolved locally: clean analysis, 25 focused and 283 full tests reported; published with A/B/R1 | [E3-3B record](milestones/7.5-E3-3B.md) |
| Suffix confirmation could accept a different adjusted count with identical cached actions | Reproduced on the inherited fingerprint; fixed and independently validated locally. Acceptance condition closed; published with A/B/R1. | [Remediation](milestones/7.5-E3-3AB-R1.md) |
| E3-3C1 shared fields | Independent C1 acceptance approved; both low findings closed; published with C3 | [C1 record](milestones/7.5-E3-3C1.md) |
| E3-3C2 standalone series editor | Conditional 297-test review: obsolete callback mutation (high), revision provenance and race evidence (medium). Independent 311-test R1 review verified the historical reproductions and corrections, then found the narrower R2 gaps below. | [C2 record](milestones/7.5-E3-3C2.md), [R1 corrections](milestones/7.5-E3-3C2-R1.md) |
| E3-3C2-R2 same-frame hidden input (medium); inactive but mounted route initialization (low) | Independent R2 review closed the inactive-route finding and the original direct-callback reproduction; broader input authority remained conditional. No unauthorized write was demonstrated. | [R2 record](milestones/7.5-E3-3C2-R2.md) |
| E3-3C2-R3 obsolete dropdown option and rejected text divergence (both medium) | Both reproduced on R2 and closed by independent R3 acceptance. Native IME remains unverified; production entry locally validated in C3. | [R3 record](milestones/7.5-E3-3C2-R3.md) |
| E3-3C3 production calendar entry | Production calendar entry locally validated, reviewed and published; native/visual accessibility gates remain open | [C3 record](milestones/7.5-E3-3C3.md) |
| E3-4 responsive and E3-5 acceptance | E3-4 R5 and E3-5 R1 source/widget acceptance published at [32688d1](https://github.com/TheNullest/zamaan/commit/32688d16b4539e67bdb87e7c9e68abb23d65841f); dense-month recovery regression closed (22/22 calendar, 331 full passes). Native/manual and platform gates unchanged | [E3-4](milestones/7.5-E3-4.md), [E3-5](milestones/7.5-E3-5.md) |
| E3-5 visual polish | Non-blocking follow-up: compact occurrence title truncation, raw technical error prefix and mixed-direction English punctuation, desktop preview scroll position. Real-device usability/accessibility not yet verified | [E3-5](milestones/7.5-E3-5.md) |
| Formal E2 visual and exact final native evidence | Pending despite publication | [E2 record](milestones/7.5-E2.md) |
| 7.5-G variable-offset coverage beyond 2038 | R2 locally accepted on reviewed source and developer-executed evidence (339 full passes); initial findings closed. Published at [e7974478](https://github.com/TheNullest/zamaan/commit/e7974478cf06c5ac4ce853720ed7b117f63b0195); CPython private build-time API and platform performance remain update/release considerations | [AD-24](../adr/024-scheduling-temporal-model.md) |
| F-01 sub-day timed range endpoints | Resolved locally in [7.5-F-R1](milestones/7.5-F-R1.md): reviewed source, 354 full and 255 focused passes. R2 integrated audit accepted locally; consolidated publication pending. | [7.5-F audit](milestones/7.5-F.md) |
| F-01 long translated range move seed | A valid generated range may end two civil dates after its start. The existing destination grammar cannot represent it; R1 reports the limitation without shortening. Full multi-day destination UX/schema is a separate policy decision before release; not resolved by the R2 audit. | [7.5-F-R1](milestones/7.5-F-R1.md) |
| Android SDK/device, web deployment and native durability | Not established by Windows results | [Roadmap](../ROADMAP.md) |
| S5 lateness and S8 historical goal attribution | Detailed policies remain proposed | [Requirements](../REQUIREMENTS.md) |
| Advanced clock recovery, portable restore, encryption, overlap and goal-unit policies | Open; no silent defaults | [Handoff](../HANDOFF.md) |
| Deferred legacy code findings | Preserve original descriptions; investigate separately | [Handoff limitations](../HANDOFF.md#discovered-limitations-requiring-separate-implementation-work) |
| E3-3A conservative preview invalidation | Evaluate UX before acceptance of series interfaces | [E3-3A record](milestones/7.5-E3-3A.md) |

Do not change source behavior, implement deferred FV capabilities, or resolve product-policy questions merely to close a documentation record.

## 7.6-A attribution follow-up

S8 policy is approved; the R1 attribution foundation is independently accepted locally.
Existing unbound activity intentionally has unresolved historical attainment
until explicit target assignment. 7.6-B/C must expose occurrence selection,
draft/error handling, historical target selection and revision-aware progress
UI. Timer/manual commands without an observed target preview bind the current
revision transactionally; a later UI that promises a specific target must
reject a changed observation rather than silently choose another target.
Profile-wide overlap reporting, scope/unit conversion and historical
reassociation remain unresolved. Native/manual and platform gates unchanged.

## 7.6-A-R1 — analyzer remediation (2026-12-11)

The original isolated candidate failed analysis with five errors and three
infos. The developer's archive contains 24 failed payloads and seven command
records; all 14 stdout/stderr SHA-256 identities match the archived logs.
Local preflight, offline dependency resolution, scoped Drift generation and
both formatting commands passed; analysis exited 1. No focused or full test
execution, live installation or Git mutation occurred. The original archive
and candidate plan remain frozen outside the repository.

R1 restricts the regression test's database import to ZamaanDatabase, avoiding
collisions with domain TaskGoal and QuantityUnit, and braces three conditional
statements in the goal repository and binding store. No S8 policy, SQL schema,
generated-source inputs, test assertions, test count or candidate path scope
changes. R1 requires fresh isolated generation, format, clean analysis,
focused and full regression evidence before guarded installation and review.

## 7.6-A-R1 acceptance follow-up (2026-12-11)

The R1 analyzer import collision and three brace diagnostics are closed by clean
analysis. A post-validation installer failure (File.Replace null backup path)
was recovered by a guarded exact-byte installation. No runtime defect was
established by that failure. Multiple-Drift-instance warnings in isolated test
fixtures and the dependency mirror notice do not establish a production defect.
See [7.6-A](milestones/7.6-A.md). Publication, 7.6-B/C, native/manual, E2,
Android/web and remaining policy/production gates remain open. The previously
recorded stale preview requirement remains applicable to the presentation work.
