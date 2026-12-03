#!/usr/bin/env bash
# Test: pre-askuser-handoff-guard hook — synthetic transcripts, no LLM.
# Covers all decision branches: armed via Skill tool_use, armed via user-message
# invocation (content as string AND as text-block list),
# compliant two-option handoff → allow, wrong options → block, CLARIFICATION
# token → allow, disarmed by later execution Skill → allow, prior compliant
# handoff → allow, no TaskCreate after arm → allow, no routing file → allow,
# kill switch → allow, non-AskUserQuestion tool → allow,
# missing/garbage transcript → allow.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
HOOK="$REPO_ROOT/hooks/pre-askuser-handoff-guard"
WORK=$(mktemp -d)
export SUPERPOWERS_USERGATE_TRACE_LOG="$WORK/trace.log"
FAILED=0
# shellcheck disable=SC2064
trap "rm -rf '$WORK'" EXIT

echo "=== Test: pre-askuser-handoff-guard ==="
echo ""

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

assert() {
    local label="$1" expected="$2" actual="$3"
    if [ "$expected" = "$actual" ]; then
        echo "  [PASS] $label"
    else
        echo "  [FAIL] $label — expected exit=$expected, got exit=$actual"
        echo "         stderr: $(head -3 "$WORK/stderr" 2>/dev/null | tr '\n' ' ')"
        FAILED=$((FAILED + 1))
    fi
}

assert_stderr_contains() {
    local label="$1" needle="$2"
    if grep -qF "$needle" "$WORK/stderr" 2>/dev/null; then
        echo "  [PASS] $label"
    else
        echo "  [FAIL] $label — stderr missing: $needle"
        FAILED=$((FAILED + 1))
    fi
}

run_hook() {
    # Usage: run_hook <json-input> [env-overrides...]
    # Runs hook, discards stdout (ALLOW JSON), captures stderr.
    # Prints exit code on stdout.
    # HOME is isolated so a real ~/.claude/superpowers/model-routing.json
    # can't pollute "no routing file" tests.
    local input="$1" _rc; shift
    env HOME="$ISOLATED_HOME" "$@" bash "$HOOK" >/dev/null 2>"$WORK/stderr" <<< "$input" && _rc=$? || _rc=$?
    echo "$_rc"
}
ISOLATED_HOME="$WORK/isolated-home"
mkdir -p "$ISOLATED_HOME"

# Routing file used by most tests (presence triggers the guard).
ROUTING_DIR="$WORK/project/docs/superpowers"
mkdir -p "$ROUTING_DIR"
cat > "$ROUTING_DIR/model-routing.json" <<'EOF'
{"mechanical":"haiku","standard":"sonnet","frontier":"inherit"}
EOF

# ---------------------------------------------------------------------------
# Transcripts
# ---------------------------------------------------------------------------

# Transcript: writing-plans invoked via Skill tool_use + TaskCreate after.
cat > "$WORK/armed-via-skill.jsonl" <<'EOF'
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"superpowers-extended-cc:writing-plans"}}]}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"TaskCreate","input":{"subject":"Task 1","description":"**Goal:** do thing\n```json:metadata\n{\"modelTier\":\"mechanical\"}\n```"}}]}}
EOF

# Transcript: writing-plans invoked via user message (slash command injection) — content as string.
# Real Claude Code slash-command invocations inject a <command-name> tag; this
# is the failure mode the gate exists to catch (genuine invocation, not a mention).
cat > "$WORK/armed-via-user-string.jsonl" <<'EOF'
{"type":"user","message":{"content":"<command-message>writing-plans</command-message><command-name>/superpowers-extended-cc:writing-plans</command-name>"}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"TaskCreate","input":{"subject":"Task 1","description":"**Goal:** do thing\n```json:metadata\n{\"modelTier\":\"mechanical\"}\n```"}}]}}
EOF

# Transcript: writing-plans invoked via user message — content as text-block list.
# Path passed as argv (not embedded in the source): MSYS path conversion on
# Windows rewrites argv only, so an inline '$WORK/...' string is unopenable
# for native Windows Python.
python3 -c "
import json, sys
lines = [
    {\"type\": \"user\", \"message\": {\"content\": [{\"type\": \"text\", \"text\": \"<command-message>writing-plans</command-message><command-name>/superpowers-extended-cc:writing-plans</command-name>\"}]}},
    {\"type\": \"assistant\", \"message\": {\"content\": [{\"type\": \"tool_use\", \"name\": \"TaskCreate\", \"input\": {\"subject\": \"Task 1\", \"description\": \"Goal: do thing\"}}]}}
]
with open(sys.argv[1], 'w') as f:
    for l in lines:
        f.write(json.dumps(l) + '\n')
" "$WORK/armed-via-user-blocks.jsonl"

# Transcript: armed, then disarmed by later subagent-driven-development Skill invocation.
cat > "$WORK/disarmed-by-execution.jsonl" <<'EOF'
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"superpowers-extended-cc:writing-plans"}}]}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"TaskCreate","input":{"subject":"Task 1","description":"goal"}}]}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"superpowers-extended-cc:subagent-driven-development"}}]}}
EOF

