# `tk ready` as a tree - design

Date: 2026-11-27. Size: small change (one function in the core script, tests, docs).

## Intent

The user reads `tk ready` from top to bottom before each choice of the next ticket. The line order is the work order.

The user sets the order on two levels:

- The priority of an epic says when to take the epic.
- The priority of a ticket says when to take it inside its epic.

The flat list mixes both levels into one scale. This causes two problems:

1. A P0 ticket of a P4 epic stands next to P0 epics. The list shows a wrong work order.
2. A line does not show the epic of the ticket. The user cannot explain the position of the line without `tk show`.

## Goals

- `tk ready` prints each ticket under its parent, with an indent.
- The priority of a top-level ticket sorts the top level. A ticket without a parent stands on the same level as the epics.
- The priority of a child sorts it only among the children of the same parent.

## Non-goals

- `tk ls`, `tk blocked`, `tk closed` do not change.
- The meaning of "ready" does not change. A ticket is ready when its status is `open` or `in_progress` and all its own `deps` are closed. The `parent` field does not block.
- Inherited blocking (a blocked epic blocks its children) is a separate change. It touches `ready`, `blocked`, `start`, `impact`, `close`, `web` and the skill. Record it as a follow-up ticket.
- No flag for the flat list.

## Anti-goals

- A ready ticket must never disappear from the output. The set of ready tickets stays equal to the set that the flat list printed.
- A ticket must never appear twice.

## Constraints

- Change only `cmd_ready` in the core script `ticket`. Use POSIX awk only: no gawk functions, no `asort`.
- The line format of a top-level ticket stays as it is: `id [P2][open][task] - title`. The existing scenarios in `features/ticket_listing.feature` must pass without changes.
- A dangling parent ID, a parent cycle and a closed parent must not break the output or loop forever.

## Approaches

| Approach | Trade-off | Verdict |
|---|---|---|
| 1. Plugin `ticket-ready` that shadows the built-in | Core stays equal to upstream. The plugin repeats the ready rule. The tree exists only where `plugins/` is on PATH | Rejected |
| 2. Change `cmd_ready` in the core | One ready rule, works without PATH setup. The fork diverges more from upstream | **Chosen by the user** |
| 3. Flag `tk ready --tree` in the core | The user and the agent must type the flag each time. The core changes anyway | Rejected |

Reason for approach 2: `wedow/ticket` has had no commit on `master` since 2026-03-15 and merges no pull requests. The fork already changed `cmd_ready` in commit `976cb96`. The merge argument for a plugin lost its weight.

## Behavior

### Decided by the user

- The tree applies to `tk ready` only.
- An epic and a ticket without a parent sort together on the top level by their own priority.
- The priority of the epic wins over the priority of its children: a child never leaves the block of its parent.
- Variant A for a parent that is not ready: the parent stays as a context line, the children stand under it. The user decides alone whether to take the child.

### Calls made by the designer

1. **Tree source.** The `parent` field builds the tree for every ticket type, not only for `epic`.
2. **Printed set.** Print each ready ticket that passes the `-a` / `-T` filters. Add each ancestor of such a ticket, up to the root, as a context line.
3. **Context line.** A context line uses the same format as a ready line. Its state shows why it is context:
   - A blocked ancestor gets the suffix of `tk blocked`: ` <- [id1, id2]` with its open blockers.
   - A closed ancestor shows `[closed]` in the status position.
   - An ancestor that the filter excluded gets no mark. It is ready, it only fails the filter.
4. **Sort.** Sort siblings by priority, then by ID. Sort the roots the same way. A context line sorts by its own priority.
5. **Indent.** Two spaces per level before the ID. The ID keeps its `%-8s` padding.
6. **Depth.** Any depth works. Both real projects have depth 1.
7. **Parent without ready children.** The parent prints as a single line, as it does today.
8. **Broken graph.** A ticket with a missing parent prints on the top level. A ticket inside a parent cycle prints on the top level. The walk to the root stops after as many steps as there are tickets.

### Example

```
sam-67o9 [P0][open][epic] - Epic A
  sam-aaaa [P2][open][task] - Child of A
sam-bbbb [P1][open][bug] - Ticket without a parent
sam-cccc [P1][open][epic] - Epic B <- [sam-67o9]
  sam-dddd [P0][open][task] - Child of B
  sam-eeee [P3][in_progress][feature] - Child of B
sam-ffff [P4][open][epic] - Epic C
```

`sam-dddd` has P0 but stands below `sam-bbbb` (P1): its epic has P1. Epic B is blocked, so it is a context line with its blocker.

## Left to the builder

- The awk structure inside `cmd_ready` (recursive print function or an explicit stack).
- New scenarios in `features/ticket_listing.feature`: child under parent, top-level order with a mix of epics and single tickets, child priority limited to its parent, blocked parent as a context line, closed parent, filter-excluded parent, depth 2, missing parent, parent cycle. `create_ticket` in `features/steps/ticket_steps.py` already accepts `parent`.
- The `ready` line in `cmd_help` and in the README usage block.
- A `Changed` entry in `CHANGELOG.md`.
- One line in `skills/managing-tk-tickets/SKILL.md`: an indented line is a child; a line with `<- [...]` or `[closed]` is context, not work to pick.
