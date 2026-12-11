# Zamaan product vision

Status: approved long-term capability scope, updated 2026-12-10. Detailed future behavior
and implementation order remain subject to explicit approval; FV-AI-01 is allocated
to the second major release or later.
[Requirements](REQUIREMENTS.md) own binding product policies;
[architecture](ARCHITECTURE.md) owns technical boundaries;
[roadmap](ROADMAP.md) owns delivery status; [handoff](HANDOFF.md) owns evidence.

## Purpose

Zamaan is an extensible, offline-first, cross-platform personal productivity and
personal development platform that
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

### AI-assisted conversational scheduling and natural language planning (FV-AI-01)

**Approved future capability; not implemented. Target allocation: second major
release or later, not a first-release requirement.** Detailed behavior,
technology/provider choice and delivery sequencing are not approved by this entry.
AI complements the existing offline-first productivity platform; it does not
replace its ordinary interfaces or authoritative services.

#### Natural language interaction and scheduling

Allow users to express productivity intentions in ordinary conversational English
and Persian. Potential operations include preparing editable tasks/subtasks,
organizing them into projects/categories and assigning tags, one-off and recurring
schedules, goals and measurable objectives, reminders, focus sessions, behavioral
challenges, finding/reviewing existing plans and proposing record changes. Clarify
ambiguous intentions rather than silently treating them as commands.

Illustrative requests (not finalized parsing or automation contracts):

- "Schedule English practice every weekday at 8 AM for 45 minutes."
- "Move tomorrow's workout to the evening."
- "Find two available hours for programming next week."
- "Schedule a reading session on the first day of every Jalali month."
- "Move my remaining study sessions to next week."
- "Help me organize my activities around my working hours."

Use the existing recurrence model, Gregorian/Jalali arithmetic, timezone
policies, stable occurrence identities, revision-aware edits and historical
protections. Clarification, structured proposals and deterministic validation
precede explicit authorization and consequential changes.

#### Planning and personal productivity intelligence

Possible planning assistance includes daily, weekly, monthly and long-term plans;
availability and conflict analysis; priority-based suggestions; workload balancing;
goal-oriented planning and decomposition of objectives; coordinated multi-record
proposals; feasible alternatives; rest and manageable focus sessions; and adapting
plans when circumstances change. Unscheduled time is not necessarily available
work time. Availability, priority, conflict and optimization policies require
separate approval.

Possible personalized assistance includes interpreting planned-versus-actual
effort, time-tracking patterns, goal achievement, focus quality, distractions,
behavioral challenges, habit consistency, workload, trends and sustainable
improvement. Recommendations must be supportive, transparent and non-punitive;
incomplete evidence must not be presented as confirmed facts. Optional
personalization uses explicitly authorized records only.

Integrate later with approved Focus Sessions/Pomodoro, custom measurements and
performance metrics, TaskGoal and general-purpose goals, Behavioral Challenges,
habit building and consistency, time banking, personal rewards, personal and
collaborative gamification/achievements, advanced analytics and future collaboration.
Consume trustworthy evidence and approved policies; never invent completion,
time records, goal progress, measurements, challenge outcomes or reward formulas.

#### Four conceptual capability maturity levels

1. **Natural Language Input:** interpret requests into structured, editable drafts;
   reuse existing forms, validation, commands and confirmation workflows to reduce
   manual input complexity.
2. **Intelligent Scheduling and Planning Assistant:** use authorized task, schedule,
   goal, preference and availability context for conflict analysis, alternatives,
   occurrence-edit proposals and interactive refinement. Remain advisory.
3. **Personal Productivity Intelligence:** use explicitly authorized historical
   records, goals, focus sessions, measurements, challenges and preferences for
   optional, explainable, privacy-conscious insights and recommendations.
4. **Advanced Planning Agent:** explore sophisticated multi-step planning and
   adaptive suggestions. Any autonomous execution requires separate permission,
   delegation, confirmation, auditability, cancellation and recovery policies.
   No autonomous background execution or unrestricted control is authorized.

These describe potential maturity, not approved phases, estimates, dates or
implementation commitments. Basic input need not wait for every future capability.

#### Preferred offline-first AI technology strategy

The preferred evaluation order is deterministic natural-language interpretation
and local NLP first, optional on-device language models next, and optional hybrid
or remote AI only later if technically suitable, accessible, affordable and
privacy-conscious. This is distinct from the four capability levels above; it is
not a selected provider, model, inference framework, hardware minimum or deployment
commitment. Prefer offline models while the project's economics do not justify
remote processing. Evaluate online alternatives only when cost and suitability
are acceptable; no revenue threshold or mandatory paid service is decided.
Provider independence, explicit cost controls and capability fallback are future
design requirements. AI remains disableable and optional; no AI subscription,
mandatory remote authentication or connectivity is needed for the core application.
AI failure must not block startup or ordinary work. Preserve local identity,
tasks/subtasks, recurrence/scheduling, calendar/agenda, time tracking, goals,
history/corrections, authoritative persistence and backup/recovery offline.

