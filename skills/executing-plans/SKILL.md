---
name: executing-plans
description: Use when executing an implementation plan as the implementer yourself in a separate session — your human partner chose "Parallel Session, inline" at the writing-plans handoff
---

## CRITICAL CONSTRAINTS

**You MUST NOT call `EnterPlanMode` or `ExitPlanMode` during this skill.** This skill operates in normal mode, executing a plan that already exists on disk. Plan mode is unnecessary and dangerous here — it restricts Write/Edit tools needed for implementation.

# Executing Plans

Execute the plan yourself, task by task, in this session: no implementer
subagent per task, no reviewer per task. One fresh-context review of the
whole branch at the end.

**Announce at start:** "I'm using the executing-plans skill to implement this plan."

**Why inline:** Subagent-driven development pays for a fresh implementer
and a fresh reviewer on every task, each re-reading the codebase from zero.
Inline execution pays for one context (yours) plus one reviewer at the end.
What it gives up is a fresh context per task and a second pair of eyes per
task. This skill keeps what those two things bought, by other means: the
brief is the spec, the ledger is your memory, TDD is the per-task gate, and
the final reviewer is the second pair of eyes.

**Core principle:** The plan already did the thinking. Execute it exactly,
prove each step with a test you watched fail and then pass, and leave a
record that survives your own forgetting.

**Narration:** between tool calls, narrate at most one short line — the
ledger and the tool results carry the record.

**Continuous execution:** Do not pause to check in with your human partner
between tasks. They chose a separate session to run the plan, not to answer
"should I continue?" after every task. Execute all tasks from the plan
without stopping.

**Rulings, not stalls.** Conflicts, ambiguities, plan defects — decide them.
The spec is the binding authority, the plan is its argument, and your
judgment settles what neither answers. When the plan author session is
alive (see Consulting the Plan Author), ask it first and ledger its answer
as the ruling. Record every decision in the ledger as
`<plan id>: Ruling: <what you decided> — <why> — <what it costs if wrong>`
(`Task <id>: Ruling: …` when it concerns one task), and keep
going. Deviating from the plan without a ledgered ruling is a decision made
in secret.

Four things stop you, and only these: an irreversible or destructive
operation; a security-sensitive action; a side effect outside this worktree
that norms say you ask about first (a merge, a push to a shared branch, a
publish); and a plan so broken that every path forward is a guess. For
those, stop and ask.

## When to Use

- You have a plan from superpowers-extended-cc:writing-plans and your human
  partner chose "Parallel Session, inline" at the handoff. That choice gave up
  superpowers-extended-cc:subagent-driven-development's per-task review
  loop — stay on this skill; do not switch to subagent-driven development.
- Tasks are mostly independent — the same precondition as
  superpowers-extended-cc:subagent-driven-development.

A fully specified plan makes inline execution transcription plus testing:
it runs well on a mid-tier session model, and the one place the most
capable model earns its cost is the final review, which this skill
dispatches separately.

Inline execution over a long plan still works — the ledger is what makes
it recoverable — but the last tasks get the least of you.

## Consulting the Plan Author

Once, at start: run ListAgents and check whether the plan-writing session is alive (the handoff prompt normally names it). If it is, note its name — on every ambiguity or design question during execution, ask IT via SendMessage before guessing and before interrupting your human partner, and ledger its answer as the ruling. If it is not listed, rule yourself as described in "Rulings, not stalls".

## The Process

