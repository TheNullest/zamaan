# Zamaan product vision

Status: approved long-term capability scope, updated 2026-12-08. Detailed future behavior,
release allocation and implementation order remain subject to explicit approval.
[Requirements](REQUIREMENTS.md) own binding product policies;
[architecture](ARCHITECTURE.md) owns technical boundaries;
[roadmap](ROADMAP.md) owns delivery status; [handoff](HANDOFF.md) owns evidence.

## Purpose

Zamaan is an offline-first, cross-platform personal productivity platform that
unifies tasks, scheduling, actual effort, measurable outcomes and sustainable
motivation. It should help users decide what to do, when to do it, how much
progress they have made and how to improve their routines without requiring
constant manual tracking or an online account.

The product is designed for both everyday planning and highly structured work:
learning, professional projects, exercise, personal routines and other work
that benefits from recurring schedules or measurable goals. These are example
use cases, not separate feature or industry commitments.

## Product principles

- Local-first personal use: no account or connectivity required for core work.
- Progressive disclosure: Simple is the default; Advanced exposes richer
  controls. Both use the same business rules and records. Preserve hidden
  configuration, unsaved input and navigation state across presentation changes.
- Sustainable productivity: meaningful outcomes, rest and consistency matter
  more than raw hours, points or uninterrupted streaks. Avoid punitive rewards,
  mandatory scoring and unnecessary data-entry burden.
- User agency: explicit completion, transparent measurements, recoverable
  corrections and understandable consequences. Do not silently rewrite history.
- Temporal correctness: distinguish civil dates, wall-clock rules, nominal
  occurrence identities, effective placements and recorded execution timestamps.
- Accessibility and portability: English/Persian, LTR/RTL, Gregorian/Jalali,
  responsive mobile/desktop experiences and platform-aware capabilities.
- Privacy and data integrity: local ownership, deliberate optional sharing,
  recoverable storage, and explicit consent for future remote capabilities.

## First-release foundation (existing approved scope)

The first release remains governed by the FR/NFR register in REQUIREMENTS.md:
personal tasks and independently actionable subtasks; projects/categories/tags;
recurring and one-off scheduling; calendar/agenda; persistent timers and manual
records; corrections and basic history; cumulative and occurrence goals;
reminders; local identity; localization; and portable backup/restore. Android
is the primary release target, Windows the secondary target, with early web
feasibility and future platform compatibility. Product vision does not imply
that all first-release functions are already implemented.

## Approved future capability families

These capabilities are approved for future implementation, not for the current
E3 increment or automatically for the first release. The examples below explain
intent; they do not establish final scoring formulas, schemas, UI or defaults.

### Focus sessions and Pomodoro (FV-FOCUS-01)

Support structured work/rest sessions with Pomodoro as a familiar preset (e.g.
25 minutes focus, 5 minutes rest, longer rest after several cycles). Allow
customizable focus and break durations and cycle lengths. Integrate with tasks,
subtasks and, when appropriate, scheduled occurrences and existing time records.
A focus session should help the user start and finish a manageable work block,
not enforce a universal optimal duration. Consider pause/skip/extend, recovery
across restarts, transitions, notifications and work/rest reporting in the
future detailed requirements. Do not create a competing timer authority.

### Custom measurements and performance metrics (FV-MEASURE-01/02)

Go beyond raw minutes: allow workflow-specific measurements and derived
indicators. Examples include completed subtasks, completed pages or repetitions,
self-reported focus quality, distraction counts and planned-versus-actual effort.
Support user-defined units and suitable numeric/rating/counter values, subject
to validation and precision policies. Reuse existing records to derive values
where possible; manual input should be optional when it is not essential.

Keep goals (desired targets), observations (actual values) and metrics (derived
indicators) distinct. Preserve the existing TaskGoal duration and quantity
semantics; do not broaden them into an unrestricted metrics schema by default.
Distinguish planned schedule duration, explicit effort estimates and actual
recorded effort. Define denominators, missing values, overlap handling,
aggregation windows, unit changes and correction behavior before implementation.
Do not treat subjective ratings or hours as objective measures of a person's worth.

### Behavioral challenges (FV-CHALLENGE-01)

Help users deliberately change habits and practice self-discipline through
optional, time-bounded or recurring behavioral commitments. Examples include
avoiding doomscrolling, limiting social-media use, keeping phones out of focus
sessions, replacing unwanted scrolling with reading, and gradually reducing
screen time. Support positive behaviors as well as abstinence and restrictions.
A challenge may specify an allowed maximum, a behavior to avoid, a replacement
activity or a consistency condition, rather than only a minimum output target.

