# `tk ready` Tree Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `tk ready` prints each ready ticket under its parent with an indent, and sorts each level by priority.

**Architecture:** Rewrite the `END` block of the awk program in `cmd_ready` (`ticket:653-743`). The block computes the ready set as today, adds the ancestors of ready tickets as context lines, then prints the tree with a recursive function. No other command changes.

**Tech Stack:** bash, POSIX awk, Behave (`make test`, needs `uv`).

**Spec:** `docs/superpowers/specs/2026-11-27-ready-tree-design.md`

## Global Constraints

- Change only `cmd_ready` in the core script `ticket`. `tk ls`, `tk blocked`, `tk closed` stay as they are.
- POSIX awk only: no gawk functions, no `asort`, no `length(array)`.
- A top-level line keeps the format `printf "%-8s [P%s][%s][%s] - %s\n"`. The existing scenarios in `features/ticket_listing.feature` pass without changes.
- The ready rule stays: status `open` or `in_progress`, and every ID in the ticket's own `deps` has status `closed`. A dangling dep ID counts as open. `parent` never blocks.
- Each ready ticket that passes the filters prints exactly once. No ticket prints twice.
- Indent: two spaces per level, before the padded ID.
- Commit rules of this repository: load the `managing-tk-tickets` skill before each `tk` state change and before each commit. Commit messages carry no attribution trailer.

## Review Focus

Each line names its pinning scenario.

1. Title that contains `|`. The old code joins fields with `|` and cuts the title. Expected: the full title prints. Task 1, scenario "Ready keeps a pipe in the title".
2. Child without `priority` and `type` fields. Expected: defaults `P2` and `task`, as today. Task 1, scenario "Ready uses defaults for a child without priority and type".
3. `parent:` field with an empty value. Expected: the ticket is top-level. Task 1, scenario "Ready treats an empty parent as no parent".
4. Filter that matches the parent but not the child. Expected: only the parent prints. Task 2, scenario "Ready hides a child that fails the filter".
5. Closed ancestor in the middle of a chain. Expected: the chain stays connected to its root. Task 2, scenario "Ready keeps a closed ancestor in the middle of a chain".

---

### Task 0: Ticket and branch

**Files:** `.tickets/` (new ticket files).

- [ ] **Step 1: Load the `managing-tk-tickets` skill and follow it**

Search the backlog first (`tk find ready tree parent`). The search on 2026-11-27 found no ticket for this work.

- [ ] **Step 2: Ask the user to confirm two tickets, then create them**

| Ticket | Type | Priority | Content |
|---|---|---|---|
| Print `tk ready` as a parent/child tree | feature | 2 | Description: link to the spec. Acceptance: the scenarios of Task 1 and Task 2 pass |
| Decide and implement inherited blocking: a blocked parent blocks its children | feature | 3 | Description: the "Non-goals" section of the spec. No dep on the first ticket; link them |

- [ ] **Step 3: Create the task branch**

Use the `starting-task-branch` skill with the ID of the first ticket. The current branch is `master`.

- [ ] **Step 4: Commit the spec, this plan and the tickets**

```bash
git add docs/superpowers/specs/2026-11-27-ready-tree-design.md docs/superpowers/plans/2026-11-27-ready-tree.md .tickets
git commit -m "docs: add tk ready tree design and plan"
```

---

### Task 1: Tree of ready tickets

**Files:**
- Modify: `ticket:653-743` (`cmd_ready`)
- Modify: `features/steps/ticket_steps.py` (three new steps)
- Test: `features/ticket_listing.feature`

**Interfaces:**
- Produces, for Task 2, inside the awk `END` block of `cmd_ready`:
  - `parents[id]` - raw value of the `parent` field, `""` when absent or empty.
  - `is_ready[id]` - `1` for each ticket that is ready and passes the `-a` / `-T` filters.
  - `shown[id]` - `1` for each ticket that prints. In Task 1 it equals `is_ready`.
  - `up[id]` - the parent under which `id` prints, or `""` for a top-level ticket. In Task 1: `parents[id]` when `shown[parents[id]]`, else `""`.
  - `print_node(id, depth)` - prints the line of `id` at `depth`, then calls itself for each `c` with `up[c] == id`, sorted by priority (numeric), then ID. Declare every local variable in the parameter list: awk recursion shares all other variables.
- Produces, for Task 2, in `features/steps/ticket_steps.py`:
  - `ticket "<id>" has field "<field>" set to "<value>"`
  - `ticket "<id>" has no field "<field>"`
  - `the output line <n> should be "<text>"`

