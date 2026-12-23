#!/usr/bin/env bash
# run-checks: slow
# File: scripts/tests/test-vendor-budget-hooks.sh
# Purpose: Regression tests for the context-budget vendor hook wrappers and
#          their shared lib (TADR-0003/0004 item #3). Self-contained: throwaway
#          workspace in mktemp -d, stub context-budget.sh driven by FAKE_* env.
set -u
unset WORKSPACE_ROOT WORKSPACE_SESSION_LOOP WORKSPACE_SESSION_LOOP_PROJECT WORKSPACE_SESSION_PROJECT \
      WORKSPACE_SESSION_SEQ WORKSPACE_SESSION_KILL_AFTER   # else the sandbox hooks write to the inherited root
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/scripts/hooks" "$TMP/.context-budget"
cp "$SRC_ROOT"/scripts/hooks/context-budget-* "$TMP/scripts/hooks/" 2>/dev/null || true
cat > "$TMP/scripts/context-budget.sh" <<'STUB'
#!/usr/bin/env bash
[ "${1:-}" = register ] && { [ -n "${FAKE_REGISTER_OUT:-}" ] && printf '%s\n' "$FAKE_REGISTER_OUT"; exit 0; }
[ "${1:-}" = "check" ] || exit 0
st="${FAKE_STATUS:-OK}"; tk="${FAKE_TOKENS:-1000}"
echo "runtime=stub method=exact tokens=$tk threshold=150000 warn=120000 pct=1 status=$st artifact=/dev/null"
case "$st" in OK) exit 0 ;; WARN) exit 1 ;; STOP) exit 2 ;; esac
STUB
chmod +x "$TMP/scripts/context-budget.sh"
touch "$TMP/fake-transcript"
cd "$TMP"
HOOKS="$TMP/scripts/hooks"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq() { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }
assert_empty() { [ -z "$2" ] && ok "$1" || bad "$1 (expected empty, got [$2])"; }
reset_state() { rm -f "$TMP/.context-budget"/hook-*; }
# Each lib call in a fresh subshell so sourcing is isolated.
libcheck() { ( . "$HOOKS/context-budget-hook-lib.sh"; budget_hook_check "$@" ); }

echo "T1: lib escalation-only semantics"
reset_state
out=$(CHECK_EVERY=0 FAKE_STATUS=OK libcheck claude s1); assert_empty "T1a: OK silent" "$out"
out=$(CHECK_EVERY=0 FAKE_STATUS=WARN FAKE_TOKENS=125000 libcheck claude s1)
assert_eq "T1b: OK->WARN speaks" "$out" "WARN 125000 150000"
out=$(CHECK_EVERY=0 FAKE_STATUS=WARN FAKE_TOKENS=126000 libcheck claude s1)
assert_empty "T1c: WARN->WARN silent" "$out"
out=$(CHECK_EVERY=0 FAKE_STATUS=STOP FAKE_TOKENS=151000 libcheck claude s1)
assert_eq "T1d: WARN->STOP speaks" "$out" "STOP 151000 150000"
out=$(CHECK_EVERY=0 FAKE_STATUS=WARN FAKE_TOKENS=126000 libcheck claude s1)
assert_empty "T1e: STOP->WARN silent (never de-escalates loudly)" "$out"

echo "T2: lib throttle"
reset_state
out=$(CHECK_EVERY=9999 FAKE_STATUS=WARN FAKE_TOKENS=125000 libcheck claude s2)
assert_eq "T2a: first call runs" "$out" "WARN 125000 150000"
out=$(CHECK_EVERY=9999 FAKE_STATUS=STOP FAKE_TOKENS=151000 libcheck claude s2)
assert_empty "T2b: second call inside window is throttled" "$out"

echo "T3: lib fail-open"
reset_state
chmod -x "$TMP/scripts/context-budget.sh"
out=$(CHECK_EVERY=0 FAKE_STATUS=WARN libcheck claude s3); rc=$?
assert_eq "T3a: broken check script -> rc 0" "$rc" "0"
assert_empty "T3b: broken check script -> silent" "$out"
chmod +x "$TMP/scripts/context-budget.sh"

echo "T4: claude wrapper envelope preserved"
reset_state
mkdir -p "$TMP/projects/p"; : > "$TMP/projects/p/s4.jsonl"
payload="{\"session_id\":\"s4\",\"transcript_path\":\"$TMP/projects/p/s4.jsonl\"}"
err=$(echo "$payload" | CHECK_EVERY=0 FAKE_STATUS=WARN FAKE_TOKENS=125000 \
      "$HOOKS/context-budget-claude-hook.sh" 2>&1 >/dev/null); rc=$?
assert_eq "T4a: WARN exits 2" "$rc" "2"
assert_contains "T4b: WARN text on stderr" "$err" "CONTEXT BUDGET WARN: this session is at 125000 tokens"
reset_state
err=$(echo "$payload" | CHECK_EVERY=0 FAKE_STATUS=OK \
      "$HOOKS/context-budget-claude-hook.sh" 2>&1 >/dev/null); rc=$?
assert_eq "T4c: OK exits 0" "$rc" "0"
assert_empty "T4d: OK silent" "$err"

echo "T5: codex wrapper JSON envelope"
reset_state
payload="{\"session_id\":\"s5\",\"transcript_path\":\"$TMP/fake-transcript\"}"
out=$(echo "$payload" | CHECK_EVERY=0 FAKE_STATUS=WARN FAKE_TOKENS=125000 \
      "$HOOKS/context-budget-codex-hook.sh"); rc=$?
assert_eq "T5a: exit 0" "$rc" "0"
ctx=$(echo "$out" | jq -r '.hookSpecificOutput.additionalContext')
assert_contains "T5b: additionalContext carries WARN text" "$ctx" "CONTEXT BUDGET WARN"
assert_eq "T5c: hookEventName" "$(echo "$out" | jq -r '.hookSpecificOutput.hookEventName')" "UserPromptSubmit"
reset_state
out=$(echo "$payload" | CHECK_EVERY=0 FAKE_STATUS=OK "$HOOKS/context-budget-codex-hook.sh")
assert_empty "T5d: OK silent" "$out"

echo "T9: opencode runtime measurement (real script, fake sqlite db)"
if command -v sqlite3 >/dev/null 2>&1; then
  OTMP="$(mktemp -d)"
  mkdir -p "$OTMP/scripts" "$OTMP/.context-budget/sessions"
  cp "$SRC_ROOT/scripts/context-budget.sh" "$OTMP/scripts/"
  cp "$SRC_ROOT/context-budget.env" "$OTMP/" 2>/dev/null || true
  DB="$OTMP/opencode.db"
  sqlite3 "$DB" <<'SQL'
CREATE TABLE session (id text PRIMARY KEY, directory text, time_updated integer,
  tokens_input integer DEFAULT 0, tokens_output integer DEFAULT 0,
  tokens_reasoning integer DEFAULT 0, tokens_cache_read integer DEFAULT 0);
CREATE TABLE message (id text PRIMARY KEY, session_id text, data text);
INSERT INTO session VALUES ('ses_test','/tmp',0,128,9,31,12416);
INSERT INTO message VALUES ('msg_1','ses_test',
  '{"role":"assistant","tokens":{"total":12584,"input":128,"output":9,"reasoning":31,"cache":{"write":0,"read":12416}}}');
INSERT INTO message VALUES ('msg_2','ses_other',
  '{"role":"assistant","tokens":{"total":999999}}');
SQL
  out=$(cd "$OTMP" && OPENCODE_SESSION_ID=ses_test \
        ./scripts/context-budget.sh check --runtime opencode --transcript "$DB" 2>&1); rc=$?
  assert_contains "T9a: exact token count from message.data" "$out" "tokens=12584"
  assert_contains "T9b: method exact" "$out" "method=exact"
  assert_eq "T9c: OK exit code" "$rc" "0"
  out=$(cd "$OTMP" && OPENCODE_SESSION_ID=ses_missing \
        ./scripts/context-budget.sh check --runtime opencode --transcript "$DB" 2>&1); rc=$?
  [ "$rc" -ne 0 ] && [ "$rc" -ne 1 ] && [ "$rc" -ne 2 ] \
    && ok "T9d: unknown session -> error exit" || bad "T9d: unknown session -> error exit (rc=$rc)"
  rm -rf "$OTMP"
