# Validation history

Counts below are historical recorded or developer-reported evidence, not reruns. Null/unknown is not zero. Native and unit/widget suites are separate; focused subsets overlap totals.

| Phase | Full unit/widget | Windows scenarios | Evidence status |
|---|---:|---:|---|
| [7.3](milestones/7.3.md) | 72 | 2 | Accepted and published |
| [7.4-B](milestones/7.4-B.md) | 83 | 3 | Accepted and published |
| [7.4-C](milestones/7.4-C.md) | 90 | 4 | Accepted and published |
| [7.5-A](milestones/7.5-A.md) | 107 | Not exact / N/A | Accepted and published |
| [7.5-B](milestones/7.5-B.md) | 124 | 4 | Accepted and published |
| [7.5-C](milestones/7.5-C.md) | 138 | 5 | Accepted and published |
| [7.5-D](milestones/7.5-D.md) | 175 | 5 | R3 accepted and published; D/R1/R2 intermediate baselines blocked |
| [7.5-E1](milestones/7.5-E1.md) | 185 | 5 | Accepted and published |
| [7.5-E2](milestones/7.5-E2.md) | Not recorded | Not exact / N/A | Published; formal acceptance pending |
| [7.5-E3-1](milestones/7.5-E3-1.md) | 208 | Not exact / N/A | Published |
| [7.5-E3-2](milestones/7.5-E3-2.md) | 242 | Not exact / N/A | Accepted and published |
| [7.5-E3-3A](milestones/7.5-E3-3A.md) | 258 | Not exact / N/A | Locally validated; unpublished |
| [7.5-E3-3B](milestones/7.5-E3-3B.md) | 283 | Not run | Locally validated; unpublished; 25 focused passes reported |

### Independent local runs, 2026-12-10

The [acceptance and remediation record](milestones/7.5-E3-3AB-R1.md) supersedes the earlier lack of an independent run, not the historical results: A/B baseline 283 passed (conditional); corrected A/B 284 passed (accepted locally). Native/manual not run. Focused counts overlap. The earlier table preserves statuses at the time of those reports; publication is now verified in the linked record. Reconciliation ran no new tests.

D intermediate full totals: 149 (D), 156 (R1), 167 (R2), all blocked before publication; final R3 175. E3-2 local intermediate totals: 230, 235, 242. E3-2D developer reported Windows integration passed, not an exact count; eight manual checks passed. E3-3A initially reported 258 before the final brace correction; the developer reported clean analysis (4.8 s) and 258 passing tests (18 s) after correction and governance installation on 2026-12-09. No independent rerun or native acceptance is claimed. See the linked records for exact distinctions.