- [ ] **Step 1: Add the three steps to `features/steps/ticket_steps.py`**

```python
@given(r'ticket "(?P<ticket_id>[^"]+)" has field "(?P<field>[^"]+)" set to "(?P<value>[^"]*)"')
def step_ticket_has_field(context, ticket_id, field, value): ...

@given(r'ticket "(?P<ticket_id>[^"]+)" has no field "(?P<field>[^"]+)"')
def step_ticket_has_no_field(context, ticket_id, field): ...

@then(r'the output line (?P<line_num>\d+) should be "(?P<text>[^"]*)"')
def step_output_line_is(context, line_num, text): ...
```

- `has field`: replace the front matter line `<field>: ...` when it exists. Otherwise insert `<field>: <value>` before the closing `---` of the front matter. Write `<field>: ` plus the value, so an empty value gives `parent: `.
- `has no field`: delete the front matter line `<field>: ...`.
- `line should be`: compare the whole line with `==`, leading spaces included. `context.stdout` is stripped, so line 1 never has an indent.
- Use the existing helper `_ticket_file(context, ticket_id)`.

- [ ] **Step 2: Add the failing scenarios to `features/ticket_listing.feature`, after "Ready sorts by priority then ID"**

All IDs have 8 characters, so `%-8s` adds no padding.

```gherkin
  Scenario: Ready prints a child under its parent
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And ticket "rdy-0001" has field "type" set to "epic"
    And a ticket exists with ID "rdy-0002" and title "Child" with parent "rdy-0001"
    When I run "ticket ready"
    Then the command should succeed
    And the output line 1 should be "rdy-0001 [P2][open][epic] - Epic"
    And the output line 2 should be "  rdy-0002 [P2][open][task] - Child"
    And the output line count should be 2

  Scenario: Ready sorts epics and tickets without a parent together
    Given a ticket exists with ID "rdy-0001" and title "Single" with priority 2
    And a ticket exists with ID "rdy-0002" and title "Epic zero" with priority 0
    And ticket "rdy-0002" has field "type" set to "epic"
    And a ticket exists with ID "rdy-0003" and title "Epic one" with priority 1
    And ticket "rdy-0003" has field "type" set to "epic"
    When I run "ticket ready"
    Then the output line 1 should contain "rdy-0002"
    And the output line 2 should contain "rdy-0003"
    And the output line 3 should contain "rdy-0001"

  Scenario: Ready keeps a high-priority child inside its low-priority parent
    Given a ticket exists with ID "rdy-0001" and title "Late epic" with priority 4
    And a ticket exists with ID "rdy-0002" and title "Urgent child" with parent "rdy-0001"
    And ticket "rdy-0002" has field "priority" set to "0"
    And a ticket exists with ID "rdy-0003" and title "Single" with priority 1
    When I run "ticket ready"
    Then the output line 1 should contain "rdy-0003"
    And the output line 2 should be "rdy-0001 [P4][open][task] - Late epic"
    And the output line 3 should be "  rdy-0002 [P0][open][task] - Urgent child"

  Scenario: Ready sorts children by priority then ID
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And a ticket exists with ID "rdy-0002" and title "Low" with parent "rdy-0001"
    And ticket "rdy-0002" has field "priority" set to "3"
    And a ticket exists with ID "rdy-0003" and title "High A" with parent "rdy-0001"
    And ticket "rdy-0003" has field "priority" set to "1"
    And a ticket exists with ID "rdy-0004" and title "High B" with parent "rdy-0001"
    And ticket "rdy-0004" has field "priority" set to "1"
    When I run "ticket ready"
    Then the output line 1 should contain "rdy-0001"
    And the output line 2 should contain "rdy-0003"
    And the output line 3 should contain "rdy-0004"
    And the output line 4 should contain "rdy-0002"

  Scenario: Ready indents two spaces per level
    Given a ticket exists with ID "rdy-0001" and title "Top"
    And a ticket exists with ID "rdy-0002" and title "Mid" with parent "rdy-0001"
    And a ticket exists with ID "rdy-0003" and title "Leaf" with parent "rdy-0002"
    When I run "ticket ready"
    Then the output line 2 should be "  rdy-0002 [P2][open][task] - Mid"
    And the output line 3 should be "    rdy-0003 [P2][open][task] - Leaf"

  Scenario: Ready leaves a blocked child out of the tree
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And a ticket exists with ID "rdy-0002" and title "Blocked child" with parent "rdy-0001"
    And a ticket exists with ID "rdy-0003" and title "Blocker"
    And ticket "rdy-0002" depends on "rdy-0003"
    When I run "ticket ready"
    Then the output should not contain "rdy-0002"
    And the output line count should be 2

  Scenario: Ready keeps a pipe in the title
    Given a ticket exists with ID "rdy-0001" and title "Fix a | b"
    When I run "ticket ready"
    Then the output line 1 should be "rdy-0001 [P2][open][task] - Fix a | b"

  Scenario: Ready uses defaults for a child without priority and type
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And a ticket exists with ID "rdy-0002" and title "Child" with parent "rdy-0001"
    And ticket "rdy-0002" has no field "priority"
    And ticket "rdy-0002" has no field "type"
    When I run "ticket ready"
    Then the output line 2 should be "  rdy-0002 [P2][open][task] - Child"

  Scenario: Ready treats an empty parent as no parent
    Given a ticket exists with ID "rdy-0001" and title "First"
    And a ticket exists with ID "rdy-0002" and title "Second"
    And ticket "rdy-0002" has field "parent" set to ""
    When I run "ticket ready"
    Then the output line 2 should be "rdy-0002 [P2][open][task] - Second"
    And the output line count should be 2
```