else
  echo "  skip: sqlite3 not available"
fi

echo "T6: gemini wrapper JSON-only stdout"
reset_state
out=$(echo '{"session_id":"s6"}' | CHECK_EVERY=0 FAKE_STATUS=OK "$HOOKS/context-budget-gemini-hook.sh"); rc=$?
assert_eq "T6a: silent case prints {}" "$out" "{}"
assert_eq "T6b: exit 0" "$rc" "0"
reset_state
out=$(echo '{"session_id":"s6"}' | CHECK_EVERY=0 FAKE_STATUS=STOP FAKE_TOKENS=151000 \
      "$HOOKS/context-budget-gemini-hook.sh")
echo "$out" | jq -e . >/dev/null 2>&1 && ok "T6c: stdout is valid JSON" || bad "T6c: stdout is valid JSON"
assert_contains "T6d: STOP text present" "$(echo "$out" | jq -r '.hookSpecificOutput.additionalContext')" "CONTEXT BUDGET STOP"

echo "T10: repo .gemini/settings.json carries both hooks"
S="$SRC_ROOT/.gemini/settings.json"
assert_contains "T10a: graphify BeforeTool preserved" "$(jq -r '.hooks.BeforeTool[0].hooks[0].command' "$S")" "graphify"
assert_contains "T10b: BeforeAgent budget hook wired" "$(jq -r '.hooks.BeforeAgent[0].hooks[0].command' "$S")" "context-budget-gemini-hook.sh"
assert_eq "T10c: telemetry block intact" "$(jq -r '.telemetry.enabled' "$S")" "true"

echo "T7: opencode wrapper plain-text output"
reset_state
out=$(CHECK_EVERY=0 FAKE_STATUS=WARN FAKE_TOKENS=125000 \
      "$HOOKS/context-budget-opencode-hook.sh" ses_x); rc=$?
assert_eq "T7a: exit 0" "$rc" "0"
assert_contains "T7b: WARN text" "$out" "CONTEXT BUDGET WARN: this session is at 125000 tokens"
reset_state
out=$(CHECK_EVERY=0 FAKE_STATUS=OK "$HOOKS/context-budget-opencode-hook.sh" ses_x)
assert_empty "T7c: OK silent" "$out"
out=$(CHECK_EVERY=0 FAKE_STATUS=WARN "$HOOKS/context-budget-opencode-hook.sh")
assert_empty "T7d: missing sessionID -> silent fail-open" "$out"

echo "T8: copilot wrapper — additionalContext at start, block only at STOP"
reset_state
mkdir -p "$TMP/copilot-state/s8"; touch "$TMP/copilot-state/s8/events.jsonl"
start_payload='{"sessionId":"s8","cwd":"/x","source":"resume"}'
out=$(echo "$start_payload" | CHECK_EVERY=0 FAKE_STATUS=WARN FAKE_TOKENS=125000 \
      COPILOT_STATE_DIR="$TMP/copilot-state" "$HOOKS/context-budget-copilot-hook.sh" sessionStart)
assert_contains "T8a: sessionStart WARN -> additionalContext" \
  "$(echo "$out" | jq -r '.additionalContext')" "CONTEXT BUDGET WARN"
reset_state
stop_payload="{\"sessionId\":\"s8\",\"transcriptPath\":\"$TMP/fake-transcript\",\"stopReason\":\"end_turn\",\"stop_hook_active\":false}"
out=$(echo "$stop_payload" | CHECK_EVERY=0 FAKE_STATUS=WARN FAKE_TOKENS=125000 \
      "$HOOKS/context-budget-copilot-hook.sh" agentStop)
assert_empty "T8b: agentStop WARN -> silent (block only at STOP)" "$out"
out=$(echo "$stop_payload" | CHECK_EVERY=0 FAKE_STATUS=STOP FAKE_TOKENS=151000 \
      "$HOOKS/context-budget-copilot-hook.sh" agentStop)
assert_eq "T8c: agentStop STOP -> block" "$(echo "$out" | jq -r '.decision')" "block"
assert_contains "T8d: reason carries STOP text" "$(echo "$out" | jq -r '.reason')" "CONTEXT BUDGET STOP"
active_payload="{\"sessionId\":\"s8\",\"transcriptPath\":\"$TMP/fake-transcript\",\"stopReason\":\"end_turn\",\"stop_hook_active\":true}"
reset_state
out=$(echo "$active_payload" | CHECK_EVERY=0 FAKE_STATUS=STOP FAKE_TOKENS=151000 \
      "$HOOKS/context-budget-copilot-hook.sh" agentStop)
assert_empty "T8e: stop_hook_active -> never re-block" "$out"

echo "T13: a sync: line from hook registration reaches the session (agent-agnostic)"
SYNCL="sync: BEHIND origin/main by 2 commit(s) — pull before working"
REGOUT="registered stub session
$SYNCL"
reset_state
out=$(echo "$start_payload" | CHECK_EVERY=0 FAKE_STATUS=OK FAKE_REGISTER_OUT="$REGOUT" \
      COPILOT_STATE_DIR="$TMP/copilot-state" "$HOOKS/context-budget-copilot-hook.sh" sessionStart)
assert_eq "T13a: copilot sessionStart relays only the sync line" "$(echo "$out" | jq -r '.additionalContext' 2>/dev/null)" "$SYNCL"
reset_state
out=$(echo "$start_payload" | CHECK_EVERY=0 FAKE_STATUS=WARN FAKE_TOKENS=125000 FAKE_REGISTER_OUT="$REGOUT" \
      COPILOT_STATE_DIR="$TMP/copilot-state" "$HOOKS/context-budget-copilot-hook.sh" sessionStart)
ctx=$(echo "$out" | jq -r '.additionalContext' 2>/dev/null)
assert_contains "T13b: sync line beside a WARN" "$ctx" "$SYNCL"
assert_contains "T13b: WARN kept" "$ctx" "CONTEXT BUDGET WARN"
reset_state
out=$(echo "{\"session_id\":\"s13\",\"transcript_path\":\"$TMP/fake-transcript\"}" | CHECK_EVERY=0 FAKE_REGISTER_OUT="$REGOUT" \
      "$HOOKS/context-budget-codex-hook.sh" SessionStart)
assert_eq "T13c: codex SessionStart relays the sync line" "$(echo "$out" | jq -r '.hookSpecificOutput.additionalContext' 2>/dev/null)" "$SYNCL"
reset_state
out=$(echo "$stop_payload" | CHECK_EVERY=0 FAKE_STATUS=OK FAKE_REGISTER_OUT="$REGOUT" \
      "$HOOKS/context-budget-copilot-hook.sh" agentStop)
assert_empty "T13d: turn-end hook never relays it" "$out"
reset_state
out=$(echo "$start_payload" | CHECK_EVERY=0 FAKE_STATUS=OK FAKE_REGISTER_OUT="registered stub session" \
      COPILOT_STATE_DIR="$TMP/copilot-state" "$HOOKS/context-budget-copilot-hook.sh" sessionStart)
assert_empty "T13e: no sync line -> silent as before" "$out"

echo "T11: copilot-vscode wrapper — additionalContext at start, JSON block only at STOP"
reset_state
WS="$TMP/vscode-ws/User/workspaceStorage/hash1"
mkdir -p "$WS/GitHub.copilot-chat/transcripts" "$WS/chatSessions"
touch "$WS/GitHub.copilot-chat/transcripts/s11.jsonl" "$WS/chatSessions/s11.jsonl"
vs_payload="{\"session_id\":\"s11\",\"transcript_path\":\"$WS/GitHub.copilot-chat/transcripts/s11.jsonl\",\"cwd\":\"/x\"}"
out=$(echo "$vs_payload" | CHECK_EVERY=0 FAKE_STATUS=WARN FAKE_TOKENS=125000 \
      "$HOOKS/context-budget-copilot-vscode-hook.sh" SessionStart); rc=$?
