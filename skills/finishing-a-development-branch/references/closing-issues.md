# Closing the Issues a Plan Solves

When its caller names a plan, finishing reads this file. Option 1 closes the
issues, and Option 2 writes them into the PR body. Option 3 and a discard
close nothing: the work did not land.

## Find the issues

Read the plan's `**Spec:**` line, then the spec's `**Issues:**` line. No
plan, no spec or no line: do nothing.

If the spec has a `## Phases` section, it is an umbrella: read only the
`**Issues:**` line of the entry `### <plan id>: …` (the plan id is the
phase id), never the umbrella's top line. Else the first merge of the
effort closes every issue of the effort.

Never touch an issue written `owner/repo#n`: it belongs to another repo.
The other issues are numbered in the repo that
`gh repo view --json nameWithOwner` names. Put that name in your report
before you close anything.

## Option 1: close them

Close issues only after the push succeeds. With no push, the work did not
land: report any issues as still open.

For each issue, compare its ask with what the merged work did:

- **Fully solved:** `gh issue close <n> --comment "<what landed, with
  commits>"`. Your human partner chose that the agent closes these on its
  own: close it without asking.
- **Partly solved:** `gh issue comment <n> --body "<done; left>"`. The issue
  stays open.

Report each issue and what happened to it. If `gh` is missing or not signed
in, report the issues that you did not close. The merge stands.

## Option 2: write them into the PR body

The PR body holds `Closes #<n>` for each issue the PR fully solves, so that
GitHub closes it at the merge. Name a partly solved issue in the body
without `Closes`. Leave an `owner/repo#n` issue out. Close nothing now.