- [ ] **Step 3: Run the scenarios and confirm that they fail**

Run: `uv run --with behave behave features/ticket_listing.feature`
Expected: the new scenarios fail on the indent, the order or the cut title. The old scenarios pass.

- [ ] **Step 4: Rewrite the `END` block of `cmd_ready`**

- Read `parent` in the front matter rules and reset it in `FNR==1`. Store it in `parents[id]`.
- Keep the loop that finds ready tickets. Replace `output[++count] = sprintf(...)` with `is_ready[id] = 1; shown[id] = 1`.
- Remove the `|`-joined records and the bubble sort over them.
- Fill `up[id]` for each shown ticket (see Interfaces).
- Print: collect the IDs with `up[id] == ""`, sort them by priority (compare with `+0`), then ID, and call `print_node(id, 0)` for each.
- `print_node` prints with `printf "%s%-8s [P%s][%s][%s] - %s\n"`, where the first argument is `depth * 2` spaces.
- Use one sort helper for the roots and for the children of a node.

- [ ] **Step 5: Run the whole suite**

Run: `make test`
Expected: all scenarios pass, the old `ready` scenarios included.

- [ ] **Step 6: Commit**

Load `managing-tk-tickets` first. The ticket stays open: Task 2 completes it.

```bash
git add ticket features/ticket_listing.feature features/steps/ticket_steps.py
git commit -m "feat: print tk ready as a parent/child tree"
```

---

### Task 2: Context lines, broken graphs, documentation

**Files:**
- Modify: `ticket` (`cmd_ready`; `cmd_help`, the `ready` line near `ticket:1291`)
- Modify: `README.md` (usage block, the `ready` line near `README.md:94`)
- Modify: `CHANGELOG.md` (`## [Unreleased]` / `### Changed`)
- Modify: `skills/managing-tk-tickets/SKILL.md` (after the command table)
- Test: `features/ticket_listing.feature`

**Interfaces:**
- Consumes: `parents`, `is_ready`, `shown`, `up`, `print_node(id, depth)` and the three steps of Task 1.
- Changes: `shown[id]` now also covers ancestors. `up[id]` gets the cycle rule. `print_node` adds the blocker suffix.

- [ ] **Step 1: Add the failing scenarios to `features/ticket_listing.feature`**