```dot
digraph process {
    rankdir=TB;

    subgraph cluster_per_task {
        label="Per Task";
        "task-start: brief + BASE; read the brief; TaskUpdate in_progress" [shape=box];
        "Work the steps in order: TDD, run every verification, read every output" [shape=box];
        "Step output matches plan's Expected?" [shape=diamond];
        "Plan wrong? Ask author or rule, and ledger. Code wrong? systematic-debugging" [shape=box];
        "Commit as the plan's commit steps say" [shape=box];
        "Completion contract met?" [shape=diamond];
        "task-done: run tests, ledger the result; TaskUpdate completed + sync .tasks.json" [shape=box];
    }

    "Setup: tasks, worktree, workspace + ledger, read plan + spec, pre-flight scan" [shape=box];
    "More tasks remain?" [shape=diamond];
    "Final whole-branch review (fresh reviewer)" [shape=box];
    "Re-grade, then: Critical/Important → ONE fix pass, each fix RED→GREEN + green suite; Minor → ledger" [shape=box];
    "Deferred-findings round: read references/deferred-findings.md" [shape=box];
    "Deferred-findings round done: delete this plan's workspace" [shape=box];
    "Use superpowers-extended-cc:finishing-a-development-branch" [shape=box style=filled fillcolor=lightgreen];

    "Setup: tasks, worktree, workspace + ledger, read plan + spec, pre-flight scan" -> "task-start: brief + BASE; read the brief; TaskUpdate in_progress";
    "task-start: brief + BASE; read the brief; TaskUpdate in_progress" -> "Work the steps in order: TDD, run every verification, read every output";
    "Work the steps in order: TDD, run every verification, read every output" -> "Step output matches plan's Expected?";
    "Step output matches plan's Expected?" -> "Plan wrong? Ask author or rule, and ledger. Code wrong? systematic-debugging" [label="no"];
    "Plan wrong? Ask author or rule, and ledger. Code wrong? systematic-debugging" -> "Work the steps in order: TDD, run every verification, read every output";
    "Step output matches plan's Expected?" -> "Commit as the plan's commit steps say" [label="yes, last step"];
    "Commit as the plan's commit steps say" -> "Completion contract met?";
    "Completion contract met?" -> "Work the steps in order: TDD, run every verification, read every output" [label="no - finish the task"];
    "Completion contract met?" -> "task-done: run tests, ledger the result; TaskUpdate completed + sync .tasks.json" [label="yes"];
    "task-done: run tests, ledger the result; TaskUpdate completed + sync .tasks.json" -> "More tasks remain?";
    "More tasks remain?" -> "task-start: brief + BASE; read the brief; TaskUpdate in_progress" [label="yes"];
    "More tasks remain?" -> "Final whole-branch review (fresh reviewer)" [label="no"];
    "Final whole-branch review (fresh reviewer)" -> "Re-grade, then: Critical/Important → ONE fix pass, each fix RED→GREEN + green suite; Minor → ledger";
    "Re-grade, then: Critical/Important → ONE fix pass, each fix RED→GREEN + green suite; Minor → ledger" -> "Deferred-findings round: read references/deferred-findings.md";
    "Deferred-findings round: read references/deferred-findings.md" -> "Deferred-findings round done: delete this plan's workspace";
    "Deferred-findings round done: delete this plan's workspace" -> "Use superpowers-extended-cc:finishing-a-development-branch";
}
```

## Setup

### Step 0: Load Persisted Tasks

1. Call `TaskList` to check for existing native tasks
2. **CRITICAL - Locate tasks file:** Try `<plan-path>.tasks.json`, if not found glob for matching `.tasks.json`
3. If tasks file exists AND native tasks empty: recreate from JSON using TaskCreate:
   - Include full `description` from .tasks.json (not just subject)
   - Include `metadata` field if present (files, verifyCommand, acceptanceCriteria)
   - Restore `blockedBy` with TaskUpdate
4. If work tasks exist (those with a `json:metadata` block): check that they match the plan.
   To check, compare only work tasks: other skills' step tasks can sit in the same list.
   Resume from the first `pending`/`in_progress` task
5. If neither: bootstrap from the plan (Step 1b below)

Update `.tasks.json` after every task status change. Update the working tree's copy:
the one in the worktree you are executing in, never the main checkout's.
In an isolated worktree, the harness refuses Edit and Write to the main
checkout. A modified tasks file blocks `git worktree remove`, so the
executor commits it before it deletes the workspace (see Finish).

### Verify Workspace (Worktree Check)

Ensure the work happens in an isolated workspace. Before calling `using-git-worktrees`, check if a worktree already exists:

1. Run `git worktree list` to see all existing worktrees
2. If a worktree for the plan's branch already exists: **enter it. Do NOT create a new one.**
   In Claude Code, use `EnterWorktree` with its `path`, because the harness resets a `cd`.
   Elsewhere, change into it
