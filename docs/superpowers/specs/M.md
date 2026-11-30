# M: One spec contract for one plan or many

**Issues:** #15

## Intent

The fork grafted `chaining-plans` onto a workflow that had one path:
brainstorm → spec → plan → build. To leave the parent skills alone, the
graft added a second sitting with the partner (Create) after the brainstorm,
and a second design cycle (a phase spec, then a plan) inside each phase. No
skill says how the two levels divide the work. So:

- Brainstorming writes the only spec it knows, a spec for one plan. When
  the partner chains it, it becomes the umbrella. How deep each phase is
  designed is whatever the brainstorm happened to write. In Lairage spec V,
  phase 1 got a full design and phase 2 got a stub. Fleshing out phase 2
  then changed phase 1's guard (`e9cc875`, `01e4e85`).
- Create's sitting decides intent a second time and cuts the phases again.
  In V it re-split phase 1 for size. The brainstorm had already written
  its own Phases section in another format.
- The umbrella designs up front anyway. Before their Phases sections,
  Lairage umbrellas run 165–341 lines, mostly technical design. H's §7 has
  one design subsection per phase. Each phase session then writes a phase
  spec (60–430 lines) and a plan (90–640 lines), alone, in one session. The
  phase spec redesigns over the umbrella.
- Brainstorming's gate allows only `writing-plans`. `writing-plans`' Scope
  Check says a big spec "should have been broken into sub-project specs
  during brainstorming". The skills tell three different stories.

Root cause: the workflow has one kind of document (the spec) and one cycle
(spec → plan). An effort runs that cycle at two levels, and nothing defines
what each level must hold.

## Goals

- One contract for every spec, whether it has one part or several. A spec
  holds the partner's decisions, complete enough that its builder never has
  to go back to them. In a spec with several parts, each part meets this
  test on its own. Its builder can have the results of the parts before it.
- One sitting with the partner per spec: the brainstorm. It settles the cut
  into parts and every part's decisions before approval.
- One design document per phase session: the plan.
- Every parent-skill edit is a trigger line. The procedure lives in a
  reference that loads only when the work needs several plans.

## Non-goals

- The split rule (which cuts are sound). J tried that and was reverted.
  This spec takes no position on it.
