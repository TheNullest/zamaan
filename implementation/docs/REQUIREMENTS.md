# Approved requirements

Authority: user approvals through Phase 6. Product approval does not prescribe a
particular class/table layout. Historical material is retained in
[Documentation](../../Documentation).

| ID | Approved behavior | Delivery / source |
|---|---|---|
| FR-TASK-01 | Personal tasks, explicit completion and reopening; completion is independent of goal achievement. | First release; PD-02, Phase 4 |
| FR-ORG-01 | Projects, categories and tags have distinct roles. A task has zero/one project, zero/one category, and multiple tags. Relationships have one authoritative representation. | First release; PD-02/04, Phase 4 |
| FR-SUB-01 | One subtask level; independent scheduling and time tracking. Subtasks inherit project/category context through their parent. No nested subtasks or multiple-project membership. | First release; PD-03/04, Phase 4 |
| FR-SCH-01 | Schedule tasks and subtasks; distinguish schedule definitions, occurrences, deadlines, exceptions and execution history. | First release; PD-03/05 |
| FR-REC-01 | Daily, weekly, monthly, yearly and interval recurrence in Gregorian and Jalali calendars. Calendar arithmetic is domain behavior. | First release; PD-05 |
| FR-REC-02 | Per-rule SKIP or CLAMP invalid-date policy; shift DST gaps forward, select the earlier overlap instant, and never duplicate solely for DST. | First release; PD-08/09 |
| FR-REC-03 | Edit this occurrence, this-and-future, or entire series while preserving completed occurrences and associated activity history. | First release; PD-10 |
| FR-TZ-01 | Fixed named-zone and follow-device wall-clock modes. Display locale/zone changes must not rewrite completed execution history. | First release; PD-07 |
| FR-TIME-01 | Start/pause/resume/stop and restart recovery. At most one active timer per local profile/device across tasks and subtasks. Switching must be explicit. | First release; PD-06 |
| FR-TIME-02 | Standalone manual entries, corrections, persistent history and visible overlap warnings. Never silently remove or adjust overlaps. | First release; PD-12 |
| FR-HIST-01 | Basic time/progress history and totals, distinct from advanced analytics. | First release; PD-12/18 |
| FR-GOAL-01 | Independent task/subtask goals; at most one duration and one quantity target per owner. Support cumulative and per-occurrence progress. | First release; PD-21, Phase 4 |
| FR-GOAL-02 | Duration progress derives from associated time records; quantity is recorded independently. Basic units and simple named custom units; no arbitrary conversion formulas. | First release; Phase 4 |
| FR-GOAL-03 | Preserve historical targets and progress when goals change. Goal attainment does not automatically complete a task. | First release; Phase 4 |
| FR-NOT-01 | Minute-level selection; closed-app reminders where supported. Expose capability/permission failures and separate reminder intent from OS scheduling. Actual delivery depends on the platform. | First release; PD-13/14 |
| FR-LOCAL-01 | Core use requires neither an account nor connectivity. Local identity is independent of future remote authentication. | First release; PD-16 |
| FR-LOC-01 | English/Persian UI, LTR/RTL, Gregorian/Jalali selection and display; localization is distinct from recurrence/calendar semantics. | First release; preceding approvals |
| FR-RECOVERY-01 | Portable local backup/restore preserving identities, relationships, rules, goal revisions and history. Validate before publication; failure must not destroy the live dataset. Do not include credentials/keys/platform notification IDs by default. | First release; PD-15 |
| NFR-PLAT-01 | Android first, Windows validation, early web feasibility; retain architectural compatibility with iOS/macOS/Linux. Capabilities need not be identical. | PD-01 |
| NFR-DATA-01 | Atomic or explicitly recoverable mutations, referential integrity, deliberate production migrations. Fresh SQLite development data is allowed; existing Hive data/backups remain untouched. | Phase 6 |
| NFR-ARCH-01 | Feature-first, pure Dart domain, explicit dependencies, clear state ownership, pragmatic abstractions and incremental validation. | Phase 6 |
| NFR-SEC-01 | Threat model and recovery requirements precede encryption selection. Never activate unsafe legacy key rotation. | PD-20 |
| NFR-QUAL-01 | Meaningful automated tests for integrity, repositories, reactive updates, timers, goals and migrations; separately validate platform runtimes. | Phase 6 |

## Unresolved policies
- Missed-occurrence behavior and reminder catch-up.
- Reporting semantics for overlapping time.
- Restore merge versus replacement, active-timer recovery, and encryption mechanisms.
- Detailed goal revision/persistence mechanisms and behavior when units change.
- Independent subtask recurrence, reminder inheritance, completion propagation,
  archival/deletion consequences and historical attribution after moves.
- Precise interval grammar, recurrence count/end semantics, default invalid-date
  policy, and precise DST forward-shift behavior.

These do not block unrelated foundation work. Implementations must not silently
turn proposals into product requirements or perform destructive cascades.

## Deferred and excluded
Accounts, Supabase integration, synchronization/outbox processing, multi-device
reconciliation, invitations and collaboration are later work. Advanced long-term
goals, journals, dashboards and analytics are deferred; basic TaskGoal is not.
No Hive importer is authorized. No destructive data reset is authorized.
