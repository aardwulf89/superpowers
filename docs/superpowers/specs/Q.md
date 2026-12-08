# Q: the end round recommends, the partner assents, and the session works every item

## Intent

At the end of an effort, `chaining-plans` shows the partner every open
partner item and asks for a disposition of each: settle it, drop it, or
carry it past the effort. In practice the partner cannot approve that list
in one answer:

1. An item's interim default is the cautious status quo, not the right
   answer, so the partner cannot accept the defaults as a set.
2. No recommendation is given, so the partner must work each item out
   alone.
3. Settle, drop and carry give no way forward. A carried item waits in a
   list that only a later several-plans brainstorm reads, so needed work
   can be lost.

The partner wants to read one list, assent, and have the session work every
item it can and send the rest into new phases.

The rule behind the redesign: **it is better to implement something wrong
and revert it than to lose a needed change.**

Spec C made "only your human partner gives a disposition" a rule. It
targeted agents that settled items silently, mid-effort, by precedent. That
mid-effort behavior does not change here. At the end round, the agent
proposes and the partner assents: every disposition still follows the
partner's assent, given to a list they saw.

## Goals

- The end round shows one list. Each open item has an answer and a route,
  recommended by the agent.
- The partner's assent, in any words, approves the list. The partner's
  corrections to single items replace those recommendations.
- The session then does every item it can, one commit per item, and makes
  new phases for the rest. No item is left open at the end of the round.
- Every result can be undone item by item: the last message maps each item
  to its commit, its new phase, its recorded decision, or its drop
  evidence.
- A session cut off mid-round loses nothing, and the next session does not
  ask the partner again.

## Non-goals

- How partner items arise, and what stages do with them mid-effort. The
  interim default, blocking items, `partner_questions` and the close's
  report line stay as they are.
- Answers given outside a round (`resume.md` § 3) stay as they are.
- The shape of the record. Only a new suffix is added.

## Anti-goals

- An item lost at the end of an effort.
- An item worked before the partner assented to the list that holds it.
- A partner asked again about an item they already approved.
- A round that ends in a state Resume cannot read.

## Approaches

1. **The close writes the recommendation** into each partner-item line, while
   the phase's context is fresh. By the end it can be stale (a later phase
   did the work, or made it moot), so the end round must check it again,
   and the record holds a second copy of the item's state. That is the
   drift spec C removed.
2. **The end round forms the recommendation (chosen).** The end round
   checks each item against `base` anyway. Forming the recommendation there
   reflects the code as it is now, takes one pass, and leaves the close
   alone. The context comes only from the line, which already states what
   is open, the options, the interim default and the cost of waiting.
3. **Both:** the close writes, the end round re-checks. It has the costs of
   1 and 2 together.

The partner chose 2.

## Design

### When the end round runs

As today: `pick` prints `items` only when every phase is done or dropped.
So no existing phase is waiting when the round runs. The only future phases
are the ones the round creates.

### 1. Collect

Unchanged: read `closing.unfinished` of every phase, dropped ones included.
Sort each unowned line into a drop, a pointer or a partner item, as
`resume.md` § 5 does now. Then read every open partner item, and every item
that ends in `[approved]` (§ 4).

If some items are `[approved]` and none is open, skip to § 5: the partner
already assented, in an earlier session.

### 2. Recommend

Check each open item against `base`. Give it an answer and exactly one
route:

| Route | When | Work |
|---|---|---|
| **Record** | A decision that needs no work: the answer matches what was built | None |
| **Now** | Work the session can land as one coherent change, with the project's gates passing, with no plan of its own | In this session |
| **Phase** | Work that needs a plan: several tasks, or design that needs exploring first | A new phase |
| **Drop** | The item is moot, with evidence: done in a commit (name it), superseded, or the code it names is gone | None |

- **A decision whose answer differs from the interim default** that phases
  followed is work: undo or redo what was built on the default. Route it
  Now or Phase.
- **Never recommend Drop on the item's worth.** An item that should not be
  done is a Record, with "no" as its answer. Drop is for moot items only.