# Transcript: armed, then disarmed by a prior compliant AskUserQuestion.
python3 -c "
import json, sys
lines = [
    {\"type\": \"assistant\", \"message\": {\"content\": [{\"type\": \"tool_use\", \"name\": \"Skill\", \"input\": {\"skill\": \"superpowers-extended-cc:writing-plans\"}}]}},
    {\"type\": \"assistant\", \"message\": {\"content\": [{\"type\": \"tool_use\", \"name\": \"TaskCreate\", \"input\": {\"subject\": \"Task 1\", \"description\": \"goal\"}}]}},
    {\"type\": \"assistant\", \"message\": {\"content\": [{\"type\": \"tool_use\", \"name\": \"AskUserQuestion\", \"input\": {
        \"questions\": [{
            \"question\": \"Plan complete and saved. How would you like to execute it?\",
            \"header\": \"Execution\",
            \"options\": [
                {\"label\": \"Subagent-Driven (this session)\", \"description\": \"fast\"},
                {\"label\": \"Native (this session)\", \"description\": \"worktree\"}
            ]
        }]
    }}]}}
]
with open(sys.argv[1], 'w') as f:
    for l in lines:
        f.write(json.dumps(l) + '\n')
" "$WORK/disarmed-by-prior-handoff.jsonl"

# Transcript: writing-plans arm but no TaskCreate after it.
cat > "$WORK/arm-no-taskcreate.jsonl" <<'EOF'
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"superpowers-extended-cc:writing-plans"}}]}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Bash","input":{"command":"ls"}}]}}
EOF

# No writing-plans signal at all.
cat > "$WORK/no-arm.jsonl" <<'EOF'
{"type":"user","message":{"content":"Hello"}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"TaskCreate","input":{"subject":"Unrelated task","description":"goal"}}]}}
EOF

# Garbage transcript.
cat > "$WORK/garbage.jsonl" <<'EOF'
this is not json at all
{also bad}
EOF

# Empty transcript.
: > "$WORK/empty.jsonl"

# ---------------------------------------------------------------------------
# AskUserQuestion inputs
# ---------------------------------------------------------------------------

# Compliant handoff (two correct labels).
make_compliant_input() {
    local transcript="$1" cwd="${2:-$WORK/project}"
    python3 -c "
import json, sys
inp = {
    'tool_name': 'AskUserQuestion',
    'tool_input': {
        'questions': [{
            'question': 'Plan complete and saved to docs/superpowers/plans/2026-06-10-foo.md. How would you like to execute it?',
            'header': 'Execution',
            'options': [
                {'label': 'Subagent-Driven (this session)', 'description': 'I dispatch fresh subagent per task, review between tasks, fast iteration'},
                {'label': 'Native (this session)', 'description': 'I implement every task myself, then one whole-branch review'}
            ]
        }]
    },
    'transcript_path': sys.argv[1],
    'cwd': sys.argv[2]
}
print(json.dumps(inp))
" "$transcript" "$cwd"
}

# Wrong options (improvised custom menu — the pattern this gate catches).
make_wrong_options_input() {
    local transcript="$1" cwd="${2:-$WORK/project}"
    python3 -c "
import json, sys
inp = {
    'tool_name': 'AskUserQuestion',
    'tool_input': {
        'questions': [{
            'question': 'How would you like to proceed?',
            'header': 'Execution Plan',
            'options': [
                {'label': 'Phase 1: Foundation (Tasks 1-5)', 'description': 'Start with core'},
                {'label': 'Phase 2: Integration (Tasks 6-12)', 'description': 'After phase 1'},
                {'label': 'Phase 3: Polish (Tasks 13-19)', 'description': 'Final phase'},
                {'label': 'All phases sequentially', 'description': 'Run everything'}
            ]
        }]
    },
    'transcript_path': sys.argv[1],
    'cwd': sys.argv[2]
}
print(json.dumps(inp))
" "$transcript" "$cwd"
}

# CLARIFICATION token in question.
make_clarification_input() {
    local transcript="$1" cwd="${2:-$WORK/project}"
    python3 -c "
import json, sys
inp = {
    'tool_name': 'AskUserQuestion',
    'tool_input': {
        'questions': [{
            'question': 'CLARIFICATION: Should the database migrations run before or after seeding?',
            'header': 'Migration order',
            'options': [
                {'label': 'Before seeding'},
                {'label': 'After seeding'}
            ]
        }]
    },
    'transcript_path': sys.argv[1],
    'cwd': sys.argv[2]
}
print(json.dumps(inp))
" "$transcript" "$cwd"
}

# Non-AskUserQuestion tool.
make_bash_input() {
    local transcript="$1" cwd="${2:-$WORK/project}"
    python3 -c "
import json, sys
inp = {
    'tool_name': 'Bash',
    'tool_input': {'command': 'ls'},
    'transcript_path': sys.argv[1],
    'cwd': sys.argv[2]
}
print(json.dumps(inp))
" "$transcript" "$cwd"
}

# ---------------------------------------------------------------------------
# Tests
# ---------------------------------------------------------------------------

