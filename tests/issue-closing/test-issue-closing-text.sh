#!/usr/bin/env bash
# Pins issue closing (spec L § 6): brainstorming records the motivating issues
# on the spec's second line, Create puts each on a phase, the callers name the
# plan to finishing, and finishing closes fully solved issues after Option 1's
# push, comments on partly solved ones, and writes Closes #n in a PR body.
#
# Usage: tests/issue-closing/test-issue-closing-text.sh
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

F=skills/finishing-a-development-branch/SKILL.md
CI=skills/finishing-a-development-branch/references/closing-issues.md

has skills/brainstorming/SKILL.md '**Issues:**'
has skills/brainstorming/SKILL.md 'gh repo view --json nameWithOwner'
has skills/brainstorming/references/several-plans.md '- **Issues:**'
has $F 'references/closing-issues.md'
has $CI 'gh issue close <n> --comment'
has $CI 'gh issue comment <n>'
has $CI '## Phases'
has $CI '### <plan id>:'
has $CI 'Closes #<n>'
has $CI 'owner/repo#n'
has skills/chaining-plans/references/resume.md 'answer option 1 with the push of `base`'
for f in skills/subagent-driven-development/references/final-review.md skills/executing-plans/SKILL.md skills/chaining-plans/references/resume.md; do
  has "$f" 'name the plan'
done

if ((failures)); then
  echo "FAIL: $failures of $checks issue-closing text checks" >&2
  exit 1
fi
echo "PASS: all $checks issue-closing text checks"
