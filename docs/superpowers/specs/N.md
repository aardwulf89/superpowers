# N: A phase is cut for size on measured evidence

**Issues:** #17

## Intent and the why

In a `chaining-plans` Resume, the Plan stage of phase W2b (effort W, in
Lairage) reached the Scope Check of `writing-plans`: "If that phase is too
big for 1 plan, ask your human partner: the cut is theirs." The agent
judged "too big" after it mapped the code and before it designed anything.
Its grounds were the count of mechanisms that content lacked, which is
novelty, not size. It asked the cut in one question whose premise was its
own judgment. The option "one plan" carried "about 15 to 20 tasks" and a
"high risk of running out of context", and no task breakdown backed
either claim. The partner picked three parts, and `set-phases` recorded
all three before any part was designed.

Three defects in the skills made this possible:

1. The Scope Check runs before there is anything to measure.
2. "Too big" has no stated purpose, so nothing defines it. The limit is
   one session's context, and a build that overruns it is not lost:
   Resume's `cut-off` row resumes it in a new session. An extra cut costs
   a new Plan stage that maps the same code again, a new close, and
   dependents fixed to parts that nobody has sized.
3. The question split the decision wrongly. Whether a cut is needed is a
   fact, so it is the agent's, and it needs evidence. The partner cannot
   check that premise, so "the cut is theirs" was nominal.

The partner's attention is the scarce resource of an effort: 1 sitting,
then a long unattended run (`chaining-plans` § Overview). A cut for size
is a technical call. It must not stop the run.

## Goals

- Inside an effort, a cut for size is the agent's call, made with no
  question to the partner, and reported to the partner with its numbers.
- The agent judges size only from the phase's written design and task
  outline, never before.
- Every number in that judgment has a source: a script prints the sizes
  of the effort's done phases; the agent's own outline gives the
  phase's size.
- A cut peels off one part, the tasks of this session. The rest stays 1
  phase, sized in its own session.

## Non-goals

- A fixed size threshold. Projects differ too much.
- A script that applies a split (`record.py peel`). The `set-phases`
  rules cover a split, and the W2b agent applied them correctly by hand.
  Add the script only if a session gets a split wrong.
