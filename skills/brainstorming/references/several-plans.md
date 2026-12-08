# Several Plans

When the work needs more than one plan, read this. Independent projects,
with no shared decisions and no cross-cutting rules, get separate
brainstorms, one at a time. Work whose phases share decisions gets one
spec with a Phases section. This brainstorm is the only sitting for it.

## 1. Cut the work

Make the cut with your human partner, in the conversation, before you
write the doc. For each phase, give:
- an id: the spec's letter plus a number in work order (`K1`, `K2`). The
  doc's first save fixes the letter, before you write any entry.
- a title
- what it builds, and its limits
- what it depends on: the phases whose code it builds on
- what it waits on: each question that an earlier phase must answer
  before this phase can be designed, and the phase that answers it.

A split for size is your human partner's call.

## 2. Hold each phase to the contract

Each phase passes the builder test on its own. With the results of the
phases before it, a builder can plan it without going back to your
human partner. A phase can leave out only:
- technical detail that the builder can settle alone
- design that depends on facts an earlier phase will find. Its
  **Waits on** line names that phase and the question.

A phase never leaves out a decision of your human partner's: what it is
for, its limits, a preference, or a rule that cuts across phases.

**Deferral.** Some decisions of theirs need facts that an earlier phase
will find. Defer such a decision only explicitly, and only with your human
partner's agreement in the conversation. Write it as
`deferred: <question> (after <phase id>)`. "Its plan decides" is not a
deferral. A deferral waits on an earlier phase. If no earlier phase's
facts bear on a decision, ask it now. If your human partner hands it to
the builder, write that in Decided (`<question>: the builder's call`).
That is not a deferral.

**Decided** holds their decisions, about intent or about a technique they
chose. These bind. **Proposed** holds design that you worked out and they
did not decide. A phase can depart from a proposal, with a logged ruling.

Before you hand over the doc, check each phase against the contract. A
phase with an open decision is not ready.

## 3. Carried items and base

Run `record.py carried` by its absolute path. The script is
`../chaining-plans/scripts/record.py`, relative to this skill's base
directory. Each entry is a partner item that an earlier effort carried
past its end. Check each item against `base`, and recommend 1 of 2: adopt
it into a phase (name the phase), or drop it as moot, with the evidence
(done in a commit, superseded, or the code it names is gone). Never drop
an item on its worth: for an item that should not be done,
adopt it with "no" as its answer in that phase's Decided line. Show the recommendations in the conversation. Your
human partner's assent, in any words, approves them, and their
corrections replace single ones. Never offer to carry it again. If your
human partner asks to, it stays carried. Write an adopted item into its
phase's entry: its answer in Decided, or its work in Purpose or Limits.
If it prints `[]`, skip this.

If the main checkout is not on the default branch, ask which branch is
`base`: the branch every phase merges into.

## 4. The format

Append this section to the spec, with one `###` entry per phase:

```markdown
## Phases

The order below is the order of work. Each phase gets its own plan,
branch and session.

**Across phases:** <rules that cut across phases, every standing rule of
your human partner's included; or "none">

### K1: <title>

- **Purpose:** <what this phase builds and why>
- **Limits:** <what it does not do, and which phase does>
- **Decided:** <each decision of your human partner's about this phase,
  in their terms; `deferred: <question> (after <phase id>)` for one they
  put off; or "none">
- **Proposed:** <design you worked out that they did not decide; or
  "none">
- **Depends on:** <phase ids, or "none">
- **Waits on:** <for each question: the phase that answers it, and the
  question; or "none">
- **Issues:** <the issues this phase completes, or "none">

**Carried:** <one line per item that `record.py carried` printed:
`<record path>` `<phase id>`: <item, exactly as printed> → adopted by
<phase id> | carried | dropped; or "none">

**Base:** <branch>
```

If `base` is the default branch, leave out the `**Base:**` line. Put each
issue of the spec's `**Issues:**` line on the one phase that completes it.

## 5. The builder check

Run the one dispatch that SKILL.md describes, over the whole spec. Add
this line to its prompt:

```text
The document has a Phases section. Judge each phase on its own: with the results of the phases before it, could you plan it without asking the author? Report your questions under each phase's id.
```

## 6. After approval

The gate invokes `superpowers-extended-cc:chaining-plans` (`create`). Do
not invoke `writing-plans`. Create asks nothing about the phases, so the
section must hold all it needs.
