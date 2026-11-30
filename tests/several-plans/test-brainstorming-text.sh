#!/usr/bin/env bash
# Pins spec M's brainstorming edits: Size the Work points a spec that needs
# several plans at references/several-plans.md, the gate sends a spec with a
# Phases section to chaining-plans (create), and the reference holds the
# contract and the Phases format.
#
# Usage: tests/several-plans/test-brainstorming-text.sh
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

B=skills/brainstorming/SKILL.md
SP=skills/brainstorming/references/several-plans.md

has $B 'references/several-plans.md'
checks=$((checks + 1))
count=$({ grep -oF -- 'references/several-plans.md' "$REPO_ROOT/$B" || true; } | wc -l)
if [[ "$count" -ne 1 ]]; then
  echo "[FAIL] $B names references/several-plans.md $count times, not 1" >&2
  failures=$((failures + 1))
fi
lacks $B 'several independent projects'
lacks $B '4. Invoke the superpowers-extended-cc:writing-plans skill.'

gate=$(sed -n '/<HARD-GATE>/,/<\/HARD-GATE>/p' "$REPO_ROOT/$B")
for skill in superpowers-extended-cc:writing-plans superpowers-extended-cc:chaining-plans; do
  checks=$((checks + 1))
  if ! grep -qF -- "$skill" <<<"$gate"; then
    echo "[FAIL] $B HARD-GATE lacks: $skill" >&2
    failures=$((failures + 1))
  fi
done

if [[ -f "$REPO_ROOT/$SP" ]]; then
  for s in '- **Purpose:**' '- **Limits:**' '- **Decided:**' '- **Proposed:**' \
    '- **Depends on:**' '- **Waits on:**' '- **Issues:**' '**Across phases:**' \
    '**Carried:**' '**Base:**' 'deferred:' 'record.py carried'; do
    has $SP "$s"
  done
  has $SP 'Write an adopted item into its'
  has $SP "the builder's call"
  lacks $SP 'is also a phase it depends on'
else
  checks=$((checks + 1))
  echo "[FAIL] $SP is missing" >&2
  failures=$((failures + 1))
fi

if ((failures)); then
  echo "FAIL: $failures of $checks several-plans text checks" >&2
  exit 1
fi
echo "PASS: all $checks several-plans text checks"
