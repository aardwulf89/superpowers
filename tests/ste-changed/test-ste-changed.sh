#!/usr/bin/env bash
# Pins the STE changed-lines gate (spec M1.1): scripts/ste-changed.py reports
# vale STE alerts only on lines a branch changed in skills/**/*.md, counts an
# untracked skills file as changed on every line, and exits 1 when it reports.
# A failed git or a missing vale exits 2 with a one-line message.
#
# Usage: tests/ste-changed/test-ste-changed.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
GATE="$REPO_ROOT/scripts/ste-changed.py"
CONFIG="$HOME/Projects/lairage/.vale.ini"

if ! command -v vale >/dev/null 2>&1; then
  echo "SKIP: vale not installed"
  exit 0
fi

fail() {
  echo "FAIL: $1" >&2
  exit 1
}

[ -f "$GATE" ] || fail "scripts/ste-changed.py is missing"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git -C "$TMP" init -q -b main
git -C "$TMP" config user.email test@example.com
git -C "$TMP" config user.name test
mkdir -p "$TMP/scripts" "$TMP/skills/x"
cp "$GATE" "$TMP/scripts/ste-changed.py"
printf 'Old line; it has a semicolon.\n' > "$TMP/skills/x/SKILL.md"
git -C "$TMP" add skills
git -C "$TMP" commit -q -m base
git -C "$TMP" checkout -q -b work

commit_skills() {
  git -C "$TMP" add skills
  git -C "$TMP" commit -q -m "$1"
}

run_gate() {
  STATUS=0
  OUT="$(python3 -I "$TMP/scripts/ste-changed.py" --config "$CONFIG" "$@" 2>&1)" || STATUS=$?
}

# A failed git or a missing vale exits 2 with a message, not a traceback.
expect_error() {
  [ "$STATUS" -eq 2 ] || fail "$1 exited $STATUS, expected 2: $OUT"
  ! grep -qF 'Traceback' <<<"$OUT" || fail "$1 printed a traceback: $OUT"
  grep -qF "$2" <<<"$OUT" || fail "$1 lacks '$2': $OUT"
}

# Clean added line: the unchanged alert on line 1 must not be reported.
printf 'Clean new line.\n' >> "$TMP/skills/x/SKILL.md"
commit_skills "clean line"
run_gate
[ "$STATUS" -eq 0 ] || fail "clean change exited $STATUS: $OUT"
grep -qxF 'PASS: no STE alerts on changed lines' <<<"$OUT" \
  || fail "clean change lacks PASS line: $OUT"

# Added line with an alert: exactly one report on line 3, none on line 1.
printf 'New line; it has a semicolon.\n' >> "$TMP/skills/x/SKILL.md"
commit_skills "alert line"
run_gate
[ "$STATUS" -eq 1 ] || fail "alert change exited $STATUS, expected 1: $OUT"
hit="$(grep -F 'SKILL.md:3:' <<<"$OUT" || true)"
[ "$(grep -c . <<<"$hit")" -eq 1 ] || fail "expected 1 line for SKILL.md:3:, got: $OUT"
grep -qF 'STE.Semicolons' <<<"$hit" || fail "line 3 report lacks STE.Semicolons: $hit"
! grep -qF 'SKILL.md:1:' <<<"$OUT" || fail "unchanged line 1 was reported: $OUT"

# Untracked skills file: every line counts as changed.
mkdir -p "$TMP/skills/y"
printf 'Another; semicolon.\n' > "$TMP/skills/y/SKILL.md"
run_gate
[ "$STATUS" -eq 1 ] || fail "untracked alert exited $STATUS, expected 1: $OUT"
grep -qF 'y/SKILL.md:1:' <<<"$OUT" || fail "untracked file alert not reported: $OUT"

# No main branch: the default base fails.
git -C "$TMP" branch -q -m main trunk
run_gate
expect_error "no main" "ste-changed: git merge-base"
git -C "$TMP" branch -q -m trunk main

# A bad --base.
run_gate --base no-such-ref
expect_error "bad base" "ste-changed: git diff"

# No vale on PATH.
mkdir -p "$TMP/bin"
ln -s "$(command -v git)" "$TMP/bin/git"
PY="$(command -v python3)"
STATUS=0
OUT="$(PATH="$TMP/bin" "$PY" -I "$TMP/scripts/ste-changed.py" --config "$CONFIG" 2>&1)" || STATUS=$?
expect_error "no vale" "ste-changed: vale"

echo "PASS: ste-changed gate reports only changed-line alerts"
