#!/usr/bin/env bash
# Pins spec M's chaining-plans edits: Create writes the effort from the
# approved Phases section with no sitting, and points to several-plans.md for
# the format. Resume has no Design stage: the plan opens with `## Design`,
# and answers go to "Decided:". Close, record.md and SKILL.md name no Design
# stage and no intent sitting.
#
# Usage: tests/several-plans/test-chaining-text.sh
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

C=skills/chaining-plans
CR=$C/references/create.md
R=$C/references/resume.md

# Create reads the approved section; it drafts nothing and asks nothing about
# the phases.
has $CR '"Read the phases (K)"'
has $CR '## 1. Read the phases'
lacks $CR 'Run one sitting'
lacks $CR 'Find the open intent questions'
has $CR '../brainstorming/references/several-plans.md'
lacks $CR '- **Purpose:**'
has $CR 'deferred:'
has $CR '**Carried:**'
has $CR '**Base:**'
# With no Phases section, Create writes nothing and sends the spec back to
# the brainstorm.
checks=$((checks + 1))
if ! grep -F -A3 -- 'no `## Phases` section' "$REPO_ROOT/$CR" | grep -qF -- 'superpowers-extended-cc:brainstorming'; then
  echo "[FAIL] $CR has no line that invokes superpowers-extended-cc:brainstorming on a spec with no \`## Phases\` section" >&2
  failures=$((failures + 1))
fi
has $CR 'Put each phase that a'
has $CR 'names a later phase, write nothing'
# A dir pattern misses `.superpowers` when the dir is absent; a path inside
# it matches.
has $CR 'git check-ignore -q .superpowers/x'
lacks $R "The next effort's Create"

# Resume plans each phase with no phase spec.
lacks $R '### Design'
lacks $R '"Design (A3)"'
has $R '"Plan (A3)"'
has $R '## Design'
has $R 'The section holds:'
has $R 'its Phases entry and the **Across phases** line'
has $R '"Decided:"'
checks=$((checks + 1))
n=$({ grep -F -- '"Answers:"' "$REPO_ROOT/$R" || true; } | wc -l)
if [[ "$n" -ne 1 ]] || ! grep -F -- '"Answers:"' "$REPO_ROOT/$R" | grep -qF 'older entry'; then
  echo "[FAIL] $R names \"Answers:\" $n times; want 1, in the older-entry clause" >&2
  failures=$((failures + 1))
fi

lacks $C/references/close.md 'intent only'
lacks $C/references/close.md 'Design stage'
# A deferred decision is intent that waits on an earlier phase.
lacks $C/SKILL.md 'Intent does not depend'
for f in $C/references/record.md $C/SKILL.md; do
  lacks "$f" 'Design stage'
  lacks "$f" 'intent sitting'
done

if ((failures)); then
  echo "FAIL: $failures of $checks chaining text checks" >&2
  exit 1
fi
echo "PASS: all $checks chaining text checks"
