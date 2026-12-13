# Resume: the entry prompt

Every session of an effort after Create starts here. Resume settles what
the last session left and picks the next phase. Then it runs that phase
to its merge menu and its close. Run 1 phase per session.

Every command named here is a subcommand of the record script. Run it as
`references/record.md` § Commands says: one plain command per Bash call.
Write the record only in the main checkout, on `base`. Commit every write
before the next stage starts: with the docs commit it belongs to, or
alone as `docs(<id>): record`.

A phase's entry in the Phases section holds your human partner's answers.
Write them in its "Decided:" line, or in "Answers:" in an older entry.

## 1. Find the record

- **An effort id was given** (as the argument, or in the request): the
  record is `docs/superpowers/efforts/<id>.json` of the main checkout. If
  the file is missing, say so and stop.
- **No id:** run `record.py open-efforts`.
  - If it prints nothing, say that there is no open effort, and that an
    effort starts with Create. Stop.
  - If it prints 1 path, use it.
  - If it prints several, list them by effort id. Ask your human partner
    which one, and end your turn. Do not pick one for them.

The effort id is the record file's name, without `.json`. Every later
command takes the record's absolute path as its `REC` argument.

## 2. Check git

- **Work in the main checkout:** the parent of
  `git rev-parse --path-format=absolute --git-common-dir`. If the session
  started in a worktree, `cd` there. An isolated worktree (Claude Code,
  after `EnterWorktree`) cannot `cd` out: leave it with `ExitWorktree`,
  action `keep`.
- **A clean tree:** `git status --porcelain` prints nothing. If it prints
  anything, report the files and stop. They are your human partner's
  work in progress.
- **On `base`:** the main checkout has the record's `base` checked out.
  The 1 exception is a phase built in place: its own branch,
  `<phase id>`, can be checked out. If another branch is checked out,
  report it and stop.
- **`base` up to date:** if the repo has a remote `origin`, update `base`
  before you settle anything. Then a PR merged on the forge reads as
  merged (its `<phase id>.build.json` reaches `base`), and Resume does
  not merge it again or rebuild it.
  - If `base` is checked out, run `git pull --ff-only origin <base>`.
  - If a phase's own branch is checked out, run
    `git fetch origin <base>:<base>`.
  - Both commands move `base` only by a fast-forward. If the command
    refuses because `base` and `origin` diverged, report both tips
    and stop. Your human partner decides. Never merge or rebase `base`
    yourself.
  - If `origin` cannot be reached, say so in the report. Continue with
    the local `base`.

## 3. Settle every phase under way

Do this before the pick: `pick` reports a phase that is under way as
`blocked:`.

For each phase, in array order, run `record.py phase-state`. Do the
action for the state it prints:

| State | What happened | Action |
|---|---|---|
| `cut-off` | The build was cut off. Its SDD workspace exists | This phase is this session's phase. Go to the Build stage (step 6). Enter the branch's worktree (`git worktree list`; in Claude Code, `EnterWorktree` with its `path`). Re-invoke the executor there: it resumes from its own ledger. Then run the stages after Build. Do not pick |
| `finished-unclosed` | Finished; not closed, not merged | Close it. Then do its missed git ops |
| `closed-unmerged` | Closed; its git ops were missed | Do its missed git ops |
| `close-missed` | Merged; the close was missed | Close it |
| `anomaly` | The phase branch has commits but no workspace and no build results file, or both branch names exist | Report the branch or branches, their commits, and any worktree that has them. Stop. A session was likely cut off after the executor deleted its workspace and before the build's results were committed, so the build's rulings are lost. Your human partner decides what happens to the branch |
| `not-started`, `done`, `dropped` | — | Nothing |

- **Tasks:** before you do the action of a row other than `cut-off`, make
  1 step task with `TaskCreate` for each part of the action. Name them as
  `SKILL.md` § Tasks says: "Missed close (A2)", "Missed git ops (A2)".
  Block each Missed git ops task by the Missed close task of its phase,
  with `TaskUpdate` (`addBlockedBy`). Set each task's status as step 6
  says.
- **Close it** means: invoke `chaining-plans` through the Skill tool with
  `close <effort id> <phase id>`. When the close reports back, come back
  here and continue with the row's action.
