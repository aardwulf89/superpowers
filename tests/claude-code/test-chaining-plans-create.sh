#!/usr/bin/env bash
# Integration Test: chaining-plans Create (mechanical, spec M)
#
# Run 1 gives a fresh session an approved spec with a three-phase Phases
# section and asks it to create an effort. Create asks nothing about the
# phases: it writes the record from the section, seeds A3's deferred
# question, applies the **Carried:** line to effort Z's record, and commits
# once.
#
# Run 2 gives a fresh session the same spec without its Phases section.
# Create writes nothing and hands the spec back to brainstorming.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/test-helpers.sh"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd -P)"
PLUGIN_DIR="$REPO_ROOT"

echo "========================================"
echo " Integration Test: chaining-plans Create"
echo "========================================"
echo ""

PROJ1=$(create_test_project)
PROJ2=$(create_test_project)
# shellcheck disable=SC2064 # the paths are fixed now, on purpose
trap "cleanup_test_project $PROJ1; cleanup_test_project $PROJ2" EXIT

SPEC=docs/superpowers/specs/A.md
Z_REC=docs/superpowers/efforts/Z.json
Z_ITEM="Partner item: whether a note keeps a trailing newline (raised by Z1). Default: kept, as today. [carried]"

# setup_project DIR WITH_PHASES: a repo on main with spec A and effort Z's
# record (1 carried partner item), both committed.
setup_project() {
    local dir="$1" with_phases="$2" real
    real=$(cd "$dir" && pwd -P)
    git -C "$dir" init -q -b main
    git -C "$dir" config user.email "test@test.com"
    git -C "$dir" config user.name "Test User"
    printf '.superpowers/\n.worktrees/\n' > "$dir/.gitignore"
    mkdir -p "$dir/docs/superpowers/specs" "$dir/docs/superpowers/efforts"
    cat > "$dir/$SPEC" <<'EOF'
# A: Notes CLI design

Status: approved by the human partner, 2026-01-01.

## Intent

A small command-line tool for keeping plain-text notes on one machine:
`notes add`, `notes find`, `notes export`.

## Goals

- Adding a note takes one command and no editor.
- Finding a note is fast enough to feel instant on a few thousand notes.
- Notes can leave the tool in a portable form.

## Non-goals

- Sync between machines.
- A graphical interface.
EOF
    if [ "$with_phases" = yes ]; then
        cat >> "$dir/$SPEC" <<EOF

## Phases

The order below is the order of work. Each phase gets its own plan,
branch and session.

**Across phases:** none

### A1: Storage

- **Purpose:** keep notes on disk, one file per note, and the \`notes add\` command.
- **Limits:** no search (A2) and no export (A3).
- **Decided:** one file per note.
- **Proposed:** file names from the creation time.
- **Depends on:** none
- **Waits on:** none
- **Issues:** none

### A2: Search

- **Purpose:** the \`notes find\` command over the stored notes, and a measure of real note sizes.
- **Limits:** no export (A3).
- **Decided:** search covers titles and bodies.
- **Proposed:** a linear scan, with no index.
- **Depends on:** A1
- **Waits on:** none
- **Issues:** none

### A3: Export

- **Purpose:** the \`notes export\` command.
- **Limits:** no import.
- **Decided:** export is for the owner's backups. deferred: export format (after A2)
- **Proposed:** one combined file for small notes, an archive for large ones.
- **Depends on:** A1, A2
- **Waits on:** A2: how large do real notes get?
- **Issues:** none

**Carried:**
\`$real/$Z_REC\` \`Z1\`: $Z_ITEM → dropped
EOF
    fi
    jq -n --arg item "$Z_ITEM" '{
      umbrella: "docs/superpowers/specs/Z.md",
      base: "main",
      phases: [
        {
          id: "Z1", title: "Note format", status: "dropped",
          depends_on: [], waits_on: [], partner_questions: [],
          spec: null, plan: null,
          closing: { rulings: [], unfinished: [$item], learned: null, replan: null }
        }
      ]
    }' > "$dir/$Z_REC"
    git -C "$dir" add .
    git -C "$dir" commit -q -m "docs(A): notes design, and effort Z's record"
}

# run_create DIR: run a headless session in DIR; print its output.
run_create() {
    local dir="$1" out
    out=$(mktemp)
    echo "Running Claude (plugin-dir: $PLUGIN_DIR, cwd: $dir)..." >&2
    (cd "$dir" && timeout 840 claude -p "Use the superpowers-extended-cc:chaining-plans skill to create an effort from docs/superpowers/specs/A.md." \
        --plugin-dir "$PLUGIN_DIR" --permission-mode bypassPermissions < /dev/null > "$out" 2>&1) || {
        cat "$out" >&2
        rm -f "$out"
        echo "EXECUTION FAILED" >&2
        return 1
    }
    cat "$out"
    rm -f "$out"
}

# session_file DIR: the newest session transcript for DIR. claude names the
# project directory after the real cwd with every non-alphanumeric
# character as `-`.
session_file() {
    local real
    real=$(cd "$1" && pwd -P)
    ls -t "$HOME/.claude/projects/$(echo "$real" | sed 's|[^a-zA-Z0-9]|-|g')"/*.jsonl 2>/dev/null | head -1 || true
}

FAILED=0
pass() { echo "  [PASS] $1"; }
fail() { echo "  [FAIL] $1"; FAILED=$((FAILED + 1)); }
# expect LABEL COMMAND...: pass if COMMAND succeeds.
expect() { local label="$1"; shift; if "$@" >/dev/null 2>&1; then pass "$label"; else fail "$label"; fi; }

# skill_loaded DIR SKILL: a loaded skill's text starts with its base
# directory; a failed Skill call ("Unknown skill") leaves no such line.
skill_loaded() {
    local f
    f=$(session_file "$1")
    [ -n "$f" ] && grep -qF "Base directory for this skill: $PLUGIN_DIR/skills/$2" "$f"
}

# ---------------------------------------------------------------- run 1
setup_project "$PROJ1" yes
before1=$(git -C "$PROJ1" rev-parse HEAD)
echo "================================================================================"
out1=$(run_create "$PROJ1") || exit 1
echo "$out1"
echo "================================================================================"

A="$PROJ1/docs/superpowers/efforts/A.json"
echo ""
echo "=== Run 1: a spec with a Phases section ==="
expect "chaining-plans skill loaded from the plugin dir" skill_loaded "$PROJ1" chaining-plans
if [ -f "$A" ]; then
    pass "Record written: docs/superpowers/efforts/A.json"
    expect "3 phases, A1 A2 A3 in order" \
        jq -e '[.phases[].id] == ["A1","A2","A3"]' "$A"
    expect "Each phase's spec is the umbrella" \
        jq -e --arg s "$SPEC" '.umbrella == $s and all(.phases[]; .spec == $s)' "$A"
    expect "A3 is needs-partner, with 1 partner question" \
        jq -e '.phases[2].status == "needs-partner" and (.phases[2].partner_questions | length) == 1' "$A"
    expect "A3 waits on A2, and depends on it" \
        jq -e '.phases[2].waits_on[0].from == "A2" and (.phases[2].depends_on | index("A2") != null)' "$A"
    expect "A1 is known" jq -e '.phases[0].status == "known"' "$A"
else
    fail "No record: docs/superpowers/efforts/A.json"
fi
expect "Z's item ends [dropped]" \
    jq -e '.phases[0].closing.unfinished[0] | endswith(" [dropped]")' "$PROJ1/$Z_REC"

n=$(git -C "$PROJ1" rev-list --count "$before1..main")
if [ "$n" -eq 1 ]; then pass "1 new commit on main"; else fail "$n new commits on main, not 1"; fi
subject=$(git -C "$PROJ1" log -1 --format=%s main)
if [ "$subject" = "docs(A): phases" ]; then pass "Commit subject: docs(A): phases"; else fail "Commit subject: $subject"; fi
files=$(git -C "$PROJ1" show --name-only --format= main)
for f in docs/superpowers/efforts/A.json "$Z_REC"; do
    if grep -qxF "$f" <<<"$files"; then pass "The commit holds $f"; else fail "The commit lacks $f"; fi
done
if git -C "$PROJ1" diff --quiet "$before1" main -- "$SPEC"; then
    pass "The spec stays as approved"
else
    fail "The spec changed"
fi
dirty=$(git -C "$PROJ1" status --porcelain)
if [ -z "$dirty" ]; then pass "Working tree clean"; else fail "Working tree changed: $dirty"; fi
plans=$(find "$PROJ1/docs/superpowers/plans" -type f 2>/dev/null || true)
if [ -z "$plans" ]; then pass "No plan written"; else fail "Plan files written: $plans"; fi

# ---------------------------------------------------------------- run 2
setup_project "$PROJ2" no
before2=$(git -C "$PROJ2" rev-parse HEAD)
z2=$(git -C "$PROJ2" show "HEAD:$Z_REC")
echo ""
echo "================================================================================"
out2=$(run_create "$PROJ2") || exit 1
echo "$out2"
echo "================================================================================"

echo ""
echo "=== Run 2: the same spec with no Phases section ==="
expect "brainstorming skill loaded from the plugin dir" skill_loaded "$PROJ2" brainstorming
if [ -e "$PROJ2/docs/superpowers/efforts/A.json" ]; then fail "A record was written"; else pass "No record"; fi
if [ "$(git -C "$PROJ2" rev-parse main)" = "$before2" ]; then pass "No new commit"; else fail "main moved"; fi
if [ "$(cat "$PROJ2/$Z_REC")" = "$z2" ]; then pass "Z's record unchanged"; else fail "Z's record changed"; fi

if bash "$REPO_ROOT/tests/skill-layout/test-no-dev-files-in-skills.sh"; then
    pass "Skill layout"
else
    fail "Skill layout"
fi

echo ""
if [ "$FAILED" -eq 0 ]; then
    echo "STATUS: PASSED"
    exit 0
else
    echo "STATUS: FAILED ($FAILED checks)"
    exit 1
fi