assert_eq "T11a: SessionStart WARN exits 0" "$rc" "0"
assert_contains "T11b: WARN in hookSpecificOutput.additionalContext" \
  "$(echo "$out" | jq -r '.hookSpecificOutput.additionalContext')" "CONTEXT BUDGET WARN"
reset_state
out=$(echo "$vs_payload" | CHECK_EVERY=0 FAKE_STATUS=WARN FAKE_TOKENS=125000 \
      "$HOOKS/context-budget-copilot-vscode-hook.sh" Stop 2>&1); rc=$?
assert_eq "T11c: Stop WARN -> exit 0 (block only at STOP)" "$rc" "0"
assert_empty "T11d: Stop WARN silent" "$out"
reset_state
# A28 (ide-supervised-sessions, P3): VS Code 1.149 blocks a stop only on
# stdout {"decision":"block","reason"} with exit 0; stderr + exit 2 does not.
out=$(echo "$vs_payload" | CHECK_EVERY=0 FAKE_STATUS=STOP FAKE_TOKENS=151000 \
      "$HOOKS/context-budget-copilot-vscode-hook.sh" Stop 2>"$TMP/t11.err"); rc=$?
assert_eq "T11e: Stop STOP -> exit 0 (exit 2 does not block in VS Code 1.149)" "$rc" "0"
assert_eq "T11f: the block is stdout JSON with exactly decision+reason" "$(echo "$out" | jq -c 'keys')" '["decision","reason"]'
assert_eq "T11f2: decision is block" "$(echo "$out" | jq -r .decision)" "block"
assert_contains "T11f3: reason carries the STOP text" "$(echo "$out" | jq -r .reason)" "CONTEXT BUDGET STOP: this session is at 151000 tokens"
assert_empty "T11f4: nothing on stderr" "$(cat "$TMP/t11.err")"
vs_active="{\"session_id\":\"s11\",\"transcript_path\":\"$WS/GitHub.copilot-chat/transcripts/s11.jsonl\",\"stop_hook_active\":true}"
reset_state
out=$(echo "$vs_active" | CHECK_EVERY=0 FAKE_STATUS=STOP FAKE_TOKENS=151000 \
      "$HOOKS/context-budget-copilot-vscode-hook.sh" Stop 2>&1); rc=$?
assert_eq "T11g: stop_hook_active -> exit 0 (never re-block)" "$rc" "0"
assert_empty "T11h: stop_hook_active silent" "$out"
cli_payload="{\"sessionId\":\"s11\",\"transcript_path\":\"$WS/GitHub.copilot-chat/transcripts/s11.jsonl\"}"
reset_state
out=$(echo "$cli_payload" | CHECK_EVERY=0 FAKE_STATUS=STOP FAKE_TOKENS=151000 \
      "$HOOKS/context-budget-copilot-vscode-hook.sh" Stop 2>&1); rc=$?
assert_eq "T11i: camelCase (Copilot CLI) payload -> exit 0" "$rc" "0"
assert_empty "T11j: camelCase payload silent" "$out"
vs_fresh="{\"session_id\":\"s12\",\"transcript_path\":\"$WS/GitHub.copilot-chat/transcripts/s12.jsonl\"}"
touch "$WS/GitHub.copilot-chat/transcripts/s12.jsonl"
reset_state
out=$(echo "$vs_fresh" | CHECK_EVERY=0 FAKE_STATUS=STOP FAKE_TOKENS=151000 \
      "$HOOKS/context-budget-copilot-vscode-hook.sh" SessionStart 2>&1); rc=$?
assert_eq "T11k: missing chatSessions file -> exit 0 (fail-open)" "$rc" "0"
assert_empty "T11l: missing chatSessions file silent" "$out"

echo "T12: sidechain firing does not consume the parent's WARN slot (L32)"
reset_state
mkdir -p "$TMP/projects/p"; touch "$TMP/projects/p/s12.jsonl" "$TMP/projects/p/side-abc.jsonl"
side="{\"session_id\":\"s12\",\"transcript_path\":\"$TMP/projects/p/side-abc.jsonl\"}"
main="{\"session_id\":\"s12\",\"transcript_path\":\"$TMP/projects/p/s12.jsonl\"}"
err=$(echo "$side" | CHECK_EVERY=9999 FAKE_STATUS=WARN FAKE_TOKENS=125000 \
      "$HOOKS/context-budget-claude-hook.sh" 2>&1 >/dev/null); rc=$?
assert_eq "T12a: sidechain WARN exits 2 (child notified)" "$rc" "2"
err=$(echo "$main" | CHECK_EVERY=9999 FAKE_STATUS=WARN FAKE_TOKENS=125000 \
      "$HOOKS/context-budget-claude-hook.sh" 2>&1 >/dev/null); rc=$?
assert_eq "T12b: parent WARN still delivered after sidechain won the race" "$rc" "2"
assert_contains "T12c: parent WARN text" "$err" "CONTEXT BUDGET WARN"
[ -f "$TMP/.context-budget/hook-claude-s12.status" ] \
  && ok "T12d: parent state keyed plain" || bad "T12d: parent state file missing"
[ -f "$TMP/.context-budget/hook-claude-s12-sidechain.status" ] \
  && ok "T12e: sidechain state keyed separately" || bad "T12e: sidechain state file missing"

echo "T13: the WARN/STOP messages name step 6 and the --emit invariant (P2)"
# Three incidents prove that pointing at skills/session-rollover/SKILL.md is not
# enough at the moment of need, so the STOP message carries the operative
# sentence inline. Two facts, both from SKILL.md step 6: staging IS the
# completion criterion, and --emit takes no path argument.
libmsg() { ( . "$HOOKS/context-budget-hook-lib.sh"; budget_hook_message "$@" ); }
out=$(libmsg STOP 151000 150000)
assert_contains "T13a: STOP still opens with the budget fact" "$out" "CONTEXT BUDGET STOP: this session is at 151000 tokens"
assert_contains "T13b: STOP names step 6 as the completion criterion" "$out" "step 6"
assert_contains "T13c: STOP carries the bare --emit invariant inline" "$out" "bare --emit, no path argument"
# F48: an unsupervised session must not be told to stage — the --emit clause is
# conditional on step 6's supervised query, and the other branch launches.
assert_contains "T13i: STOP makes staging conditional on supervision" "$out" "Under a supervisor (step 6's supervised query exits 0 or 2)"
assert_contains "T13j: STOP names the unsupervised branch" "$out" "otherwise launch it as step 6 says"
assert_contains "T13k: STOP's completion criterion covers both branches" "$out" "staged or launched your successor"
# F49: no booster casing.
case "$out" in *BARE*|*" never "*) bad "T13l: STOP still carries booster casing" ;;
               *) ok "T13l: STOP drops the booster casing" ;; esac
assert_contains "T13d: STOP still points at the skill" "$out" "skills/session-rollover/SKILL.md"
assert_contains "T13e: STOP still forbids new work" "$out" "Do not start new work in this session."
out=$(libmsg WARN 125000 150000)
assert_contains "T13f: WARN names step 6 too" "$out" "step 6"
# WARN is not the moment to stage, so it keeps its prepare-to framing and does
# NOT carry the invariant.
case "$out" in *"--emit"*) bad "T13g: WARN must not carry the staging invariant" ;;
               *) ok "T13g: WARN keeps its prepare-to framing" ;; esac
assert_contains "T13h: WARN still asks the agent to tell the user" "$out" "Mention this warning"
assert_contains "T13m: WARN's completion criterion covers both branches" "$out" "staged or launched your successor"