- **After the whole action of each row, run `record.py phase-state`
  again.** For `finished-unclosed`, the whole action is the close and
  then the git ops: check after both, not between them. A settled phase
  reads `done`. If it does not, report what is left and stop.

### Missed git ops

Your human partner's invocation of Resume is their approval for this
merge. Answer the merge menu for them with their `git ops`: their own
definition if their instructions give one, else the one in `SKILL.md`.

Below, `<branch>` is the phase's branch that exists: `worktree-<phase id>`,
or `<phase id>` for a phase built in place. `<base>` is the record's
`base`. Write both literally into each command, never through a shell
variable: an isolated worktree can refuse a call that holds an
assignment and a command.

1. **Find the branch's worktree** in `git worktree list`.
   - A `<phase id>` branch that no worktree has was built in place. Use
     the main checkout.
   - But a `worktree-<phase id>` branch that no worktree has is missing its
     worktree. Report it and stop: finishing from the main checkout
     tests and merges `base`, not the branch.
2. **Look for an open PR.** If
   `gh pr view <branch> --json state -q .state 2>/dev/null` prints `OPEN`,
   `git ops` means: merge that PR.
3. **If there is no open PR and `git ops` calls for the push, check the
   push before anything merges.** Step 2 already updated `base`. In the
   main checkout, with `base` checked out, run
   `git push --dry-run origin <base>`. For a phase built in place, check
   out `base` for this command, and `<branch>` again after it. If it
   fails, that is a refused push: stop now.
4. **Invoke `finishing-a-development-branch`** fresh through the Skill
   tool, from the branch's worktree. Enter the worktree as in the
   `cut-off` row (in Claude Code, `EnterWorktree` with its `path`). Give
   finishing the record's `base` at its Step 3, and name the plan (the
   phase's `plan`), so that finishing finds its issues. Its
   safeguards run as it words them: the full suite before the menu, the
   suite again on the merged result, and its worktree cleanup rules.
5. **Answer its menu with `git ops`:**
   - **No open PR:** choose option 1. When `git ops` calls for the push,
     answer option 1 with the push of `base`: finishing pushes `base`
     and then runs its issue step, so push nothing after it returns.
     If `git ls-remote --heads origin <branch>` lists the remote branch,
     delete it next: `git push origin --delete <branch>`.
   - **An open PR:**
     1. Run `gh pr merge <branch> --merge`. If the repo allows no merge
        commits, use `--squash` or `--rebase` instead (`gh repo view
        --json mergeCommitAllowed,squashMergeAllowed,rebaseMergeAllowed`).
     2. Leave an isolated worktree (`ExitWorktree`, action `keep`).
     3. In the main checkout on `base`, run
        `git pull --ff-only origin <base>`, so the next phase builds on
        the merged code. For a phase built in place, check out `base`
        first.
     4. Do the cleanup that option 1 does. If the branch's worktree is
        under `.worktrees/` or `worktrees/`, or under
        `.claude/worktrees/` and this session entered it, remove it
        with `git worktree remove <path>`, never `--force`. If the
        removal is refused, follow `finishing-a-development-branch`'s
        Step 6, its lock rule included.
     5. When `gh pr view <branch> --json state -q .state` prints
        `MERGED`, delete the local branch with `git branch -D <branch>`.
        Use `-D`: a squash's branch is never an ancestor of `base`, so
        `-d` refuses it.
     6. Delete the remote branch only if
        `git ls-remote --heads origin <branch>` lists it:
        `git push origin --delete <branch>`.

**If any safeguard fails, stop.** That means a red suite, a merge
conflict, or a failed `gh pr merge`. It also means a refused worktree
removal or a refused push (the dry run or the real one). A step that
`git ops` calls for and that fails is a stop, not a step to skip. An
example is a configured remote that is unreachable or refuses the push.
When your human partner's definition is "the relevant subset" and no
remote is configured, the push is not relevant, and a local merge is
correct.
Report what failed, and leave everything as it is: no force, no other
route, no undoing a merge already made. Your human partner decides what
happens next. Do not pick.

**Report each merge done this way first,** at the top of your first
message to your human partner: the phase, its branch, `base`, and
whether you pushed `base`.

### Answers given outside a round

