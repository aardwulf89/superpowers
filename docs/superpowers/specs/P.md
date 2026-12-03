# P: Executing-plans defers design questions to the end of the run

## Intent

An executing-plans run must not stop mid-run to ask the human partner a
design question. It builds the principled answer, keeps going, and hands
the question over at the end, where it can still be reversed.

Why: in nice9 plan X6b, Task X6b.2 stopped the run twice for a design
decision. Mid-task, executing-plans offers only two routes: rule and
continue (`skills/executing-plans/SKILL.md:38-44`, `:283-288`), or stop
under one of the four stops (`:46-50`). Nothing parks a question for the
end. Its deferred-findings round takes in only the final review's
`minor (deferred)` lines (`references/deferred-findings.md:6`).
Subagent-driven-development reaches the end through its per-task reviewer,
which executing-plans does not have.

## Goals

- A question that the executor would put to its human partner, outside
  the four stops, never stops the run.
- That question reaches the human partner at the end, under "Unfinished",
  with the answer already built.

## Non-goals

- writing-plans, subagent-driven-development and nice9 do not change.
- The four stops do not change.
- Rulings stay the executor's own calls.

## Decisions

- **D1. Build now.** On a mid-task design decision, the executor builds
  the principled answer, commits it, and records the decision for review
  at the end. Rejected: park the decision and ask at the end. Why: the run
  finishes with working code, and a reversal is one commit of rework.
- **D2. Scope.** Only executing-plans changes. Rejected: also changing
  subagent-driven-development. Why: nothing is wrong with it, so it is out
  of scope.
- **D3. Principled, not smallest.** `SKILL.md:285`, "Rule on the smallest
  change that satisfies the spec", becomes "Rule on the principled change
  that satisfies the spec". Rejected: "smallest". Why: your human
  partner's call.
- **D4. No new list.** The final message gets no new list. Rejected: a
  separate "Decision for you" list. Why: your human partner denied it. The
  existing channel already does the job.
- **D5. The deferred channel.** The decision becomes a deferred ledger
  line, written in the same task. The existing deferred-findings round
  reports it under "Unfinished", with its question. Rejected: none
  offered.
- **D6. Trigger.** The rule covers anything the executor would ask its
  human partner that is not one of the four stops, including plan text
  that says to stop or report (X6b.md:157). Rejected: only decisions that
  the plan or spec assigns to the human partner. Why: that misses the
  executor deciding by itself to ask, which was X6b.2's second pause.
- **D7. Its own prefix.** The ledger line is
  `Task <id>: decision (deferred): <question> — built: <answer> — <why>`.
  Rejected: reusing `minor (deferred)`. Why: the round's three outcomes
  for a minor (fixed, stands, recorded) either change the item or close
  it. A decision must stay open, with the code as built.

## Changes

1. `skills/executing-plans/SKILL.md`, next to "Rulings, not stalls"
   (`:38-50`): add the D6 rule. Anything you would ask your human partner
   that is not one of the four stops: build the principled answer, commit
   it, ledger the D7 line, and continue.
2. `skills/executing-plans/SKILL.md:285`: apply D3.
3. `skills/executing-plans/references/deferred-findings.md`: the round
   also reads `decision (deferred)` lines. Each goes under "Unfinished",
   with its question. The code stays as built: the round does not fix it,
   let it stand, or record it.

## Open decisions

None.

## Left to the builder

- The exact wording and placement of each change.
- Whether to add a Common Rationalizations row, and the process diagram
  label.
