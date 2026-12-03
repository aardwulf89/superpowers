#!/usr/bin/env bash
# Tests skills/brainstorming/scripts/next-spec-id against fixture git repos.
#
# Usage: tests/next-spec-id/test-next-spec-id.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
NEXT="$REPO_ROOT/skills/brainstorming/scripts/next-spec-id"

failures=0
pass() { echo "[PASS] $1"; }
fail() {
  echo "[FAIL] $1" >&2
  failures=$((failures + 1))
}
check() { # name expected actual
  if [[ "$2" == "$3" ]]; then pass "$1"; else fail "$1: expected '$2', got '$3'"; fi
}

ROOT=$(mktemp -d)
trap 'rm -rf "$ROOT"' EXIT

S=docs/superpowers/specs
P=docs/superpowers/plans

# A fresh repo on main with no commits; prints its path.
new_repo() {
  local r
  r=$(mktemp -d "$ROOT/r.XXXXXX")
  mkdir -p "$r/$S" "$r/$P"
  git -C "$r" init -q -b main
  git -C "$r" config user.email t@example.invalid
  git -C "$r" config user.name t
  echo "$r"
}

# Write a doc whose first line is $3 at path $2 in repo $1.
doc() {
  mkdir -p "$(dirname "$1/$2")"
  printf '%s\n\nbody\n' "$3" >"$1/$2"
}

commit_all() { git -C "$1" add -A && git -C "$1" commit -q -m "$2"; }

# Run next-spec-id inside repo $1 with the remaining args; prints stdout.
run() {
  local r=$1
  shift
  (cd "$r" && bash "$NEXT" "$@")
}

r=$(new_repo)
check "empty repo, no commits" A "$(run "$r")"

