#!/usr/bin/env bash
# Pins the deferred-findings round (spec L § 1): the fixer closes a finding that
# needs no work as a ruling, records a limit as a fix, the controller does not
# pre-sort a finding as open, and "Unfinished" means work someone must still do
# or a question only your human partner can answer.
#
# Usage: tests/deferred-findings/test-deferred-findings-text.sh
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

S=skills/subagent-driven-development/references/deferred-findings.md
E=skills/executing-plans/references/deferred-findings.md

has $S 'parked — <finding> — Ruling: <why it stands>'
has $S 'where the project keeps its debts and risks'
has $S 'Do not tell the fixer to report a finding open'
has $E 'parked — <finding> — Ruling: <why it stands>'
has $E 'where the project keeps its debts and risks'
has $E '<plan id>: Final: recorded <finding> — <where>'
for f in $S $E; do
  has "$f" 'work that someone must still do, or a question only your human partner can answer'
done
# The Finish texts cite the definition instead of restating it.
has skills/subagent-driven-development/references/final-review.md 'after "Rulings I made", as references/deferred-findings.md says'
has skills/executing-plans/SKILL.md 'the id it concerns, as references/deferred-findings.md says'
for f in skills/subagent-driven-development/references/final-review.md skills/executing-plans/SKILL.md; do
  lacks "$f" 'work that someone must still do, or a question only your human partner can answer'
done

if ((failures)); then
  echo "FAIL: $failures of $checks deferred-findings text checks" >&2
  exit 1
fi
echo "PASS: all $checks deferred-findings text checks"