3. If on main/master with no worktree: **REQUIRED SUB-SKILL:** Use `superpowers-extended-cc:using-git-worktrees` to create one

Never start implementation on a main/master branch without your human
partner's explicit consent.

**The worktree must hold the plan.** After you enter the worktree, check it:

1. Find the commit that added the plan. Run
   `git log --diff-filter=A --format=%H -1 -- <plan-path>` where the plan is committed.
2. From inside the worktree, run `git merge-base --is-ancestor <plan commit> HEAD`.
3. If it does not exit 0, stop and say so. The worktree has no copy of the
   plan or its tasks file to update.

In Claude Code, `EnterWorktree` starts from the current branch only if the
setting `worktree.baseRef` is `head`.

### Workspace and Ledger

Conversation memory does not survive compaction. An inline executor that
loses its place re-implements tasks whose commits already exist — the same
failure as a controller re-dispatching them, paid for in your own context.
Track progress in a ledger file, not only in native tasks. Native tasks are
a live view; the ledger is the record.

The workspace and ledger are shared with superpowers-extended-cc:subagent-driven-development
— same directory, same format — so a plan can change executors mid-flight
and the new one resumes from the same ledger.

- Each plan owns a workspace: at skill start, run
  `../subagent-driven-development/scripts/sdd-workspace PLAN_FILE` by its
  absolute path, from the working tree you're executing in — it
  prints the plan's git-ignored directory
  (under `<repo-root>/.superpowers/sdd/`), home to every
  artifact for THIS plan: ledger, briefs, review packages. Another plan's
  directory is never yours to read or write.
- Check for this plan's ledger at `<workspace>/progress.md`. If its first
  line names your plan file, tasks with a `Task <id>: complete` line are
  DONE. Do not redo them. Resume at the first task without one. If a
  `Task <id>: Ruling: split into …` line split a task, that task is DONE
  when every part the ruling names has its own completion line. Resume at
  the first part without one. Their
  commits exist in git even when your context no longer remembers making
  them: after compaction, trust the ledger and `git log` over your own
  recollection. A ledger whose first line names a different plan file is
  another plan's progress: leave it and start your own, fresh.
- Create the ledger with its identity as the first line:
  `# SDD ledger — plan: <plan file path>`.
