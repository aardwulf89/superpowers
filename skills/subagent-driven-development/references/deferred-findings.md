# The Deferred-Findings Round

Part of superpowers-extended-cc:subagent-driven-development. The final
whole-branch review's fix wave and its scoped re-review are done.

Every finding that the run deferred is still open work:

- Minor findings;
- out-of-scope observations;
- findings parked at the cap;
- the residuals of the final whole-branch review.

The ledger holds them. If the final whole-branch review triaged deferred
findings, it ordered them. It did not close them.

Dispatch ONE fix subagent with the ledger, not one fixer per finding. Use
the most capable available model (SKILL.md § Model Selection).

Do not tell the fixer to report a finding open. Do not sort the findings
into "fix" and "leave" yourself. The fixer decides, by instructions 3 to 5
below. The one exception is a finding that needs a decision only your human
partner can make: you may say so (instruction 6).

The dispatch carries:

- the ledger path;
- the plan path;
- the workspace's report files, for detail;
- a report-file path (`<workspace>/deferred-findings-report.md`), with
  the report contract;
- these instructions:
  1. Read the whole ledger. A finding is open if no later line shows it
     fixed. A parked finding whose ruling says the code stands is not
     open.
  2. List each open finding in the report file.
  3. Fix the open findings. Commit subjects carry the plan id
     (`fix(<plan id>): …`).
  4. Stands: if a finding needs no work (the code is right as it is),
     do not change code for it. Report it as standing, with the reason.
     You, the controller, then write the ledger line
     `<id>: parked — <finding> — Ruling: <why it stands>`.
  5. Record the limit: if the code cannot change and the right fix is to
     record the limit, write it
     where the project keeps its debts and risks (the project's
     instructions say where), and commit it as `fix(<plan id>): …` like
     any fix.
  6. If a fix needs a decision that only your human partner can make, do
     not guess. Report that finding open, with the question.
  7. Re-run the tests that cover the amended code.
  8. Append the fix report to the same report file, and return the short
     contract. Its list of findings it claims to have fixed holds the
     fixed findings and the recorded limits, and no finding that stands.

If the fixer made no commits, skip the re-review. Else, check that the fix
report holds the covering tests, the command it ran and the output. Then
run exactly 1 scoped re-review of the round, with
[re-review-prompt.md](../re-review-prompt.md):

- Make its package with `bash scripts/review-package PLAN_FILE FIX_BASE HEAD`,
  over the fix range of the round. Run the script by its absolute path,
  from the working tree you execute in.
- Give the findings that the fixer claims are fixed (instruction 8) as
  the findings list, and the plan file as the brief. A finding that
  stands is not in it: it gets no verdict.

The re-reviewer gives each finding a verdict: ADDRESSED or NOT ADDRESSED.
It flags new breakage in the fix diff only.

**After the round,** append to the ledger:
`Deferred findings: round 1/1 (<X> addressed, <Y> open — <finding one-liners>; commits <a7>..<b7>)`

Never fix findings yourself in the controller session. Your context stays
clean for coordination, and a controller fix skips review.

There is no second round. Only the 4 things that stop a running plan (top
of SKILL.md) stop you here.

Put every finding that the re-review leaves NOT ADDRESSED, every finding
the fixer reported open for your human partner, and any new breakage the
re-review flags, in your final message under "Unfinished", after "Rulings
I made". A finding that stands is a ruling, not an Unfinished line.

"Unfinished" holds
work that someone must still do, or a question only your human partner can answer.
Start each line with the id it concerns: the task id, or the plan id for
a branch-wide finding. Say what was tried. The list is exhaustive for
those lines, and it includes the re-review's new breakage: if the round
left such work or such a question, the list holds it.

Then continue with Finish in [final-review.md](final-review.md).
