# Outstanding evidence and engineering issues

This is an index, not a replacement for the requirements register or handoff. Keep the authoritative documents updated if an item changes.

| Item | Status | Authority |
|---|---|---|
| E3-3A final analyzer/regression after brace correction | Resolved locally: clean analysis and 258 tests reported; published with A/B/R1 | [E3-3A record](milestones/7.5-E3-3A.md) |
| E3-3B workflow validation | Resolved locally: clean analysis, 25 focused and 283 full tests reported; published with A/B/R1 | [E3-3B record](milestones/7.5-E3-3B.md) |
| Suffix confirmation could accept a different adjusted count with identical cached actions | Reproduced on the inherited fingerprint; fixed and independently validated locally. Acceptance condition closed; published with A/B/R1. | [Remediation](milestones/7.5-E3-3AB-R1.md) |
| E3-3C onward, E3-4 responsive and E3-5 acceptance | Not implemented/accepted | [Roadmap](../ROADMAP.md) |
| Formal E2 visual and exact final native evidence | Pending despite publication | [E2 record](milestones/7.5-E2.md) |
| 7.5-G variable-offset coverage beyond 2038 | Production blocker before 7.5-F | [AD-24](../adr/024-scheduling-temporal-model.md) |
| Android SDK/device, web deployment and native durability | Not established by Windows results | [Roadmap](../ROADMAP.md) |
| S5 lateness and S8 historical goal attribution | Detailed policies remain proposed | [Requirements](../REQUIREMENTS.md) |
| Advanced clock recovery, portable restore, encryption, overlap and goal-unit policies | Open; no silent defaults | [Handoff](../HANDOFF.md) |
| Deferred legacy code findings | Preserve original descriptions; investigate separately | [Handoff limitations](../HANDOFF.md#discovered-limitations-requiring-separate-implementation-work) |
| E3-3A conservative preview invalidation | Evaluate UX before acceptance of series interfaces | [E3-3A record](milestones/7.5-E3-3A.md) |

Do not change source behavior, implement deferred FV capabilities, or resolve product-policy questions merely to close a documentation record.