echo "X: session-loop turn-end exit (plan 2, Task 8)"
# A vendor hook is a SEPARATE PROCESS spawned by the agent, so $PPID inside it is
# the agent. Modelling that matters: calling budget_hook_exit in-process from the
# harness (or from a bare `bash -c`) would make $PPID the *test runner*, and a
# firing exit would SIGTERM the suite instead of its subject.
# The supervisor flag is passed as an argument, never as a `VAR=1 func` prefix —
# bash leaks such an assignment past the call when the callee is a function.
XTMP="$(mktemp -d)"; mkdir -p "$XTMP/work/p"
xsent() {  # the record after $1 staged its successor (what --emit writes)
  jq -n --arg by "$1" '{schema:1, seq:9, staged:{successor:9, command:"true", by:$by}}' > "$XTMP/work/p/session-state.json"
}
cat > "$XTMP/hook.sh" <<XEOF
#!/usr/bin/env bash
set -u
. "$SRC_ROOT/scripts/hooks/context-budget-hook-lib.sh"
budget_hook_exit "\$@"
XEOF
cat > "$XTMP/agent.sh" <<XEOF
#!/usr/bin/env bash
set -u
"$XTMP/hook.sh" claude "\$1" p 2>>"$XTMP/hook.err"
i=0; while [ \$i -lt 4 ]; do sleep 0.25; i=\$((i+1)); done
echo "STILL ALIVE" >> "$XTMP/hook.err"
XEOF
chmod +x "$XTMP/hook.sh" "$XTMP/agent.sh"
# xrun <0|1 supervisor> <sid> -> stderr in $XTMP/hook.err, exit status in $XRC
xrun() {
  : > "$XTMP/hook.err"
  # The inner subshell absorbs bash's "Terminated: 15" job notice, which the
  # harness shell would otherwise print for X4 and make a pass look like a crash.
  if [ "$1" = 1 ]; then
    ( env WORKSPACE_SESSION_LOOP=1 WORKSPACE_ROOT="$XTMP" "$XTMP/agent.sh" "$2" >/dev/null 2>&1 ) 2>/dev/null
  else
    ( env -u WORKSPACE_SESSION_LOOP WORKSPACE_ROOT="$XTMP" "$XTMP/agent.sh" "$2" >/dev/null 2>&1 ) 2>/dev/null
  fi
  XRC=$?
}
xerr()  { cat "$XTMP/hook.err"; }
xsaid() { grep -v 'STILL ALIVE' "$XTMP/hook.err" || true; }

echo "X1: budget_hook_exit is inert outside the supervisor"
xsent sid-1
xrun 0 sid-1
assert_empty "X1a: silent with WORKSPACE_SESSION_LOOP unset" "$(xsaid)"
assert_contains "X1b: the agent survived" "$(xerr)" "STILL ALIVE"

echo "X2: it is inert when the staged block belongs to another session"
xrun 1 sid-OTHER
assert_empty "X2a: silent for a foreign stage" "$(xsaid)"
assert_contains "X2b: the agent survived" "$(xerr)" "STILL ALIVE"

echo "X3: it is inert when nothing is staged"
jq '.staged = null' "$XTMP/work/p/session-state.json" > "$XTMP/r.t" && mv "$XTMP/r.t" "$XTMP/work/p/session-state.json"
xrun 1 sid-1
assert_empty "X3a: silent with nothing staged" "$(xsaid)"
assert_contains "X3b: the agent survived" "$(xerr)" "STILL ALIVE"

echo "X4: it terminates its agent when all three conditions hold"
xsent sid-1
xrun 1 sid-1
assert_contains "X4a: the exit was announced" "$(xerr)" "session-loop: terminating"
case "$(xerr)" in *"STILL ALIVE"*) bad "X4b: the agent survived" ;;
                  *) ok "X4b: the agent did not survive" ;; esac
assert_eq "X4c: the agent died of SIGTERM" "$XRC" "143"

echo "X4n: under a same-named app-server child (codex 0.169+), the TUI is terminated, not the child"
mkdir -p "$XTMP/bin"; ln -sf "$(command -v bash)" "$XTMP/bin/codex"
printf '%s\n' '"$XTMP/hook.sh" codex "$2" p 2>>"$XTMP/hook.err"; sleep 2' > "$XTMP/inner.sh"
printf '%s\n' '"$XTMP/bin/codex" "$XTMP/inner.sh" app-server "$1"; sleep 1; echo "TUI ALIVE" >> "$XTMP/hook.err"' > "$XTMP/outer.sh"
xsent sid-1; : > "$XTMP/hook.err"
( env WORKSPACE_SESSION_LOOP=1 WORKSPACE_ROOT="$XTMP" XTMP="$XTMP" "$XTMP/bin/codex" "$XTMP/outer.sh" sid-1 >/dev/null 2>&1 ) 2>/dev/null
XRC=$?
assert_contains "X4n-a: the exit was announced" "$(xerr)" "session-loop: terminating"
case "$(xerr)" in *"TUI ALIVE"*) bad "X4n-b: the TUI survived (the app-server child was killed instead)" ;;
                  *) ok "X4n-b: the TUI did not survive" ;; esac
assert_eq "X4n-c: the TUI died of SIGTERM" "$XRC" "143"

echo "X5: budget_hook_should_exit is the predicate the plugin path shares"
# opencode kills from inside its own plugin process (process.pid), not from a
# hook child's $PPID, so it needs the decision without the signal.
xpred() {
  local pre=""; [ "$1" = 1 ] && pre="WORKSPACE_SESSION_LOOP=1"
  # env -u first: the suite may itself run inside a session-loop supervisor,
  # and an inherited WORKSPACE_SESSION_LOOP would fake "inside" for the outside case.
  env -u WORKSPACE_SESSION_LOOP $pre WORKSPACE_ROOT="$XTMP" bash -c '
    . "$1/scripts/hooks/context-budget-hook-lib.sh"
    budget_hook_should_exit "$2" p; echo "rc=$?"' _ "$SRC_ROOT" "$2" 2>&1
}
assert_eq "X5a: rc 0 when the staged block is mine" "$(xpred 1 sid-1)" "rc=0"
assert_eq "X5b: rc 1 for a foreign stage" "$(xpred 1 sid-OTHER)" "rc=1"
assert_eq "X5c: rc 1 outside the supervisor" "$(xpred 0 sid-1)" "rc=1"

echo "X6: the Stop wrapper is inert unless the supervisor set it up"
: > "$XTMP/w.err"
out=$(echo '{"session_id":"sid-1","transcript_path":"/h/.claude/projects/p/sid-1.jsonl","stop_hook_active":false}' \
      | env -u WORKSPACE_SESSION_LOOP WORKSPACE_ROOT="$XTMP" \
        "$HOOKS/context-budget-stop-hook.sh" claude 2>"$XTMP/w.err"); rc=$?
assert_eq "X6a: exit 0 with WORKSPACE_SESSION_LOOP unset" "$rc" "0"
assert_empty "X6b: silent with WORKSPACE_SESSION_LOOP unset" "$out$(cat "$XTMP/w.err")"
out=$(echo '{"session_id":"sid-1","transcript_path":"/h/.claude/projects/p/sid-1.jsonl","stop_hook_active":false}' \
      | env -u WORKSPACE_SESSION_LOOP_PROJECT WORKSPACE_SESSION_LOOP=1 WORKSPACE_ROOT="$XTMP" \
        "$HOOKS/context-budget-stop-hook.sh" claude 2>"$XTMP/w.err"); rc=$?
assert_eq "X6c: exit 0 with no WORKSPACE_SESSION_LOOP_PROJECT" "$rc" "0"
assert_empty "X6d: silent with no WORKSPACE_SESSION_LOOP_PROJECT" "$out$(cat "$XTMP/w.err")"

echo "X7: the Stop wrapper respects stop_hook_active (no second SIGTERM)"
out=$(echo '{"session_id":"sid-1","transcript_path":"/h/.claude/projects/p/sid-1.jsonl","stop_hook_active":true}' \
      | env WORKSPACE_SESSION_LOOP=1 WORKSPACE_SESSION_LOOP_PROJECT=p WORKSPACE_ROOT="$XTMP" \
        "$HOOKS/context-budget-stop-hook.sh" claude 2>&1); rc=$?
assert_eq "X7a: exit 0 on a hook-continued turn" "$rc" "0"
assert_empty "X7b: silent on a hook-continued turn" "$out"