echo "Test 1: no routing file → allow (dormant)"
INPUT=$(make_wrong_options_input "$WORK/armed-via-skill.jsonl" "$WORK")
rc=$(run_hook "$INPUT")
assert "exit code" "0" "$rc"
echo ""

echo "Test 2: kill switch SUPERPOWERS_ROUTING_GUARD=0 → allow"
INPUT=$(make_wrong_options_input "$WORK/armed-via-skill.jsonl")
rc=$(run_hook "$INPUT" SUPERPOWERS_ROUTING_GUARD=0)
assert "exit code" "0" "$rc"
echo ""

echo "Test 3: non-AskUserQuestion tool → allow"
INPUT=$(make_bash_input "$WORK/armed-via-skill.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "0" "$rc"
echo ""

echo "Test 4: missing transcript → allow (fail-open)"
INPUT=$(python3 -c "
import json
print(json.dumps({'tool_name': 'AskUserQuestion', 'tool_input': {'questions': [{'question': 'x', 'options': [{'label': 'a'}]}]}, 'transcript_path': '/tmp/nonexistent-transcript-xyz.jsonl', 'cwd': '$WORK/project'}))
")
rc=$(run_hook "$INPUT")
assert "exit code" "0" "$rc"
echo ""

echo "Test 5: garbage transcript → allow (fail-open)"
INPUT=$(make_wrong_options_input "$WORK/garbage.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "0" "$rc"
echo ""

echo "Test 6: no writing-plans signal → allow (not armed)"
INPUT=$(make_wrong_options_input "$WORK/no-arm.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "0" "$rc"
echo ""

echo "Test 7: writing-plans arm but no TaskCreate after it → allow (not armed)"
INPUT=$(make_wrong_options_input "$WORK/arm-no-taskcreate.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "0" "$rc"
echo ""

echo "Test 8: armed via Skill tool_use + wrong options → BLOCK"
INPUT=$(make_wrong_options_input "$WORK/armed-via-skill.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "2" "$rc"
assert_stderr_contains "headline present" "EXECUTION HANDOFF VIOLATION — WRONG AskUserQuestion STRUCTURE"
assert_stderr_contains "required YAML: option 1 label" "Subagent-Driven (this session)"
assert_stderr_contains "required YAML: option 2 label" "Native (this session)"
assert_stderr_contains "footer trace log" "Trace log:"
assert_stderr_contains "footer rationale" "docs/model-routing-flow.md"
echo ""

echo "Test 9: armed via Skill tool_use + correct two labels → allow"
INPUT=$(make_compliant_input "$WORK/armed-via-skill.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "0" "$rc"
echo ""

echo "Test 10: armed via user-message string + wrong options → BLOCK"
INPUT=$(make_wrong_options_input "$WORK/armed-via-user-string.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "2" "$rc"
assert_stderr_contains "headline" "EXECUTION HANDOFF VIOLATION — WRONG AskUserQuestion STRUCTURE"
echo ""

echo "Test 11: armed via user-message string + correct two labels → allow"
INPUT=$(make_compliant_input "$WORK/armed-via-user-string.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "0" "$rc"
echo ""

echo "Test 12: armed via user-message text-block list + wrong options → BLOCK"
INPUT=$(make_wrong_options_input "$WORK/armed-via-user-blocks.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "2" "$rc"
assert_stderr_contains "headline (text-block path)" "EXECUTION HANDOFF VIOLATION — WRONG AskUserQuestion STRUCTURE"
echo ""

echo "Test 13: armed via user-message text-block list + correct labels → allow"
INPUT=$(make_compliant_input "$WORK/armed-via-user-blocks.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "0" "$rc"
echo ""

echo "Test 14: disarmed by later execution Skill invocation → allow"
INPUT=$(make_wrong_options_input "$WORK/disarmed-by-execution.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "0" "$rc"
echo ""

echo "Test 15: disarmed by prior compliant AskUserQuestion in transcript → allow"
INPUT=$(make_wrong_options_input "$WORK/disarmed-by-prior-handoff.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "0" "$rc"
echo ""

echo "Test 16: armed + CLARIFICATION token in question → allow (clarification escape)"
INPUT=$(make_clarification_input "$WORK/armed-via-skill.jsonl")
rc=$(run_hook "$INPUT")
assert "exit code" "0" "$rc"
echo ""

echo "Test 17: block message contains required YAML header/option labels verbatim"
INPUT=$(make_wrong_options_input "$WORK/armed-via-skill.jsonl")
run_hook "$INPUT" >/dev/null || true
assert_stderr_contains "required YAML header" "header: \"Execution\""
assert_stderr_contains "required question text" "How would you like to execute it?"
assert_stderr_contains "subagent description in YAML" "a fresh subagent implements each task"
assert_stderr_contains "native description in YAML" "I implement every task myself"
assert_stderr_contains "option 1 instruction" "Re-issue AskUserQuestion with exactly that structure"
assert_stderr_contains "option 2 instruction" "CLARIFICATION"
assert_stderr_contains "option 3 instruction" "SUPERPOWERS_ROUTING_GUARD=0"
echo ""

echo "Test 18: user-level routing file (no project file) → active"
FAKEHOME="$WORK/fakehome"
mkdir -p "$FAKEHOME/.claude/superpowers"
cp "$ROUTING_DIR/model-routing.json" "$FAKEHOME/.claude/superpowers/model-routing.json"
NOPROJ="$WORK/noproject"
mkdir -p "$NOPROJ"
INPUT=$(make_wrong_options_input "$WORK/armed-via-skill.jsonl" "$NOPROJ")
rc=$(run_hook "$INPUT" HOME="$FAKEHOME")
assert "violation blocks via user-level file" "2" "$rc"
rc=$(run_hook "$INPUT" HOME="$WORK")  # HOME with no .claude dir → dormant
assert "dormant when neither file exists" "0" "$rc"
echo ""

echo "Test 19: re-arm for a second plan — stale TaskCreate from plan 1 must NOT arm"
# Live false-block: plan 1 completes (arm → TaskCreate → compliant handoff),
# then writing-plans is re-invoked for a second plan. Before the second plan
# creates any tasks, a clarifying AskUserQuestion is legitimate — the
# TaskCreate from plan 1 must not count as "tasks created after arm".
cat > "$WORK/rearm-second-plan.jsonl" <<'EOF'
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"superpowers-extended-cc:writing-plans"}}]}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"TaskCreate","input":{"subject":"Task 1","description":"goal"}}]}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"AskUserQuestion","input":{"questions":[{"question":"Plan complete. How would you like to execute it?","options":[{"label":"Subagent-Driven (this session)"},{"label":"Native (this session)"}]}]}}]}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"superpowers-extended-cc:writing-plans"}}]}}
EOF
INPUT=$(make_wrong_options_input "$WORK/rearm-second-plan.jsonl")
rc=$(run_hook "$INPUT")
assert "clarifying question in second plan cycle → allow" "0" "$rc"
# Once the second plan creates a task, the guard must arm again.
cat "$WORK/rearm-second-plan.jsonl" > "$WORK/rearm-with-taskcreate.jsonl"
cat >> "$WORK/rearm-with-taskcreate.jsonl" <<'EOF'
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"TaskCreate","input":{"subject":"Task 1 of plan 2","description":"goal"}}]}}
EOF
INPUT=$(make_wrong_options_input "$WORK/rearm-with-taskcreate.jsonl")
rc=$(run_hook "$INPUT")
assert "wrong menu after second plan's TaskCreate → block" "2" "$rc"
echo ""

