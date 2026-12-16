# Create: write the effort down

Your human partner approved a spec with a `## Phases` section. The
brainstorm settled every phase with them. Create asks nothing about the
phases: it writes the effort from that section and hands over. After it,
each phase runs in its own session without them, up to its merge menu.

The section's format is in `../brainstorming/references/several-plans.md`,
relative to this skill's base directory.

When step 1 finds the spec's letter, make the step tasks, as `SKILL.md`
§ Tasks says:
1. Use `TaskCreate` to make 1 step task for each step: `"Read the phases (K)"`,
   `"Write it down (K)"`, `"Hand over (K)"`. Each title is its step's
   heading, word for word.
2. Block each task by the task before it, with `TaskUpdate`
   (`addBlockedBy`).

Leave every other task in the list alone, brainstorming's included: they
belong to the skills that made them, and they end with this session.

## 1. Read the phases

- **Find the umbrella spec.** It is the `<spec path>` argument, or the spec
  this session just approved. If the session holds no spec, ask which spec
  to use. Stop until your human partner answers.
- **If the spec has no `## Phases` section,** or an entry lacks a field,
  or a `waits_on` or `deferred:` names a later phase, write nothing. Invoke
  `superpowers-extended-cc:brainstorming` on that spec: the cut is your
  human partner's.
- **Find the spec's letter.** It is the id on the spec's first line
  (`# K: …`), and it is the effort id. If the spec predates ids (a dated
  file name, no letter on its first line), give it a letter now. Run
  `bash ../brainstorming/scripts/next-spec-id` by its absolute path, from
  the main checkout. The path is relative to this skill's base directory,
  not the plugin root or the project. Step 2's commit issues the letter.
- **Check for an existing effort.** If `docs/superpowers/efforts/<id>.json`
  already exists in the main checkout, this spec is already an effort. Say
  so, and point your human partner at Resume.
- **Find `base`,** the branch every phase merges into. It is the
  section's `**Base:**` line, else the repository's default branch. The
  default branch is the one `git symbolic-ref --short refs/remotes/origin/HEAD`
  names, without `origin/`. With no remote, it is `main` or `master`.

## 2. Write it down

Do all of this in the main checkout, on `base`.

1. **A spec that predates ids:** stamp the letter into the spec's first
   line as `# K: <its existing title>`, and into its phase ids. The file
   keeps its name.
2. **Plans already written.** Before Create runs, the session can have
   written plans for this spec: none, the plan of the first phase, or
   several.
   - **Link a plan only to a phase with no `waits_on`.** Set that phase's
     `plan` to the plan's path, and its `spec` to the plan's Spec path.
     Then Resume does not re-plan the phase. Do not rewrite the plan.
   - **A plan for a waiting phase** assumed answers that nobody has yet. Do
     not link it. Name it in the hand-over, and leave it for your human
     partner to keep or delete. Its phase keeps the plan's number either
     way. If the plan is deleted, never give that number to anything else.
3. **Check that `.superpowers/` is ignored.** Run
   `git check-ignore -q .superpowers/x`. Check a path inside it: if the
   directory does not exist, a `.superpowers/` pattern does not match
   `.superpowers`. If it is not ignored, add `.superpowers/` to
   `.gitignore`: an untracked file there stops the next Resume, which
   needs a clean tree.
4. **Write the record** with `record.py new-record`
   (`references/record.md` § Commands):
   - Write the whole record as JSON to a value file.
   - Run `record.py new-record
     <main checkout>/docs/superpowers/efforts/<id>.json --value-file <path>`.

   Use the shape that `references/record.md` gives:
   - `umbrella`: the spec's repo-relative path. `base`: the branch.
   - `learned`: the seed (below).
   - `phases`: 1 per entry, in the section's order. Take `id`, `title`,
     `depends_on` and `waits_on` from the entry. Put each phase that a
     `waits_on` entry or a `deferred:` entry names in `depends_on`:
     Resume's pick reads only `depends_on`.
   - `partner_questions`: the question of each `deferred:` entry, without
     `deferred:` and `(after …)`, else `[]`.
   - `status`: `needs-partner` if it has `partner_questions`, else `waiting`
     if it has `waits_on`, else `known`.
   - `spec`: the umbrella, except for a linked plan. `plan`: null, except
     for a linked plan. `closing`: null.

   **The seed** is a list of lines: what the session's brainstorm found
   that every phase needs. It holds:
   - the map of the code the effort touches: each line states a behavior
     and how to find its code;
   - where the research lives: record ids, capture paths;
   - facts from outside the repo, as the brainstorm found them (the check
     against `base` does not cover them);
   - what was ruled out, and why.

   Leave out what `references/close.md` step 1 ("Write `learned`") leaves
   out, and what the spec says. Check each line against `base`, as that
   step does. If the session holds no brainstorm, the seed is `[]`.

   If the command fails, it wrote nothing. Correct the value file and run
   it again.
5. **Apply the `**Carried:**` lines.** Each names an item's old record,
   its phase and its disposition. For an item adopted by a phase or
   dropped, the `[carried]` at the end of its line in the old record
   becomes `[adopted by <phase id>]` or `[dropped]`. For each item:
   - Write a value file with 1 `[old, new]` pair:
     `{"edit": [["<item>", "<the new line>"]]}`. Copy `item` exactly as
     the line gives it, which is how `record.py carried` printed it.
   - Run `record.py set-closing-key <record> <phase> unfinished edit
     --value-file <path>`. `<phase>` is the phase that the `**Carried:**`
     line names in the old record, not the adopting phase.
   - If it refuses because the line is not there, read
     `record.py get <record> <phase> closing.unfinished`, find the item's
     line by its text, and edit that line.

   Leave an item that your human partner asked to carry again as it is.
6. **Commit** in 1 commit on `base`, with the letter in the subject
   (`docs(K): phases`). Put these in the commit:
   - the new record
   - any old record you marked
   - any plan you linked
   - the spec and `.gitignore`, for each that changed

   This commit issues the ids. From here on, never renumber them.

## 3. Hand over

Report, briefly:
- the commit
- the record's path, `docs/superpowers/efforts/<id>.json`
- the seed: its line count, or that the session held no brainstorm
- each carried item, and whether it was adopted, carried again or dropped
- each plan you linked, and each plan you did not link, for your human
  partner to keep or delete
- the first phase the next session will run

Then ask your human partner to clear the session and invoke the skill in a
fresh session (for example: "Use superpowers-extended-cc:chaining-plans to
continue the effort."). Do not start the first phase in this session.