echo "X8: no SIGKILL anywhere in the exit path (failure mode 9)"
if grep -rn 'kill -9\|-KILL\|SIGKILL' \
     "$SRC_ROOT/scripts/hooks/" "$SRC_ROOT/scripts/session-loop.sh" >/dev/null 2>&1
then bad "X8a: an escalation path exists"; else ok "X8a: SIGTERM only, no escalation"; fi

echo "X9: the opencode plugin pins the payload field a live probe proved"
# 2026-08-27 probe on 1.18.15: session.idle carries properties.sessionID, equal
# to chat.message's input.sessionID. Recorded here so a future "be tolerant"
# edit cannot quietly reintroduce guessed spellings. Positive + negative paired:
# X9a would fail on a plugin that reads nothing, X9b on one that reads extras.
OCP="$SRC_ROOT/.opencode/plugins/context-budget.js"
if grep -qF 'event.properties?.sessionID' "$OCP"
then ok "X9a: reads the proven field"; else bad "X9a: reads the proven field"; fi
if grep -qE 'sessionId|event\.sessionID' "$OCP"
then bad "X9b: no unproven fallback spellings remain"
else ok "X9b: no unproven fallback spellings remain"; fi
# The self-kill target is proven too: the plugin's process.pid was measured
# equal to the TUI's own pid, so this is the terminal-owning process.
if grep -qF 'process.kill(process.pid, "SIGTERM")' "$OCP"
then ok "X9c: self-kills the terminal-owning process with SIGTERM"
else bad "X9c: self-kills the terminal-owning process with SIGTERM"; fi

rm -rf "$XTMP"

echo "X10: Claude Code wiring is committed and template-owned (M31)"
# The wiring must update with git pull: tracked settings.json carries the four
# hooks + statusLine in the resolver form; the example (settings.local.json
# starter) must carry NO hooks/statusLine, or Claude Code's file merge would
# fire every hook twice.
CSJ="$SRC_ROOT/.claude/settings.json"
CSE="$SRC_ROOT/.claude/settings.json.example"
RESOLVER_PREFIX='d="${CLAUDE_PROJECT_DIR:-}"'
if [ -n "$(git -C "$SRC_ROOT" ls-files .claude/settings.json 2>/dev/null)" ]
then ok "X10a: .claude/settings.json is git-tracked"
else bad "X10a: .claude/settings.json is git-tracked"; fi
if jq empty "$CSJ" 2>/dev/null
then ok "X10b: settings.json is valid JSON"; else bad "X10b: settings.json is valid JSON"; fi
for ev in SessionStart PostToolUse SessionEnd Stop; do
  if [ "$(jq --arg e "$ev" '.hooks[$e][0].hooks | length' "$CSJ" 2>/dev/null)" -ge 1 ] 2>/dev/null
  then ok "X10c: $ev hook wired"; else bad "X10c: $ev hook wired"; fi
done
nores=$(jq -r --arg p "$RESOLVER_PREFIX" '[.hooks | to_entries[].value[].hooks[].command
                | select(startswith($p) | not)] | length' "$CSJ" 2>/dev/null)
assert_eq "X10d: every hook command uses the cwd-safe resolver prefix" "$nores" "0"
if [ "$(jq -r --arg p "$RESOLVER_PREFIX" '.statusLine.command | startswith($p)' "$CSJ" 2>/dev/null)" = "true" ]
then ok "X10e: statusLine wired with the resolver prefix"
else bad "X10e: statusLine wired with the resolver prefix"; fi
if [ "$(jq 'has("hooks") or has("statusLine")' "$CSE" 2>/dev/null)" = "false" ]
then ok "X10f: example carries no hooks/statusLine (double-fire guard)"
else bad "X10f: example carries no hooks/statusLine (double-fire guard)"; fi

