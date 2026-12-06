# AD-25 — Profile display modes and adaptive editors

Accepted for Phase 7.4-C. [Requirements](../REQUIREMENTS.md) define the product
behavior; [AD-24](024-scheduling-temporal-model.md) continues to govern scheduling.

## Decision

- One profile-local display preference selects **Simple** (default) or
  **Advanced**. The composition root owns a ChangeNotifier; an inherited scope
  exposes it above navigation. The existing platform string-storage adapter
  stores one versioned preference key per profile. No database migration or
  new dependency is needed. A failed read falls back to Simple; a failed write
  retains the previous mode and is shown to the user. Ignore completions from a
  previous selection. This adapter does not encrypt the domain database.
- Mode changes rebuild presentation only. The route owns one raw form draft
  and its controllers; invisible inputs retain typed values, including partial
  entries. The command Cubit holds save status and a captured revision token.
  The repository is the sole source of persisted schedules. Theme, locale,
  calendar, screen width and mode never imply one another.
- Saved task and subtask forms each observe their exact target. One editor
  creates or revises a definition; historical conflicts and stale revisions fail
  through the existing repository. Legacy definitions without reliable slot
  coordinates are readable but not editable. No occurrence command, split
  preview or projection is exposed in the editor.
- Use semantic Material color roles and shared spacing/surface components.
  Platform brightness selects the light or dark theme; width and text scale
  decide layout, not mode. Use directional padding/alignment, wrapping controls,
  and a scrollable body with visible primary actions.

## Calendar workspace extension (7.5-E2, acceptance pending)

The calendar uses the same profile-local mode and shared query worker. Simple
shows a month and selected-day agenda, while Advanced adds alternate pages,
organization restrictions and ordering. Effective query inputs, not layout
changes, control materialization. A dense window can temporarily narrow to the
selected day. Failed preference reads remain retryable without writing a fallback.

The responsive workspace uses stacked or two-pane content according to available
width and text scale. A detailed interactive timeline is deferred. Global adaptive
navigation is a separate proposed 7.11 enhancement: bottom navigation on narrow
windows, a compact rail on intermediate widths, and an expandable sidebar on
wide windows. Preserve active routes, timers, unsaved forms and calendar state;
final breakpoints and interaction details require design validation.

## Design tokens

| Dark role | Value |
|---|---|
| Background | `#000000` |
| Surface | `#101014` |
| Elevated surface | `#19191F` |
| Border | `#292930` |
| Primary fill | `#7C3AED` |
| Secondary accent and text actions | `#A78BFA` |
| Primary text | `#F8FAFC` |
| Secondary text | `#A1A1AA` |

[ZamaanDesign and EditorSection](../../lib/shared/presentation/design/zamaan_design.dart)
define 16 dp within sections, 24 dp between major columns, and 12 dp radii.
Editor content is capped at 1080 dp; two columns start at 820 dp at normal text
scale and require more space as type scales up. Palette surfaces stay flat:
no glow, transparency, blur or decorative elevation in the scheduling editor.
Unrelated screens keep their existing layouts and treatments.