Challenges overlap conceptually with goals but deserve a distinct user-facing
experience. TaskGoal remains a task/subtask duration or quantity target; a
behavioral challenge can apply across activities or independently of a task.
Reuse goal/measurement evaluation where appropriate; a separate persistence
model or engine is not decided by this approval.

Make voluntary check-ins and self-reported observations possible. Distinguish
observed success, setbacks, excused/rest periods (if allowed) and unknown or
unrecorded evidence; missing usage data is not proof of abstinence. Favor
flexible targets, recovery and meaningful improvement over punitive streaks.
A challenge must be usable without gamification, rewards, accounts or passive
monitoring. Optional rewards may consume verified challenge outcomes later.

Before implementation, define challenge rules, scope, evaluation windows and
calendar/timezone semantics, check-in and correction history, pause/end/restart
behavior, exceptions, evidence confidence and reward eligibility. Automatic
screen-time or app-usage observation, if ever selected, requires a separate
privacy, consent, permission and platform feasibility decision. App blocking,
remote monitoring and access to other apps' content are not authorized here.

### Personal gamification (FV-GAME-01)

Make repeated effort and meaningful achievements visible through optional points
or XP, levels, badges, milestones, streaks and progress bars. Reward consistency
and meaningful progress rather than encouraging excessive hours or gaming a
metric. Consider rest days, flexible streaks, recovery and opt-out; do not
penalize missed sessions harshly or erase earned progress merely for a broken
streak. Detailed eligibility, thresholds, adjustments and display policies remain
open. Gamification must not drive authoritative task completion or goal attainment.

### Time banking and personal rewards (FV-BANK-01)

Allow users to earn, accumulate and spend configurable reward/leisure-time
credits linked to eligible activities. Example: one hour of eligible work earns
15 minutes of leisure credit. This is illustrative, not an approved rate.
Credits are virtual personal productivity units, not money or real time records.
Ordinary breaks and necessary rest must remain available without earning credits.
Define eligibility, rounding, balances, spending, reversals, corrections and
rule revisions before implementing a durable ledger. Keep reward balances
separate from actual tracked time and goal progress.

### Advanced analytics (FV-ANALYTICS-01)

Provide useful personal insights about consistency, planned versus actual effort,
focus patterns, goal progress and productivity trends. Prioritize transparent,
interpretable metrics and actionable summaries rather than arbitrary scores.
Basic history and totals remain first-release requirements. Advanced dashboards,
long-term goals and journals remain later work, with separate scope decisions.

### Collaborative gamification (FV-GAME-02)

Explore shared achievements, group challenges, competitions, leaderboards and
rewards when optional accounts, synchronization, collaboration permissions and
privacy controls exist. Personal gamification must remain independently usable
offline. Participation and sharing should be voluntary. Visibility, fairness,
anti-abuse, cross-device conflicts and group ownership require separate policies.
No remote infrastructure or collaboration is authorized by this vision update.

## Relationship of capabilities

Tasks and schedules express intentions; recorded work and focus sessions provide
execution evidence; goals and measurements describe outcomes; behavioral challenges
apply behavioral commitments to suitable observations; analytics explains patterns;
optional rewards and gamification reinforce meaningful progress.
Historical corrections must remain traceable through downstream calculations.
None of these downstream capabilities may silently alter authoritative work,
occurrence, time or goal records.

## Delivery strategy and gates

Finish the first-release foundation and its acceptance gates before expanding
scope. Candidate dependency order: focus sessions and measurements can build on
stable timer/goal contracts; behavioral challenges need defined observation and
evaluation semantics (manual check-ins need not depend on device monitoring); time
banking and gamification need trustworthy activity evidence and correction policies; analytics needs defined measurements;
collaborative features additionally need approved remote identity/sync/permissions.
These are dependency considerations, not an approved linear phase sequence.
Do not introduce speculative schemas, dependencies, background services, generic
event platforms or remote infrastructure merely to anticipate future work.

Before each future increment, approve bounded requirements and invariants,
resolve relevant policy choices, validate the UI interaction model, then design
persistence and interfaces. Add behavior-focused tests and source documentation,
record evidence, and obtain approval for Git checkpoints under AGENTS.md.

## Status boundaries

The published foundation includes task organization, persistent timers, manual
entries/corrections, cumulative goals with named quantity units, recurrence,
temporal resolution, revision-aware edit services and reactive calendar views.
E2 is published with formal visual/native acceptance evidence outstanding.
Occurrence-editing UI (E3), extended timezone coverage, temporal audit,
occurrence-goal integration and other first-release increments remain pending.
Named quantity units provide partial support for custom measurement; they do
not establish a general measurement engine. The other future capability families
above are not implemented or scheduled for delivery by this document.