Your human partner can answer at any time: in the request, or between
stages. Fold in each such answer at once, before the pick or the next
stage:

- **Write it** into the "Decided:" line of the raising phase's entry in
  the Phases section. For a question, that is the phase that asks it.
  Commit it on `base`, in the main checkout.
- **A partner item answered this way** gets `[settled: <raising phase id>]`
  at the very end of its line. Write it as the Intent round writes it
  (step 6).
- **Then run `close.md` step 2,** as the Intent round's last bullet says.
  Before the pick, this session has no phase yet: log the changes as
  rulings of the raising phase.

## 4. Pick

Run `record.py pick`. It prints 1 of these:

- **`none`:** every phase is done or dropped, and every partner item has
  a disposition. Give the last message of step 5, and stop.
  If this session ran no round, give only the first line of that
  message, and the `Carried:` list if an item is `[carried]`: there is no
  item map.
- **`items`:** every phase is done or dropped, and some partner item is
  open or `[approved]`. Go to step 5.
- **`blocked:<id>`:** report what blocks that phase: each of its
  `depends_on`, with its `phase-state`. A `dropped` dependency will
  never be done. Stop. Your human partner decides.
- **`id:<id>`:** this session runs that phase. Read its `status`:
  - `waiting`: a close was meant to resolve it, so the record is
    inconsistent. Say so with that word. Report the phase, its
    `waits_on`, and the close that was meant to answer them. Stop. Do
    not plan it.
  - `needs-partner`: start at the Intent round.
  - `known`: if `plan` is null, start at Plan. Else start at Build.

## 5. The end of the effort

Every phase is done or dropped. The effort is closed out only when every
partner item has a disposition, none is `[carried]` or `[approved]`, and
no work line is unowned. The end round recommends an answer and a route
for each open item. It asks your human partner, in 1 round, only about
the items that are work (Now or Phase), and settles the rest without
asking. Their assent approves the list. Then this session does every
item it can, and puts the rest into new phases. It is better to do an
item wrong and revert it than to lose a needed change.

### Collect

**Read the items.** For every phase, a dropped one included, run
`record.py get REC <phase id> closing.unfinished`. A partner item is an
`unfinished` line that starts with `Partner item: `. It is open if it
ends in none of the suffixes of `references/record.md`:
`[settled: <phase id>]`, `[dropped]`, `[carried]`,
`[adopted by <phase id>]`, `[approved]`. An `[approved]` item
is not asked again, but its work is still pending, so `pick` still counts
it.

Read the unowned lines of every closed phase too (`references/record.md`
says which lines are unowned). Before you write any disposition, sort
each one as the close does:
- **It asks for no work:** drop it, and log the drop as a ruling
  (`close.md` step 1), with
  `record.py set-closing-key REC <phase id> rulings append`.
- **It names where its work went,** to a phase that exists and is not
  dropped: rewrite it as the pointer (`close.md` step 2, item 1).
- **Any other line:** rewrite it as a partner item (`close.md` step 2,
  item 2).

Write each rewrite or drop by its text, with `record.py set-closing-key
REC <phase id> unfinished edit`, as under "Write the approval". From then
on a partner item is like the others: the round shows it, and its suffix
closes it.

**`[approved]` items come first.** Your human partner assented to them in
an earlier session. Their answer and their route are in the "Decided:"
line of the raising phase's entry. Do The Now items, Revise learned and
The new phases for them, and ask nothing. Then, if any item is still
open, go on at Recommend, against the `base` that the work left.

### Recommend

Check each open item against `base`. Give it an answer, and exactly 1
route:

| Route | When | Work |
|---|---|---|
| **Record** | A decision that needs no work: the answer matches what was built | None |
| **Now** | Work this session can land as 1 coherent change, with the project's gates passing, with no plan of its own | In this session |
| **Phase** | Work that needs a plan: several tasks, or design that needs exploring first | A new phase |
| **Drop** | The item is moot, with evidence: done in a commit (name it), superseded, or the code it names is gone | None |

- **A decision whose answer differs from the interim default** that phases
  followed is work: undo or redo what was built on the default. Route it
  Now or Phase.
- **Never recommend Drop on the item's worth.** An item that should not
  be done is a Record, with "no" as its answer. Drop is for moot items
  only.
