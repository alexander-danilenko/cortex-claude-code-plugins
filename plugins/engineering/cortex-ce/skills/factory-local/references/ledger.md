# Run ledger

The ledger is the run's only lasting record. In `mode:local-only` lfg has no PR body to hold its leftovers, so the tradeoffs, residuals, and action items live here or nowhere.

## Write points

1. **Branch created.** Write the header, then one table row per ticket with status `queued` (or `skipped` with the reason, for tickets dropped at intake).
2. **Before each worker.** Set the row to `running` and fill in the pre-ticket SHA. If the session dies mid-ticket, this row names the commit to reset to.
3. **After verification.** Set the final status and commit range, then append the ticket's section.
4. **Close-out.** Fill in `Finished`, the counts line, and the cleanup line.

Rewrite the whole file at each point. The ledger stays untracked; never stage or commit it.

## Template

Replace every `<placeholder>`. The example rows show one ticket of each status. A commit range is `<pre-ticket SHA>..<last commit>`, git's own range syntax, so `git log` and `git cherry-pick` take it as written.

```markdown
# Factory run <run name>

- Branch: `factory/<run name>`, from `<base ref>` at `<base SHA>`
- Started: <YYYY-MM-DD HH:MM>, finished: <YYYY-MM-DD HH:MM or "running">
- Flags: <`--quiet`, `-p3`, or "none">
- Request: <the ticket refs or query, verbatim>
- Result: <n> landed, <n> landed with decisions, <n> failed, <n> skipped

| # | Ticket | Title | Status | Pre-ticket | Commits |
| --- | --- | --- | --- | --- | --- |
| 1 | ABC-12 | Cache exchange rates | landed | `1a2b3c4` | `1a2b3c4..8be04d1` |
| 2 | ABC-13 | Show rates in the footer | landed-needs-decision | `8be04d1` | `8be04d1..c41d7e2` |
| 3 | ABC-14 | Refund flow | failed | `c41d7e2` | none |
| 4 | ABC-15 | Refund email | skipped | none | none |

## ABC-12: Cache exchange rates

Status: landed. Commits `1a2b3c4..8be04d1`.

- Tradeoff: where to cache exchange rates. Options: in-process LRU, Redis. Chose in-process LRU, because the ticket caps staleness at 5 minutes and the service runs one instance.
- Learnings: `docs/solutions/rates-api-pagination.md`.
- Suggested ticket status: In Review.

## ABC-13: Show rates in the footer

Status: landed-needs-decision. Commits `8be04d1..c41d7e2`.

- Residual P2: retry loop has no jitter (`src/rates/client.ts:48`).
- Action item: add `RATES_API_KEY` to the staging secrets before deploy.
- Suggested ticket status: In Review.

## ABC-14: Refund flow

Status: failed. lfg stopped at planning: the ticket does not say where refunded money goes.

- Action item: decide whether refunds use the original payment method or store credit.
- Saved commits: `refs/factory/<run name>/ABC-14`. Restore with `git cherry-pick c41d7e2..refs/factory/<run name>/ABC-14`, where `c41d7e2` is the pre-ticket SHA.
- Saved uncommitted work: stash `factory <run name>: ABC-14 (uncommitted)`. Restore with `git stash apply "$(git stash list --format=%gd --grep='factory <run name>: ABC-14 (uncommitted)' --fixed-strings)"`.
- Suggested ticket status: Blocked.

## ABC-15: Refund email

Status: skipped. Blocked by ABC-14, which failed.

## Cleanup

- The ledger path was added to `<exclude file>` for this run. Remove that line to let git see the ledger again.
```

Leave out an empty line or section rather than writing "none" under it, except in the table, where every cell is filled.
