Feature: Ticket Jira sync
  As a developer who keeps tickets in the repository
  I want to push their state to a Jira project
  So that people who read Jira see the progress

  Background:
    Given a clean tickets directory
    And a ticket exists with ID "jr-epic" and title "Billing"
    And ticket "jr-epic" has field "type" set to "epic"
    And a ticket exists with ID "jr-0001" and title "Fix rounding" with parent "jr-epic"
    And ticket "jr-0001" has field "type" set to "bug"
    And ticket "jr-0001" has status "closed"
    And a ticket exists with ID "jr-0002" and title "Add invoices"
    And ticket "jr-0002" depends on "jr-0001"

  Scenario: A project without jira.conf is not synced
    When I run "TK_JIRA_CREDENTIALS=creds ticket jira sync --apply"
    Then the exit code should be 1
    And the error output should contain "not connected to Jira"

  Scenario: Missing credentials stop the run
    Given the project is connected to Jira
    When I run "TK_JIRA_CREDENTIALS=missing ticket jira sync"
    Then the exit code should be 1
    And the error output should contain "credentials file missing is missing"

  Scenario: Without --apply the plan is printed and nothing is written
    Given the project is connected to Jira
    And a fake Jira with these issues
      """
      []
      """
    When I run "TK_JIRA_CREDENTIALS=creds ticket jira sync"
    Then the exit code should be 0
    And the output should contain "create jr-0001 [Bug] Fix rounding"
    And the output should contain "create jr-epic [Epic] Billing"
    And the output should contain "status new (jr-0001): initial -> done"
    And the output should contain "status new (jr-0002): initial -> new"
    And the output should contain "link jr-0001 blocks jr-0002"
    And the output should contain "Nothing was changed"
    And Jira should not have received "POST"
    And Jira should not have received "PUT"

  Scenario: --apply creates the issues, then sets parent, status and links
    Given the project is connected to Jira
    And a fake Jira with these issues
      """
      []
      """
    When I run "TK_JIRA_CREDENTIALS=creds ticket jira sync --apply"
    Then the exit code should be 0
    And Jira should have received "PUT /rest/api/3/issue/X-1 {"fields":{"parent":{"key":"X-3"}}}"
    And Jira should have received "POST /rest/api/3/issue/X-1/transitions {"transition":{"id":"31"}}"
    And Jira should have received "POST /rest/api/3/issue/X-2/transitions {"transition":{"id":"7"}}"
    And Jira should have received "POST /rest/api/3/issueLink {"type":{"name":"Blocks"},"inwardIssue":{"key":"X-1"},"outwardIssue":{"key":"X-2"}}"

  Scenario: An issue is matched by its ticket label and only differences are sent
    Given the project is connected to Jira
    And a fake Jira with these issues
      """
      [{"key": "X-7", "fields": {"summary": "Old title", "issuetype": {"name": "Task"}, "priority": {"name": "Medium"},
        "labels": ["jr-0002"], "status": {"statusCategory": {"key": "new"}}, "parent": null, "issuelinks": []},
        "properties": {"tk": {"hash": "stale"}}}]
      """
    When I run "TK_JIRA_CREDENTIALS=creds ticket jira sync"
    Then the exit code should be 0
    And the output should contain "update X-7 (jr-0002): description, summary"
    And the output should not contain "create jr-0002"

  Scenario: The same ticket label on two issues is an error
    Given the project is connected to Jira
    And a fake Jira with these issues
      """
      [{"key": "X-7", "fields": {"labels": ["jr-0002"], "issuelinks": []}},
       {"key": "X-8", "fields": {"labels": ["jr-0002"], "issuelinks": []}}]
      """
    When I run "TK_JIRA_CREDENTIALS=creds ticket jira sync --apply"
    Then the exit code should be 1
    And the error output should contain "label jr-0002 is on X-7, X-8"
    And Jira should not have received "POST"