- Cost advice for phases (#16).
- Changes to Close's behavior, to the record's commands, or to how a phase is built,
  reviewed or merged.
- Re-cutting or re-designing efforts already in progress.

## Anti-goals

- A brainstorm that runs longer for single-plan work. Brainstorming
  sessions that never need several plans must read no new text beyond the
  trigger lines.
- A second owner for any rule or format. Each one is written in one file,
  and every other file points to it.
- Technical design that freezes a guess. Design that depends on what an
  earlier part finds must wait for that part.
- Breaking the efforts in progress in Lairage (D, K, Q, U and others).

## Approaches

1. **One contract, applied per part (picked by the partner).** The
   brainstorm is the only sitting and cuts the work with the partner. Each
   part separates what is decided from what is proposed. Phases write no
   specs of their own. Create becomes mechanical.
2. **An umbrella that holds intent only, plus a spec per phase** (the
   chain's original model). Rejected: the partner can't judge intent
   without enough design depth. In V, designing phase 2 changed phase 1's
   intent, and brainstorms design anyway (H §7).
3. **A cutting stage that always runs after approval.** The brainstorm
   stays blind to phases. Rejected: intent gaps would surface after
   approval, which is V's failure moved one step later.
4. **Create's sitting inside the brainstorm, with the two-level cycle
   kept.** Rejected by the partner as a patch on the graft.
5. **A brainstorm per phase.** Rejected by the original chaining-plans
   spec: it pulls the partner in for every phase and loses the whole view.

## Design

### The contract (all specs)

A spec is approved when a builder could plan each of its parts without
going back to the partner. A spec with no parts is one part. In a spec with
several parts, a part may leave out only:
- technical detail that the builder can settle on their own, and
- design that depends on facts an earlier part will find. The part names
  that earlier part and the question in its **Waits on** line.

It may never leave out a decision of the partner's: what a part is for, its
limits, a preference, or a rule that cuts across parts.

**Deferred decisions (my call).** A partner decision that needs facts an
earlier part will find may be deferred, but only explicitly, and only with
the partner's agreement in the conversation. The part's entry writes it as
`deferred: <question> (after <phase id>)`. Create seeds it into that
phase's `partner_questions` and sets `needs-partner`, as it does today.
Resume's Intent round asks it. What V did, a silent "its plan decides",
stays forbidden.

**Decided vs proposed.** Each part splits into two lists:
- **Decided:** the partner's decisions, whether about intent or about
  technique they chose. These bind.
- **Proposed:** design the brainstorm worked out but the partner didn't
  decide. A phase may depart from a proposal with a logged ruling. This
  keeps the brainstorm's research without freezing it.

### `brainstorming/SKILL.md` (two edits, no other change)

1. **Size the Work.** Add a third row to the table:
   `| Several plans | read references/several-plans.md before you write |`.
   Delete the paragraph "If this is really several independent projects,
   say so, agree on an order, and brainstorm them one at a time." The row
   replaces it.
2. **HARD-GATE**, last sentence. A spec with parts goes to
   `superpowers-extended-cc:chaining-plans` (`create`). Every other spec
   goes to `writing-plans` as it does today. "No other skill" stays true
   for each case. Step 4 of the opening ordered list ("Invoke the
   superpowers-extended-cc:writing-plans skill") changes in place to match
   (my call). It shares the +2-line budget.

No other line changes. The builder check paragraph, the Written Design list
and `builder-check-prompt.md` stay as they are.

### `brainstorming/references/several-plans.md` (new)

This is the only owner of the procedure and of the parts format. It
covers, tightly:

- **When:** the brainstorm (or the partner) finds that the work needs more
  than one plan. Truly independent projects, with no shared decisions and
  no cross-cutting rules, still get separate brainstorms, one at a time.
  Work whose parts share decisions gets one spec with parts.
- **The cut** is made with the partner, in the conversation, before the
  doc. For each part, give an id, a title, what it builds, its limits,
  `depends_on` and `waits_on`. Phase ids are the spec's letter plus a
  number in work order (`M1`, `M2`). The spec's first save fixes the
  letter, so the ids are known when the doc is written.
- **The contract,** per part, as above. Before approval, check each part
  against it. A part with an open decision is not ready.
- **Carried items and `base`.** These questions move here from Create
  step 3: run `record.py carried` by its absolute path
  (`../chaining-plans/scripts/record.py`). Ask about each item in the
  conversation: adopt it into a part, carry it again, or drop it. If the
  main checkout is not on the default branch, ask which branch is `base`.
- **The format:** a `## Phases` section, which keeps the existing heading
  so in-progress efforts and their tools still read it. It holds an
  "Across phases" line, then one entry per part with the fields Purpose,
  Limits, Decided, Proposed, Depends on, Waits on and Issues. "Decided"
  holds `deferred: …` entries too. A final `**Carried:**` line records each
  carried item's disposition, for Create to apply. A `**Base:**` line
  appears only when `base` is not the default branch (my call), so a
  Create that runs in a later session (`create <spec path>`) still needs no
  question. "Decided" replaces Create's "Answers" field.
- **The builder check:** one dispatch of `builder-check-prompt.md` over the
  whole spec. One extra line in the dispatch tells the reviewer to judge
  each part on its own against the contract, and to report its questions
  per part. Its piles are sorted as the skill already says.

### `writing-plans/SKILL.md`, Scope Check

Replace the paragraph with one rule. A spec with a Phases section is
planned one phase at a time, through `chaining-plans`. If a spec without
one looks too big for one plan, ask your human partner, because the cut is
theirs. Never cut it yourself. Nothing else in `writing-plans` changes.

### `chaining-plans`

- **`references/create.md`** becomes mechanical. It drops steps 1–3 (draft,
  questions, sitting). It reads the approved Phases section, finds `base`,
  checks for an existing effort, links existing plans (the rules stay),
  checks `.superpowers/` is ignored, writes the record (seeding
  `partner_questions` and the status from `deferred:` entries), applies the
  `**Carried:**` dispositions, commits and hands over. It reads `base`
  from the `**Base:**` line, else from the default branch. Each phase's `spec`
  is set to the umbrella. The record's `learned` seed stays as it is (K).
  The Phases format is no longer written out here; Create points to
  `several-plans.md`. Create on a spec with no Phases section invokes
  `brainstorming` on that spec. Create's step tasks shrink to match.
- **`references/resume.md`:**
  - The Design stage goes. Every new phase arrives with `spec` set to the
    umbrella, so the existing rule ("Design, only if no `spec`") already
    skips it. A record with a null `spec` (an older effort) uses the
    umbrella too. No phase spec is written.
  - The Plan stage takes over the Design stage's partner-item duties. The
    plan opens with the phase's technical design: interim defaults of the
    open partner items that bear on it, and departures from Proposed lines
    as logged rulings. An item that changes the phase's intent still goes
    to `partner_questions` and starts the Intent round.
  - The plan review that `writing-plans` already runs replaces the builder
    check of the phase design.
  - A phase that already has a committed phase spec keeps using it.
  - Resume writes the partner's later answers into the entry's "Decided:"
    line, or into "Answers:" in an older entry. Edit every line that
    depends on the field's name.
- **`SKILL.md`:** in the Overview, Create stops being "the intent sitting".
  "Where Things Live" stops describing phase specs as something new phases
  write. Change the Red Flag "The intent sitting replaced it" to "The
  approved spec replaced it". Keep the standing approval, the routing and
  the ids.
- **`references/record.md`:** the split rules that name "the split phase's
  design" read the umbrella for new efforts. Change only the lines that
  depend on phase specs.
- **`references/close.md`** (text only, no change in behavior; my call).
  Close keeps sending a later phase's technical changes to `learned`, and
  never edits the umbrella. The approved spec stays as it was approved.
  The Plan stage reads `learned` and the done phases' `closing.learned`
  as overriding stale Proposed lines, and logs each departure as a ruling.
  Fix close.md's lines that name the Design stage, that set `spec` to null
  "so that its Design stage runs", or that say the umbrella "holds intent
  only". Under M, the umbrella holds intent plus Proposed design.

**Scope of the edit lists (my call).** The lists above name each
behavior change. Beyond them, edit every line in these skills that the
change makes false, and nothing else.

### Tests

- Update the text tests that pin Create's sitting or the Design stage:
  `tests/claude-code/test-chaining-plans-create.sh`,
  `tests/chaining-plans/test-resume-text.sh`,
  `tests/chaining-plans/test-close-text.sh`,
  `tests/chaining-plans/test-effort-learned-text.sh`, and the task-list
  tests that name Create's step tasks.
- Add one text test:
  - brainstorming's Size the Work has the row and the pointer;
  - the gate names `chaining-plans` for a spec with parts;
  - `several-plans.md` holds the Phases format;
  - `create.md` holds no copy of that format;
  - the old "several independent projects" and "sub-project specs" lines
    are gone.
- The skill-size check is disabled (`d4c1c44`). Brevity is still a goal,
  but no test enforces it.

## Constraints

- Skill text is exact and brief. Write in the fork's STE style. The
  `vale` gate stays clean on the lines you change.
- Each parent-skill edit is a trigger, not a procedure.
- Version bump with `scripts/bump-version.sh` (`+aardwulf.N`).

## Left to the builder

- The exact wording of each edit, inside the budgets above: brainstorming
  +2 lines net at most, and Scope Check no longer than today.
- The exact text of the builder-check dispatch line.
- How Create's step tasks are retitled.
- Whether Resume's Design stage section is removed or shrunk to a
  pointer for older records, as long as an older record runs.
