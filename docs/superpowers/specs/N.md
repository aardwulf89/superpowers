# N: The Plan stage never cuts a phase for size

**Issues:** #17

## Intent

In effort W (Lairage), the Plan stage of W2b judged the phase "too big",
before any design, and asked the partner to cut it on an invented size
("about 15 to 20 tasks", "high risk of running out of context"). The
partner picked a three-way cut.

The premise was false. Measured controller context, whole session (Resume
to close), 1M window, no compactions:

| Phase | Tasks | Files | Frontier | Peak |
|---|---|---|---|---|
| W1 | 4 | 26 | 0 | 408k |
| W2a | 5 | 43 | 4 | 522k |

Implementers and reviewers start fresh per task, so a phase's size grows
only the controller's context and the final review's diff. A cut costs a
repeated session start (~107k) and Plan stage (~150-200k), a close and a
partner review. No evidence shows a gain.

The partner sets intent in the brainstorm and in the re-plan of each
close. A cut for size in the middle of a run has no grounds.

## Goals

- Inside an effort, `writing-plans` plans the whole phase it is given.
- A spec with no Phases section that is too big for 1 plan still goes to
  the partner: that cut decides whether the work becomes an effort.
- `writing-plans` names that question as the one exception to "Do NOT ask
  the user questions during write-plan".

## Non-goals

- A size measure, a threshold or a context log. No evidence supports a
  rule; real trouble (a compaction, a bad review) reaches the partner in
  the review between sessions.
- Changes to splits at the brainstorm or at a close.

## Approaches

Considered and dropped, with the partner: a measured cut by the agent
(a `record.py size` baseline and a two-way peel), and a peak-context guard.
Both rested on the premise that the data refutes. Picked: remove the cut.

## The change

- `skills/writing-plans/SKILL.md` § Scope Check: drop "If that phase is
  too big for 1 plan, ask your human partner: the cut is theirs." Add that
  the plan covers the whole phase, whatever its size.
- `skills/writing-plans/SKILL.md`, the "Do NOT ask the user questions
  during write-plan" line: add the exception of the Scope Check for a spec
  with no Phases section.
- `tests/several-plans/test-writing-plans-text.sh`: pin the new lines.
- Each changed line passes `scripts/ste-changed.py`.
