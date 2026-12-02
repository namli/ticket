"""Step definitions for the ticket-jira plugin (tk jira): Jira is a fake curl on PATH."""

from pathlib import Path

from behave import given, then, use_step_matcher

from ticket_steps import create_plugin

use_step_matcher("re")

FAKE_CURL = r'''#!/usr/bin/env bash
dir="$(dirname "$0")"
url="${@: -1}"; method=GET; data=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        -X) method="$2"; shift 2 ;;
        --data-binary) data="$2"; shift 2 ;;
        -K) cat "$2" >/dev/null; shift 2 ;;
        *) shift ;;
    esac
done
echo "$method ${url#https://jira.test} $data" >> "$dir/jira-calls.log"
case "$method $url" in
    "GET "*/project/*) echo '{"issueTypes":[{"name":"Epic"},{"name":"Story"},{"name":"Task"},{"name":"Bug"}]}' ;;
    "GET "*/issueLinkType) echo '{"issueLinkTypes":[{"name":"Blocks"},{"name":"Relates"}]}' ;;
    "GET "*/priority) echo '[{"name":"Highest"},{"name":"High"},{"name":"Medium"},{"name":"Low"},{"name":"Lowest"}]' ;;
    "GET "*/search/jql*) cat "$dir/jira-issues.json" ;;
    "GET "*/transitions) echo '{"transitions":[{"id":"5","to":{"name":"In Preparation","statusCategory":{"key":"new"}}},{"id":"7","to":{"name":"To Do","statusCategory":{"key":"new"}}},{"id":"11","to":{"statusCategory":{"key":"indeterminate"}}},{"id":"31","to":{"statusCategory":{"key":"done"}}}]}' ;;
    "POST "*/issue) n=$(( $(cat "$dir/n" 2>/dev/null || echo 0) + 1 )); echo "$n" > "$dir/n"; echo "{\"key\":\"X-$n\"}" ;;
esac
printf '\n200'
'''


@given(r'the project is connected to Jira')
def step_jira_connected(context):
    """Write jira.conf and a credentials file; commands pass TK_JIRA_CREDENTIALS=creds."""
    (Path(context.test_dir) / '.tickets' / 'jira.conf').write_text('site=https://jira.test\nproject=X\n')
    (Path(context.test_dir) / 'creds').write_text('https://jira.test me@example.com secret\n')


@given(r'a fake Jira with these issues')
def step_fake_jira(context):
    """The step text is the JSON array the issue search returns."""
    create_plugin(context, 'curl', FAKE_CURL)
    (Path(context.plugin_dir) / 'jira-issues.json').write_text('{"issues": %s}' % (context.text or '[]'))


@then(r'Jira should have received "(?P<call>.+)"')
def step_jira_received(context, call):
    log = (Path(context.plugin_dir) / 'jira-calls.log').read_text()
    assert call in log, f'{call!r} not in:\n{log}'


@then(r'Jira should not have received "(?P<call>.+)"')
def step_jira_not_received(context, call):
    log = (Path(context.plugin_dir) / 'jira-calls.log').read_text()
    assert call not in log, f'{call!r} unexpectedly in:\n{log}'