```gherkin
  Scenario: Ready shows a blocked parent as context with its blockers
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And a ticket exists with ID "rdy-0002" and title "Child" with parent "rdy-0001"
    And a ticket exists with ID "rdy-0003" and title "Blocker A"
    And a ticket exists with ID "rdy-0004" and title "Blocker B"
    And ticket "rdy-0001" depends on "rdy-0003"
    And ticket "rdy-0001" depends on "rdy-0004"
    When I run "ticket ready"
    Then the output line 1 should be "rdy-0001 [P2][open][task] - Epic <- [rdy-0003, rdy-0004]"
    And the output line 2 should be "  rdy-0002 [P2][open][task] - Child"
    And the output line count should be 4

  Scenario: Ready lists only open blockers on a context line
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And a ticket exists with ID "rdy-0002" and title "Child" with parent "rdy-0001"
    And a ticket exists with ID "rdy-0003" and title "Open blocker"
    And a ticket exists with ID "rdy-0004" and title "Closed blocker"
    And ticket "rdy-0004" has status "closed"
    And ticket "rdy-0001" depends on "rdy-0003"
    And ticket "rdy-0001" depends on "rdy-0004"
    When I run "ticket ready"
    Then the output line 1 should be "rdy-0001 [P2][open][task] - Epic <- [rdy-0003]"

  Scenario: Ready hides a blocked parent without ready children
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And a ticket exists with ID "rdy-0002" and title "Child" with parent "rdy-0001"
    And a ticket exists with ID "rdy-0003" and title "Blocker"
    And ticket "rdy-0001" depends on "rdy-0003"
    And ticket "rdy-0002" depends on "rdy-0003"
    When I run "ticket ready"
    Then the output line 1 should contain "rdy-0003"
    And the output line count should be 1

  Scenario: Ready sorts a context line by its own priority
    Given a ticket exists with ID "rdy-0001" and title "Single" with priority 1
    And a ticket exists with ID "rdy-0002" and title "Blocked epic" with priority 0
    And a ticket exists with ID "rdy-0003" and title "Child" with parent "rdy-0002"
    And a ticket exists with ID "rdy-0004" and title "Blocker" with priority 3
    And ticket "rdy-0002" depends on "rdy-0004"
    When I run "ticket ready"
    Then the output line 1 should contain "rdy-0002"
    And the output line 2 should contain "rdy-0003"
    And the output line 3 should contain "rdy-0001"
    And the output line 4 should contain "rdy-0004"

  Scenario: Ready shows a closed parent as context
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And ticket "rdy-0001" has status "closed"
    And a ticket exists with ID "rdy-0002" and title "Child" with parent "rdy-0001"
    When I run "ticket ready"
    Then the output line 1 should be "rdy-0001 [P2][closed][task] - Epic"
    And the output line 2 should be "  rdy-0002 [P2][open][task] - Child"

  Scenario: Ready keeps a closed ancestor in the middle of a chain
    Given a ticket exists with ID "rdy-0001" and title "Top"
    And a ticket exists with ID "rdy-0002" and title "Mid" with parent "rdy-0001"
    And ticket "rdy-0002" has status "closed"
    And a ticket exists with ID "rdy-0003" and title "Leaf" with parent "rdy-0002"
    When I run "ticket ready"
    Then the output line 1 should be "rdy-0001 [P2][open][task] - Top"
    And the output line 2 should be "  rdy-0002 [P2][closed][task] - Mid"
    And the output line 3 should be "    rdy-0003 [P2][open][task] - Leaf"

  Scenario: Ready shows a parent that the filter excluded, without a mark
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And ticket "rdy-0001" has field "assignee" set to "bob"
    And a ticket exists with ID "rdy-0002" and title "Child" with parent "rdy-0001"
    And ticket "rdy-0002" has field "assignee" set to "alice"
    When I run "ticket ready -a alice"
    Then the output line 1 should be "rdy-0001 [P2][open][task] - Epic"
    And the output line 2 should be "  rdy-0002 [P2][open][task] - Child"

  Scenario: Ready shows a parent that the tag filter excluded
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And a ticket exists with ID "rdy-0002" and title "Child" with parent "rdy-0001"
    And ticket "rdy-0002" has field "tags" set to "[ui]"
    When I run "ticket ready -T ui"
    Then the output line 1 should contain "rdy-0001"
    And the output line 2 should be "  rdy-0002 [P2][open][task] - Child"

  Scenario: Ready hides a child that fails the filter
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And ticket "rdy-0001" has field "assignee" set to "bob"
    And a ticket exists with ID "rdy-0002" and title "Child" with parent "rdy-0001"
    And ticket "rdy-0002" has field "assignee" set to "alice"
    When I run "ticket ready -a bob"
    Then the output line 1 should contain "rdy-0001"
    And the output line count should be 1

  Scenario: Ready prints a ticket with a missing parent on the top level
    Given a ticket exists with ID "rdy-0002" and title "Orphan" with parent "rdy-9999"
    When I run "ticket ready"
    Then the output line 1 should be "rdy-0002 [P2][open][task] - Orphan"
    And the output line count should be 1

  Scenario: Ready prints the tickets of a parent cycle on the top level
    Given a ticket exists with ID "rdy-0001" and title "A" with parent "rdy-0002"
    And a ticket exists with ID "rdy-0002" and title "B" with parent "rdy-0001"
    And a ticket exists with ID "rdy-0003" and title "C" with parent "rdy-0001"
    When I run "ticket ready"
    Then the output line 1 should be "rdy-0001 [P2][open][task] - A"
    And the output line 2 should be "  rdy-0003 [P2][open][task] - C"
    And the output line 3 should be "rdy-0002 [P2][open][task] - B"
    And the output line count should be 3

  Scenario: Ready prints a ticket that is its own parent once
    Given a ticket exists with ID "rdy-0001" and title "Self" with parent "rdy-0001"
    When I run "ticket ready"
    Then the output line 1 should be "rdy-0001 [P2][open][task] - Self"
    And the output line count should be 1
```

