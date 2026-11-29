---
name: finishing-a-development-branch
description: Use when implementation is complete, all tests pass, and you need to decide how to integrate the work
---

# Finishing a Development Branch

## Overview

**Core principle:** Verify tests → Detect environment → Present options → Execute choice → Clean up.

**Announce at start:** "I'm using the finishing-a-development-branch skill to complete this work."

## Step 1: Verify Tests

Run the project's full test suite (`npm test` / `cargo test` / `pytest` / `go test ./...`).

**If tests fail**, report the failures and stop — the menu comes after a green suite:

```
Tests failing (<N> failures). Must fix before completing:

[Show failures]
```

**If tests pass:** continue to Step 2.

## Step 2: Detect Environment

Run each command below as its own plain Bash call. Note the path that each
one prints: `GIT_DIR`, `GIT_COMMON` and `WORKTREE_PATH`, in that order.

```bash
git rev-parse --path-format=absolute --git-dir
git rev-parse --path-format=absolute --git-common-dir
git rev-parse --show-toplevel
```

Use separate plain calls: an isolated worktree (Claude Code, after
`EnterWorktree`) refuses a compound command that runs git. Capture
`WORKTREE_PATH` now, while you are still inside the workspace. Step 5
changes directory before cleanup (Step 6) needs it.

This determines which menu to show and how cleanup works:

| State | Menu | Cleanup |
|-------|------|---------|
| `GIT_DIR == GIT_COMMON` (normal repo) | Standard 3 options | No worktree to clean up |
| `GIT_DIR != GIT_COMMON`, named branch | Standard 3 options | Provenance-based (see Step 6) |
| `GIT_DIR != GIT_COMMON`, detached HEAD | Reduced 2 options (no merge) | Externally managed — leave in place |

## Step 3: Determine Base Branch

The base branch is whatever this work forked from — usually named in the
plan, the conversation, or the branch's upstream. If it is not already
known, ask: "This branch split from <your best guess> - is that correct?"
Confirm before merging: merging into the wrong base is expensive to undo.

## Step 4: Present Options

**Normal repo and named-branch worktree — present exactly these 3 options:**

```
Implementation complete. What would you like to do?

1. Merge back to <base-branch> locally
2. Push and create a Pull Request
3. Keep the branch as-is (I'll handle it later)

Which option?
```

**Detached HEAD — present exactly these 2 options:**

```
Implementation complete. You're on a detached HEAD (externally managed workspace).

1. Push as new branch and create a Pull Request
2. Keep as-is (I'll handle it later)

Which option?
```