- `git clean -fdx` will destroy the workspace (it's git-ignored scratch);
  if that happens, recover from `git log`.

### Read the Plan

Read the plan once and note its context and Global Constraints. If the plan
names a Spec, read that too: the spec is the authority the plan argues from,
and conflicts inside the plan resolve against it. A plan with no reachable
spec gets a ledger note saying so — rulings made without one are provisional.

**Ids.** In every form below, `<id>` is the task's id
as its plan heading writes it: `K3.4` in a plan with ids, `3` in one without.
`<plan id>` is the plan's id from its first line (`# K3: …`). If the plan has
no id, a line that starts with `<plan id>:` in a plan with an id starts bare. Name the id in
full in every task subject, ledger line, commit subject and final-message
line. Never use a short form. A branch that setup creates
for a plan with an id is named after the plan's id (`K3`). In Claude Code,
`EnterWorktree` makes it `worktree-K3`. If a task heading holds nested part headings
(`#### Task K3.4a`, …), the plan split the task. Run each part as its own
task, never the parent on its own.

Commit subjects carry the narrowest id. A task's commits carry its task id
(`feat(K3.4): …` in a repo that uses conventional commits, else `K3.4: …`).
The final review's fix pass and the deferred-findings round carry the plan
id (`fix(K3): …`).

### Step 1b: Bootstrap Tasks from Plan (if needed)

If TaskList returned no tasks and no `.tasks.json` exists, or tasks don't match plan:

1. Parse the plan document for its `### Task <id>:` headings (`## Task <id>:` in an
   older plan). Take nested part headings as tasks in their parent's place
2. For each task found, use TaskCreate with:
   - subject: `<id>: <name>`, as the plan heading writes them ("K3.4: Add retry")
   - description: Full structured content (Goal, Files, Acceptance Criteria, Verify, Steps) with `json:metadata` code fence at the end containing files, verifyCommand, acceptanceCriteria
   - activeForm: Present tense action (e.g., "Implementing X")
3. **CRITICAL - Dependencies:** For EACH task that has blockedBy in the plan or .tasks.json:
   - Call `TaskUpdate` with `taskId` and `addBlockedBy: [list-of-blocking-task-ids]`
   - Do NOT skip this step - dependencies are essential for correct execution order
4. Call `TaskList` and verify blockedBy relationships show correctly (e.g., "blocked by #1, #2")

### Load TDD and Pre-flight

**REQUIRED SUB-SKILL:** load superpowers-extended-cc:test-driven-development now,
before the first task. It governs every step of every task below. A plan whose
steps already say "write the failing test first" does not exempt you
from reading it.

Before the first task, scan the plan for conflicts between tasks. The plan's
Interfaces blocks tell you where to look: for every task that consumes
what an earlier task produces, one ledger row — the two tasks, what one
produces against what the other consumes, and what you found. Tasks that
share nothing get no row; a plan whose tasks share nothing gets the single
line `Pre-flight: no shared interfaces`. Rule on each conflict a row
surfaces with the spec as the binding authority (asking the plan author
first when it is alive), record the ruling beside its row (`<plan id>: Ruling: …`), and start
the first task. Each task's own text is checked when you read its brief, not here.

## The Task Loop

Everything you print, and every tool result, stays resident in your
context for the rest of the session. Redirect long test output to a file
in the workspace and read its tail; read a brief, not the whole plan.

### 1. Take the task

- Run this skill's `scripts/task-start PLAN_FILE <id>` by its absolute path,
  from the working tree you're executing in. It prints the brief
  path and BASE (the commit the task's range is cut from) in one call.
  Read the brief for every task, including ones you remember from setup:
  what you remember is a summary, the brief has the exact values,
  signatures, and test cases.
- `TaskUpdate` the task to `in_progress` and sync `.tasks.json`.

Every tool call is a turn that re-reads your whole context. Bookkeeping
rides along with work — a ledger append in the same call as the commit,
never in a call of its own.

### 2. Work the steps

The plan's steps are already in RED-GREEN order; follow them in that
order under superpowers-extended-cc:test-driven-development, loaded at setup. A test
step's code is written first and run first. Watching it fail is a step,
not a formality — a test that passes before the implementation exists is
a finding about the test.

Every step that runs a command has an `Expected:` line. Run the command,
read its output, and compare. Three outcomes:

- **Matches.** Next step.
- **The code is wrong.** Use superpowers-extended-cc:systematic-debugging. Find the
  cause; never patch the symptom to make the step's output match.
- **The plan is wrong** — a step contradicts the spec, an interface from an
  earlier task doesn't match what this task consumes, a command that
  cannot work. Ask the plan author via SendMessage if it is alive;
  otherwise rule on the smallest change that satisfies the spec. Ledger it
  as `Task <id>: Ruling: <finding> — <what you decided and why>`, and
  continue. The ruling is carried, not remembered: later tasks that touch
  the same interface read it from the ledger.
- **The task must be done in parts.** Ledger
  `Task <id>: Ruling: split into <id>a (<what>) and <id>b (<what>) — <why>`.
  - Give each part 1 lowercase letter, skipping i, l and o. If a part splits
    again, it alternates to a number (K3.4 → K3.4a, K3.4b; K3.4a → K3.4a1, K3.4a2, never K3.4aa).
  - Do not edit the plan. Make each part a full work task instead:
    `TaskCreate` it in writing-plans' format, titled `<part id>: <what>`.
    Give it its own Goal, Files, Acceptance Criteria, Verify and
    `json:metadata` block (with a tier when routing is on). Add it to
    `.tasks.json`.
  - The first part takes the parent's blockers. Each later part is blocked
    by the part before it.
  - Keep the parent task, and add every part to its blockers. If the parent
    is `in_progress`, set it back to `pending`: the tier of an `in_progress`
    task stays in the model-routing gate. The parent is never dispatched,
    and it completes when its last part does.
  - Start each part with `task-start` on the parent id. Work it against its
    own task. Close it with its own `task-done` on the part id.
  - Use the part ids from then on, in commits and the final message.

Commit as the plan's commit steps say. A task that spans several commits
is fine; BASE is what the review range is cut from, never `HEAD~1`.

### 3. The completion contract

Before a task's ledger line, all of the following are true, with evidence
in this session — not inferred from the diff looking right:

- Every test the brief names exists and ran in this task, and you read
  the output.
- The final test run for the task passed — `task-done` is that run, and
  it writes the command and result into the ledger line.
- Every `Expected:` line in the brief was compared against real output.
- Every deviation from the brief has a `Ruling:` line in the ledger.
- **Metadata verified:** Parse the `json:metadata` code fence from the task
  description, or from the task's entry in `.tasks.json` if it has none.
  `verifyCommand` was run and
  each `acceptanceCriteria` entry was checked against real output.
- **User-thrown gates are non-skippable.** If the task's metadata has `"userGate": true` OR its `tags` array contains `"user-gate"`, you MUST:
  - Execute the gate exactly as specified — no inline shortcut, no cheaper substitute, no "I already verified this informally".
  - Capture concrete output for every entry in `acceptanceCriteria` (command output, entity state, log line, subagent result).
  - If any criterion cannot be proven right now, leave the task `in_progress` and surface the blocker to the user. Do NOT close it.
  - **Do not re-decide what the plan settled.** A verification approach the plan already fixed may be re-surfaced to the user ONLY if a MATERIAL condition changed since planning: a different branch/fixture, a new blocker, or a broken plan assumption. Absent a changed condition, execute the settled verification as written. Pause for consent ONLY at the genuinely irreversible mechanical step (e.g. force-push / live merge), and frame that pause as "confirm this irreversible action," NEVER as "should we do the lesser check instead." Re-asking a settled approach with no changed condition is walking around the gate.

**REQUIRED SUB-SKILL:** superpowers-extended-cc:verification-before-completion governs
the claim. If any item is missing, the task is not complete: finish it.

### 4. Complete the task

Run this skill's `scripts/task-done PLAN_FILE <id> BASE -- <test command>`
by its absolute path. Run it from the working tree you are executing in, with the test command the brief names for the whole task. It runs the
tests, keeps the full output in the workspace, prints the tail, and — only
if they pass — appends the completion line to the ledger:

`Task <id>: complete (commits <base7>..<head7>, tests: <command> → <result>)`

A failing run records nothing; the task is not complete. When it records:

1. `TaskUpdate` the task to `completed`.
2. **Sync `.tasks.json`:** Read the working tree's copy of the tasks file, update the task's `"status"` to `"completed"`, set `"lastUpdated"` to current ISO timestamp, write back. This keeps the persistence file in sync with native tasks for cross-session resume.
3. Take the next task.

## Final Review

Run `../subagent-driven-development/scripts/review-package PLAN_FILE MERGE_BASE HEAD`
by its absolute path, from the working tree you're executing in (MERGE_BASE = the commit the branch started from, e.g.
`git merge-base main HEAD`) and review from the file it prints.

Dispatch the reviewer on the most capable
available model — the whole-branch review is a judgment task — using
superpowers-extended-cc:requesting-code-review's
[code-reviewer.md](../requesting-code-review/code-reviewer.md), with the
package path, the plan and spec paths, the plan's Review Focus section
verbatim if it has one (the input classes and failure modes the plan's
tests do not exercise — the reviewer checks each deliberately), and a
pointer to the ledger's `Ruling:` lines so it can weigh the calls you
made. Specify the model
explicitly; an omitted model inherits the session's, which may not be the
most capable. This is the one fresh context the whole run buys. Do not
skip it, and do not replace it with your own read of the diff.

Sort the findings before you act on any of them. The reviewer's severity
labels are advice; the gate is yours. Its "Declined to judge" list is
yours too: every line there is a ruling you make and ledger, exactly like
a plan conflict: `<plan id>: Final: Ruling: <behavior the reviewer set aside> —
<what a reasonable person using this software gets, and why that stands
or why it is now a finding> — <cost if wrong>`. Re-grade first, by effect: the
spec is a vision document, and a finding's grade is what a reasonable
person using this software gets if it ships, not whether the spec names
the input that triggers it — a reviewer who set a finding at Minor
because the spec was silent has graded the spec, not the effect. Then:

- **Critical and Important** enter the fix pass.
- **Minor** goes to the ledger as `<plan id>: Final: minor (deferred): <one-liner>`
  for the deferred-findings round. Minors never enter
  the fix pass, and never become rulings. A ruling is a decision about a
  conflict, not a note that you declined a polish suggestion.

Fix the Critical and Important findings yourself — you are the
implementer here — in ONE pass. Each fix is verified by TDD, not by a
second reviewer: write the test that reproduces the finding, watch it
fail, make it pass, then run the whole suite. Record each in the ledger as
`<plan id>: Final: fixed <finding> — <test name> RED→GREEN, suite <N>/<N>`. A fix
without a test that failed first is not verified. A suite that is not
green after the pass means the pass is not over. Do not dispatch a
re-review: it would re-read a diff whose covering tests already answer
"addressed" and whose suite run already answers "broke nothing".

A finding you decide not to fix is a ruling: `<plan id>: Final: Ruling: <finding> —
<why the code stands> — <cost if wrong>`. It reaches your human partner
in the rulings list. There is no second fix pass. The deferred minors go to
the deferred-findings round. Before you finish, read
references/deferred-findings.md and run the round.

## Finish

Before you delete anything, collect every ledger line containing
`Ruling:` into your final message under "Rulings I made", in the order you
made them, each with what it costs if wrong. Start each line with the id
the ledger line names (`Task K3.4: …`, `K3: …`). Put every finding the
deferred-findings round left open under "Unfinished", each starting with
the id it concerns. A line of "Unfinished" is
work that someone must still do, or a question only your human partner can answer.
A finding that stands is a ruling, not an Unfinished line. Both lists are
exhaustive. Your final message is the
only place where the decisions you took on your human partner's behalf and the
findings left unfinished reach them.

Before you delete the workspace, commit `<plan-path>.tasks.json` if it changed
(`chore(<plan id>): task status`). Do this even with at-end commits: when
you close the final commit's own task, the file changes after that commit.
A modified file blocks `git worktree remove`.

Then, when the deferred-findings round is done and its fixes are committed,
delete this plan's workspace directory. The git history is the record now. Sibling
directories belong to other plans; leave them alone.

Announce: "I'm using the finishing-a-development-branch skill to complete this work."

**REQUIRED SUB-SKILL:** Use superpowers-extended-cc:finishing-a-development-branch,
and name the plan (its path) when you invoke it, so that finishing can close
the issues the plan's spec records.

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "I remember what Task <id> says" | You remember a summary. The brief has the exact values. Read it. |
| "The plan's code is right, skip watching the test fail" | A test you never saw fail proves nothing. It is one step. Run it. |
| "I'll run the full suite at the end instead of per step" | Per-step runs are how you learn which step broke it. The end-of-task run is the contract, not a substitute. |
| "The plan is wrong here, I'll just do the right thing" | Ask the plan author if it is alive, then do the right thing and ledger the ruling. Unledgered deviation is a decision made in secret. |
| "I'll write the ledger lines after a few tasks" | Compaction does not wait for a convenient moment. One line per task, in the same message as the commit. |
| "I'll sync .tasks.json at the end" | A session that dies mid-plan resumes from `.tasks.json`. Sync after every status change. |
| "Let me check in before the next task" | They chose a separate session so the plan would run. Progress prompts spend their time instead. Only the four stops stop you. |
| "I read my own diff carefully; the final reviewer is redundant" | Same author, same blind spots. The reviewer is the only fresh context this run buys. |
| "Tests should pass, the change was trivial" | "Should" is not evidence. The contract requires the command and its output. |
| "Subagents are slow and expensive, I'll skip the final review too" | Inline already removed the per-task reviewers. One review of the whole branch is the floor, not the ceiling. |
| "The reviewer said Minor, so it's Minor" | The label graded the spec's silence. Grade what the person gets. Re-grade, then gate. |
| "The fix is obvious, no need for a failing test first" | The failing test is the only proof the finding was real and is now gone. Without it you have a diff and a hope. |
| "I'll fix the minors too while I'm in there" | Every minor you fix is a test, a fix, and a suite run your partner did not ask for. Ledger them. The deferred-findings round fixes them. |