echo "Test 20: invalid-UTF-8 byte in transcript poisons only its own line"
# Regression: text-mode readlines() threw UnicodeDecodeError for the WHOLE
# file on one bad byte, silently disarming the guard for the session.
{ printf '\x80 corrupt line\n'; cat "$WORK/armed-via-skill.jsonl"; } > "$WORK/badutf8-armed.jsonl"
INPUT=$(make_wrong_options_input "$WORK/badutf8-armed.jsonl")
rc=$(run_hook "$INPUT")
assert "armed transcript with bad byte + wrong options → still block" "2" "$rc"
INPUT=$(make_compliant_input "$WORK/badutf8-armed.jsonl")
rc=$(run_hook "$INPUT")
assert "armed transcript with bad byte + compliant → allow" "0" "$rc"
echo ""

echo "Test 21: /bin/bash canary — block path must work on stock macOS bash 3.2"
# Claude Code invokes hooks through run-hook.cmd (exec bash), which on a
# stock Mac is 3.2 — where e.g. an IFS of \\x01 silently fails to split (CTLESC).
# One block scenario under /bin/bash catches any always-allow regression there.
INPUT=$(make_wrong_options_input "$WORK/armed-via-skill.jsonl")
_rc=0
env HOME="$ISOLATED_HOME" /bin/bash "$HOOK" >/dev/null 2>"$WORK/stderr" <<< "$INPUT" && _rc=$? || _rc=$?
assert "armed wrong-menu blocks under /bin/bash" "2" "$_rc"
echo ""

echo "Test 23: skill-body injection after arm must NOT disarm"
# Live miss (2026-09-12): invoking writing-plans injects its body as a user
# message beginning "Base directory for this skill:"; that body names
# executing-plans in its handoff section, which the scan took as a disarm
# signal one line after the arm. The guard then slept through the real handoff.
python3 -c "
import json, sys
body = 'Base directory for this skill: /x/skills/writing-plans\n\n## Execution Handoff\nInvoke the Skill tool: superpowers-extended-cc:subagent-driven-development ... Invoke superpowers-extended-cc:executing-plans for the plan path.'
lines = [
    {'type': 'assistant', 'message': {'content': [{'type': 'tool_use', 'name': 'Skill', 'input': {'skill': 'superpowers-extended-cc:writing-plans'}}]}},
    {'type': 'user', 'message': {'content': [{'type': 'text', 'text': body}]}},
    {'type': 'assistant', 'message': {'content': [{'type': 'tool_use', 'name': 'TaskCreate', 'input': {'subject': 'Task 1', 'description': 'goal'}}]}},
]
with open(sys.argv[1], 'w') as f:
    for l in lines:
        f.write(json.dumps(l) + '\n')
