#!/usr/bin/env bash
# run-checks: slow
# File: scripts/tests/test-session-loop-vscode.sh
# Purpose: the copilot-vscode runtime under the session-loop supervisor
#          (work/ide-supervised-sessions, design.html §7a) against a fake `code`
#          binary — no real VS Code. A throwaway git workspace holds the REAL
#          supervisor, launcher, measurer, session driver, hook dispatcher,
#          adapter table and shims. The fake plays a VS Code 1.149 chat on the
#          Copilot CLI agent host: camelCase payloads, a session-state
#          events.jsonl transcript, and BOTH committed hook configs fired per
#          event, copilot first (feasibility.md P2, P14). Every case pins exit
#          codes, codes on lines and record fields, never prose.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
sedi() { local s="$1" f; shift; for f in "$@"; do sed "$s" "$f" > "$f.sedi" && mv "$f.sedi" "$f"; done; }
TMP="$(mktemp -d)"; TMP="$(cd "$TMP" && pwd -P)"
trap 'pkill -f "$TMP/" 2>/dev/null; rm -rf "$TMP"' EXIT
MAIN="$TMP/main"
mkdir -p "$MAIN/scripts/lib" "$MAIN/scripts/hooks" "$MAIN/.github/hooks" "$MAIN/work/testproj" "$MAIN/.context-budget/sessions"
cp "$SRC_ROOT/scripts/session-loop.sh" "$SRC_ROOT/scripts/launch-next-session.sh" \
   "$SRC_ROOT/scripts/context-budget.sh" "$MAIN/scripts/"
[ -f "$SRC_ROOT/scripts/vscode-chat-session.sh" ] && cp "$SRC_ROOT/scripts/vscode-chat-session.sh" "$MAIN/scripts/"
cp "$SRC_ROOT/scripts/lib/session-lib.sh" "$MAIN/scripts/lib/"
cp "$SRC_ROOT"/scripts/hooks/context-budget-* "$SRC_ROOT"/scripts/hooks/ide-session-* "$MAIN/scripts/hooks/" 2>/dev/null
cp "$SRC_ROOT"/.github/hooks/*.json "$MAIN/.github/hooks/"
chmod +x "$MAIN/scripts/"*.sh "$MAIN/scripts/hooks/"*.sh
printf 'ROLLOVER_RELAUNCH=manual\nROLLOVER_RUNTIME=claude\n' > "$MAIN/context-budget.env"
echo "# launcher" > "$MAIN/work/testproj/next-session.md"
echo "# testproj" > "$MAIN/work/testproj/README.md"
printf '%s\n' 'work/*/session-state.json*' 'work/*/.session-loop*' 'work/*/.ide-session/' \
  'work/*/.interactive' 'work/*/.hands-off' '.context-budget/' > "$MAIN/.gitignore"
git -C "$MAIN" init -q
git -C "$MAIN" config user.email t@t; git -C "$MAIN" config user.name t
git -C "$MAIN" add -A; git -C "$MAIN" commit -qm init
SL="$MAIN/scripts/session-loop.sh"; LN="$MAIN/scripts/launch-next-session.sh"
W="$MAIN/work/testproj"; REC="$W/session-state.json"; D="$W/.ide-session"
STATE="$TMP/state"; mkdir -p "$STATE"          # ~/.copilot/session-state stand-in
NOTED="$TMP/notify.log"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$1" >> "%s"\n' "$NOTED" > "$TMP/notify.sh"; chmod +x "$TMP/notify.sh"
# Hermetic: the suite may itself run under a supervised session, and the hooks
# honour an inherited WORKSPACE_ROOT. A leaked identity is set ON PURPOSE: the
# driver must scrub it before `code chat` (decisions.md, env-leak guard).
unset WORKSPACE_ROOT TF_SESSION_PROJECT TF_SESSION_SEQ TF_SESSION_LOOP TF_SESSION_LOOP_PROJECT \
  CODEX_THREAD_ID OPENCODE_SESSION_ID COPILOT_AGENT_SESSION_ID VSCODE_TARGET_SESSION_LOG ROLLOVER_RELAUNCH ROLLOVER_RUNTIME \
  IDE_SESSION_START_TIMEOUT IDE_SESSION_IDLE_TIMEOUT IDE_SESSION_SETTLE IDE_SESSION_POLL IDE_SESSION_CODE IDE_SESSION_APPROVE