- [ ] **Step 2: Run the scenarios and confirm that they fail**

Run: `uv run --with behave behave features/ticket_listing.feature`
Expected: the new scenarios fail. The cycle scenarios may print nothing or hang: stop a hang with Ctrl-C and continue.

- [ ] **Step 3: Extend the `END` block of `cmd_ready`**

- **Ancestors.** For each `id` with `is_ready[id]`, walk `p = parents[id]`, `p = parents[p]`, ... and set `shown[p] = 1`. Stop when `p` is `""`, when `p` is not a known ticket (`!(p in statuses)`), or after as many steps as there are tickets. Count the tickets in `store()`.
- **Cycle rule.** A ticket is on a parent cycle when the same capped walk from `id` reaches `id` again. Set `up[id] = ""` for such a ticket. Otherwise keep the Task 1 rule. A ticket whose parent is on a cycle still prints under that parent.
- **Blocker suffix.** In `print_node`, when the status is `open` or `in_progress` and the ticket has open blockers, append ` <- [a, b]`. List the open blockers in the order of the `deps` field, joined with `, `, as `cmd_blocked` does. A ready ticket has no open blockers, so the suffix appears only on context lines. A closed ticket gets no suffix.
- Do not mark a context line in any other way.

- [ ] **Step 4: Run the whole suite**

Run: `make test`
Expected: all scenarios pass.

- [ ] **Step 5: Check the two real projects by eye**

Run:
```bash
(cd /home/namli/moravio/sama/sama && /home/namli/www/ticket/ticket super ready)
(cd /home/namli/www/ershow/symbiosei-app && /home/namli/www/ticket/ticket super ready)
```
Expected: each open epic stands on the top level, its ready children stand under it with an indent, and tickets without a parent sort among the epics by priority.

Then compare with the old flat list. Write the old script to a temporary file outside the repository (`git show master:ticket > <tmp>/ticket-old; chmod +x <tmp>/ticket-old`) and run its `super ready` in both projects. Expected: the sorted ID list of the old output equals the sorted ID list of the new output without the context lines (lines with `<- [` or `[closed]`).

- [ ] **Step 6: Update the help text and the README**

In `cmd_help` and in the usage block of `README.md`, replace the `ready` line with these two lines. Keep both files identical.

```
  ready [-a X] [-T X]      List open/in-progress tickets with deps resolved, as a tree:
                           children under their parent; parents that are not ready give context
```

- [ ] **Step 7: Add the changelog entry under `## [Unreleased]` / `### Changed`**

```markdown
- `ready` prints a tree: a ticket stands under its `parent` with a two-space indent, each level sorts by priority then ID, and a ticket without a parent sorts with the top-level parents. A parent that is not ready stays as a context line (`<- [blockers]` when blocked, `[closed]` when closed). The set of ready tickets does not change
```

- [ ] **Step 8: Add one line to `skills/managing-tk-tickets/SKILL.md`, directly after the command table**

```markdown
`tk ready` prints a tree: an indented line is a child of the nearest line above it with a smaller indent. A line with `<- [...]` or `[closed]` is context for its children - never pick it as work.
```

- [ ] **Step 9: Run the whole suite again**

Run: `make test`
Expected: all scenarios pass.

- [ ] **Step 10: Commit and close the ticket**

Load `managing-tk-tickets` first. This commit completes the ticket of Task 0: ask the user, then close it in this commit, as the skill describes.

```bash
git add ticket README.md CHANGELOG.md skills/managing-tk-tickets/SKILL.md features/ticket_listing.feature .tickets
git commit -m "feat: show parents that are not ready as context in tk ready, close <ticket-id>"
```