- **Never recommend carry.**
- **Always recommend.** Every item gets an answer.
- **Find the items that touch each other:**
  - Items that conflict become 1 entry, with 1 combined recommendation.
  - A Now item that needs a Phase item's work joins that phase.
  - Phase items that touch the same code or the same purpose share 1
    phase. Never make a phase per item by default.
  - An item asked in a later round may join a new phase
    that an earlier round added and that is still `not-started`: its
    route is that phase. Add the item to the phase's umbrella entry, and
    give it `[adopted by <that phase id>]` at "The new phases".

### The list

Record and Drop entries are not work, and the round does not show them.
Write them first, in 1 commit on `base`, in the main checkout
(`docs(<effort id>): end-round records`), as under "Write the approval":
each answer into its "Decided:" line, and its suffix. They need no
assent. The last message lists them.

If no entry is Now or Phase, ask nothing: go to The last message.

Else show every Now and Phase entry in 1 message, and end your turn. Each
entry shows its number, its raising phase, what is open, and the
recommended answer and route:

```
Effort <id>'s phases are all done. <n> items need work, and this is what I recommend:

1. [K3] Pressure-test skill edits? → Yes. Now: test the 4 skill edits made since K3.
2. [K5] Rename the --fast flag → Phase K9, with K6 (update the callers): it touches every caller.
...
Assent and I'll do all of it; or correct any item by its number.
```

For 1 item, write `1 item needs work`. Take the answer this way:

- **Assent, in any words, approves the list.** No particular word is
  needed.
- **A reply that corrects single items,** and does not object to the
  rest, approves the rest, with the corrections in place.
- **A reply that holds single items back** ("let me think about 3")
  approves the rest. The held items stay open, with no suffix. The
  approved items go ahead. Then ask about the held items in a new round,
  against the `base` that the work left.
- **A question, or an objection to the list as a whole,** gets an answer
  and a revised list. No work starts.