" "$WORK/skill-body-after-arm.jsonl"
INPUT=$(make_wrong_options_input "$WORK/skill-body-after-arm.jsonl")
rc=$(run_hook "$INPUT")
assert "skill body mention does not disarm → wrong menu blocks" "2" "$rc"
# A human instruction that merely NAMES the execution skill late in a long
# message (free text, no <command-name> tag) is a mention, not an invocation,
# and must NOT disarm on its own - user-message arm/disarm only fires on a
# genuine slash-command <command-name> tag. If the model actually acts on the
# instruction it calls the Skill tool, which arms/disarms via tool_use as before.
python3 -c "
import json, sys
doc = 'Some context about the plan first. ' * 12 + 'Now run superpowers-extended-cc:executing-plans on it instead.'
lines = [
    {'type': 'assistant', 'message': {'content': [{'type': 'tool_use', 'name': 'Skill', 'input': {'skill': 'superpowers-extended-cc:writing-plans'}}]}},
    {'type': 'assistant', 'message': {'content': [{'type': 'tool_use', 'name': 'TaskCreate', 'input': {'subject': 'Task 1', 'description': 'goal'}}]}},
    {'type': 'user', 'message': {'content': doc}},
]
with open(sys.argv[1], 'w') as f:
    for l in lines:
        f.write(json.dumps(l) + '\n')
" "$WORK/late-human-invocation.jsonl"
INPUT=$(make_wrong_options_input "$WORK/late-human-invocation.jsonl")
rc=$(run_hook "$INPUT")
assert "mention of execution skill in free text does not disarm → still blocked" "2" "$rc"
# A real invocation at the head of a user message still disarms.
INPUT=$(make_wrong_options_input "$WORK/disarmed-by-execution.jsonl")
rc=$(run_hook "$INPUT")
assert "execution Skill invocation still disarms → allow" "0" "$rc"
echo ""

echo "Test 26: user message that only MENTIONS writing-plans (no command-name tag) must NOT arm"
# A slash command's injected body may mention a skill by name without invoking
# it; a mention is not an invocation and must not arm the guard.
python3 -c "
import json, sys
body = 'Stub command body. Next step: /superpowers-extended-cc:writing-plans'
lines = [
    {'type': 'user', 'message': {'content': body}},
    {'type': 'assistant', 'message': {'content': [{'type': 'tool_use', 'name': 'TaskCreate', 'input': {'subject': 'Stub task', 'description': 'goal'}}]}},
]
with open(sys.argv[1], 'w') as f:
    for l in lines:
        f.write(json.dumps(l) + '\n')
