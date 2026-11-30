#!/usr/bin/env bash
# Pins writing-plans' Scope Check (specs M and N): a spec with a Phases section
# is planned one phase at a time, a phase id from chaining-plans selects that
# phase, which is planned whole, a spec with no phases is 1 plan, and nothing
# is cut for size (N). The old sub-project wording is gone.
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
lacks $W 'If that phase is too big for 1 plan'
lacks $W 'too big for 1 plan, ask your human partner'
has $W 'plan that phase only, and plan all of it: a phase is never cut for size.'
has $W 'A spec with no Phases section is 1 plan: plan all of it.'
has $W 'Never cut a spec or a phase for size.'
has $W 'chaining-plans` (`create`)'
has $W 'If you have no phase id, stop, and invoke'
lacks $W 'Else stop'

if ((failures)); then
  echo "FAIL: $failures of $checks writing-plans text checks" >&2
  exit 1
fi
echo "PASS: all $checks writing-plans text checks"