- **An assent given before the list existed** ("do whatever you
  recommend"), in the request or earlier in this session, counts. Do not
  ask the round. The list still goes into the last message.
- **Your human partner may still say to leave an item for later.** Their
  words win: the item gets `[carried]`. Never offer it.

### Write the approval

Before any work, in 1 commit on `base`, in the main checkout
(`docs(<effort id>): end-round answers`). Record and Drop entries were
written before the list, the same way:

- Write each answer and its route into the "Decided:" line of its raising
  phase's entry in the Phases section. Write a Phase route
  with its new phase id and the items it shares that phase with
  ("Phase K9, with K6 (update the callers)"), so that a later session
  builds the phases that your human partner approved.
- A Record item gets `[settled: <raising phase id>]`.
- A Drop item gets `[dropped]`.
- A Now or Phase item gets `[approved]`.
- An item your human partner said to leave for later gets `[carried]`.

Write the suffixes per phase:
1. Read `record.py get REC <phase id> closing.unfinished` fresh.
2. Write a value file with 1 `[old, new]` pair per line:
   `{"edit": [["<line>", "<line> <suffix>"]]}`. Copy each line exactly
   as read, and add its suffix at the very end, after 1 space. To change
   a suffix, the new line has the new suffix in place of the old one.
3. Run `record.py set-closing-key REC <phase id> unfinished edit
   --value-file <path>`.

A session cut off after this commit loses nothing. The next Resume
reaches the end round, finds the `[approved]` items, and does them
without asking.

### The Now items

Do them in dependency order, each on `base` in the main checkout. This is
the 1 exception to Build's "Never implement on `base`":
your human partner's assent authorizes it, not the standing approval.
For each item:

1. **Check that it is not done already.** Look for its trailer, as a
   fixed string (an item's line can hold `[`, `?` or `.`):
   `git log <base> -F --grep='End-round-item: <effort id> <raising phase id> <the item's line, up to its suffix>'`.
   If a commit has it, a session was cut off after the work: go to
   step 4.
2. Do the work. Run the project's gates.
3. Commit it, with the raising phase's id in the subject (`fix(K3): …`
   or `docs(K3): …`), and this trailer:
   `End-round-item: <effort id> <raising phase id> <the item's line, up to its suffix>`.
4. Change the item's suffix from `[approved]` to
   `[settled: <raising phase id>]`, as under "Write the approval". Commit
   the record (`docs(<effort id>): record`).

- **The work and the record are 2 commits,** so that `git revert` of the
  work leaves the record alone. A reverted item stays settled: your human
  partner reverted it on purpose.
- **Rulings the work makes** go to the raising phase's `rulings`, with
  `record.py set-closing-key REC <raising phase id> rulings append`.
- **An item that fails** (its gates stay red, or it grows past 1
  coherent change): revert its uncommitted changes, and reroute it to
  Phase, with what the attempt learned. Rewrite its route in the
  "Decided:" line to Phase, and commit that, so that a cut-off before The
  new phases does not try it again as Now. It keeps `[approved]`. Say so
  in the last message. Ask nothing.
- **A cut-off mid-item** leaves a dirty tree. The next Resume stops on it
  at step 2, as for any dirty tree: it cannot tell this session's
  leftovers from your human partner's own work. Once they clear the
  files, the next Resume goes on here, and asks nothing about the item.
- **No review subagent** for Now work: the last message is the review,
  and every item is 1 `git revert` away.
- **No push.** The next git ops pushes `base`.

### Revise learned

Run `close.md` step 1a over every done phase's `learned`, and over the
effort's `learned`, against `base` as the Now commits left it. The new
phases' Plan stages read these lines.

### The new phases

Write them last. The Now work is done, so each new phase's entry
describes the work that is left, on the `base` that exists now. From
then on, each close re-plans them as usual.

- **Make each phase** by the rule **An add** under `set-phases` in
  `references/record.md`: its id, its place, its nine keys. Then run
  `record.py set-phases`.
- **Its umbrella entry:** a Phases entry under its id, with Purpose and
  Limits from its items, and its items' answers in "Decided:". Its first
  line names the items it carries:
  `From the end round: <raising phase id> (<the item, in a few words>), …`.
  Name every item this way, with its own raising phase.
- **Each of its items** changes its suffix from `[approved]` to
  `[adopted by <new phase id>]`, as under "Write the approval".
- **Commit** the record and the umbrella together on `base`, in the main
  checkout (`docs(<effort id>): new phases`).

### The last message

Ask the items held back in their new round first: they are not in the
last message. The message has up to 4 parts, in this order. It starts
with 1 of 3 first lines, word for word, with `<id>`, `<n>` and `<base>`
filled in.
Then the item map, then the `Carried:` list if any, then the request to clear if a phase was added.

**1. The first line:**

- **A phase was added:**

  ```
  Effort <id> is not closed out: <n> new phases carry the remaining work.
  ```

  For 1 phase, write `1 new phase carries`. A phase added wins over a
  carried item: the effort is not finished.

- **No phase was added, and some item is `[carried]`:**

  ```
  Effort <id> is finished, but NOT closed out: <n> items stay open, carried past this effort.
  They are in the effort's record, docs/superpowers/efforts/<id>.json, committed on <base>.
  The next brainstorm that needs several plans will show them to you. Work done outside chaining-plans will not.
  ```

  For 1 carried item, write its lines in the singular:
  `1 item stays open`, `It is`, `show it`.

- **No phase was added, and no item is `[carried]`:**

  ```
  Effort <id> is closed out: every phase is done or dropped, and no item is open.
  ```

**2. The item map:** every item of the round, so that each can be undone
on its own:

```
Done now:
1. [K3] Pressure-tested the 4 skill edits: commit def5678 (git revert def5678)
Recorded:
5. [K4] Keep the YAML format: in K4's Decided line
New phases:
2, 4. [K5, K6] K9: rename the --fast flag. Rerouted from Now: item 6 (red gate in tests/foo).
Dropped:
3. [K2] Cache the index: done in K4 (commit abc1234)
```

**3. The `Carried:` list,** if some item is `[carried]`: every carried
item, from every round of this effort.

```
Carried:
1. [<phase id>] <the item, with its interim default>
2. ...
```

**4. The request to clear,** if a phase was added: ask your human
partner to clear the session and invoke the skill in a new one, as the
close's ending does.

When an item is carried, never call the effort closed out.

The new phases run through Plan, Build, Finish and Close like any phase.
The partner items they raise reach the next end round. The effort is
closed out after a round that adds no phase and leaves no item open.

## 6. Run the stages straight through to the merge menu

Announce each stage. If a stage names a skill, invoke the skill fresh
through the Skill tool. A stage is done only when its "Done when" holds.
If your human partner answers between stages, fold in the answer as
`### Answers given outside a round` (step 3) says.

Before you start the first stage, make 1 step task with `TaskCreate` for
each stage that this session runs, as `SKILL.md` § Tasks says. Title it
`<stage> (<phase id>)` ("Plan (A3)"). Do not make 1 task for 2 or more
stages ("A3 Plan → Build → Finish → Close").

Do not make a task for a stage that does not run:
- The Intent round, if `status` is not `needs-partner`.
- Plan, if `plan` is not null.

If Plan starts an Intent round, make the task for that round when the
round starts.

- Set each task's `activeForm` ("Building A3").
- Block each task by the stage task before it, with `TaskUpdate`
  (`addBlockedBy`). Block the first task by every task of step 3. An
  Intent round that Plan starts has no blocker.
- Set a task in_progress when its stage starts. Mark it completed only
  when its "Done when" holds. A task stays in_progress while its stage
  waits on your human partner or is stopped.

| Stage | What it does | Done when |
|---|---|---|
| Intent round (only if `needs-partner`) | Ask your human partner the `partner_questions` in 1 round, and end your turn. Fold their answers into the phase's entry in the Phases section, and commit. Then `set` `partner_questions` to `[]` and `status` to `known`. Then settle the partner items that the questions came from (below) | The answers are committed |
| Plan (only if no `plan`) | Invoke `superpowers-extended-cc:writing-plans`, with the standing approval line from `SKILL.md`. The standing approval answers its handoff: Native (this session). Log that as a ruling | The plan and its tasks file are committed on `base` and linked |
| Build | Invoke `superpowers-extended-cc:executing-plans`. It runs unchanged, with its own 4 stop conditions | The executor's final message holds "Rulings I made" and "Unfinished", and `<phase id>.build.json`, which holds both, is committed on the phase branch before finishing starts |
| Finish | Invoke `finishing-a-development-branch`. Your human partner answers its menu | The menu was shown as `finishing` words it, and answered |
| Close | Invoke `chaining-plans` again, to close | `closing.replan` is written and the report given, or, after a discard, the discard reported |

**Log rulings as the Plan stage ends.** In the main checkout, run
`record.py set-closing-key REC <phase id> rulings append`, with the
stage's rulings as a JSON list of strings in a value file. Commit the
record with the stage's docs commit, or alone as
`docs(<phase id>): record` (`references/record.md`). The Build stage's
rulings go in `<phase id>.build.json` instead (Build, below).

### Intent round

- **An answer replaces the `deferred:` text** of its question in the
  phase's Decided line.
- **A question that came from a partner item settles that item.** The
  item's line is in the raising phase's `unfinished`, and holds
  `→ partner_questions of <this phase's id>`. After the answers are
  committed, add `[settled: <this phase's id>]` at the very end of that
  line. That id names the phase whose "Decided:" line now holds the
  answer. To write it:
  1. Read `record.py get REC <raising phase id> closing.unfinished`.
  2. Write the line and the same line with the suffix as 1 `[old, new]`
     pair, from a value file, with
     `record.py set-closing-key REC <raising phase id> unfinished edit`.

  The answer is your human partner's, so this is not a disposition that
  you give.
- **When you fold in any answer, run `close.md` step 2** over the phases
  that are not done, other than this one: they can rest on the old
  default. Log each change as a ruling of this phase
  (`set-closing-key … rulings append`). Write no `replan`: that write
  belongs to the close.

### Plan

- **No brainstorm.** The approved spec replaces it.
- **The spec:** if `spec` is null (an older effort), `set` it to the
  umbrella. A phase whose `spec` is its own design file plans from that
  file too.
- **Inputs:**
  - the whole umbrella;
  - the effort's `learned` (`record.py get-effort REC learned`);
  - `closing.learned` of every done phase, above all the phases in this
    phase's `waits_on` (`record.py get REC <phase id> closing.learned`);
  - the open partner items of every phase, a dropped one included
    (step 5, "Collect", says which items are open);
  - the code on `base`.

  A line of either `learned` overrides a stale Proposed line.
- **The plan has a `## Design` section,** the phase's technical design. It
  comes after the plan's header, before its first task. Tell
  `writing-plans` this in the same message. The section holds:
  - the interim default of each open partner item that bears on the
    phase, with the item's phase and text. Do not log a default:
    following a default is not a ruling.
  - each departure from a Proposed line, with its reason. Log each
    departure as a ruling.
- **If you find that an item changes the phase's intent:**
  1. Add the item to this phase's `partner_questions`. Read the list with
     `record.py get REC <phase id> partner_questions`, then `set` it with
     the item added, from a value file.
  2. `set` `status` to `needs-partner`.
  3. Add a pointer at the end of the item's original line:
     `→ partner_questions of <phase id>`. Write the line as the Intent
     round above does.
  4. Run the Intent round. It asks the item, and ends your turn.
- **The plan id is this phase's id.** Tell `writing-plans` this in the
  same message. Then the plan is `docs/superpowers/plans/<phase id>.md`
  and its tasks are `<phase id>.1`, `<phase id>.2`, ….
- **Commit the plan and its tasks file on `base` before the build.**
  `writing-plans` commits `docs/superpowers/plans/<phase id>.md` and
  `<phase id>.md.tasks.json` together. Tell it the subject
  (`docs(<phase id>): plan`). Check that the commit holds both files.
  Then `set` `plan` and commit the record.
- **The plan covers this phase only.** If `spec` links the umbrella, or
  a design that other phases share (the parts of a split), tell
  `writing-plans` in the same message which phase it plans. Give this
  phase's id, its Phases entry and the **Across phases** line, word for
  word. Say that the other phases get plans of their own.

### Build

- **The worktree preference:** a worktree, unless the project's
  instructions say to build in place. This answers
  `using-git-worktrees`' consent prompt.
- **In place, for a `not-started` phase:** in the main checkout, on
  `base`, run `git checkout -b <phase id>` before you invoke the
  executor. If a branch of that name exists already, it has no commits of
  its own (else `phase-state` reads `anomaly`): check it out and
  continue. Never implement on `base`. The 1 exception is the end
  round's Now work (step 5, "The Now items"): your human partner's assent
  to the list authorizes it, not the standing approval.
- **In place, for a `cut-off` phase:** its branch is checked out
  already. Re-invoke the executor there, with no `checkout -b`.
- **In a worktree, for a `not-started` phase:** the executor's setup
  creates the worktree with `EnterWorktree`, named by the phase id, so
  its branch is `worktree-<phase id>`. Before you invoke the executor,
  look for that worktree in `git worktree list`, from the main checkout.
  If it exists and `git -C <its path> status --porcelain` prints
  anything, report the files and stop: they were never committed.
- **Check the branch name** after the executor's setup creates it:
  `git branch --show-current` in the worktree prints
  `worktree-<phase id>` (`<phase id>` in place). If it prints another
  name, stop and report it: `phase-state` and the close find the branch
  by that name.
- **Between the executor's final message and finishing, write the build
  results file:**
  1. Write the executor's "Rulings I made" and "Unfinished" to
     `docs/superpowers/plans/<phase id>.build.json`, as
     `{"rulings": [...], "unfinished": [...]}`. Use JSON lists of
     strings, each line as the message words it, and an empty list for
     a section that has no lines. Use the Write tool, in the working
     tree you built in. If an orchestrator subagent ran the plan, take
     the lists from its final message.
  2. Commit the file on the phase branch, one plain command per call:
     `git add` the file, then
     `git commit -m "docs(<phase id>): build results"`.
  3. Mark the Build task completed.

  In an isolated worktree, this file is the only write the chain makes.
  Never write the record from inside the worktree: it lives in the main
  checkout.

### Finish

- **Give finishing the record's `base`** at its Step 3.
- The menu is your human partner's. Show it as `finishing` words it, and
  wait.

### Close

- **After the menu is answered,** whatever the answer, invoke the skill
  with `close <effort id> <phase id>`. The close handles each answer, a
  discard included, and hands over. Do not start another phase in this
  session.