" "$WORK/mention-only-no-arm.jsonl"
INPUT=$(python3 -c "
import json, sys
inp = {
    'tool_name': 'AskUserQuestion',
    'tool_input': {'questions': [{'question': 'Stub question?', 'header': 'Stub', 'options': [{'label': 'Stub A'}, {'label': 'Stub B'}]}]},
    'transcript_path': sys.argv[1],
    'cwd': sys.argv[2]
}
print(json.dumps(inp))
" "$WORK/mention-only-no-arm.jsonl" "$WORK/project")
rc=$(run_hook "$INPUT")
assert "mention-only body does not arm → unrelated question allowed" "0" "$rc"
echo ""

echo "Test 27: user message that only MENTIONS an execution skill must NOT disarm a real arm"
# Same rule in reverse: a genuinely armed guard must stay armed even if a
# later user message body merely mentions an execution skill in passing.
python3 -c "
import json, sys
mention = 'Stub note mentioning /superpowers-extended-cc:executing-plans and subagent-driven-development in passing, unrelated to this exchange.'
lines = [
    {'type': 'user', 'message': {'content': '<command-message>writing-plans</command-message><command-name>/superpowers-extended-cc:writing-plans</command-name>'}},
    {'type': 'assistant', 'message': {'content': [{'type': 'tool_use', 'name': 'TaskCreate', 'input': {'subject': 'Task 1', 'description': 'goal'}}]}},
    {'type': 'user', 'message': {'content': mention}},
]
with open(sys.argv[1], 'w') as f:
    for l in lines:
        f.write(json.dumps(l) + '\n')
" "$WORK/mention-only-no-disarm.jsonl"
INPUT=$(make_wrong_options_input "$WORK/mention-only-no-disarm.jsonl")
rc=$(run_hook "$INPUT")
assert "mention-only body does not disarm → armed guard still blocks wrong menu" "2" "$rc"
echo ""

echo "Test 28: genuine command-name tag invocation still arms and blocks a non-handoff question"
python3 -c "
import json, sys
lines = [
    {'type': 'user', 'message': {'content': '<command-message>writing-plans</command-message><command-name>/superpowers-extended-cc:writing-plans</command-name>'}},
    {'type': 'assistant', 'message': {'content': [{'type': 'tool_use', 'name': 'TaskCreate', 'input': {'subject': 'Task 1', 'description': 'goal'}}]}},
]
with open(sys.argv[1], 'w') as f:
    for l in lines:
        f.write(json.dumps(l) + '\n')
" "$WORK/genuine-command-tag-arm.jsonl"
INPUT=$(python3 -c "
import json, sys
inp = {
    'tool_name': 'AskUserQuestion',
    'tool_input': {'questions': [{'question': 'Stub question?', 'header': 'Stub', 'options': [{'label': 'Stub A'}, {'label': 'Stub B'}]}]},
    'transcript_path': sys.argv[1],
    'cwd': sys.argv[2]
}
print(json.dumps(inp))
" "$WORK/genuine-command-tag-arm.jsonl" "$WORK/project")
rc=$(run_hook "$INPUT")
assert "genuine command-name tag invocation arms → non-handoff question blocked" "2" "$rc"
echo ""

echo "Test 29: a user message that QUOTES the command-name tag in prose must NOT arm"
python3 -c "
import json, sys
body = 'The hook checks <command-name>/superpowers-extended-cc:writing-plans</command-name>, just explaining.'
lines = [
    {'type': 'user', 'message': {'content': body}},
    {'type': 'assistant', 'message': {'content': [{'type': 'tool_use', 'name': 'TaskCreate', 'input': {'subject': 'Stub task', 'description': 'goal'}}]}},
]
with open(sys.argv[1], 'w') as f:
    for l in lines:
        f.write(json.dumps(l) + '\n')
" "$WORK/quoted-tag-no-arm.jsonl"
INPUT=$(python3 -c "
import json, sys
inp = {
    'tool_name': 'AskUserQuestion',
    'tool_input': {'questions': [{'question': 'Stub question?', 'header': 'Stub', 'options': [{'label': 'Stub A'}, {'label': 'Stub B'}]}]},
    'transcript_path': sys.argv[1],
    'cwd': sys.argv[2]
}
print(json.dumps(inp))
" "$WORK/quoted-tag-no-arm.jsonl" "$WORK/project")
rc=$(run_hook "$INPUT")
assert "quoted tag in prose does not arm → unrelated question allowed" "0" "$rc"
echo ""

echo "Test 30: a user message that QUOTES an execution-skill command-name tag in prose must NOT disarm"
python3 -c "
import json, sys
mention = 'Explaining the format: it looks like <command-name>/superpowers-extended-cc:executing-plans</command-name> in the transcript.'
lines = [
    {'type': 'user', 'message': {'content': '<command-message>writing-plans</command-message><command-name>/superpowers-extended-cc:writing-plans</command-name>'}},
    {'type': 'assistant', 'message': {'content': [{'type': 'tool_use', 'name': 'TaskCreate', 'input': {'subject': 'Task 1', 'description': 'goal'}}]}},
    {'type': 'user', 'message': {'content': mention}},
]
with open(sys.argv[1], 'w') as f:
    for l in lines:
        f.write(json.dumps(l) + '\n')
" "$WORK/quoted-tag-no-disarm.jsonl"
INPUT=$(make_wrong_options_input "$WORK/quoted-tag-no-disarm.jsonl")
rc=$(run_hook "$INPUT")
assert "quoted execution-skill tag in prose does not disarm → armed guard still blocks wrong menu" "2" "$rc"
echo ""

echo "Test 31: the real command-message/command-name/command-args invocation format still arms"
python3 -c "
import json, sys
lines = [
    {'type': 'user', 'message': {'content': '<command-message>writing-plans</command-message>\n<command-name>/superpowers-extended-cc:writing-plans</command-name>\n<command-args>docs/plans/stub.md</command-args>'}},
    {'type': 'assistant', 'message': {'content': [{'type': 'tool_use', 'name': 'TaskCreate', 'input': {'subject': 'Task 1', 'description': 'goal'}}]}},
]
with open(sys.argv[1], 'w') as f:
    for l in lines:
        f.write(json.dumps(l) + '\n')
" "$WORK/real-format-with-args-arm.jsonl"
INPUT=$(python3 -c "
import json, sys
inp = {
    'tool_name': 'AskUserQuestion',
    'tool_input': {'questions': [{'question': 'Stub question?', 'header': 'Stub', 'options': [{'label': 'Stub A'}, {'label': 'Stub B'}]}]},
    'transcript_path': sys.argv[1],
    'cwd': sys.argv[2]
}
print(json.dumps(inp))
" "$WORK/real-format-with-args-arm.jsonl" "$WORK/project")
rc=$(run_hook "$INPUT")
assert "real command-message/command-name/command-args format arms → non-handoff question blocked" "2" "$rc"
echo ""

echo "Test 32: wrong-structure block message describes the Native option, not the old WITHOUT phrasing"
INPUT=$(make_wrong_options_input "$WORK/armed-via-skill.jsonl")
run_hook "$INPUT" >/dev/null || true
assert_stderr_contains "names the Native option's single whole-branch review" "one fresh reviewer on the most capable model checks the whole branch"
if grep -qF "WITHOUT the per-task review loop" "$WORK/stderr" 2>/dev/null; then
    echo "  [FAIL] must not contain stale WITHOUT phrasing"
    FAILED=$((FAILED + 1))
else
    echo "  [PASS] must not contain stale WITHOUT phrasing"
fi
echo ""

echo "Test 33: wrong-structure block message drops the old 'other option gives up' line"
INPUT=$(make_wrong_options_input "$WORK/armed-via-skill.jsonl")
run_hook "$INPUT" >/dev/null || true
if grep -qF "That review loop is what the other option gives up" "$WORK/stderr" 2>/dev/null; then
    echo "  [FAIL] must not contain stale 'other option gives up' line"
    FAILED=$((FAILED + 1))
else
    echo "  [PASS] must not contain stale 'other option gives up' line"
fi
echo ""

echo "Test 41: wrong-structure block message must not contain stale 'Good default' phrasing"
INPUT=$(make_wrong_options_input "$WORK/armed-via-skill.jsonl")
run_hook "$INPUT" >/dev/null || true
if grep -qF "Good default" "$WORK/stderr" 2>/dev/null; then
    echo "  [FAIL] must not contain stale 'Good default' phrasing"
    FAILED=$((FAILED + 1))
else
    echo "  [PASS] must not contain stale 'Good default' phrasing"
fi
echo ""

echo "Test 43: the retired Parallel Session menu no longer satisfies the guard → block"
INPUT=$(python3 -c "
import json, sys
print(json.dumps({
    'tool_name': 'AskUserQuestion',
    'tool_input': {'questions': [{
        'question': 'Plan complete and saved to docs/superpowers/plans/2026-06-10-foo.md. How would you like to execute it?',
        'header': 'Execution',
        'options': [{'label': 'Subagent-Driven (this session)', 'description': 'd'},
                    {'label': 'Parallel Session (separate)', 'description': 'd'}]}]},
    'transcript_path': sys.argv[1],
    'cwd': sys.argv[2]
}))
" "$WORK/armed-via-skill.jsonl" "$WORK/project")
rc=$(run_hook "$INPUT")
assert "old Subagent-Driven + Parallel Session menu → block" "2" "$rc"
assert_stderr_contains "teach message names Native" "Native (this session)"
echo ""

# ---------------------------------------------------------------------------
# Issue #42: unrelated questions once execution has begun (T42a-T42j)
# ---------------------------------------------------------------------------
# The guard polices the plan-to-execution handoff, not every question that
# follows a plan. Execution that starts without an execution Skill call (the
# skill is already in context, or session rules drive it) leaves artefacts:
# an Agent dispatch or a TaskUpdate to in_progress AFTER the plan's tasks were
# created. Those end the handoff window. A question asked before any artefact
# is denied once with the teach message; the same plan point is then handled.

J_WP='{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"superpowers-extended-cc:writing-plans"}}]}}'
J_BODY='{"type":"user","message":{"content":[{"type":"text","text":"Base directory for this skill: /x/skills/writing-plans\n\n... superpowers-extended-cc:subagent-driven-development ... superpowers-extended-cc:executing-plans ..."}]}}'
J_TC='{"type":"assistant","message":{"content":[{"type":"tool_use","name":"TaskCreate","input":{"subject":"Task 1","description":"goal"}}]}}'
J_AG='{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Agent","input":{"description":"implement task 1","prompt":"implement task 1"}}]}}'
J_TU='{"type":"assistant","message":{"content":[{"type":"tool_use","name":"TaskUpdate","input":{"taskId":"1","status":"in_progress"}}]}}'
J_TU_DEP='{"type":"assistant","message":{"content":[{"type":"tool_use","name":"TaskUpdate","input":{"taskId":"2","addBlockedBy":["1"]}}]}}'
J_SDD='{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"superpowers-extended-cc:subagent-driven-development"}}]}}'
J_HQ='{"type":"assistant","message":{"content":[{"type":"tool_use","name":"AskUserQuestion","input":{"questions":[{"question":"How would you like to execute it?","options":[{"label":"Subagent-Driven (this session)"},{"label":"Native (this session)"}]}]}}]}}'
J_ASK='{"type":"assistant","message":{"content":[{"type":"tool_use","id":"toolu_q1","name":"AskUserQuestion","input":{"questions":[{"question":"Park or drop this idea?","options":[{"label":"Park"},{"label":"Drop"}]}]}}]}}'
# A denied PreToolUse call comes back as an error tool_result carrying the
# hook's stderr; both content shapes (string and text-block list) occur.
J_DENIED_STR='{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"toolu_q1","is_error":true,"content":"PreToolUse:AskUserQuestion hook error: [run-hook.cmd pre-askuser-handoff-guard]: EXECUTION HANDOFF VIOLATION - WRONG AskUserQuestion STRUCTURE\n..."}]}}'
J_DENIED_LIST='{"type":"user","message":{"content":[{"type":"tool_result","tool_use_id":"toolu_q1","is_error":true,"content":[{"type":"text","text":"PreToolUse:AskUserQuestion hook error: EXECUTION HANDOFF VIOLATION - WRONG AskUserQuestion STRUCTURE"}]}]}}'
J_QUOTED='{"type":"assistant","message":{"content":[{"type":"text","text":"The hook said EXECUTION HANDOFF VIOLATION earlier."}]}}'

j_transcript() { local out="$1"; shift; printf '%s\n' "$@" > "$out"; }

make_unrelated_input() {
    local transcript="$1" cwd="${2:-$WORK/project}"
    jq -nc --arg tp "$transcript" --arg cwd "$cwd" \
        '{tool_name:"AskUserQuestion",cwd:$cwd,transcript_path:$tp,tool_input:{questions:[{question:"Branch done. What next?",header:"Finish",options:[{label:"Merge locally"},{label:"Create PR"},{label:"Keep branch"}]}]}}'
}

echo "Test T42a: Agent dispatch + TaskUpdate(in_progress) after the plan's tasks, no execution Skill → allow"
j_transcript "$WORK/t42a.jsonl" "$J_WP" "$J_TC" "$J_AG" "$J_TU"
rc=$(run_hook "$(make_unrelated_input "$WORK/t42a.jsonl")")
assert "exit code" "0" "$rc"
echo ""

echo "Test T42b: Agent dispatch alone after the plan's tasks → allow"
j_transcript "$WORK/t42b.jsonl" "$J_WP" "$J_TC" "$J_AG"
rc=$(run_hook "$(make_unrelated_input "$WORK/t42b.jsonl")")
assert "exit code" "0" "$rc"
echo ""

echo "Test T42c: TaskUpdate(in_progress) alone after the plan's tasks → allow"
j_transcript "$WORK/t42c.jsonl" "$J_WP" "$J_TC" "$J_TU"
rc=$(run_hook "$(make_unrelated_input "$WORK/t42c.jsonl")")
assert "exit code" "0" "$rc"
echo ""

echo "Test T42d: second plan in a session after a compliant first cycle, executed via Agent → allow"
j_transcript "$WORK/t42d.jsonl" "$J_WP" "$J_TC" "$J_HQ" "$J_SDD" "$J_AG" "$J_WP" "$J_TC" "$J_AG"
rc=$(run_hook "$(make_unrelated_input "$WORK/t42d.jsonl")")
assert "exit code" "0" "$rc"
echo ""

echo "Test T42e: writing-plans body injected after the Skill call, then Agent + TaskUpdate → allow"
j_transcript "$WORK/t42e.jsonl" "$J_WP" "$J_BODY" "$J_TC" "$J_AG" "$J_TU"
rc=$(run_hook "$(make_unrelated_input "$WORK/t42e.jsonl")")
assert "exit code" "0" "$rc"
echo ""

echo "Test T42f: exploration Agent BEFORE the plan's tasks does not end the handoff window → block"
j_transcript "$WORK/t42f.jsonl" "$J_WP" "$J_AG" "$J_TC"
rc=$(run_hook "$(make_wrong_options_input "$WORK/t42f.jsonl")")
assert "exit code" "2" "$rc"
echo ""

echo "Test T42g: TaskUpdate without status (dependency wiring) after the tasks → still block"
j_transcript "$WORK/t42g.jsonl" "$J_WP" "$J_TC" "$J_TU_DEP"
rc=$(run_hook "$(make_wrong_options_input "$WORK/t42g.jsonl")")
assert "exit code" "2" "$rc"
echo ""

echo "Test T42h: one-shot - question re-asked after one denial (string tool_result) → allow"
j_transcript "$WORK/t42h.jsonl" "$J_WP" "$J_TC" "$J_ASK" "$J_DENIED_STR"
rc=$(run_hook "$(make_unrelated_input "$WORK/t42h.jsonl")")
assert "exit code" "0" "$rc"
echo ""

echo "Test T42i: one-shot - denial carried as a text-block list tool_result → allow"
j_transcript "$WORK/t42i.jsonl" "$J_WP" "$J_TC" "$J_ASK" "$J_DENIED_LIST"
rc=$(run_hook "$(make_unrelated_input "$WORK/t42i.jsonl")")
assert "exit code" "0" "$rc"
echo ""

echo "Test T42j: a denial before the plan's latest TaskCreate does not cover the new plan point → block"
j_transcript "$WORK/t42j.jsonl" "$J_WP" "$J_TC" "$J_ASK" "$J_DENIED_STR" "$J_TC"
rc=$(run_hook "$(make_wrong_options_input "$WORK/t42j.jsonl")")
assert "exit code" "2" "$rc"
echo ""

echo "Test T42k: the violation text quoted in assistant prose is not a denial → block"
j_transcript "$WORK/t42k.jsonl" "$J_WP" "$J_TC" "$J_QUOTED"
rc=$(run_hook "$(make_wrong_options_input "$WORK/t42k.jsonl")")
assert "exit code" "2" "$rc"
echo ""

echo "Test T42l: first unrelated question right after the plan's tasks is still denied once → block"
j_transcript "$WORK/t42l.jsonl" "$J_WP" "$J_TC"
rc=$(run_hook "$(make_unrelated_input "$WORK/t42l.jsonl")")
assert "exit code" "2" "$rc"
echo ""

echo "=== Summary: $FAILED failure(s) ==="
exit "$FAILED"
