# L: No finding or issue is lost between the build and the end of the work

**Issues:** #12, #13, #14

## Intent

In lairage, effort U closed out ("no item is open") while work that its
builds had found was still not done. The work was not refused. It was
lost: it left the build as an "Unfinished" line, and nothing downstream
owned that line.

Your human partner traced the loss to its source in this session:

- **U2's deferred-findings round** got 18 findings. It fixed 12, and
  closed 6 in its report as standing, with a reason. It left 6 open:
  - 2 were real partner questions;
  - 1 said "This needs a debt" and did not write the debt;
  - 1 needs a design, and has no owner;
  - 2 needed no work ("covered by the packagevar and purity tests"), yet
    were reported open.
- **The round's re-review** then found 2 new minors, both caused by the
  round's own fixes: `9000b0992` made the comment at
  `internal/client/shell.go:1338` false, and `fbb8b81e0` left the literal
  keys in `internal/client/effects.go`. With no second round, they went
  straight to "Unfinished".
- **The close** moves a non-partner line "to the phase it belongs to". When
  no phase fits, the line stays in `unfinished` with no owner.
- **The end of the effort** counts only `Partner item:` lines, so an
  ownerless work line blocks nothing.

(Source: the ledger line `Deferred findings: round 1/1 (12 addressed, 6
open …; new minors: stale comment shell.go:1338, literal keys
effects.go:295/:397; commits 605298f..7bde025)` in the U2 build session's
transcript, and `docs/superpowers/plans/U2.build.json` in lairage.)

**Adding fix rounds does not fix this.** Each round leaves leftovers of its
own. The deferred-findings round was itself added to catch what slipped
through the final review. The fix is ownership: every finding ends as
**fixed**, **standing with a reason**, or **work with an owner**, and the
chain cannot call an effort done while owned work is open.

The same gap exists one level up. This work began from 3 GitHub issues, and
nothing guarantees that they are closed once the work lands.

## Goals

1. A finding that needs no work is a ruling, not an "Unfinished" line.
2. A finding whose fix is to record a limit (a debt, a risk) is fixed by
   recording it.
3. "Unfinished" holds only work not done and questions for your human
   partner.
