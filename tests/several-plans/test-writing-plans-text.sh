#!/usr/bin/env bash
# Pins writing-plans' Scope Check (specs M and N): a spec with a Phases section
# is planned one phase at a time, a phase id from chaining-plans selects that
# phase, which is planned whole and never cut for size (N), a spec with no
# phases that is too big goes to the human partner for the cut, and the skill
# never cuts it itself. That question is the one exception to "Do NOT ask the
# user questions". The old sub-project wording is gone.
#
# Usage: tests/several-plans/test-writing-plans-text.sh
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

W=skills/writing-plans/SKILL.md

lacks $W 'sub-project specs'
lacks $W 'one per subsystem'
has $W 'Never cut it yourself.'
lacks $W 'If that phase is too big for 1 plan'
has $W 'plan that phase only, and plan all of it: a phase is never cut for size.'
has $W 'The one exception is the Scope Check question for a spec with no Phases section.'
has $W 'chaining-plans` (`create`)'
has $W 'If you have no phase id, stop, and invoke'
lacks $W 'Else stop'

if ((failures)); then
  echo "FAIL: $failures of $checks writing-plans text checks" >&2
  exit 1
fi
echo "PASS: all $checks writing-plans text checks"