echo "F: byte-for-byte equality with the captured wrapper payloads (phase 6)"
# The wrappers at 0a117c6 were run through THIS harness and their rc/stdout/
# stderr captured under scripts/tests/fixtures/vendor-hooks/. The dispatcher
# behind today's shim paths must reproduce every byte. Regenerate only when the
# payload contract deliberately changes: HOOK_FIXTURE_WRITE=<dir> bash <this>.
FIX="${HOOK_FIXTURE_WRITE:-$SRC_ROOT/scripts/tests/fixtures/vendor-hooks}"
[ -n "${HOOK_FIXTURE_WRITE:-}" ] && mkdir -p "$FIX"
# fcase <name> <stdin> "<env words>" <hook> [args...]; FNORESET=1 keeps state.
fcase() {
  local name="$1" stdin="$2" envw="$3"; shift 3
  local h="$1"; shift
  [ -n "${FNORESET:-}" ] || reset_state
  printf '%s' "$stdin" | env -u WORKSPACE_SESSION_LOOP -u WORKSPACE_SESSION_LOOP_PROJECT \
      CHECK_EVERY=0 WORKSPACE_ROOT="$TMP" $envw "$HOOKS/$h" "$@" \
      >"$TMP/f.out" 2>"$TMP/f.err"; local rc=$?
  { echo "rc=$rc"; echo "--- stdout"; cat "$TMP/f.out"
    echo "--- stderr"; cat "$TMP/f.err"; } > "$TMP/f.got"
  if [ -n "${HOOK_FIXTURE_WRITE:-}" ]; then
    cp "$TMP/f.got" "$FIX/$name.txt"; ok "F: wrote $name"; return
  fi
  if cmp -s "$TMP/f.got" "$FIX/$name.txt"; then ok "F: $name"
  else bad "F: $name differs from the fixture"; diff "$FIX/$name.txt" "$TMP/f.got" >&2; fi
}
mkdir -p "$TMP/projects/p"; touch "$TMP/f1.jsonl" "$TMP/projects/p/f1.jsonl" "$TMP/projects/p/side-f1.jsonl"
WARN="FAKE_STATUS=WARN FAKE_TOKENS=125000"; STOP="FAKE_STATUS=STOP FAKE_TOKENS=151000"; OK="FAKE_STATUS=OK"
SUP="WORKSPACE_SESSION_LOOP=1 WORKSPACE_SESSION_LOOP_PROJECT=p"
# claude: PostToolUse check hook, Stop turn-end hook
pc="{\"session_id\":\"f1\",\"transcript_path\":\"$TMP/projects/p/f1.jsonl\"}"
fcase claude-post-ok   "$pc" "$OK"   context-budget-claude-hook.sh
fcase claude-post-warn "$pc" "$WARN" context-budget-claude-hook.sh
FNORESET=1 fcase claude-post-warn-again "$pc" "$WARN" context-budget-claude-hook.sh
FNORESET=1 fcase claude-post-warn-then-stop "$pc" "$STOP" context-budget-claude-hook.sh
fcase claude-post-stop "$pc" "$STOP" context-budget-claude-hook.sh
fcase claude-post-sidechain-warn "{\"session_id\":\"f1\",\"transcript_path\":\"$TMP/projects/p/side-f1.jsonl\"}" "$WARN" context-budget-claude-hook.sh
fcase claude-post-missing-transcript "{\"session_id\":\"f1\",\"transcript_path\":\"$TMP/projects/p/nope.jsonl\"}" "$WARN" context-budget-claude-hook.sh
fcase claude-stop-unsupervised '{"session_id":"f1","transcript_path":"/h/.claude/projects/p/f1.jsonl","stop_hook_active":false}' "$WARN" context-budget-stop-hook.sh claude
fcase claude-stop-active '{"session_id":"f1","transcript_path":"/h/.claude/projects/p/f1.jsonl","stop_hook_active":true}' "$SUP" context-budget-stop-hook.sh claude
fcase claude-stop-no-sentinel '{"session_id":"f1","transcript_path":"/h/.claude/projects/p/f1.jsonl","stop_hook_active":false}' "$SUP" context-budget-stop-hook.sh claude
# codex: UserPromptSubmit check hook, Stop turn-end hook
fcase codex-ups-ok   "$pc" "$OK"   context-budget-codex-hook.sh
fcase codex-ups-warn "$pc" "$WARN" context-budget-codex-hook.sh
fcase codex-ups-stop "$pc" "$STOP" context-budget-codex-hook.sh
fcase codex-ups-missing-transcript "{\"session_id\":\"f1\",\"transcript_path\":\"$TMP/nope.jsonl\"}" "$STOP" context-budget-codex-hook.sh
fcase codex-stop-unsupervised '{"session_id":"f1","stop_hook_active":false}' "$STOP" context-budget-stop-hook.sh codex
fcase codex-stop-no-sentinel '{"session_id":"f1","stop_hook_active":false}' "$SUP" context-budget-stop-hook.sh codex
# copilot CLI: sessionStart check hook, agentStop turn-end hook
mkdir -p "$TMP/copilot-state/fc"; touch "$TMP/copilot-state/fc/events.jsonl"
CS="COPILOT_STATE_DIR=$TMP/copilot-state"
cstart='{"sessionId":"fc","cwd":"/x","source":"resume"}'
cstop="{\"sessionId\":\"fc\",\"transcriptPath\":\"$TMP/f1.jsonl\",\"stopReason\":\"end_turn\",\"stop_hook_active\":false}"
fcase copilot-start-ok   "$cstart" "$OK $CS"   context-budget-copilot-hook.sh sessionStart
fcase copilot-start-warn "$cstart" "$WARN $CS" context-budget-copilot-hook.sh sessionStart
fcase copilot-start-stop "$cstart" "$STOP $CS" context-budget-copilot-hook.sh sessionStart
fcase copilot-start-fresh '{"sessionId":"fresh","cwd":"/x"}' "$STOP $CS" context-budget-copilot-hook.sh sessionStart
fcase copilot-stop-ok   "$cstop" "$OK"   context-budget-copilot-hook.sh agentStop
fcase copilot-stop-warn "$cstop" "$WARN" context-budget-copilot-hook.sh agentStop
fcase copilot-stop-stop "$cstop" "$STOP" context-budget-copilot-hook.sh agentStop
fcase copilot-stop-active "{\"sessionId\":\"fc\",\"transcriptPath\":\"$TMP/f1.jsonl\",\"stop_hook_active\":true}" "$STOP" context-budget-copilot-hook.sh agentStop
fcase copilot-stop-no-sentinel "$cstop" "$STOP $SUP" context-budget-copilot-hook.sh agentStop
fcase copilot-no-sid '{"cwd":"/x"}' "$STOP $CS" context-budget-copilot-hook.sh sessionStart
fcase copilot-unknown-event "$cstart" "$STOP $CS" context-budget-copilot-hook.sh bogus
# copilot VS Code: SessionStart check hook, Stop turn-end hook, hook registration
VW="$TMP/vscode-f/User/workspaceStorage/h"
mkdir -p "$VW/GitHub.copilot-chat/transcripts" "$VW/chatSessions"
touch "$VW/GitHub.copilot-chat/transcripts/fv.jsonl" "$VW/chatSessions/fv.jsonl" "$VW/GitHub.copilot-chat/transcripts/fresh.jsonl"
vp="{\"session_id\":\"fv\",\"transcript_path\":\"$VW/GitHub.copilot-chat/transcripts/fv.jsonl\",\"cwd\":\"/x\"}"
vpa="{\"session_id\":\"fv\",\"transcript_path\":\"$VW/GitHub.copilot-chat/transcripts/fv.jsonl\",\"stop_hook_active\":true}"
fcase vscode-start-ok   "$vp" "$OK"   context-budget-copilot-vscode-hook.sh SessionStart
fcase vscode-start-warn "$vp" "$WARN" context-budget-copilot-vscode-hook.sh SessionStart
fcase vscode-start-stop "$vp" "$STOP" context-budget-copilot-vscode-hook.sh SessionStart
fcase vscode-stop-ok   "$vp" "$OK"   context-budget-copilot-vscode-hook.sh Stop
fcase vscode-stop-warn "$vp" "$WARN" context-budget-copilot-vscode-hook.sh Stop
fcase vscode-stop-stop "$vp" "$STOP" context-budget-copilot-vscode-hook.sh Stop
fcase vscode-stop-active "$vpa" "$STOP" context-budget-copilot-vscode-hook.sh Stop
fcase vscode-camelcase "{\"sessionId\":\"fv\",\"transcript_path\":\"$VW/GitHub.copilot-chat/transcripts/fv.jsonl\"}" "$STOP" context-budget-copilot-vscode-hook.sh Stop
fcase vscode-fresh "{\"session_id\":\"fresh\",\"transcript_path\":\"$VW/GitHub.copilot-chat/transcripts/fresh.jsonl\"}" "$STOP" context-budget-copilot-vscode-hook.sh SessionStart
fcase vscode-no-transcript '{"session_id":"fv"}' "$STOP" context-budget-copilot-vscode-hook.sh SessionStart
# gemini: BeforeAgent check hook, JSON-only stdout
fcase gemini-ok   '{"session_id":"fg"}' "$OK"   context-budget-gemini-hook.sh
fcase gemini-warn '{"session_id":"fg"}' "$WARN" context-budget-gemini-hook.sh
fcase gemini-stop '{"session_id":"fg"}' "$STOP" context-budget-gemini-hook.sh
# opencode: chat.message check hook (sid on argv, no stdin), session.idle decide
fcase opencode-msg-ok   '' "$OK"   context-budget-opencode-hook.sh ses_f
fcase opencode-msg-warn '' "$WARN" context-budget-opencode-hook.sh ses_f
fcase opencode-msg-stop '' "$STOP" context-budget-opencode-hook.sh ses_f
fcase opencode-no-sid   '' "$STOP" context-budget-opencode-hook.sh
fcase opencode-exit-unsupervised '' "$OK" context-budget-opencode-hook.sh --exit-check ses_f
mkdir -p "$TMP/work/p"
jq -n '{schema:1, seq:10, staged:{successor:10, command:"claude --resume x", by:"ses_f"}}' > "$TMP/work/p/session-state.json"
fcase opencode-exit-mine    '' "$SUP" context-budget-opencode-hook.sh --exit-check ses_f
fcase opencode-exit-foreign '' "$SUP" context-budget-opencode-hook.sh --exit-check ses_other
rm -rf "$TMP/work"

echo "J: jq_missing is printed before any parsing (phase 6)"
# PATH holds bash and dirname only: enough to reach the check, nothing to parse
# with. Garbage stdin proves nothing was parsed; the absent state file proves
# nothing was measured. Gemini must still keep its JSON-only stdout.
NOJQ="$TMP/nojq"; mkdir -p "$NOJQ"
ln -s "$(command -v bash)" "$NOJQ/bash"; ln -s "$(command -v dirname)" "$NOJQ/dirname"
reset_state
out=$(printf 'not json' | env -i PATH="$NOJQ" HOME="$HOME" WORKSPACE_ROOT="$TMP" CHECK_EVERY=0 FAKE_STATUS=STOP \
      "$HOOKS/context-budget-claude-hook.sh" 2>"$TMP/j.err"); rc=$?
assert_eq "J1a: claude exits 0 (never blocks a turn)" "$rc" "0"
assert_empty "J1b: claude stdout silent" "$out"
assert_contains "J1c: jq_missing on stderr" "$(cat "$TMP/j.err")" "reason=jq_missing"
assert_eq "J1d: exactly one stderr line (no parse error, nothing else ran)" "$(wc -l < "$TMP/j.err" | tr -d ' ')" "1"
[ -z "$(ls "$TMP/.context-budget" 2>/dev/null)" ] \
  && ok "J1e: no hook state written (nothing measured)" || bad "J1e: hook state written without jq"
out=$(printf 'not json' | env -i PATH="$NOJQ" HOME="$HOME" WORKSPACE_ROOT="$TMP" CHECK_EVERY=0 FAKE_STATUS=STOP \
      "$HOOKS/context-budget-gemini-hook.sh" 2>"$TMP/j.err"); rc=$?
assert_eq "J2a: gemini keeps JSON-only stdout" "$out" "{}"
assert_eq "J2b: gemini exits 0" "$rc" "0"
assert_contains "J2c: jq_missing on stderr" "$(cat "$TMP/j.err")" "reason=jq_missing"
out=$(env -i PATH="$NOJQ" HOME="$HOME" WORKSPACE_ROOT="$TMP" CHECK_EVERY=0 FAKE_STATUS=STOP \
      "$HOOKS/context-budget-opencode-hook.sh" ses_j 2>"$TMP/j.err"); rc=$?
