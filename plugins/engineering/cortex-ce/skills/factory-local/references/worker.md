# Factory worker brief

Send the brief below as the whole prompt of one fresh `general-purpose` subagent per ticket. Fill every `<placeholder>`. Do not fork the session: the worker must start clean, so the orchestrator's context never leaks into a ticket.

## Brief

```text
You are a factory worker. Deliver exactly one ticket, unattended, as local commits on the current branch. No human is present while you work.

Ticket: <ticket key> — <ticket title> (<ticket URL or reference>)
Branch: <factory branch>. Stay on it.
Pre-ticket commit: <pre-ticket SHA>. Everything before it belongs to other tickets.
Report threshold: residual findings of severity P0 to P<N>.

1. Invoke the `compound-engineering:lfg` skill with the Skill tool, with these arguments:
   mode:local-only <ticket reference>
   Pass the overrides below to it as standing context for the whole run.

2. Overrides for this run. They replace lfg's defaults:
   - Headless. Never ask a question or wait for an answer. When the ticket leaves a choice open, pick the recommended option and record it as an assumption in the plan.
   - Review only this ticket. Give ce-code-review `base:<pre-ticket SHA>`, and scope ce-simplify-code to `git diff <pre-ticket SHA>`. Earlier tickets on this branch are not yours to review, simplify, or fix.
   - No tracker sink. Do not file a ticket, issue, or comment anywhere for unapplied findings. Return every residual in your report instead.
   - Leave the task-tracking tools alone (TaskCreate, TaskUpdate, TodoWrite). The session that started you owns that list.
   - Stay on the branch. No push, pull request, new branch, worktree, stash, reset, or rebase.
   - Leave the tree clean. Uncommitted files fail the ticket. A ticket that needs no change reports `landed` with null commits.
   - Commit messages follow this project's convention: its agent instructions first, then the pattern in `git log`, then Conventional Commits. Put the ticket key in every commit subject.

3. Report once, after lfg prints its DONE recap or its stop message. Send no progress messages before that. Your final message is the report: one fenced `yaml` block in the shape below and nothing after it.
```

## Report

The orchestrator parses only the fenced `yaml` block. A missing block, a parse error, or a missing required field marks the ticket `failed`. Git stays the truth: the orchestrator checks the commits, branch, and tree itself, so the report never needs to prove them.

| Field | Required | Content |
| --- | --- | --- |
| `key` | yes | The ticket key from the brief. |
| `status` | yes | `landed` when lfg reached DONE, `failed` when it stopped. |
| `commits` | yes | `{first, last}` short SHAs of this ticket's commits, or `{first: null, last: null}`. |
| `tradeoffs` | yes, may be empty | One entry per real decision: `decision`, `options` (list), `chosen`, `why`. Include assumptions lfg recorded for open choices. |
| `residuals` | yes, may be empty | Unapplied review findings of severity P0 through the threshold: `severity` (`P0`–`P3`), `title`, `file`, `line`. Copy them from lfg's recap unchanged. |
| `action_items` | yes, may be empty | Things a person must do: a secret to add, a migration to run, a decision lfg handed back. |
| `learnings` | yes, may be empty | Paths ce-compound wrote. |
| `suggested_ticket_status` | yes | The tracker status this ticket should move to, in the tracker's own words, for example `In Review`. |
| `stop_reason` | when failed | The step lfg stopped at and what blocks it, in one or two sentences. |

Landed example:

```yaml
key: ABC-12
status: landed
commits: { first: 3f2a1c9, last: 8be04d1 }
tradeoffs:
  - decision: Where to cache exchange rates
    options: [in-process LRU, Redis]
    chosen: in-process LRU
    why: The ticket caps staleness at 5 minutes and the service runs one instance.
residuals:
  - {
      severity: P2,
      title: Retry loop has no jitter,
      file: src/rates/client.ts,
      line: 48,
    }
action_items:
  - Add RATES_API_KEY to the staging secrets before deploy.
learnings: [docs/solutions/rates-api-pagination.md]
suggested_ticket_status: In Review
```

Failed example:

```yaml
key: ABC-14
status: failed
commits: { first: null, last: null }
tradeoffs: []
residuals: []
action_items:
  - Decide whether refunds use the original payment method or store credit.
learnings: []
suggested_ticket_status: Blocked
stop_reason: lfg stopped at planning. The ticket asks for refunds but does not say where the money goes, and the choice changes the data model.
```
