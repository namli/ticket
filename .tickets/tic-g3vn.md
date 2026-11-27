---
id: tic-g3vn
status: in_progress
deps: []
links: [tic-lkwx, tic-xj6g]
created: 2026-11-27T13:48:54Z
type: feature
priority: 2
assignee: namli
tags: [core, listing]
---
# Print tk ready as a parent/child tree

cmd_ready in ticket:653-743 prints a flat list sorted by priority. A P0 ticket of a P4 epic stands next to P0 epics, and a line does not show its parent. Print each ready ticket under its parent with an indent and sort each level by priority. Spec: docs/superpowers/specs/2026-11-27-ready-tree-design.md. Plan: docs/superpowers/plans/2026-11-27-ready-tree.md. Tests: features/ticket_listing.feature, features/steps/ticket_steps.py.

## Design

Rewrite the END block of the awk program in cmd_ready. Ancestors of ready tickets print as context lines. tk ls, tk blocked, tk closed and the ready rule stay untouched. POSIX awk only.

## Acceptance Criteria

The scenarios of Task 1 and Task 2 of the plan pass. make test passes. The existing ready scenarios pass without changes. cmd_help, README.md, CHANGELOG.md and skills/managing-tk-tickets/SKILL.md describe the tree.