4. The close gives every work line an owner. It never does the work.
5. An effort is not done while a work line has no owner.
6. A partner answer that calls for a few lines of work is done in place,
   not as a new phase (#12).
7. `set-phases` can no longer undo a write that it does not own (#13).
8. The GitHub issues that motivated the work are closed when the work that
   solves them lands.

## Non-goals

- More fix rounds, or a second deferred-findings round.
- A new kind of line, prefix, list or record key. Everything uses words and
  places that exist today: rulings, `Unfinished`, `Partner item:`, the
  disposition suffixes, the `moved to` pointer, `learned`.
- A change to the record's JSON schema, or a migration of existing records.
- Filing issues, or touching issues the spec does not name.
- Any change to lairage or its records. Lairage is only the evidence.

## Anti-goals

- **The close does work.** The close runs after the merge menu, outside the
  build's reviews and the standing approval. It writes the record and docs
  only, as today.
- **An item silently disappears again,** in a new place. A ruling that
  closes a finding is written and reaches your human partner in "Rulings I
  made".
- **Terms that sit beside the existing ones** instead of meshing with them.

## The design

### 1. The deferred-findings round (`subagent-driven-development`, `executing-plans`)

Files: `skills/subagent-driven-development/references/deferred-findings.md`,
`skills/executing-plans/references/deferred-findings.md`, and the Finish
text that collects the final message (`subagent-driven-development/references/final-review.md`,
`executing-plans/SKILL.md` around line 410).

- **A finding that needs no work is a ruling.** The vocabulary exists:
  a parked finding is `parked — <finding> — Ruling: <why the code stands>`,
  and step 1 of the round already treats it as not open. The round's fixer
  may close a finding that way: it reports the finding as standing, with
  its reason, and the controller writes the ledger line
  `<id>: parked — <finding> — Ruling: <why it stands>`. It then reaches
  "Rulings I made" through the existing Finish rule ("collect every ledger
  line containing `Ruling:`"). The re-review gives such a finding no
  ADDRESSED/NOT ADDRESSED verdict: it is not in the fixer's list of findings
  it claims to have fixed.
- **Recording a limit is a fix.** When the code cannot change and the right
  fix is to record the limit, the fixer writes it where the project keeps
  its debts and risks (its instructions say where; in lairage, arc42
  Section 11), and commits it as a `fix(<plan id>): …` like any fix. The
  re-review verifies it as it verifies any fix.
- **"Unfinished" is defined as work not done.** Each line is either work
  that someone must still do, or a question only your human partner can
  answer. Each starts with its id, as today, and says what was tried. The
  list stays exhaustive for those. That includes the re-review's new
  breakage, which stays in "Unfinished": it is work, and the chain gives it
  an owner (§ 2).
- The controller's dispatch to the fixer must not pre-sort a finding as
  "report it open". It may say that a finding needs a partner decision,
  as step 4 of the round already allows.

`executing-plans`' round gets the same two outcomes (stands with a ruling;
recording a limit is a fix), worded for its inline implementer: a fix that
records a limit has no failing test, so it is verified by the commit and
the suite, not RED→GREEN.

### 2. The close gives every work line an owner (`chaining-plans/references/close.md`)

Step 1's sort and step 2's re-plan change:

- **Repeats.** A line that repeats any other line of the phase's
  `unfinished`, or an open line of an earlier phase, is dropped (today
  only a repeated partner item is). Example: U5's "this is the open line
  U2.7 of U2, unchanged by U5".
- **A line that asks for no work** (it slipped past § 1) is not
  unfinished. If a later phase needs it, it goes to `learned`, under
  step 1's existing rules. Else it is dropped. Each such move is a ruling
  of the close, logged with `set-closing-key … rulings append`.
- **Every other non-partner line is work, and ends in one of two ways:**
  1. **Moved to a later phase,** as today, leaving the pointer
     `<id>: moved to <phase id>`.
  2. **A partner item,** when no later phase fits, or none is left. It is
     rewritten under step 1's existing rule, with the open question
     "work with no phase: do it, defer it as a debt, or drop it", and an
     interim default of "not done". It is non-blocking: it waits for the
     end of the effort, where your human partner gives it a disposition.
- **"Fits" means the phase's purpose and limits, in its Phases entry,
  contain the work.** Never move a line to a phase whose limits leave the
  work out; it becomes a partner item instead. *(Author's call.)*
- The close never does the work itself.

### 3. The record script enforces it (`chaining-plans/scripts/record.py`, `references/record.md`)

- **An unowned line is open.** In a closed phase (`replan` not null), a
  line of `closing.unfinished` that is neither a `Partner item: ` line nor
  a pointer is open. `open_items` counts it, so `pick` prints `items`, and
  `open-efforts` lists the effort. The pointer form is the one the close
  writes today: `<text>: moved to <phase id>`, matched at the end of the
  line (`Task K2.3: moved to K3`).
- **A pointer to a dropped phase is not an owner.** `open_items` counts it
  as open too. *(Builder's call, settled by the author: otherwise a drop
  would lose work again.)* When a close drops a phase, it brings back each
  line moved to that phase: it rewrites the pointer as a partner item of
  its raising phase ("work with no phase"), with the moved text.
- **The end round shows it.** `resume.md` § 5 "Read the items" reads these
  lines as well, and shows them with the partner items. Before it writes a
  disposition, it rewrites each one as a `Partner item: ` line under
  `close.md` step 1's rule, so the existing suffixes and `disposition()`
  close it, and `record.py` needs no second suffix rule. *(Author's call.)*
- `record.md` documents the pointer form and the rule, and replaces its
  shape comment "with the phase it was moved to, or 'none' and why": a
  line that needs no work is not kept (§ 2).
- `chaining-plans/SKILL.md` § "Where Things Live" (the `closing`
  paragraph: "An effort is closed out only when each item has your human
  partner's disposition") also counts unowned lines.

### 4. Small work from a partner's answer is done in place (#12) (`chaining-plans/references/resume.md`)

Today, an answer in the end round that calls for work always adds a phase
(`resume.md` § 5 "The answers"). That is the only place where partner work
adds a phase: an intent-round answer changes the intent of a phase that
exists, and a split divides one. So this path applies to the end round
only.

- **The size test:** the work touches at most a few lines of one or two
  files, needs no design decision, and needs no new test. A docs edit of
  that size is typical (U6's quality scenario).
- **Plainly small:** the agent does it in the session that took the answer,
  on `base` in the main checkout, with the project's gates run by the
  commit. This is the one exception to "never implement on `base`"
  (`resume.md` Build) and to the standing approval's "the phase's own
  branch only" (`SKILL.md`). Your human partner's answer authorizes it,
  not the standing approval. Both places name the exception. The commit subject carries the raising phase id
  (`docs(U5): …` or `fix(U5): …`). The partner item gets
  `[settled: <phase id>]`, as today. The commit id is bookkeeping: git
  holds it.
- **In doubt about the size:** ask your human partner, in the same round.
- **If the work cannot land cleanly** (a gate fails and the fix leaves the
  size test, or the tree is not clean, which Resume's step 2 already
  refuses), stop and report it to your human partner, who is present.
  Do not add a phase on your own. *(Author's call.)*
- **Larger:** a new phase, as today.
- This path exists only where your human partner gave the answer. The close
  never uses it (§ 2).

### 5. `set-phases` keeps what it does not own (#13) (`record.py`, `record.md`)

- **For a phase id that already exists, `set-phases` keeps its `closing`
  as the record holds it.** That is the rule `set-closing-key` already
  follows for keys it does not touch: each key has one writer. If the
  value file's `closing` for an existing id differs from the record, it
  refuses: `record set-phases: <id>: closing differs from the record;
  set-phases does not write closing`, and writes nothing. A new id takes
  its `closing` from the file.
- **"Differs" is JSON equality** of the parsed values, so key order and
  whitespace do not matter. Null against a set `closing`, either way, is a
  difference and refuses. A caller copies each existing phase's `closing`
  from a fresh read into the value file, as `record.md` already says.
  *(Author's call.)*
- **A phase that leaves the array keeps its `closing` too.** A split
  removes the split phase (`K2`) and adds new ids (`K2a`, `K2b`, …), and
  its first part takes the split phase's `closing` (`record.md`). So for
  each id that leaves, if its `closing` in the record is not null, exactly
  one new id in the file must carry that same `closing` (JSON equality).
  Every other new id must have a null `closing`. Else `set-phases`
  refuses: `record set-phases: <id>: its closing must pass whole to one
  new phase`, and writes nothing.
- **A merge** first joins the absorbed phases' `rulings` and `unfinished`
  into the kept phase with `set-closing-key … append`. Then it clears each
  absorbed phase's `closing` with `record.py set REC <id> closing --value
  null`. Then `set-phases` removes the absorbed phases. The kept phase's
  `closing` in the file matches the record. `record.md`'s merge rule says
  this order.

### 6. Issues are recorded at the start and closed when the work lands

- **Recorded in the spec.** When the work starts from GitHub issues,
  `brainstorming` writes a line `**Issues:** #12, #13, #14` right after the
  spec's title (as this spec does). The numbers are those of the repo that
  `gh` resolves from the working tree (`gh repo view --json nameWithOwner`),
  the repo the issues were read from. An issue of another repo is written
  in full, `owner/repo#n`, and is never closed. *(Author's call: it keeps
  the agent off repos your human partner does not own.)* In a chain, Create puts each issue on
  the Phases entry of the phase that completes it, as an `**Issues:**`
  line. Each phase's design copies its entry word for word, so the line
  reaches that phase's spec.
- **Closed in `finishing-a-development-branch`,** the one place every plan
  passes through, chained or not (Resume's missed git ops also invoke it).
  After Option 1's merge and the push of `base`:
  1. Read the plan's `**Spec:**` line, then the spec's `**Issues:**` line.
     No plan, no spec or no line: nothing to do.
     - **Finishing learns the plan from its caller.** Today it gets no plan
       path. `subagent-driven-development` and `executing-plans` name the
       plan when they invoke finishing, and chaining-plans' missed git ops
       name the phase's `plan`.
     - **A spec with a `## Phases` section is an umbrella.** Read only the
       `**Issues:**` line of the entry `### <plan id>: …` (the plan id is
       the phase id), never the umbrella's top line. A phase whose `spec`
       is the umbrella would otherwise close every issue of the effort at
       its first merge.
  2. For each issue, compare its ask with what the merged work did.
  3. **Fully solved:** close it with `gh issue close <n> --comment`, naming
     the commits. Your human partner chose that the agent closes on its
     own, with no question.
  4. **Partly solved:** comment on what is done and what is left, and leave
     it open.
  5. Report each issue and what happened to it.
- **Option 2 (PR):** the PR body carries `Closes #<n>` only for each issue
  the PR fully solves, and GitHub closes it at the merge. A partly solved
  issue is named in the body without `Closes`.
- **Options 3 and 4:** nothing is closed.
- **If `gh` is missing or not signed in,** report the issues that were not
  closed, and go on. The merge is not undone. *(Author's call.)*

## Approaches considered

- **More fix rounds.** Rejected: each round has leftovers of its own (Intent).
- **New labels for line kinds** (`Action: <owner>`, `Moved:`, a
  `[done inline]` suffix), or a structured line, or separate lists.
  Rejected: they sit beside the existing terms instead of meshing with
  them, and B and C need a schema migration.
- **The close fixes small work inline** (#12 point 4, #14 point 3).
  Rejected: the close runs after the merge menu, outside the reviews and the
  standing approval.
- **For #13: a stale-file hash, or a narrow `add-phase` command.**
  Rejected in favor of the one-writer rule (§ 5), which matches how
  `set-closing-key` already works and needs no new command.
- **Chosen:** the design above, which uses only existing terms and places.

## Constraints

- Private fork: change skills directly; no upstream PR (AGENTS.md).
- Bump the version with `scripts/bump-version.sh` before the push that
  changes plugin content.
- Tests: `tests/chaining-plans/test-record-commands.sh` and the text tests
  beside it cover `record.py` and the reference wording.

## Left to the builder

- The exact wording of each changed paragraph, in the voice of each file.
- Where in `brainstorming`'s "Where it goes" the `Issues:` line rule sits.
- Test cases for `record.py`: the unowned-line rule, the pointer match, and
  each `set-phases` refusal.
