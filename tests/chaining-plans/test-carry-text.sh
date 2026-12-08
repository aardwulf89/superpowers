#!/usr/bin/env bash
# Pins the wording that ends an effort only once every partner item has a
# disposition, and that brings carried items to the next Create: Resume's
# end round and last message, Create's `carried` read, and Close's sort of
# partner items, its check before writing and its revise step.
#
# Usage: tests/chaining-plans/test-carry-text.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

failures=0
checks=0

# has FILE STRING: FILE (relative to the repo root) contains STRING.
has() {
  checks=$((checks + 1))
  if ! grep -qF -- "$2" "$REPO_ROOT/$1"; then
    echo "[FAIL] $1 lacks: $2" >&2
    failures=$((failures + 1))
  fi
}

# lacks FILE STRING: FILE does not contain STRING.
lacks() {
  checks=$((checks + 1))
  if grep -qF -- "$2" "$REPO_ROOT/$1"; then
    echo "[FAIL] $1 still has: $2" >&2
    failures=$((failures + 1))
  fi
}

R=skills/chaining-plans/references
has $R/resume.md '## 5. The end of the effort'
has $R/resume.md '`items`'
has $R/resume.md 'Effort <id> is finished, but NOT closed out'
has $R/resume.md 'Effort <id> is closed out: every phase is done or dropped, and no item is open.'
has $R/resume.md 'interim default'
lacks $R/resume.md '## 5. Run the stages'

has skills/brainstorming/references/several-plans.md 'record.py carried'
# Q1.4: a carried item is adopted or dropped; never offered to carry again.
lacks skills/brainstorming/references/several-plans.md 'carry it again, or drop it'
has skills/brainstorming/references/several-plans.md 'Never offer to carry it again'

has $R/close.md 'Partner item: '
has $R/close.md 'interim default'
has $R/close.md 'commits to nothing new'
has $R/close.md '### 1a. Revise'
has $R/close.md 'the branch tip'
has $R/close.md 'Open for you:'
has $R/close.md '## 5. The end of the effort'
has skills/chaining-plans/SKILL.md 'Partner item'

# An end-round answer that calls for work settles its item first.
# Q1.3: the end round recommends, takes assent, and works every item.
for s in '### Collect' '### Recommend' '### The list' '### Write the approval' \
  '### The Now items' '### Revise learned' '### The new phases' '### The last message' \
  '| **Now** |' 'Never recommend carry.' "Never recommend Drop on the item's worth." \
  'Assent, in any words, approves the list.' 'holds single items back' \
  'End-round-item: ' 'git log <base>' 'docs(<effort id>): end-round answers' \
  'Effort <id> is not closed out: <n> new phases carry the remaining work.'; do
  has $R/resume.md "$s"
done
# Q1 final review: the last message's order, durable item names, the
# trailer search, a fresh session's none, the add's umbrella entry, and a
# carried item declined at Create.
has $R/resume.md 'Then the item map, then the `Carried:` list if any, then the request to clear if a phase was added.'
has $R/resume.md 'From the end round: <raising phase id> (<the item, in a few words>)'
has $R/resume.md 'with its new phase id and the items it shares that phase with'
has $R/resume.md "git log <base> -F --grep='End-round-item: "
has $R/resume.md 'If this session ran no round, give only the first line'
has $R/record.md 'except the entry of an add'
has skills/brainstorming/references/several-plans.md 'adopt it with "no" as its answer'
# Q1 deferred findings: one meaning of "open"; the close's ending names
# assent; a held item can join a new phase that is not started.
has $R/resume.md 'is not asked again'
lacks $R/resume.md 'An `[approved]` item is not open'
has $R/close.md 'Their assent ends with the request to clear'
lacks $R/close.md 'An answer that adds a phase ends with the request to'
has $R/resume.md 'that an earlier round added and that is still `not-started`'
for s in "Effort <id>'s end round is done." 'items <n>, <n>' 'Phase K9, with item 4'; do
  lacks $R/resume.md "$s"
done
for s in 'carry it past this effort' 'Haste is not' '**An answer that calls for work** is a settle'; do
  lacks $R/resume.md "$s"
done
# A discard sorts the executor's lines before it keeps the partner items.
has $R/close.md 'first sort every `unfinished` line by the sort at the'
# A dropped phase's question from a partner-item line loses its pointer, and
# a split or a merge moves a pointer to the phase that holds the question.
has $R/close.md 'pointer off the line, with the space before it'
has $R/record.md '**A pointer follows its question.**'
# `none` is closed out only when no item is carried.
has $R/record.md 'The effort is closed out, unless an item is'
# Answers given outside a round are folded in before the pick, not only in
# the Intent round.
has $R/resume.md '### Answers given outside a round'
lacks $R/resume.md '**Answers given outside any round,**'
# `carried` reads only this repo's efforts directory.
has $R/resume.md "The next brainstorm that needs several plans will show them to you."
# The check before writing names both refs it reads.
has $R/close.md '`<ref>` the record'"'"'s `base` once merged, else the phase branch'
# The report line counts no blocking item.
has $R/close.md 'Count only the lines'

# G1: a carried item changes by its text.
has $R/create.md 'unfinished edit'
lacks $R/create.md 'Change the line at `index`'

if ((failures > 0)); then
  echo "$failures of $checks checks failed" >&2
  exit 1
fi
echo "PASS: all $checks carry wording checks"