- **Never recommend carry.**
- **Always recommend.** An item the agent can judge only weakly still gets
  an answer, marked low confidence.
- **Find the items that touch each other:**
  - Items that conflict become one entry with one combined
    recommendation.
  - A Now item that needs a Phase item's work joins that phase.
  - Phase items that touch the same code or the same purpose share one
    phase. Never make a phase per item by default.

### 3. Show the list, and take the answer

One message, ending the turn. Low-confidence entries first. Each entry
shows: its number, its raising phase, what is open, the recommended answer
and route, and for Drop the evidence. For example:

```
Effort K's phases are all done. 6 items are left, and this is what I recommend:

1. [K3] (low confidence) Pressure-test skill edits? → Yes. Now: test the 4 skill edits made since K3.
2. [K5] Rename the --fast flag → Phase K9, with item 4: it touches every caller.
3. [K2] Cache the index? → Drop: done in K4 (commit abc1234).
...
Assent and I'll do all of it; or correct any item by its number.
```

- **Assent, in any words, approves the list.** The design names no
  required word.
- **A reply that corrects single items** and does not object to the rest
  approves the rest, with the corrections in place.
- **A question, or an objection to the list as a whole,** gets an answer
  and a revised list. No work starts.
- **An assent given before the list existed** ("do whatever you
  recommend"), in the request or earlier in the session, counts. The list
  still goes into the last message.
- **The partner may still say to leave an item for later.** Their words
  win: that item gets `[carried]`. The agent never offers it.

### 4. Write the approval before any work

In one commit on `base`, in the main checkout (`docs(<effort id>): end-round answers`):

- Write each answer into the "Decided:" line of its raising phase's entry
  in the umbrella's Phases section.
- Record items get `[settled: <raising phase id>]`.
- Drop items get `[dropped]`.
- Now and Phase items get the new suffix `[approved]`.
- A carried item gets `[carried]`.

`[approved]` means: the partner assented, the answer is in the "Decided:"
line, and the work is pending. It is the only suffix that does not end the
item: `pick` still prints `items` while any item is `[approved]`, and
`open-efforts` still lists the effort. A session cut off after this commit
loses nothing. The next Resume reaches the end round, finds only
`[approved]` items, and goes on at § 5 without asking.

The route of an `[approved]` item is the one in its "Decided:" line, so a
later session can read it.

### 5. Do the Now items

In dependency order, each on `base` in the main checkout:

1. Do the work. Run the project's gates.
2. Commit, with the raising phase's id in the subject (`fix(K3): …`).
3. Edit the item's suffix from `[approved]` to
   `[settled: <raising phase id>]`, and commit the record.

- **Rulings the work makes** go to the raising phase's `rulings`
  (`record.py set-closing-key … rulings append`).
- **An item that fails** (its gates stay red, or it grows past one
  coherent change): revert its uncommitted changes, and reroute it to
  Phase, with what the attempt learned. It keeps `[approved]`. Say so in
  the last message. Ask nothing.
- **No review subagent** for Now work: the last message is the review
  surface, and every item is one `git revert` away.
- **No push.** The next git ops pushes `base`.

This is the one place where the chain implements on `base`, as the current
end round's "Plainly small" path does. The partner's assent authorizes it.

### 6. Revise `learned`

Run `close.md` step 1a over every done phase's `learned` and the effort's
`learned`, against `base` as the Now commits left it. The new phases' Plan
stages read these lines.

### 7. Write the new phases last

The Now work is done, so each new phase's entry describes the work that is
left, on the `base` that exists now. No re-plan of the new phases is needed
for the Now work. From then on, each close re-plans them as usual.

- **Ids:** the next unused integer after the highest id of the effort
  (`K9` after `K8`, `K8a` and a dropped `K7`). Never reuse an id. This
  adds the missing "add" rule to `set-phases` in `record.md`; today the
  end round's "Larger" path points at rules that cover only split, merge,
  reorder and drop.
- **Placement:** after every existing phase in the array. Among the new
  phases, each comes after the phases it depends on.
- **Each new phase:** all nine keys. `status` `known`: the partner's
  assent decided its intent. `depends_on` names the new phases whose code
  it builds on; the done phases need no entry. `waits_on` and
  `partner_questions` are `[]`. `spec` is the umbrella. `plan` and
  `closing` are null.
- **Its umbrella entry:** a Phases entry, with Purpose and Limits from its
  items, and its items' answers in "Decided:". Its first line names the
  items it carries (`From the end round: K3 item, K5 item`).
- **Write it with `set-phases`,** then edit each of its items' suffixes from
  `[approved]` to `[adopted by <new phase id>]`. Commit the record and the
  umbrella together on `base`.

### 8. The last message

Map every item of the round:

```
Effort K's end round is done. Each line can be undone on its own.

Done now:
1. [K3] Pressure-tested the 4 skill edits: commit def5678 (git revert def5678)
Recorded:
5. [K4] Keep the YAML format: in K4's Decided line
New phases:
2, 4. [K5, K6] K9: rename the --fast flag. Rerouted from Now: item 6 (red gate in tests/foo).
Dropped:
3. [K2] Cache the index: done in K4 (commit abc1234)
```

Then one of these first lines, word for word:

- **A phase was added:** the message starts
  `Effort <id> is not closed out: <n> new phases carry the remaining work.`
  It then asks the partner to clear the session and continue in a new
  one, as the close's ending does.
- **No phase was added and no item is `[carried]`:**
  `Effort <id> is closed out: every phase is done or dropped, and no item is open.`
- **Some item is `[carried]`:** the existing "finished, but NOT closed out"
  message, listing every carried item.

### The loop ends

New phases run through Plan, Build, Finish and Close like any phase. The
partner items they raise reach the next end round. The effort is closed out
after a round that adds no phase and leaves no item open.

### Other places that change

- **The disposition rule** (`record.md`, `SKILL.md`, `resume.md`): "Only
  your human partner gives a disposition" becomes "Every disposition follows
  your human partner's assent". The haste rule ("wrap it up" settles
  nothing) goes; assent in any words counts.