Present the menu exactly as written — concise, with every option coming
from the list above. Discarding the work happens only in response to your
human partner explicitly asking for it (see "If your human partner asks to
discard the work" below). Wait for their answer; the integration decision
is theirs.

## Step 5: Execute Choice

### Option 1: Merge Locally

**If this session is in an isolated worktree** (Claude Code, after `EnterWorktree`), leave it first with `ExitWorktree`, action `keep`. The worktree refuses the `cd` and the merge below. The values from Step 2 still hold.

```bash
# Get main repo root for CWD safety
MAIN_ROOT=$(git -C "$(git rev-parse --git-common-dir)/.." rev-parse --show-toplevel)
cd "$MAIN_ROOT"

# Merge first — verify success before removing anything
git checkout <base-branch>
git pull
git merge <feature-branch>

# Verify tests on merged result
<test command>
```

If tests fail on the merged result: stop, leave the worktree and branch in
place, and investigate — nothing has been pushed, so the merge is local
and recoverable.

Once the merged result is green:

1. **Push `<base-branch>`** if your human partner's answer to the menu
   includes it (`git ops` does): `git push origin <base-branch>`. If the
   push fails, stop and report it: skip the next step, and the issues stay
   open.
2. **Close the issues the work solves,** once the push has succeeded. A
   merge that was not pushed has not landed, so with no push, skip this
   step and report that the issues stay open. See "Close the issues"
   below.
3. Clean up the worktree (Step 6), then delete the branch:

```bash
git branch -d <feature-branch>
```

#### Close the issues

Your caller names the plan (subagent-driven-development, executing-plans
and the chain's missed git ops all do). Read the plan's `**Spec:**` line,
then the spec's `**Issues:**` line. No plan, no spec or no line: do
nothing.

If the spec has a `## Phases` section, it is an umbrella: read only the
`**Issues:**` line of the entry `### <plan id>: …` (the plan id is the
phase id), never the umbrella's top line. Otherwise the umbrella would
close every issue of the effort at its first merge.

Never touch an issue written `owner/repo#n`: it belongs to another repo.
For each other issue, compare its ask with what the merged work did:

- **Fully solved:** `gh issue close <n> --comment "<what landed, with
  commits>"`. Your human partner chose that the agent closes these on its
  own: close it without asking.
- **Partly solved:** `gh issue comment <n> --body "<done; left>"`. The issue
  stays open.

Report each issue and what happened to it. If `gh` is missing or not signed
in, report the issues that you did not close. The merge stands.

### Option 2: Push and Create PR

```bash
git push -u origin <feature-branch>
# From a detached HEAD, name the new branch on the remote:
# git push origin HEAD:refs/heads/<new-branch>
```

Then create the pull/merge request against <base-branch> with the forge's
tooling — its CLI if one is available, or the creation URL most forges
print when you push — following the repo's PR template and conventions if
present, and report the URL to your human partner.

Find the issues as in "Close the issues" above. The PR body holds
`Closes #<n>` for each issue the PR fully solves, so that GitHub closes it
at the merge. Name a partly solved issue in the body without `Closes`.
Leave an `owner/repo#n` issue out. Close nothing now.

Keep the worktree — your human partner iterates on PR feedback there.

### Option 3: Keep As-Is

Report: "Keeping branch <name>. Worktree preserved at <path>." Close nothing:
the work has not landed. The discard path closes nothing either.

### If your human partner asks to discard the work

This path exists only as a response to an explicit request to throw the
work away. Confirm first:

```
This will permanently delete:
- Branch <name>
- All commits: <commit-list>
- Worktree at <path>

Type 'discard' to confirm.
```

Wait for that exact confirmation. When it arrives:

**If this session is in an isolated worktree that it created** (Claude Code,
after `EnterWorktree` with a name), use `ExitWorktree`, action `remove`, with
`discard_changes: true`. It removes the worktree and its branch in 1 step.
The typed confirmation above is the confirmation that the tool asks for.
Then you are done: skip Step 6.

**If `ExitWorktree` refuses because this session is not the owner,** leave
with `ExitWorktree`, action `keep`. This happens when the session entered an
existing worktree with `EnterWorktree` and its `path`, as a resumed build
does. Then continue below.

**Otherwise,** change to the main repo root:

```bash
MAIN_ROOT=$(git -C "$(git rev-parse --git-common-dir)/.." rev-parse --show-toplevel)
cd "$MAIN_ROOT"
```

Then clean up the worktree (Step 6) and force-delete the branch:

```bash
git branch -D <feature-branch>
```

## Step 6: Cleanup Workspace

**Runs for Option 1 and confirmed discards.** Options 2 and 3 always
preserve the worktree. Both callers have already changed directory to the
main repo root — worktree removal must run from outside the worktree —
and use the `GIT_DIR`/`GIT_COMMON`/`WORKTREE_PATH` values captured in
Step 2, from before that directory change.

**If `GIT_DIR == GIT_COMMON`:** Normal repo, no worktree to clean up. Done.

**If `WORKTREE_PATH` is under `.worktrees/` or `worktrees/`, or it is under
`.claude/worktrees/` and this session entered it with the harness's
worktree tool and left it in Step 5:** Superpowers created this worktree,
or this session did through the harness and the harness's exit tool can no
longer remove it. We own cleanup. In the commands below, write
`<WORKTREE_PATH>` literally, as the path that Step 2 noted:

```bash
git worktree remove <WORKTREE_PATH>
git worktree prune  # Self-healing: clean up any stale registrations
```

**If removal is refused** (`contains modified or untracked files`): the
worktree holds files that exist nowhere else — uncommitted plans, notes,
or scratch work. Never `--force` on your own initiative. Show your human
partner what is at stake and ask:

```bash
git -C <WORKTREE_PATH> status --porcelain -uall
```

```
Worktree removal refused — these files were never committed:

<file list>

1. Commit them to <branch> before cleanup
2. Move them into <main repo root>
3. Delete them (unrecoverable)

Which?
```

Carry out the choice, then remove the worktree.

**If removal is refused because the worktree is locked** (`cannot remove a
locked working tree`): a session that ended without leaving the worktree
(for example, one cut off mid-build) left its lock. Nothing clears the lock
for you.

1. Read the lock's reason with `git worktree list --porcelain`. Claude Code
   writes `claude session <name> (pid <pid> start <start>)`.
2. Check that process with a plain `ps -p <pid>`.

- **It is not running:** the lock is stale. Release the lock and remove:

  ```bash
  git worktree unlock <WORKTREE_PATH>
  git worktree remove <WORKTREE_PATH>
  ```

- **It is running:** another session still has the worktree open (perhaps
  your human partner's, in another terminal). Stop and tell your human
  partner which session holds it. Never unlock it. Never force the removal.

**Otherwise:** The host environment owns this workspace — leave it in
place. If your platform provides a workspace-exit tool, use it.

## Quick Reference

| Option | Merge | Push | Keep Worktree | Cleanup Branch |
|--------|-------|------|---------------|----------------|
| 1. Merge locally | yes | if asked | - | yes |
| 2. Create PR | - | yes | yes | - |
| 3. Keep as-is | - | - | yes | - |
| Discard (explicit request only) | - | - | - | yes (force) |

Issues: Option 1 closes or comments on them after the push. Option 2 writes
`Closes #<n>` in the PR body. Options 3 and discard close nothing.

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "Tests passed earlier this session" | Run the suite on the tree you are about to integrate. A green run only proves the tree it ran on. |
| "They obviously want it merged" | Integration is your human partner's decision. Present the menu and wait. |
| "They seem done with this feature — I'll offer to discard it" | The menu is complete as written. Discard happens only when your human partner asks for it in so many words. |
| "'Yeah, get rid of it' counts as confirmation" | Only the typed word `discard` authorizes deletion. |
| "The PR is up, so the worktree is clutter now" | PR feedback gets fixed in that worktree. It stays until the work lands. |
| "This other worktree looks stale — I'll clean it too" | Clean up only worktrees under `.worktrees/` or `worktrees/`, or the `.claude/worktrees/` one this session entered and left. Everything else belongs to the host. |
| "It's locked — unlocking is just finishing the cleanup" | Only a dead session's lock is stale. Check its process with `ps -p` first. A live process means the worktree is in use. |
| "Removal refused — `--force` is just finishing the cleanup" | The refusal means files exist only in that worktree. `--force` destroys them permanently. Show your human partner and ask. |
| "The merged-result failure is probably flaky" | A failing merged result stops everything. Branch and worktree stay put while you investigate. |
| "The base branch is obviously main" | Confirm the fork point or ask. Merging into the wrong base is expensive to undo. |
| "The push was rejected — force-push will fix it" | A rejected push means the remote moved. Investigate; force-push only on your human partner's explicit request. |
