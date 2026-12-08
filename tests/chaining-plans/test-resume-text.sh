#!/usr/bin/env bash
# Pins Resume on the pcvelz base (spec E § 4 and § 6): step-task titles of
# the form `<name> (<id>)`, no `branch` in the record, the anomaly row, the
# build's results committed on the phase branch, and the Plan stage's
# answer to pcvelz's handoff.
#
# Usage: tests/chaining-plans/test-resume-text.sh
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

R=skills/chaining-plans/references/resume.md

# Step tasks, name first.
has $R '"Missed close (A2)"'
has $R '"Missed git ops (A2)"'
has $R '"Plan (A3)"'
lacks $R 'A further split from the Scope Check'
lacks $R '"A2: Missed close"'
lacks $R '"A3: Plan"'
lacks $R '"K3: Build"'

# The record stores no branch, and lives in git.
lacks $R 'Record `branch`'
lacks $R 'set` `branch`'
lacks $R 'whose `branch` is still null'
lacks $R "phase's \`branch\`"
lacks $R 'chain-dir'
lacks $R 'effort.json'
lacks $R 'superpowers:'
has $R 'docs/superpowers/efforts/<id>.json'
has $R '| `anomaly` |'

# The build's results travel with the build.
has $R '<phase id>.build.json'
has $R 'docs(<phase id>): build results'
lacks $R 'copy its\n  "Rulings I made" into `closing.rulings`'

# The Plan stage answers the writing-plans handoff with Native, and the tasks file is committed with the plan.
has $R 'Native (this session)'
lacks $R 'Subagent-Driven (this session)'
has $R '<phase id>.md.tasks.json'
has $R 'Invoke `superpowers-extended-cc:executing-plans`'
lacks $R 'superpowers-extended-cc:subagent-driven-development'

# Step 2 brings base up to date before the settle, so a PR merged on the
# forge reads as merged (its results file is on base) and is not merged
# again or rebuilt.
has $R '**`base` up to date:**'
has $R 'git pull --ff-only origin <base>'
has $R 'merged on the forge'

# Missed git ops and PR cleanup follow finishing's lock rule.
has $R 'lock rule'
lacks $R 'If no worktree has it, it was built in place'
has $R 'a `worktree-<phase id>` branch that no worktree has'

# G1: suffixes are written by their text, not by a whole-list rewrite.
lacks $R 'unfinished replace'
has $R 'unfinished edit'

# L1.3: small work at the end round; unowned lines in the end round.
lacks $R 'at most a few lines of one or two files'
has $R 'your human partner'"'"'s assent authorizes it'
has $R 'unowned'
has skills/chaining-plans/SKILL.md 'the end round'"'"'s Now work'

if ((failures)); then
  echo "FAIL: $failures of $checks resume-text checks" >&2
  exit 1
fi
echo "PASS: all $checks resume-text checks"
