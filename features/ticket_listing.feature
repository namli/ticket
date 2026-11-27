Feature: Ticket Listing
  As a user
  I want to list tickets in various ways
  So that I can see what work needs to be done

  Background:
    Given a clean tickets directory

  Scenario: List all tickets
    Given a ticket exists with ID "list-0001" and title "First ticket"
    And a ticket exists with ID "list-0002" and title "Second ticket"
    When I run "ticket ls"
    Then the command should succeed
    And the output should contain "list-0001"
    And the output should contain "list-0002"

  Scenario: List command alias works
    Given a ticket exists with ID "list-0001" and title "First ticket"
    When I run "ticket list"
    Then the command should succeed
    And the output should contain "list-0001"

  Scenario: List shows ticket format correctly
    Given a ticket exists with ID "list-0001" and title "My ticket"
    When I run "ticket ls"
    Then the command should succeed
    And the output should match pattern "list-0001\s+\[open\]\s+-\s+My ticket"

  Scenario: List with status filter
    Given a ticket exists with ID "list-0001" and title "Open ticket"
    And a ticket exists with ID "list-0002" and title "Closed ticket"
    And ticket "list-0002" has status "closed"
    When I run "ticket ls --status=open"
    Then the command should succeed
    And the output should contain "list-0001"
    And the output should not contain "list-0002"

  Scenario: List shows dependencies
    Given a ticket exists with ID "list-0001" and title "Main ticket"
    And a ticket exists with ID "list-0002" and title "Dep ticket"
    And ticket "list-0001" depends on "list-0002"
    When I run "ticket ls"
    Then the command should succeed
    And the output should contain "<- [list-0002]"

  Scenario: List with no tickets returns nothing
    When I run "ticket ls"
    Then the output should be empty

  Scenario: Ready shows tickets with no deps and with closed deps
    Given a ticket exists with ID "ready-001" and title "Ready ticket"
    And a ticket exists with ID "ready-002" and title "Unblocked ticket"
    And a ticket exists with ID "ready-003" and title "Dependency"
    And ticket "ready-002" depends on "ready-003"
    And ticket "ready-003" has status "closed"
    When I run "ticket ready"
    Then the command should succeed
    And the output should contain "ready-001"
    And the output should contain "ready-002"

  Scenario: Ready excludes tickets with unclosed deps
    Given a ticket exists with ID "ready-001" and title "Blocked ticket"
    And a ticket exists with ID "ready-002" and title "Open dependency"
    And ticket "ready-001" depends on "ready-002"
    When I run "ticket ready"
    Then the command should succeed
    And the output should not contain "ready-001"
    And the output should contain "ready-002"

  Scenario: Ready shows tickets when deps are closed
    Given a ticket exists with ID "ready-001" and title "Main ticket"
    And a ticket exists with ID "ready-002" and title "Closed dependency"
    And ticket "ready-001" depends on "ready-002"
    And ticket "ready-002" has status "closed"
    When I run "ticket ready"
    Then the command should succeed
    And the output should contain "ready-001"

  Scenario: Ready excludes closed tickets
    Given a ticket exists with ID "ready-001" and title "Closed ticket"
    And ticket "ready-001" has status "closed"
    When I run "ticket ready"
    Then the command should succeed
    And the output should not contain "ready-001"

  Scenario: Ready shows priority in output
    Given a ticket exists with ID "ready-001" and title "Priority ticket"
    When I run "ticket ready"
    Then the command should succeed
    And the output should match pattern "ready-001\s+\[P2\]\[open\]\[task\]\s+-\s+Priority ticket"

  Scenario: Ready shows ticket type in output
    When I run "ticket create 'Bug ticket' -t bug"
    And I run "ticket ready"
    Then the command should succeed
    And the output should match pattern "\[P2\]\[open\]\[bug\]\s+-\s+Bug ticket"

  Scenario: Ready sorts by priority then ID
    Given a ticket exists with ID "ready-003" and title "Low priority" with priority 3
    And a ticket exists with ID "ready-001" and title "High priority" with priority 1
    And a ticket exists with ID "ready-002" and title "Also high priority" with priority 1
    When I run "ticket ready"
    Then the command should succeed
    And the output line 1 should contain "ready-001"
    And the output line 2 should contain "ready-002"
    And the output line 3 should contain "ready-003"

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

  Scenario: Ready prints a ticket with a missing parent on the top level
    Given a ticket exists with ID "rdy-0002" and title "Orphan" with parent "rdy-9999"
    When I run "ticket ready"
    Then the output line 1 should be "rdy-0002 [P2][open][task] - Orphan"
    And the output line count should be 1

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

  Scenario: Ready shows an in-progress blocked parent as context
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And ticket "rdy-0001" has status "in_progress"
    And a ticket exists with ID "rdy-0002" and title "Child" with parent "rdy-0001"
    And a ticket exists with ID "rdy-0003" and title "Blocker"
    And ticket "rdy-0001" depends on "rdy-0003"
    When I run "ticket ready"
    Then the output line 1 should be "rdy-0001 [P2][in_progress][task] - Epic <- [rdy-0003]"
    And the output line 2 should be "  rdy-0002 [P2][open][task] - Child"
    And the output line count should be 3

  Scenario: Ready lists a dangling blocker on a context line
    Given a ticket exists with ID "rdy-0001" and title "Epic"
    And a ticket exists with ID "rdy-0002" and title "Child" with parent "rdy-0001"
    And ticket "rdy-0001" depends on "rdy-9999"
    When I run "ticket ready"
    Then the output line 1 should be "rdy-0001 [P2][open][task] - Epic <- [rdy-9999]"
    And the output line 2 should be "  rdy-0002 [P2][open][task] - Child"
    And the output line count should be 2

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

  Scenario: Blocked shows tickets with unclosed deps
    Given a ticket exists with ID "block-001" and title "Blocked ticket"
    And a ticket exists with ID "block-002" and title "Blocker ticket"
    And ticket "block-001" depends on "block-002"
    When I run "ticket blocked"
    Then the command should succeed
    And the output should contain "block-001"
    And the output should contain "<- [block-002]"

  Scenario: Blocked excludes tickets with all deps closed
    Given a ticket exists with ID "block-001" and title "Unblocked ticket"
    And a ticket exists with ID "block-002" and title "Closed blocker"
    And ticket "block-001" depends on "block-002"
    And ticket "block-002" has status "closed"
    When I run "ticket blocked"
    Then the command should succeed
    And the output should not contain "block-001"

  Scenario: Blocked excludes closed tickets
    Given a ticket exists with ID "block-001" and title "Closed blocked"
    And a ticket exists with ID "block-002" and title "Blocker"
    And ticket "block-001" depends on "block-002"
    And ticket "block-001" has status "closed"
    When I run "ticket blocked"
    Then the command should succeed
    And the output should not contain "block-001"

  Scenario: Blocked shows only unclosed blockers
    Given a ticket exists with ID "block-001" and title "Blocked ticket"
    And a ticket exists with ID "block-002" and title "Open blocker"
    And a ticket exists with ID "block-003" and title "Closed blocker"
    And ticket "block-001" depends on "block-002"
    And ticket "block-001" depends on "block-003"
    And ticket "block-003" has status "closed"
    When I run "ticket blocked"
    Then the command should succeed
    And the output should contain "<- [block-002]"
    And the output should not contain "block-003"

  Scenario: Closed shows recently closed tickets
    Given a ticket exists with ID "done-0001" and title "Done ticket"
    And ticket "done-0001" has status "closed"
    When I run "ticket closed"
    Then the command should succeed
    And the output should contain "done-0001"
    And the output should contain "[closed]"
    And the output should contain "Done ticket"

  Scenario: Closed respects limit
    Given a ticket exists with ID "done-0001" and title "First done"
    And a ticket exists with ID "done-0002" and title "Second done"
    And ticket "done-0001" has status "closed"
    And ticket "done-0002" has status "closed"
    When I run "ticket closed --limit=1"
    Then the command should succeed
    And the output line count should be 1

  Scenario: Closed excludes open tickets
    Given a ticket exists with ID "done-0001" and title "Open ticket"
    When I run "ticket closed"
    Then the command should succeed
    And the output should not contain "done-0001"
