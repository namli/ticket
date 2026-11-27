---
id: tic-kh8t
status: open
deps: []
links: [tic-lkwx]
created: 2026-11-27T14:18:24Z
type: feature
priority: 3
assignee: namli
tags: [core, listing]
---
# Mark a filter-excluded parent in tk ready

With tk ready -a X or -T X a parent that fails the filter prints as a context line without a mark (cmd_ready in ticket, awk function print_node). The line looks like work to pick. Today only one sentence in skills/managing-tk-tickets/SKILL.md covers this. Found by the final review of tic-g3vn.

## Design

Add a suffix to such a line, for example (filtered). The user chooses the exact mark. Update item 3 of docs/superpowers/specs/2026-11-27-ready-tree-design.md.

## Acceptance Criteria

A parent line that fails the -a or -T filter carries the mark. The scenarios for -a and -T in features/ticket_listing.feature assert it. cmd_help, README.md, CHANGELOG.md and skills/managing-tk-tickets/SKILL.md describe the mark. make test passes.

