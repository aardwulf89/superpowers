#!/usr/bin/env bash
# Pins Close on the pcvelz base (spec E § 6, E1–E3): it reads the build's
# results from <phase id>.build.json on the ref, finds the phase's commits by
# one ancestry range, never by a merge search or gh, finds the record in git,
# and a discard resets no branch.
#
# Usage: tests/chaining-plans/test-close-text.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

failures=0
checks=0

has() {
  checks=$((checks + 1))
  if ! grep -qF -- "$2" "$REPO_ROOT/$1"; then
    echo "[FAIL] $1 lacks: $2" >&2
    failures=$((failures + 1))
  fi
}

lacks() {
  checks=$((checks + 1))
  if grep -qF -- "$2" "$REPO_ROOT/$1"; then
    echo "[FAIL] $1 still has: $2" >&2
    failures=$((failures + 1))
  fi
}

C=skills/chaining-plans/references/close.md

has $C 'Never split a phase for size.'
has $C 'show <ref>:docs/superpowers/plans/<phase id>.build.json'
has $C '--ancestry-path <anchor>..<end>'
has $C 'git log --format=%H -1 <ref> -- docs/superpowers/plans/<phase id>.build.json'
lacks $C 'gh pr view'
has $C 'Always read `<end>` itself'
lacks $C "git log --merges --first-parent --format='%H %s'"
lacks $C 'git rev-list --merges --first-parent'
lacks $C "set\` the phase's \`branch\` to null"
lacks $C "phase's \`branch\`"
lacks $C 'chain-dir'
lacks $C 'effort.json'
lacks $C 'superpowers:'
has $C 'docs/superpowers/efforts/<effort id>.json'
has $C 'docs(<phase id>): record'
has $C 'superpowers-extended-cc:chaining-plans'

# G1: reads take 1 closing key; a few lines change by their text.
has $C 'closing.learned'
has $C 'learned edit'

# G1: learned leaves out the project's own rules and bookkeeping.
has $C 'Leave out what later phases get elsewhere'
has $C 'It repeats the project'"'"'s instructions or a gate'

# L1.2: every work line gets an owner; the close does no work.
has $C 'work with no phase: do it, defer it as a debt, or drop it'
has $C 'The close never does the work itself'
has $C ': moved to <phase id>'
has $C 'rulings append'
S=skills/chaining-plans/SKILL.md
has $S 'no work line is unowned'
has $C 'are open): drop it, and keep the first'
has $C 'ends in `: moved to <the dropped id>`, in the `unfinished` of every'

if ((failures)); then
  echo "FAIL: $failures of $checks close-text checks" >&2
  exit 1
fi
echo "PASS: all $checks close-text checks"