assert_empty "J3a: opencode stdout silent (nothing injected)" "$out"
assert_contains "J3b: jq_missing on stderr" "$(cat "$TMP/j.err")" "reason=jq_missing"

echo "K: one hook config acts per Copilot event (runtime-session-identity node 06)"
# One Copilot turn (CLI, or VS Code agent mode on the CLI runtime) fires three
# configs with one session id: .github/hooks/context-budget.json (camelCase),
# .github/hooks/context-budget-vscode.json and .claude/settings.json (both the
# snake_case payload). Only the CLI config may act (probes/copilot-cli.md,
# probes/copilot-vscode.md). Own workspace: a stub measurer that logs every call.
KT="$(mktemp -d)"; mkdir -p "$KT/scripts/hooks" "$KT/.context-budget" "$KT/.github/hooks" "$KT/.claude" "$KT/work/p"
cp "$SRC_ROOT"/scripts/hooks/context-budget-* "$KT/scripts/hooks/"
cp "$SRC_ROOT"/.github/hooks/*.json "$KT/.github/hooks/"
cp "$SRC_ROOT/.claude/settings.json" "$KT/.claude/"
cat > "$KT/scripts/context-budget.sh" <<KSTUB
#!/usr/bin/env bash
echo "\$*" >> "$KT/calls.log"
[ "\${1:-}" = "check" ] || exit 0
echo "runtime=stub method=exact tokens=1000 threshold=150000 warn=120000 pct=1 status=OK artifact=/dev/null"
KSTUB
chmod +x "$KT/scripts/context-budget.sh"
ksid="cp-k1"; ktx="$KT/cphome/session-state/$ksid/events.jsonl"
mkdir -p "$(dirname "$ktx")"; : > "$ktx"
# Whatever the copilot-vscode chat-sessions derivation resolves to exists, so a
# duplicate that is not refused measures and stamps.
mkdir -p "$KT/cphome/chatSessions"; : > "$KT/cphome/chatSessions/$ksid.jsonl"
kstop=$(jq -cn --arg s "$ksid" --arg t "$ktx" '{hook_event_name:"Stop",session_id:$s,cwd:"/x",transcript_path:$t,stop_reason:"end_turn",stop_hook_active:false}')
kastop=$(jq -cn --arg s "$ksid" --arg t "$ktx" '{sessionId:$s,cwd:"/x",transcriptPath:$t,stopReason:"end_turn",stop_hook_active:false}')
kstart=$(jq -cn --arg s "$ksid" '{hook_event_name:"SessionStart",session_id:$s,cwd:"/x",source:"new",initial_prompt:"hi"}')
kreset() { rm -f "$KT/.context-budget"/hook-* "$KT/calls.log" "$KT/k.err"; }
# kagent <stdin> <cmd...>: run a hook the way a vendor does, as a child of an
# "agent" that outlives it, so a SIGTERM to $PPID hits the agent, not the suite.
kagent() {
  local in="$1"; shift
  ( printf '%s' "$in" | env -u WORKSPACE_SESSION_LOOP_PROJECT WORKSPACE_ROOT="$KT" CHECK_EVERY=0 \
      CLAUDE_PROJECT_DIR="$KT" COPILOT_STATE_DIR="$KT/cphome/session-state" \
      bash -c '"$@" 2>>"'"$KT"'/k.err"; sleep 0.5; echo "STILL ALIVE" >>"'"$KT"'/k.err"' agent "$@" \
      >/dev/null 2>&1 ) 2>/dev/null
}
jq -n --arg by "$ksid" '{schema:1, seq:3, staged:{successor:3, command:"true", by:$by}}' > "$KT/work/p/session-state.json"
kreset
kagent "$kstop" env WORKSPACE_SESSION_LOOP=1 WORKSPACE_SESSION_LOOP_PROJECT=p "$KT/scripts/hooks/context-budget-stop-hook.sh" claude
case "$(cat "$KT/k.err")" in *"terminating claude session"*) bad "K1a: claude Stop shim acted on a Copilot payload (SIGTERM as claude)" ;;
  *) ok "K1a: claude Stop shim refuses a Copilot payload, even supervised and staged" ;; esac
assert_contains "K1b: the agent survived the claude shim" "$(cat "$KT/k.err")" "STILL ALIVE"
assert_empty "K1c: no claude stamp" "$(ls "$KT/.context-budget" | grep '^hook-claude-' || true)"
kreset
kagent "$kstart" env CLAUDE_CODE_SESSION_ID=leaked-parent CLAUDECODE=1 VSCODE_TARGET_SESSION_LOG="$KT/nope.log" \
  bash -c "$(jq -r '.hooks.SessionStart[0].hooks[0].command' "$KT/.claude/settings.json")"
assert_empty "K1d: claude SessionStart writes no record for a Copilot payload (no register call, leaked Claude env)" \
  "$(grep register "$KT/calls.log" 2>/dev/null || true)"
kreset
kagent "$(jq -cn --arg t "$KT/projects/p/claude-own.jsonl" '{session_id:"claude-own",transcript_path:$t,source:"startup"}')" \
  bash -c "$(jq -r '.hooks.SessionStart[0].hooks[0].command' "$KT/.claude/settings.json")"
assert_contains "K1e: control: Claude's own SessionStart still registers" "$(cat "$KT/calls.log" 2>/dev/null)" "register --runtime claude --transcript $KT/projects/p/claude-own.jsonl"
jq -n '{schema:1, seq:3, staged:{successor:3, command:"true", by:"claude-own"}}' > "$KT/work/p/session-state.json"
kreset
kagent "$(jq -cn --arg t "$HOME/.claude/projects/x/claude-own.jsonl" '{session_id:"claude-own",transcript_path:$t,stop_hook_active:false}')" \
  env WORKSPACE_SESSION_LOOP=1 WORKSPACE_SESSION_LOOP_PROJECT=p "$KT/scripts/hooks/context-budget-stop-hook.sh" claude
assert_contains "K1f: control: Claude's own Stop still runs the turn-end exit" "$(cat "$KT/k.err")" "terminating claude session claude-own"
kreset
kagent "$(jq -cn --arg s "$ksid" '{hook_event_name:"SessionEnd",session_id:$s,cwd:"/x",reason:"exit"}')" \
  env CLAUDE_CODE_SESSION_ID=leaked-parent CLAUDECODE=1 \
  bash -c "$(jq -r '.hooks.SessionEnd[0].hooks[0].command' "$KT/.claude/settings.json")"
assert_empty "K1g: claude SessionEnd releases nothing for a payload with no transcript_path (no sibling release by discovery)" \
  "$(grep release "$KT/calls.log" 2>/dev/null || true)"
kreset
kagent "$(jq -cn --arg t "$KT/projects/p/claude-own.jsonl" '{session_id:"claude-own",transcript_path:$t,reason:"exit"}')" \
  bash -c "$(jq -r '.hooks.SessionEnd[0].hooks[0].command' "$KT/.claude/settings.json")"
assert_contains "K1h: control: Claude's own SessionEnd still releases" "$(cat "$KT/calls.log" 2>/dev/null)" "release --runtime claude --transcript $KT/projects/p/claude-own.jsonl"
# A Copilot that one day sends transcript_path on SessionStart/SessionEnd must
# still not register or release as claude: the session-state path is the gate.
kreset
kagent "$(jq -cn --arg s "$ksid" --arg t "$ktx" '{hook_event_name:"SessionStart",session_id:$s,cwd:"/x",transcript_path:$t,source:"new"}')" \
  bash -c "$(jq -r '.hooks.SessionStart[0].hooks[0].command' "$KT/.claude/settings.json")"
assert_empty "K1i: claude SessionStart refuses a Copilot session-state transcript_path (no register)" \
  "$(grep register "$KT/calls.log" 2>/dev/null || true)"
kreset
kagent "$(jq -cn --arg s "$ksid" --arg t "$ktx" '{hook_event_name:"SessionEnd",session_id:$s,cwd:"/x",transcript_path:$t,reason:"exit"}')" \
  bash -c "$(jq -r '.hooks.SessionEnd[0].hooks[0].command' "$KT/.claude/settings.json")"
assert_empty "K1j: claude SessionEnd refuses a Copilot session-state transcript_path (no release)" \
  "$(grep release "$KT/calls.log" 2>/dev/null || true)"
kreset
kagent "$(jq -cn --arg s "$ksid" --arg t "$ktx" '{hook_event_name:"PostToolUse",session_id:$s,cwd:"/x",transcript_path:$t,tool_name:"bash"}')" \
  bash -c "$(jq -r '.hooks.PostToolUse[0].hooks[0].command' "$KT/.claude/settings.json")"
assert_empty "K1k: claude PostToolUse on a Copilot payload measures nothing" "$(cat "$KT/calls.log" 2>/dev/null || true)"
assert_empty "K1l: and writes no claude stamp" "$(ls "$KT/.context-budget" | grep '^hook-claude-' || true)"

# Codex Desktop (Codex in ChatGPT.app) also runs .claude/settings.json hooks
# (probes/codex-app.md). A Codex rollout transcript is refused as claude, the
# same way as a Copilot session-state one.
csid="01a15236-1626-76f0-ac54-11fa77dba754"
ctx="$KT/codexhome/sessions/2026/10/18/rollout-2026-10-18T22-30-39-$csid.jsonl"
mkdir -p "$(dirname "$ctx")"; : > "$ctx"
jq -n --arg by "$csid" '{schema:1, seq:3, staged:{successor:3, command:"true", by:$by}}' > "$KT/work/p/session-state.json"
kreset
kagent "$(jq -cn --arg s "$csid" --arg t "$ctx" '{hook_event_name:"Stop",session_id:$s,turn_id:"t1",cwd:"/x",transcript_path:$t,stop_hook_active:false}')" \
  env WORKSPACE_SESSION_LOOP=1 WORKSPACE_SESSION_LOOP_PROJECT=p "$KT/scripts/hooks/context-budget-stop-hook.sh" claude
case "$(cat "$KT/k.err")" in *"terminating claude session"*) bad "K3a: claude Stop shim acted on a Codex payload (SIGTERM as claude)" ;;
  *) ok "K3a: claude Stop shim refuses a Codex payload, even supervised and staged" ;; esac
assert_empty "K3b: no claude stamp" "$(ls "$KT/.context-budget" | grep '^hook-claude-' || true)"
kreset
kagent "$(jq -cn --arg s "$csid" --arg t "$ctx" '{hook_event_name:"PostToolUse",session_id:$s,turn_id:"t1",cwd:"/x",transcript_path:$t,tool_name:"shell"}')" \
  bash -c "$(jq -r '.hooks.PostToolUse[0].hooks[0].command' "$KT/.claude/settings.json")"
assert_empty "K3c: claude PostToolUse on a Codex payload measures nothing" "$(cat "$KT/calls.log" 2>/dev/null || true)"
kreset
kagent "$(jq -cn --arg s "$csid" --arg t "$ctx" '{hook_event_name:"SessionStart",session_id:$s,cwd:"/x",transcript_path:$t,source:"startup"}')" \
  bash -c "$(jq -r '.hooks.SessionStart[0].hooks[0].command' "$KT/.claude/settings.json")"
assert_empty "K3d: claude SessionStart refuses a Codex rollout transcript_path (no register)" \
  "$(grep register "$KT/calls.log" 2>/dev/null || true)"
kreset
kagent "$(jq -cn --arg s "$csid" --arg t "$ctx" '{hook_event_name:"SessionEnd",session_id:$s,cwd:"/x",transcript_path:$t,reason:"exit"}')" \
  bash -c "$(jq -r '.hooks.SessionEnd[0].hooks[0].command' "$KT/.claude/settings.json")"
assert_empty "K3e: claude SessionEnd refuses a Codex rollout transcript_path (no release)" \
  "$(grep release "$KT/calls.log" 2>/dev/null || true)"
kreset
kagent "$(jq -cn --arg s "$csid" --arg t "$ctx" '{hook_event_name:"Stop",session_id:$s,turn_id:"t1",cwd:"/x",transcript_path:$t,stop_hook_active:false}')" \
  env WORKSPACE_SESSION_LOOP=1 WORKSPACE_SESSION_LOOP_PROJECT=p "$KT/scripts/hooks/context-budget-stop-hook.sh" codex
assert_contains "K3f: control: the codex Stop shim still acts on its own payload" "$(cat "$KT/k.err")" "terminating codex session $csid"

kreset
kagent "$kastop"  "$KT/scripts/hooks/context-budget-copilot-hook.sh" agentStop
kagent "$kstop"   "$KT/scripts/hooks/context-budget-copilot-vscode-hook.sh" Stop
kagent "$kstop"   "$KT/scripts/hooks/context-budget-stop-hook.sh" claude
assert_eq "K2a: one Copilot turn through all three configs leaves exactly one stamp" \
  "$(ls "$KT/.context-budget" | grep -c '\.stamp$' | tr -d ' ')" "1"
assert_eq "K2b: and it is the CLI config's (copilot-cli)" "$(ls "$KT/.context-budget" | grep '\.stamp$')" "hook-copilot-cli-$ksid.stamp"
assert_empty "K2c: no copilot-vscode registration for a CLI-runtime payload" \
  "$(grep 'register --runtime copilot-vscode' "$KT/calls.log" 2>/dev/null || true)"
kreset
kagent "$kstart"  "$KT/scripts/hooks/context-budget-copilot-vscode-hook.sh" SessionStart
kagent "$(jq -cn --arg s "$ksid" '{sessionId:$s,cwd:"/x",source:"new",initialPrompt:"hi"}')" \
  "$KT/scripts/hooks/context-budget-copilot-hook.sh" sessionStart
assert_eq "K2d: the session-start trio leaves at most the CLI config's stamp" \
  "$(ls "$KT/.context-budget" | grep '\.stamp$' | grep -v "^hook-copilot-cli-$ksid.stamp$" || true)" ""
# The dedup holds only while the CLI config is installed: a workspace that keeps
# just the VS Code file still measures a CLI-runtime turn through it.
rm "$KT/.github/hooks/context-budget.json"; kreset
kagent "$kstop" "$KT/scripts/hooks/context-budget-copilot-vscode-hook.sh" Stop
assert_eq "K2e: without the CLI config, copilot-vscode still acts" \
  "$(ls "$KT/.context-budget" | grep -c "^hook-copilot-vscode-$ksid.stamp$" | tr -d ' ')" "1"
rm -rf "$KT"

echo "L: antigravity PreInvocation — JSON-only stdout, ephemeralMessage on escalation"
ap="{\"conversationId\":\"fa\",\"invocationNum\":0,\"transcriptPath\":\"$TMP/f1.jsonl\"}"
reset_state
out=$(printf '%s' "$ap" | CHECK_EVERY=0 FAKE_STATUS=OK "$HOOKS/context-budget-antigravity-hook.sh"); rc=$?
assert_eq "L4a: OK prints {}" "$out" "{}"
assert_eq "L4b: exit 0" "$rc" "0"
reset_state
out=$(printf '%s' "$ap" | CHECK_EVERY=0 FAKE_STATUS=WARN FAKE_TOKENS=125000 "$HOOKS/context-budget-antigravity-hook.sh")
assert_contains "L4c: WARN injected as an ephemeralMessage" \
  "$(printf '%s' "$out" | jq -r '.injectSteps[0].ephemeralMessage')" "CONTEXT BUDGET WARN: this session is at 125000 tokens"
out=$(printf '{"invocationNum":0}' | CHECK_EVERY=0 FAKE_STATUS=STOP "$HOOKS/context-budget-antigravity-hook.sh")
assert_eq "L4d: no conversationId prints {}" "$out" "{}"

echo; echo "pass=$PASS fail=$FAIL"; [ "$FAIL" -eq 0 ]