- A cheap merge of parts outside a close (#17's fix 5). A peel leaves
  the rest untouched, so the cost that fix addressed does not arise.
- Changes to how the brainstorm cuts an effort into phases.

## Anti-goals

- A question to the partner about size in the middle of a run.
- A size figure that no script output or written outline backs.
- A cut into more than 2 parts at one time.

## Constraints

- Incremental disclosure: the trigger lines in `writing-plans` stay
  short, and the procedure lives in a reference that only a session that
  measures loads.
- Every changed line of skill text passes the STE vale style of
  `~/Projects/lairage/.vale.ini`, gated by `scripts/ste-changed.py`.
- `record.py` stays read-only for the new subcommand.

## Approaches

- **A. A trigger line and a reference.** The measure is prose: the agent
  counts the done phases' tasks files by hand. Cheap, but it leaves
  #17's root in place: an agent asked for a baseline estimates it.
- **B. A plus `record.py peel`.** Scripts the split mechanics. It pays
  for a failure that did not happen, and the split is the most complex
  write in `record.py`.
- **C. The procedure inline in Resume's Plan stage.** No new file, but
  `resume.md` (496 lines) loads in every session.
- **D. A plus a read-only `record.py size`.** The baseline comes from
  a script, so it is exact; the agent counts only its own outline, which
  the ruling quotes.

**Picked: D.** #17 failed on the number, not on the split mechanics. D
closes that gap at the lowest cost, and it matches the fork's pattern:
mechanical facts come from scripts (`next-spec-id`, `review-package`,
`task-brief`).

## The design

### 1. `record.py size REC` (new, read-only)

For each phase whose state is `done`, in array order, it reads the tasks
file `<plan>.tasks.json` at the record's `base` (`git show
<base>:<path>`). For each task it parses the `json:metadata` fence of
`description`. It prints 1 line per done phase:

```
<id> tasks=<n> files=<n> frontier=<n> unknown=<n>
```

- `files`: the count of distinct paths across all tasks' `files`.
- `frontier`: the count of tasks whose `modelTier` is `frontier`.
- `unknown`: the count of tasks with no metadata fence, or no
  `modelTier`. The script never guesses a tier.
- A done phase with no `plan`, or no tasks file at `base`:
  `<id> no tasks file`.
- No done phase: it prints `none`.

It uses `phase_state` for the state, so it obeys the same rules as the
other subcommands. `record.md` § Commands documents it.

Example, effort W in Lairage, computed by hand from its tasks files:

```
W1 tasks=4 files=26 frontier=0 unknown=0
W2a tasks=5 files=43 frontier=4 unknown=0
```

W2b1's plan measures `files=33 frontier=1`: well inside W2a on both
measures. The whole W2b was never outlined, so whether it needed a cut
at all is unknown; that is the gap this spec closes.

### 2. The trigger (`writing-plans` § Scope Check)

The paragraph becomes:

> A spec with a `## Phases` section is planned 1 phase at a time. If
> `chaining-plans` gave you a phase id, plan that phase only. Before you
> write the plan file, draft the phase's design and its task outline
> (each task's heading, files and tier, with no steps), then follow
> `chaining-plans`' `references/size.md`. If you have no phase id, stop,
> and invoke `superpowers-extended-cc:chaining-plans` (`create`). If a
> spec with no Phases section is too big for 1 plan, ask your human
> partner: the cut is theirs. Never cut it yourself.

Line 388 ("Do NOT ask the user questions during write-plan") gains the
exception it lacks: the Scope Check question for a spec with no Phases
section.

### 3. The procedure (`chaining-plans/references/size.md`, new)

About 40 lines, in this order:

1. **Measure.** Run `record.py size REC`. Count the outline: distinct
   files and frontier tasks.
2. **Judge.**
   - No done phase has a size (output `none`, or every line `no tasks
     file`): do not cut. With no baseline, a cut rests on a guess, and an
     overrun is recoverable.
   - The baseline is the largest `files` of any done phase, and the
     largest `frontier` of any done phase, each taken on its own. They
     can come from 2 different phases.
   - If any done phase prints `unknown` above 0, or the outline has a
     task with no tier, drop `frontier`: compare on `files` alone. A
     missing tier reads as 0, which would make the baseline look small.
   - Cut only if the outline is larger than the baseline on every
     measure that is compared. Otherwise plan the phase whole.
3. **Check that the cut is technical.** Each part stays inside the
   phase's Purpose, Limits and Decided lines, and the cut does not change
   what the partner sees work first. If a cut fails this check, do not
   cut: plan the phase whole, and say why in the ruling.
4. **Choose the part.** The first part is the tasks of this session: a
   set from the outline, closed under `blockedBy`, that lands on its own
   (every gate passes, and no behavior is moved halfway). Take the
   largest such set that is within the baseline on every compared
   measure. Every other task goes to the rest.
5. **Write the split.** It is an ordinary split of `references/record.md`
   § `set-phases`, with 2 parts, the part and the rest, and it follows
   every rule there: the ids, the `closing`, the pointers, the
   dependents (each depends on both parts), and the Phases section (the
   old entry's words, divided, with nothing added). The rest depends on
   the part. `size.md` restates none of these rules; it points to them.
   Commit on `base`: `docs(<id>): split <id> into <part> and <rest>`.
6. **Plan the part.** From here on, this session's phase is the part.
   Its id is the plan id, and its tasks are `<part id>.1`, `<part id>.2`, ….
7. **Log the judgment** with the Plan stage's rulings, cut or not:
   `Size: <id> outline files=<n> frontier=<n>; baseline files=<n> (<id>)
   frontier=<n> (<id>) (record.py size); <cut into <part> and <rest> |
   kept whole: <reason>>`. When `frontier` is dropped, the line says
   `frontier not compared: <n> tasks with no tier`.

### 4. Resume (`chaining-plans/references/resume.md`)

The Plan stage gains 1 sentence: if `writing-plans` cut the phase, this
session's phase is the part from that point on; `set` `plan` on the part.
`SKILL.md`'s reference table gains the `size.md` row.

## Calls I made (the builder's, marked)

- The "both measures" rule leans toward keeping a phase whole, because
  an overrun is recoverable and an extra cut is not free.
- The judgment is logged even when it keeps the phase whole, so the
  partner sees the numbers each time and can calibrate the rule.
- The outline lives in the agent's working context, not in a file: a
  file named for the phase id would need a rename after a cut.
- The baseline takes each measure's maximum on its own, so 2 phases can
  supply it. No tie-break rule is needed.
- A missing tier drops the `frontier` measure instead of reading as 0.
  `modelTier` exists only where model routing is set up.
- A peel is an ordinary split under `record.md`'s `set-phases` rules,
  with no exception. Each dependent depends on both parts, which is
  stricter than "on the rest" and needs no new rule.

## Left to the builder

- The exact wording of `size.md` and of the changed lines, inside the
  STE gate.
- Test layout: `tests/chaining-plans/test-record-commands.sh` gains the
  `size` cases (a done phase with metadata, one without, no done phase,
  no tasks file); text tests check the Scope Check paragraph, line 388's
  exception, `size.md`'s steps and Resume's sentence.
