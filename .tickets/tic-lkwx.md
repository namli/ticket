---
id: tic-lkwx
status: open
deps: []
links: [tic-g3vn, tic-kh8t]
created: 2026-11-27T13:48:54Z
type: feature
priority: 3
assignee: namli
tags: [core, design]
---
# Decide and implement inherited blocking: a blocked parent blocks its children

Today the parent field never blocks: a child of a blocked epic stays in tk ready. Inherited blocking would touch cmd_ready and cmd_blocked in ticket, plugins/ticket-start, plugins/ticket-impact, plugins/ticket-close, plugins/ticket-web and skills/managing-tk-tickets/SKILL.md. The user must first decide whether to introduce the rule. Background: Non-goals in docs/superpowers/specs/2026-11-27-ready-tree-design.md. On 2026-11-27 no open epic in the sama and symbiosei-app projects had deps.

## Design

Open. One shared rule: a ticket is not ready while any ancestor has an open blocker.

## Acceptance Criteria

The decision of the user is recorded as a note. If yes: tk ready, tk blocked, tk start, tk impact, tk close and tk web give the same answer about the readiness of a ticket, with scenarios for each.