#### User experience, privacy and control

Respect Simple/Advanced modes sharing the same records and business logic,
responsive mobile/desktop layouts, English/Persian localization, LTR/RTL,
Gregorian/Jalali selection, accessibility and the established design system.
Provide clear loading, cancellation, failure and recovery states. Possible UI
surfaces include conversational workspaces, natural-language fields, contextual
assistants and structured proposal editors; navigation and designs remain open.
Users must be able to inspect, edit, reject and manually execute proposed plans.

AI is optional/disableable with ordinary interfaces still available. Minimize data
to the authorized operation; no unrestricted local database, notes, behavior or
activity-history access. External processing needs separate transparent consent
and policies for transmitted data, purpose, location, service, retention/training,
sensitive data, opt-out, inspection, correction and deletion. Conversation
retention, AI memory, personalization, embeddings and context retrieval are
undecided; permanent conversation storage is not assumed. The local-first dataset
remains authoritative, not exclusively owned by an external provider. See
[requirements](REQUIREMENTS.md) and [future architecture](ARCHITECTURE.md) for
binding scope and technical guardrails.

## Relationship of capabilities

Tasks and schedules express intentions; recorded work and focus sessions provide
execution evidence; goals and measurements describe outcomes; behavioral challenges
apply behavioral commitments to suitable observations; analytics explains patterns;
optional rewards and gamification reinforce meaningful progress. AI may interpret
intent and propose plans or explain trustworthy evidence; deterministic domain
services remain authoritative.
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
AI dependencies vary by maturity: basic input needs stable task/schedule/command
interfaces; planning needs explicit availability, priorities, constraints, goal
and conflict policies; personalized intelligence may need mature focus, measurement,
challenge and analytics capabilities; collaboration and autonomy require separate
authorization, synchronization, privacy and security foundations.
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
Occurrence/series-editing UI through E3-3C is published at [verified checkpoint](https://github.com/TheNullest/zamaan/commit/0a1ddc16ac9f104cc15026867595fb0ebfa0ee08);
E3-4 responsive integration and E3-5 source/widget acceptance are published at [32688d1](https://github.com/TheNullest/zamaan/commit/32688d16b4539e67bdb87e7c9e68abb23d65841f). Extended timezone coverage (7.5-G R2) is accepted and published at [e7974478](https://github.com/TheNullest/zamaan/commit/e7974478cf06c5ac4ce853720ed7b117f63b0195); the temporal audit (7.5-F) is independently accepted locally at source and automated verification level; publication, occurrence-goal integration and other first-release increments remain pending as applicable. Native/visual/platform gates are not closed by publication.
Named quantity units provide partial support for custom measurement; they do
not establish a general measurement engine. The other future capability families
above are not implemented or scheduled for delivery by this document.

### Current foundation status (2026-12-11)

7.5-F is accepted and published at [959c28a](https://github.com/TheNullest/zamaan/commit/959c28a58ec119de4b4f4da83ecdcb952b4aca2b).
S8 historical occurrence-goal attribution is approved; the 7.6-A-R1 repository
foundation is independently accepted locally on reviewed source and automated
evidence. Publication remains pending. Activity selection and goal
presentation remain 7.6-B/C. No change to future capability families, release
allocation or platform acceptance is implied.


### 7.6 published foundation supplement

A-R1 historical attribution is published and remotely verified at `4a813e8f0a93f042255e91db9c63864b42839b34`. B activity integration is an unvalidated candidate. No future capability family or release allocation changes.


### 7.6-B-R3/R4 diagnostic evidence and R5 candidate (2026-12-11)

No product vision changes or future capability implementation. R5 is a partial 7.6-B responsive-interface and validation remediation; the roadmap remains authoritative for sequencing.


## 7.6-B-R7 — consolidated activity workflow completion (2026-12-11)

R6 independently reviewed as a validated partial B candidate. R7 proposes the remaining approved activity interfaces and transaction coordination; no first-release policy, future capability family or release allocation changes. 7.6-C and all future capabilities remain deferred.

## 7.6-B-R10 — final local acceptance (2026-12-12)

This section supersedes earlier pending candidate and validation status; preceding entries retain historical evidence.

7.6-B-R10 is locally accepted and installed on reviewed execution/recovery evidence. The occurrence activity interfaces implement approved first-release scheduling/time/quantity behavior; no product policy, release allocation or future capability family changes. FV-AI-01 and all other future capability families remain deferred. Publication and Phase 7.6-C require separate authorization.
