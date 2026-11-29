# Final Review and Finish

Part of superpowers-extended-cc:subagent-driven-development. Every task in the plan is
complete.

The final whole-branch review gets a package too: run
`bash scripts/review-package PLAN_FILE MERGE_BASE HEAD` by its absolute path,
from the working tree you're executing in (MERGE_BASE = the commit the
branch started from, e.g. `git merge-base main HEAD`) and include the
printed path in the final review dispatch, so the final reviewer reads
one file instead of re-deriving the branch diff with git commands. Dispatch
on the most capable available model (see SKILL.md's Model Selection), using
superpowers-extended-cc:requesting-code-review's
[code-reviewer.md](../../requesting-code-review/code-reviewer.md). Point it at
the ledger's deferred-minor and parked lines so it can triage which must be
fixed before merge.

If the final whole-branch review returns findings, dispatch ONE fix subagent
with the complete findings list, not one fixer per finding. Its commit
subjects carry the plan id (`fix(<plan id>): …`).
Per-finding fixers each rebuild context and re-run suites; a real
session's final-review fix wave cost more than all its tasks combined.
Then run exactly one scoped re-review of the fix wave
(`bash scripts/review-package PLAN_FILE FIX_BASE HEAD` by its absolute path,
from the working tree you're executing in, over the fix range,
[re-review-prompt.md](../re-review-prompt.md)).
Adjudicate any residual findings as in the fix loop's breaker
(references/fix-loop.md): park with rulings, or rule on the load-bearing
ones and ledger what you decided. Only the four things that stop a running
plan (top of SKILL.md) stop you here. There is no second fix wave —
residual findings go to the deferred-findings round. Before you finish,
run it as references/deferred-findings.md says.

### Finish

Before you delete anything, collect every ledger line containing `Ruling:` —
preflight rulings, parked findings, breaker adjudications, all of them — into
your final message under "Rulings I made", in the order you made them, each
with what it costs if wrong. Start each one with the id that its ledger
line names (`Task K3.4: …`, `K3: …`). The list is exhaustive: if the ledger holds a
ruling, the list holds it. That list is the only place the decisions you
took on your human partner's behalf reach them — they read it and rework
whatever you got wrong. A ruling that dies with the workspace was a decision
made in secret.

Put the findings the deferred-findings round left open into your final
message under "Unfinished", after "Rulings I made", each starting with the
id it concerns. A line of "Unfinished" is
work that someone must still do, or a question only your human partner can answer.
The list is exhaustive for those, and it includes the re-review's new
breakage. A finding that stands is a ruling, not an Unfinished line.

Before you delete the workspace, commit `<plan-path>.tasks.json` if it changed
(`chore(<plan id>): task status`). Do this even with at-end commits. When
you close the final commit's own task, the file changes after that commit,
and a modified file blocks `git worktree remove`.
Then, when the deferred-findings round is done and its fixes are merged,
delete this plan's workspace (`rm -rf <workspace>`) — the git history is
the record now. Sibling directories belong to other plans; leave them
alone.

Use superpowers-extended-cc:finishing-a-development-branch, and name the plan
(its path) when you invoke it, so that finishing can close the issues the
plan's spec records.