for pair in H:J N:P Z:AA AH:AJ ZZ:AAA; do
  used=${pair%%:*} want=${pair##*:}
  r=$(new_repo)
  doc "$r" "$S/$used.md" "# $used: x"
  check "after $used" "$want" "$(run "$r")"
done

r=$(new_repo)
doc "$r" "$S/A.md" "# A: x"
doc "$r" "$S/C.md" "# C: x"
check "gap kept" D "$(run "$r")"

r=$(new_repo)
doc "$r" "$S/2026-01-01-x-design.md" "# X design"
doc "$r" "$S/README.md" "# README"
check "legacy and README ignored" A "$(run "$r")"

r=$(new_repo)
doc "$r" "$S/2026-01-01-x-design.md" "# B: X design"
check "legacy stamped" C "$(run "$r")"

r=$(new_repo)
doc "$r" "$P/D1.md" "# D1: x"
check "plan only" E "$(run "$r")"

r=$(new_repo)
doc "$r" "$S/2026-01-01-x-design.md" "# X design"
commit_all "$r" first
doc "$r" "$S/K.md" "# K: x"
commit_all "$r" second
git -C "$r" checkout -q -b old HEAD~1
check "base only" L "$(run "$r")"

r=$(new_repo)
doc "$r" "$S/K.md" "# K: x"
check "working tree only" L "$(run "$r")"

r=$(new_repo)
mkdir -p "$r/docs/superpowers/efforts"
echo '{"phases":[]}' >"$r/docs/superpowers/efforts/M.json"
check "record file" N "$(run "$r")"

r=$(new_repo)
mkdir -p "$r/.superpowers/chain/M"
check "the retired .superpowers/chain is not read" A "$(run "$r")"

r=$(new_repo)
doc "$r" "notes/specs/F.md" "# F: x"
mkdir -p "$r/notes/plans"
check "custom dirs" G "$(run "$r" notes/specs notes/plans)"

r=$(new_repo)
doc "$r" "$S/K.md" "# K: x"
check "phase, none" K1 "$(run "$r" --phase K)"

r=$(new_repo)
doc "$r" "$P/K1.md" "# K1: x"
doc "$r" "$S/K3.md" "# K3: x"
check "phase, docs" K4 "$(run "$r" --phase K)"

r=$(new_repo)
mkdir -p "$r/docs/superpowers/efforts"
printf '%s\n' '{"umbrella":"docs/superpowers/specs/K.md","base":"main","phases":[{"id":"K1"},{"id":"K2a"},{"id":"K2b"}]}' \
  >"$r/docs/superpowers/efforts/K.json"
check "phase, record" K3 "$(run "$r" --phase K)"

# The spec's own text is read even when no effort record exists (the
# old chain-dir code returned before reading it).
r=$(new_repo)
printf '%s\n' '# K: x' '' '## Phases' '' '### K1: One' '' '- **Merged from:** K3' >"$r/$S/K.md"
check "phase, spec text ids without a record" K4 "$(run "$r" --phase K)"

r=$(new_repo)
doc "$r" "$P/KA9.md" "# KA9: x"
check "phase, other letter ignored" K1 "$(run "$r" --phase K)"

r=$(new_repo)
doc "$r" "$S/A.md" "# A: x"
doc "$r" "$S/B.md" "# B: x"
commit_all "$r" specs
git -C "$r" rm -q "$S/B.md"
git -C "$r" commit -q -m "drop B"
check "deleted highest letter stays retired" C "$(run "$r")"

r=$(new_repo)
doc "$r" "$S/K.md" "# K: x"
doc "$r" "$P/K1.md" "# K1: x"
commit_all "$r" plan
git -C "$r" rm -q "$P/K1.md"
git -C "$r" commit -q -m "drop K1"
check "phase, deleted plan stays retired" K2 "$(run "$r" --phase K)"

r=$(new_repo)
printf '%s\n' '# K: x' '' '## Phases' '' '### K1: One' '' '### K2: Two' '' '- **Merged from:** K3' >"$r/$S/K.md"
mkdir -p "$r/docs/superpowers/efforts"
printf '%s\n' '{"phases":[{"id":"K1"},{"id":"K2"}]}' >"$r/docs/superpowers/efforts/K.json"
check "phase, merged-away id stays retired" K4 "$(run "$r" --phase K)"

r=$(new_repo)
doc "$r" "$S/A.md" "# A: x"
doc "$r" "$S/B.md" "# Retry design"
check "letter whose file exists is skipped" C "$(run "$r")"

r=$(new_repo)
doc "$r" "$S/A.md" "# A: x"
doc "$r" "$P/A1.md" "# Some plan"
check "phase whose file exists is skipped" A2 "$(run "$r" --phase A)"

r=$(new_repo)
doc "$r" "$S/2026-01-01-mcp-design.md" "# MCP: server design"
err=$( (cd "$r" && bash "$NEXT") 2>&1 >/dev/null)
check "acronym title: letter still unique" MCQ "$(run "$r" 2>/dev/null)"
check "acronym title: stderr names its file" yes "$([[ $err == *MCP*2026-01-01-mcp-design.md* ]] && echo yes || echo "no: $err")"

r=$(new_repo)
doc "$r" "$S/K.md" "# K: x"
err=$( (cd "$r" && bash "$NEXT") 2>&1 >/dev/null)
check "letter from its own file: stderr quiet" "" "$err"

r=$(new_repo)
doc "$r" "notes/specs/F.md" "# F: x"
mkdir -p "$r/notes/plans"
check "absolute dirs" G "$(run "$r" "$r/notes/specs" "$r/notes/plans")"

r=$(mktemp -d "$ROOT/r.XXXXXX")
mkdir -p "$r/$S" "$r/$P"
git -C "$r" init -q -b trunk
git -C "$r" config user.email t@example.invalid
git -C "$r" config user.name t
git -C "$r" config init.defaultBranch trunk
doc "$r" "$S/2026-01-01-x-design.md" "# X design"
commit_all "$r" first
doc "$r" "$S/K.md" "# K: x"
commit_all "$r" second
git -C "$r" checkout -q -b old HEAD~1
check "base from init.defaultBranch" L "$(run "$r")"

plain="$ROOT/plain"
mkdir -p "$plain"
rc=0
(cd "$plain" && GIT_CEILING_DIRECTORIES="$ROOT" bash "$NEXT" >/dev/null 2>&1) || rc=$?
check "outside a repo exits 2" 2 "$rc"

r=$(new_repo)
rc=0
run "$r" --phase >/dev/null 2>&1 || rc=$?
check "--phase with no letter exits 2" 2 "$rc"

# The repo's own tree: the specs and plans carried over from the obra-based
# fork keep their letters, so the next ones continue after them. The tree
# grows with every spec, so this checks properties, never a fixed letter:
# the answer is a spec letter, no doc's first line uses it, and it comes
# after every letter that a first line uses. (History and effort records can
# retire more letters, so it need not be the very next one.)
own_next=$(cd "$REPO_ROOT" && bash "$NEXT")
own_verdict=$(python3 - "$REPO_ROOT" "$own_next" <<'PYEOF'
import glob, re, sys
root, nxt = sys.argv[1], sys.argv[2]
ALPHA = "ABCDEFGHJKLMNPQRSTUVWXYZ"
PART = r"(?:[a-hjkmnp-z]+|[1-9][0-9]*)*"
ID_LINE = re.compile(r"^# ([A-HJ-NP-Z]+)(?:[1-9][0-9]*" + PART + r"(?:\.[1-9][0-9]*" + PART + r")?)?:")
def key(w):
    return (len(w), [ALPHA.index(c) for c in w])
if not re.fullmatch(r"[A-HJ-NP-Z]+", nxt):
    print(f"'{nxt}' is not a spec letter"); sys.exit()
used = set()
for d in ("docs/superpowers/specs", "docs/superpowers/plans"):
    for f in glob.glob(f"{root}/{d}/*.md"):
        with open(f, encoding="utf-8", errors="replace") as fh:
            m = ID_LINE.match(fh.readline())
        if m:
            used.add(m.group(1))
if not used:
    print("no spec letters found in the tree"); sys.exit()
if nxt in used:
    print(f"'{nxt}' is already used"); sys.exit()
top = max(used, key=key)
if key(nxt) <= key(top):
    print(f"'{nxt}' does not come after the highest used letter '{top}'"); sys.exit()
print("ok")
PYEOF
)
check "own tree: next spec letter is unused and after every used letter" ok "$own_verdict"
# Spec E names E1–E3 in its text (labels of its record changes), which
# the tool retires as phase ids, as it does every K<n> in spec K's text.
check "own tree: next phase of E" E4 "$(cd "$REPO_ROOT" && bash "$NEXT" --phase E)"

if ((failures)); then
  echo "$failures failure(s)" >&2
  exit 1
fi
echo "All next-spec-id tests passed"