- **Create and the several-plans brainstorm** (`create.md`,
  `brainstorming/references/several-plans.md`): a `[carried]` item from an
  earlier effort gets a recommendation too: adopt it into a phase, or drop
  it as moot, with evidence. "Carry it again" is not offered. The
  partner's words can still carry it.
- **`record.py`:** `DISPOSITION` accepts `[approved]`. `disposition()`
  returns `approved`. `open_items` counts an `[approved]` item as open, so
  `pick` prints `items` and `open-efforts` lists the effort. `carried`
  reads only `[carried]`, as now. Tests pin each.

## Constraints

- The record's shape stays. Writes go through `record.py`, one plain
  command per Bash call, in the main checkout on `base`, as `record.md`
  says.
- Every write to the record is committed before the next step, as now.

## Files

- `skills/chaining-plans/references/resume.md`: § 4 (`items` covers
  `[approved]`) and § 5, rewritten as the round above.
- `skills/chaining-plans/references/record.md`: the `[approved]` suffix,
  the disposition rule, the "add" rule of `set-phases`, `pick` and
  `open-efforts`.
- `skills/chaining-plans/SKILL.md`: the disposition rule in "What carries
  forward".
- `skills/chaining-plans/references/close.md`: the line in § 1a that says
  only the partner changes partner items; report item 4 and the ending, if
  their wording names the old round.
- `skills/chaining-plans/references/create.md`, and
  `skills/brainstorming/references/several-plans.md`: carried items.
- `skills/chaining-plans/scripts/record.py`, and the tests under
  `tests/chaining-plans/` that pin the old text (`test-carry-text.sh`,
  `test-resume-text.sh`, `test-record-commands.sh`, and the others that
  match).

## Calls made while writing this design

Made by the designer, open to the partner's correction:

- The route of an `[approved]` item lives in its "Decided:" line, not in
  the suffix.
- New phases take the next unused integer id.
- The end round makes no review dispatch and no push.
- A pre-list assent counts.
- `[carried]` stays possible by the partner's words only.

## Left to the builder

- The exact wording of the list and the last message, within the
  examples above.
- How the tests pin the new text.