export CLAUDE_CODE_SESSION_ID=leaked-claude-sid
export SESSION_LOOP_NOTIFY="$TMP/notify.sh" COPILOT_STATE_DIR="$STATE" CHECK_EVERY=0
export IDE_SESSION_POLL=1 IDE_SESSION_START_TIMEOUT=3 IDE_SESSION_IDLE_TIMEOUT=3 IDE_SESSION_SETTLE=2
export FAKE_DIR="$TMP" FAKE_MAIN="$MAIN"
mkdir -p "$TMP/bin"; export PATH="$TMP/bin:$PATH"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }
assert_not_contains() { case "$2" in *"$3"*) bad "$1 (unexpected [$3])" ;; *) ok "$1" ;; esac; }
rec() { jq -r "$1" "$REC" 2>/dev/null; }

# Payloads in the agent-host shape (feasibility.md P2), and one hook firing as
# VS Code 1.149 does it: the CLI-format config, then the VS Code-format one (P14).
p_start()  { jq -cn --arg s "$1" --arg p "$2" --arg c "$MAIN" '{sessionId:$s, source:"new", initialPrompt:$p, cwd:$c}'; }
p_prompt() { jq -cn --arg s "$1" --arg p "$2" '{sessionId:$s, prompt:$p}'; }
p_stop()   { jq -cn --arg s "$1" --arg t "$STATE/$1/events.jsonl" --arg c "$MAIN" --argjson a "${2:-false}" \
               '{sessionId:$s, transcriptPath:$t, stopReason:"end_turn", stop_hook_active:$a, cwd:$c}'; }
fire() {  # <cli event> <vscode event> <payload>; stdout+stderr of both to $TMP/fire.out, rcs to $TMP/fire.rc
  : > "$TMP/fire.out"
  printf '%s' "$3" | "$MAIN/scripts/hooks/context-budget-copilot-hook.sh" "$1" >>"$TMP/fire.out" 2>&1; echo "$?" > "$TMP/fire.rc"
  printf '%s' "$3" | "$MAIN/scripts/hooks/context-budget-copilot-vscode-hook.sh" "$2" >>"$TMP/fire.out" 2>&1; echo "$?" >> "$TMP/fire.rc"
}

# ---------------------------------------------------------------------------
echo "W: the prompt-sent event is wired for the copilot row; the VS Code row stands down on the agent host (P14)"
assert_eq "W1: context-budget.json wires userPromptSubmitted to the copilot shim" \
  "$(jq -r '.hooks.userPromptSubmitted[0].bash' "$MAIN/.github/hooks/context-budget.json")" \
  "scripts/hooks/context-budget-copilot-hook.sh userPromptSubmitted"
mkdir -p "$STATE/w-1"; printf '{"type":"session.start"}\n' > "$STATE/w-1/events.jsonl"
rm -f "$MAIN/.context-budget/sessions/"*
fire sessionStart SessionStart "$(p_start w-1 hello)"
fire userPromptSubmitted UserPromptSubmit "$(p_prompt w-1 hello)"
fire agentStop Stop "$(p_stop w-1)"
assert_eq "W2: one agent-host chat registers once, as copilot-cli (the copilot row owns it)" \
  "$(ls "$MAIN/.context-budget/sessions/")" "copilot-cli-w-1.json"
assert_eq "W3: no copilot-vscode hook state for an agent-host chat" \
  "$(ls "$MAIN/.context-budget" | grep -c '^hook-copilot-vscode-' | tr -d ' ')" "0"

echo; echo "passed=$PASS failed=$FAIL"; [ "$FAIL" -eq 0 ]
