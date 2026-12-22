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
cp "$SRC_ROOT/scripts/lib/session-lib.sh" "$SRC_ROOT/scripts/lib/copilot-rules.sh" "$MAIN/scripts/lib/"
cp "$SRC_ROOT"/scripts/hooks/context-budget-* "$SRC_ROOT"/scripts/hooks/ide-session-* "$MAIN/scripts/hooks/" 2>/dev/null
cp "$SRC_ROOT"/.github/hooks/*.json "$MAIN/.github/hooks/"
chmod +x "$MAIN/scripts/"*.sh "$MAIN/scripts/hooks/"*.sh
printf 'ROLLOVER_RELAUNCH=manual\nROLLOVER_RUNTIME=claude\n' > "$MAIN/context-budget.env"
echo "# launcher START HERE" > "$MAIN/work/testproj/next-session.md"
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
unset WORKSPACE_ROOT WORKSPACE_SESSION_PROJECT WORKSPACE_SESSION_SEQ WORKSPACE_SESSION_LOOP WORKSPACE_SESSION_LOOP_PROJECT \
  CODEX_THREAD_ID OPENCODE_SESSION_ID COPILOT_AGENT_SESSION_ID VSCODE_TARGET_SESSION_LOG ROLLOVER_RELAUNCH ROLLOVER_RUNTIME \
  IDE_SESSION_START_TIMEOUT IDE_SESSION_IDLE_TIMEOUT IDE_SESSION_SETTLE IDE_SESSION_POLL IDE_SESSION_CODE IDE_SESSION_APPROVE
export CLAUDE_CODE_SESSION_ID=leaked-claude-sid
export SESSION_LOOP_NOTIFY="$TMP/notify.sh" COPILOT_STATE_DIR="$STATE" CHECK_EVERY=0
# Timeouts: long by default. Here a timeout firing is a FAILURE, so its length
# costs nothing in a passing run, and the fake chat's hooks and launcher take
# seconds on a slow or loaded host (macOS: about 1.2 s to bind and 0.5 s to
# stage when quiet, five times that with every core busy). A case sets a short
# one only where the timeout is itself the expected outcome (A9, A14, A10) or
# the thing under test (A27).
export IDE_SESSION_POLL=1 IDE_SESSION_START_TIMEOUT=60 IDE_SESSION_IDLE_TIMEOUT=60 IDE_SESSION_SETTLE=2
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

# ---- the fake `code` -----------------------------------------------------------
# Logs its call and the identity vars it was handed, then plays one chat in the
# background and exits 0 at once (the real `code chat` returns in about 1 s). The
# chat id is vs-<seq>. Behaviour is chosen by FAKE_CODE; FAKE_DELAY waits before
# a stage. Stages run the REAL launcher with the chat's own identity
# (COPILOT_AGENT_SESSION_ID, P8), so the tests are a contract between driver,
# hooks, launcher and supervisor, not between a stub and itself.
cat > "$TMP/bin/code" <<'EOF'
#!/usr/bin/env bash
set -u
printf '%s\n' "$*" >> "$FAKE_DIR/code-calls.log"
env | grep -E '^(CLAUDE_CODE_SESSION_ID|WORKSPACE_SESSION_[A-Z_]*|COPILOT_AGENT_SESSION_ID)=' >> "$FAKE_DIR/code-env.log"
case "${FAKE_CODE:-quit}" in cli-fail) exit 1 ;; no-submit) exit 0 ;; esac
M="$FAKE_MAIN"; W="$M/work/testproj"; H="$M/scripts/hooks"; S="$COPILOT_STATE_DIR"; D="$W/.ide-session"
prompt="${!#}"
seq="$(printf '%s' "$prompt" | sed -n 's/.*rollover session #\([0-9]*\).*/\1/p')"; sid="vs-$seq"
hook() {  # <cli event> <vscode event> <payload>: both configs, copilot first (P14)
  printf '%s' "$3" | "$H/context-budget-copilot-hook.sh" "$1" >> "$FAKE_DIR/hook-out-$seq.log" 2>/dev/null
  printf '%s' "$3" | "$H/context-budget-copilot-vscode-hook.sh" "$2" >> "$FAKE_DIR/hook-out-$seq.log" 2>/dev/null
}
open_chat() {  # <sid> <prompt>
  mkdir -p "$S/$1"; printf '{"type":"session.start","inputTokens":10}\n' >> "$S/$1/events.jsonl"
  hook sessionStart SessionStart "$(jq -cn --arg s "$1" --arg p "$2" --arg c "$M" '{sessionId:$s, source:"new", initialPrompt:$p, cwd:$c}')"
  hook userPromptSubmitted UserPromptSubmit "$(jq -cn --arg s "$1" --arg p "$2" '{sessionId:$s, prompt:$p}')"
}
stop() {  # <sid> [stop_hook_active]
  printf '{"type":"assistant.turn_end"}\n' >> "$S/$1/events.jsonl"
  hook agentStop Stop "$(jq -cn --arg s "$1" --arg t "$S/$1/events.jsonl" --arg c "$M" --argjson a "${2:-false}" \
    '{sessionId:$s, transcriptPath:$t, stopReason:"end_turn", stop_hook_active:$a, cwd:$c}')"
}
pretool() {  # <sid>
  printf '%s' "$(jq -cn --arg s "$1" '{sessionId:$s, toolCalls:[{name:"bash", args:{command:"true"}}]}')" \
    | "$H/ide-session-pretool-hook.sh" >> "$FAKE_DIR/pretool-out-$seq.log" 2>/dev/null
}
stage() {  # [launcher args]
  printf '# launcher START HERE (session %s, %s)\n' "$seq" "$RANDOM$RANDOM" > "$W/next-session.md"
  printf '# Session Handoff — session %s\n' "$seq" > "$W/handoff.md"
  COPILOT_AGENT_SESSION_ID="$sid" "$M/scripts/launch-next-session.sh" testproj --emit --skip-freshness "$@" \
    > "$FAKE_DIR/launcher-$seq.log" 2>&1
}
edit() { . "$M/scripts/lib/session-lib.sh"; session_record_update "$W/session-state.json" true "$@"; }
snap() { cp "$1" "$FAKE_DIR/$2" 2>/dev/null || true; }
play() {
  case "${FAKE_CODE:-quit}" in
    quit)      open_chat "$sid" "$prompt"; snap "$W/session-state.json" "bind-$seq.json"; stop "$sid" ;;
    stage)     open_chat "$sid" "$prompt"; snap "$W/session-state.json" "bind-$seq.json"; sleep "${FAKE_DELAY:-0}"
               stage; snap "$W/session-state.json" "stop-$seq.json"; stop "$sid" ;;
    stop-door) open_chat "$sid" "$prompt"; edit '.session.ended = {at: $at, door: "stop"}' --arg at "$(date -u +%FT%TZ)"; stop "$sid" ;;
    stall)     open_chat "$sid" "$prompt" ;;
    deleted)   open_chat "$sid" "$prompt"; sleep 3; rm -rf "${S:?}/$sid" ;;
    wrong-nonce)
               open_chat "$sid" "$(printf '%s' "$prompt" | sed 's/\[ide-session:testproj:[^]]*\]/[ide-session:testproj:bogus]/')"
               sleep 1; [ -f "$D/bound.json" ] && touch "$FAKE_DIR/bound-seen" ;;
    blocked-then-stage)
               open_chat "$sid" "$prompt"; printf '{"type":"assistant.usage","inputTokens":5000}\n' >> "$S/$sid/events.jsonl"
               stop "$sid"; snap "$D/stop.json" "stop1.json"; sleep 2; stage; stop "$sid" true ;;
    foreign-then-stage)
               open_chat "$sid" "$prompt"; snap "$D/bound.json" "bound.json"
               open_chat other-1 "Explain this file."; stop other-1; [ -f "$D/stop.json" ] && touch "$FAKE_DIR/foreign-stop-seen"
               sleep 1; stage; stop "$sid" ;;
    two-claims)
               open_chat "$sid" "$prompt"; snap "$W/session-state.json" "bind-$seq.json"; open_chat "dup-$seq" "$prompt"
               stop "dup-$seq"; [ -f "$D/stop.json" ] && touch "$FAKE_DIR/dup-stop-seen"
               snap "$D/bound.json" "bound.json"; stage; stop "$sid" ;;
    staged-by-other)
               open_chat "$sid" "$prompt"
               edit '.seq += 1 | .launch.predecessor = {seq: (.seq - 1), session_id: $sid, registered_at: .session.registered_at, disposition: "rolled_over"}
                     | .session = null | .staged = {successor: .seq, command: "true", by: "sid-other"}' --arg sid "$sid"
               stop "$sid" ;;
    stage-no-stop) open_chat "$sid" "$prompt"; stage ;;
    two-turns) open_chat "$sid" "$prompt"; stop "$sid"; sleep 2; stage --loop-mode interactive; stop "$sid" ;;
    busy)      open_chat "$sid" "$prompt"; for i in 1 2 3 4 5 6; do pretool "$sid"; sleep 2; done
               pretool "$sid"; stage; stop "$sid" ;;   # the launcher is a tool call too
  esac
}
( exec </dev/null >>"$FAKE_DIR/fake.log" 2>&1; play ) &
exit 0
EOF
chmod +x "$TMP/bin/code"

# The canonical prompt for session N, as the launcher words it (TADR-0003).
prompt_for() { printf 'Work item testproj - rollover session #%s. Read `work/testproj/next-session.md` and continue from **>>> START HERE <<<**.' "$1"; }
driver_cmd() { printf 'WORKSPACE_SESSION_PROJECT=testproj WORKSPACE_SESSION_SEQ=%s scripts/vscode-chat-session.sh testproj %s %q' "$1" "$1" "$(prompt_for "$1")"; }
# The seeded record: session #7 rolled over and staged #8 as the driver.
seed() {  # $1 = launch.mode (default handsoff)
  jq -n --arg cmd "$(driver_cmd 8)" --arg mode "${1:-handsoff}" \
    '{schema: 1, seq: 8,
      launch: {launched_at: "2026-09-18T00:00:00Z", by: "session", mode: $mode,
               predecessor: {seq: 7, session_id: "sid-7", registered_at: "2026-09-17T00:00:00Z", disposition: "rolled_over"},
               pending: null},
      session: null,
      staged: {successor: 8, command: $cmd, by: "sid-7"}}' > "$REC"
}
reset() {
  # Nothing of the previous case may outlive it: its fake chat AND that chat's
  # children (the launcher, the hooks), which a pattern on bin/code alone misses.
  # An orphaned launcher finishes its read-modify-write after the reseed below
  # and the next case starts one session ahead. Kill, then wait until gone.
  local left i=0
  while left="$(pgrep -f "$TMP/" | grep -vx "$$")"; [ -n "$left" ]; do
    [ "$i" -lt 50 ] || { kill -9 $left 2>/dev/null; break; }
    kill $left 2>/dev/null; sleep 0.1; i=$((i + 1))
  done
  rm -rf "$D" "$STATE"/* "$W/.session-loop.log" "$W/handoff.md" "$W/context-budget.env" "$W/.interactive" \
    "$TMP"/code-calls.log "$TMP"/code-env.log "$TMP"/hook-out-* "$TMP"/pretool-out-* "$TMP"/launcher-* \
    "$TMP"/bind-* "$TMP"/stop-* "$TMP"/stop1.json "$TMP"/bound.json "$TMP"/bound-seen "$TMP"/foreign-stop-seen "$TMP"/dup-stop-seen "$TMP"/fake.log \
    "$MAIN/.context-budget/sessions/"* "$MAIN/.context-budget/"hook-*
  echo "# launcher START HERE" > "$W/next-session.md"
  seed; : > "$NOTED"
  export FAKE_CODE=quit; unset FAKE_DELAY
}
run() {  # session-loop.sh options; sets RC, OUT, SECS
  local t0; t0=$(date +%s)
  "$SL" testproj --min-lifetime 0 --stall-limit 0 "$@" >"$TMP/out" 2>&1 </dev/null; RC=$?
  SECS=$(( $(date +%s) - t0 )); OUT="$(cat "$TMP/out")"
}
broken()   { printf '%s\n' "$OUT" | grep -o 'session-loop: broken reason=[a-z_]*\( leg=[a-z_]*\)\?' | head -1 | sed 's/session-loop: broken reason=//'; }
verdicts() { printf '%s\n' "$OUT" | grep -o 'session-loop: verdict=[a-z_]* seq=[0-9]*' | sed 's/session-loop: verdict=//' | tr '\n' ' ' | sed 's/ $//'; }
no_markers() { [ -z "$(ls "$D" 2>/dev/null)" ]; }

echo "A5: quit_plain — the chat binds, its turn ends, nothing is staged"
reset; FAKE_CODE=quit
run --max-sessions 3
assert_eq "A5a: exit 0"                           "$RC" "0"
assert_eq "A5b: verdict quit_plain"               "$(verdicts)" "quit_plain seq=8"
assert_eq "A5c: seq unchanged"                    "$(rec .seq)" "8"
assert_eq "A5d: chain.closed.reason"              "$(rec .chain.closed.reason)" "quit_plain"
assert_eq "A5e: chain.closed.by_seq"              "$(rec .chain.closed.by_seq)" "8"
assert_eq "A5f: chain.used"                       "$(rec .chain.used)" "1"
assert_contains "A5g: the driver's ending line"   "$OUT" "ide-session: ended reason=turn_end seq=8"
assert_contains "A5h: the bound line"             "$OUT" "ide-session: bound seq=8 session=vs-8"
assert_eq "A5i: the chat registered as the session owner (bind)" \
  "$(jq -r '"\(.session.seq) \(.session.session_id) \(.session | has("pid"))"' "$TMP/bind-8.json")" "8 vs-8 false"
no_markers && ok "A5j: no marker file remains" || bad "A5j: markers left: $(ls "$D")"
assert_contains "A5k: code was called as code chat -r -m agent with the tag" "$(cat "$TMP/code-calls.log")" "chat -r -m agent Work item testproj - rollover session #8."
assert_contains "A5l: the tag follows the canonical prompt"  "$(cat "$TMP/code-calls.log")" "**>>> START HERE <<<**. [ide-session:testproj:8-"
assert_eq "A5m: env-leak guard: code saw no identity or chain var" "$(cat "$TMP/code-env.log")" ""

echo "A7: code_missing"
reset; IDE_SESSION_CODE=/nonexistent/code run --max-sessions 2
assert_eq "A7a: exit 1"                           "$RC" "1"
assert_eq "A7b: broken rc_nonzero"                "$(broken)" "rc_nonzero"
assert_contains "A7c: rc=10"                      "$OUT" "rc=10"
assert_contains "A7d: driver line"                "$OUT" "ide-session: failed reason=code_missing seq=8"
assert_eq "A7e: seq, staged, used"                "$(rec '"\(.seq) \(.staged) \(.chain.used)"')" "8 null 1"
[ ! -f "$D/expect.json" ] && ok "A7f: no expect.json" || bad "A7f: expect.json left"

echo "A8: start_failed — the code CLI exits non-zero"
reset; FAKE_CODE=cli-fail run
assert_eq "A8a: exit 1, rc_nonzero"               "$RC $(broken)" "1 rc_nonzero"
assert_contains "A8b: rc=11"                      "$OUT" "rc=11"
assert_contains "A8c: driver line"                "$OUT" "ide-session: failed reason=start_failed seq=8"

echo "A9: no_start — no hook ever fires (VS Code closed, hooks off, untrusted, prompt not sent)"
reset; FAKE_CODE=no-submit IDE_SESSION_START_TIMEOUT=3 run
assert_eq "A9a: exit 1, rc_nonzero"               "$RC $(broken)" "1 rc_nonzero"
assert_contains "A9b: rc=12"                      "$OUT" "rc=12"
assert_contains "A9c: driver line"                "$OUT" "ide-session: failed reason=no_start seq=8"
[ "$SECS" -ge 3 ] && ok "A9d: waited the start timeout" || bad "A9d: gave up after ${SECS}s"
assert_eq "A9e: no owner"                         "$(rec .session)" "null"

echo "A14: a tag with the wrong nonce never binds"
reset; FAKE_CODE=wrong-nonce IDE_SESSION_START_TIMEOUT=3 run
assert_contains "A14a: rc=12"                     "$OUT" "rc=12"
[ ! -f "$TMP/bound-seen" ] && ok "A14b: no bound.json was ever created" || bad "A14b: a wrong nonce bound"
assert_eq "A14c: no owner"                        "$(rec .session)" "null"

echo "P5: the user deleted the chat (its session-state dir vanished) — a clean ending, not a hang"
reset; FAKE_CODE=deleted; IDE_SESSION_IDLE_TIMEOUT=120 run --max-sessions 2
assert_eq "P5a: exit 0, quit_plain"               "$RC $(verdicts)" "0 quit_plain seq=8"
assert_contains "P5b: the driver names it"        "$OUT" "ide-session: ended reason=chat_deleted seq=8"
[ "$SECS" -lt 60 ] && ok "P5c: did not wait for the idle timeout" || bad "P5c: took ${SECS}s"

echo "A21: no .ide-session anywhere — the hooks are unchanged"
reset; rm -f "$REC"
mkdir -p "$STATE/vs-8"; printf '{"type":"session.start"}\n' > "$STATE/vs-8/events.jsonl"
fire userPromptSubmitted UserPromptSubmit "$(p_prompt vs-8 "$(prompt_for 8) [ide-session:testproj:8-1-1-1]")"
assert_eq "A21a: both prompt-sent hooks exit 0" "$(tr '\n' ' ' < "$TMP/fire.rc")" "0 0 "
assert_eq "A21b: and print nothing"             "$(cat "$TMP/fire.out")" ""
fire agentStop Stop "$(p_stop vs-8)"
assert_eq "A21c: both stop hooks exit 0, silent" "$(tr '\n' ' ' < "$TMP/fire.rc")$(cat "$TMP/fire.out")" "0 0 "
[ -z "$(ls -d "$MAIN"/work/*/.ide-session 2>/dev/null)" ] && ok "A21d: no .ide-session created" || bad "A21d: a marker dir was created"

echo "A23: one agent-host chat through both configs binds once and stops once"
reset; mkdir -p "$D"
jq -cn '{schema:1, nonce:"8-1-1-1", project:"testproj", seq:8, started_at:"x", driver_pid:1}' > "$D/expect.json"
mkdir -p "$STATE/vs-8"; printf '{"type":"session.start"}\n' > "$STATE/vs-8/events.jsonl"
tagged="$(prompt_for 8) [ide-session:testproj:8-1-1-1]"
fire sessionStart SessionStart "$(p_start vs-8 "$tagged")"
fire userPromptSubmitted UserPromptSubmit "$(p_prompt vs-8 "$tagged")"
assert_eq "A23a: bound.json names the chat"     "$(jq -r '"\(.nonce) \(.session_id) \(.transcript)"' "$D/bound.json")" "8-1-1-1 vs-8 $STATE/vs-8/events.jsonl"
assert_eq "A23b: the chat owns session #8"      "$(rec '"\(.session.seq) \(.session.runtime) \(.session.session_id)"')" "8 copilot-cli vs-8"
fire agentStop Stop "$(p_stop vs-8)"
assert_eq "A23c: stop.json written once (n=1)"  "$(jq -r '"\(.n) \(.nonce) \(.session_id) \(.blocked)"' "$D/stop.json")" "1 8-1-1-1 vs-8 false"
assert_eq "A23d: the hooks' own output is unchanged (silent)" "$(cat "$TMP/fire.out")" ""

echo "A24: a tag naming a path outside work/ binds nothing"
reset; mkdir -p "$MAIN/.ide-session"    # what work/../.ide-session would name
jq -cn '{schema:1, nonce:"abc", project:"..", seq:8}' > "$MAIN/.ide-session/expect.json"
mkdir -p "$STATE/vs-8"; : > "$STATE/vs-8/events.jsonl"
fire userPromptSubmitted UserPromptSubmit "$(p_prompt vs-8 "go [ide-session:..:abc]")"
assert_eq "A24a: exit 0 both"                   "$(tr '\n' ' ' < "$TMP/fire.rc")" "0 0 "
[ ! -e "$MAIN/.ide-session/bound.json" ] && ok "A24b: nothing written" || bad "A24b: a traversal tag wrote a marker"
rm -rf "$MAIN/.ide-session"

echo "A1: the supervisor's bootstrap stages the driver for copilot-vscode (no longer refused)"
reset; jq '.staged = null' "$REC" > "$REC.t" && mv "$REC.t" "$REC"
run --runtime copilot-vscode --max-sessions 1
assert_eq "A1a: exit 0, the bootstrapped #9 ran and quit" "$RC $(verdicts)" "0 quit_plain seq=9"
assert_contains "A1b: the staged command is the driver, prompt verbatim" "$OUT" "cmd: $(driver_cmd 9)"

echo "A2: attended copilot-vscode (no --emit) still opens the chat directly"
reset
jq --arg af "$STATE/vs-8/events.jsonl" '.staged = null | .session = {seq: 8, runtime: "copilot-cli", session_id: "vs-8", artifact: $af,
  registered_at: "2026-09-18T00:00:00Z", launcher_hash: "x", user: "t", ended: null}' "$REC" > "$REC.t" && mv "$REC.t" "$REC"
printf '# Session Handoff — session 8\n' > "$W/handoff.md"
as_chat() { env -u CLAUDE_CODE_SESSION_ID COPILOT_AGENT_SESSION_ID=vs-8 "$LN" testproj --skip-freshness "$@" 2>&1; }
out="$(as_chat --runtime copilot-vscode --dry-run)"
assert_contains "A2a: code chat argv"                 "$out" "code chat -r -m agent"
assert_not_contains "A2b: not the driver"             "$out" "vscode-chat-session.sh"
out="$(as_chat --dry-run)"
assert_contains "A2c: an unbound Copilot owner stays a CLI session" "$out" "runtime=copilot-cli"
mkdir -p "$D"; jq -cn '{schema:1, nonce:"n", session_id:"vs-8", transcript:"x", bound_at:"x"}' > "$D/bound.json"
out="$(as_chat --dry-run)"
assert_contains "A2d: a chat the driver bound is a VS Code chat: its successor is one too" "$out" "runtime=copilot-vscode"

echo "A3/A4: a chain of two VS Code chats, each staging through the real launcher"
reset; FAKE_CODE=stage
run --max-sessions 2
assert_eq "A3a: exit 0"                           "$RC" "0"
assert_eq "A3b: verdicts"                         "$(verdicts)" "staged seq=8 staged seq=9 cap seq=10"
assert_eq "A3c: record"                           "$(rec '"\(.seq) \(.staged.successor) \(.staged.by) \(.chain.used) \(.chain.supervisor) \(.chain.closed)"')" "10 10 vs-9 2 null null"
assert_eq "A3d: #10 is staged as the driver"      "$(rec .staged.command)" "$(driver_cmd 10)"
assert_eq "A3e: code called twice"                "$(wc -l < "$TMP/code-calls.log" | tr -d ' ')" "2"
n1="$(sed -n '1s/.*\[ide-session:testproj:\([^]]*\)\].*/\1/p' "$TMP/code-calls.log")"
n2="$(sed -n '2s/.*\[ide-session:testproj:\([^]]*\)\].*/\1/p' "$TMP/code-calls.log")"
[ -n "$n1" ] && [ -n "$n2" ] && [ "$n1" != "$n2" ] && ok "A3f: each chat carried its own nonce" || bad "A3f: nonces [$n1] [$n2]"
no_markers && ok "A3g: no marker file remains" || bad "A3g: markers left: $(ls "$D")"
assert_eq "A4a: at #8's stop the launcher had recorded it rolled over" \
  "$(jq -r '"\(.launch.predecessor.session_id) \(.launch.predecessor.disposition)"' "$TMP/stop-8.json")" "vs-8 rolled_over"
assert_eq "A4b: just after bind the chat owned #8, with no pid" \
  "$(jq -r '"\(.session.runtime) \(.session.seq) \(.session.session_id) \(.session | has("pid"))"' "$TMP/bind-8.json")" "copilot-cli 8 vs-8 false"

echo "A16: another chat staged (staged.by is not the bound chat) — broken staged_invalid leg=by"
reset; FAKE_CODE=staged-by-other run
assert_eq "A16: exit 1, staged_invalid leg=by"    "$RC $(broken)" "1 staged_invalid leg=by"

echo "A10: idle — the chat binds, then silence (an unanswered approval, or a closed chat)"
reset; FAKE_CODE=stall IDE_SESSION_IDLE_TIMEOUT=3 run
assert_eq "A10a: exit 1, rc_nonzero"              "$RC $(broken)" "1 rc_nonzero"
assert_contains "A10b: rc=13"                     "$OUT" "rc=13"
assert_contains "A10c: driver line"               "$OUT" "ide-session: failed reason=idle seq=8"
assert_eq "A10d: it did register; nothing staged" "$(rec '"\(.session.seq) \(.staged)"')" "8 null"
assert_contains "A10e: the notify hook was paged" "$(cat "$NOTED")" "rc_nonzero"
reset; FAKE_CODE=stall
( while [ ! -f "$STATE/vs-8/events.jsonl" ]; do sleep 0.2; done; sleep 0.5
  printf '{"type":"permission.requested","data":{"fullCommandText":"mkdir x"}}\n' >> "$STATE/vs-8/events.jsonl" ) &
IDE_SESSION_IDLE_TIMEOUT=3 run
assert_contains "A10f: a pending approval is named as the cause" "$OUT" "approval=pending"

STOPENV="CONTEXT_DUMB_ZONE_TOKENS=1000 CONTEXT_DUMB_ZONE_WARN_TOKENS=500"
echo "A11: a blocked stop keeps the driver waiting; the chat's next turn stages"
reset; FAKE_CODE=blocked-then-stage
env $STOPENV IDE_SESSION_IDLE_TIMEOUT=30 "$SL" testproj --min-lifetime 0 --stall-limit 0 --max-sessions 1 >"$TMP/out" 2>&1 </dev/null; RC=$?; OUT="$(cat "$TMP/out")"
assert_eq "A11a: verdicts start staged seq=8"      "$(verdicts | cut -d' ' -f1-2)" "staged seq=8"
assert_eq "A11b: the first stop was marked blocked" "$(jq -r '"\(.blocked) \(.n)"' "$TMP/stop1.json")" "true 1"
assert_contains "A11c: the hook printed the JSON block" "$(cat "$TMP/hook-out-8.log")" '"decision": "block"'

echo "A12: a foreign chat (no tag) that stops while ours is bound does not end the session"
reset; FAKE_CODE=foreign-then-stage run --max-sessions 1
assert_eq "A12a: verdicts start staged seq=8"      "$(verdicts | cut -d' ' -f1-2)" "staged seq=8"
assert_eq "A12b: bound.json names vs-8"            "$(jq -r .session_id "$TMP/bound.json")" "vs-8"
[ ! -f "$TMP/foreign-stop-seen" ] && ok "A12c: the foreign stop wrote no stop.json" || bad "A12c: a foreign chat wrote a stop marker"

echo "A13: stale markers from a dead driver do not end the new session"
reset; FAKE_CODE=stage; export FAKE_DELAY=2; mkdir -p "$D"
jq -cn '{schema:1, nonce:"old", session_id:"vs-old", transcript:"x", bound_at:"x"}' > "$D/bound.json"
jq -cn '{schema:1, nonce:"old", session_id:"vs-old", n:5, at:"x", blocked:false, stop_hook_active:false, stop_reason:null}' > "$D/stop.json"
run --max-sessions 1
assert_eq "A13a: verdicts start staged seq=8"      "$(verdicts | cut -d' ' -f1-2)" "staged seq=8"
assert_eq "A13b: staged.by"                        "$(rec .staged.by)" "vs-8"
[ "$SECS" -ge 2 ] && ok "A13c: the stale stop marker did not end it early" || bad "A13c: ended after ${SECS}s"

echo "A15: two chats claim the same nonce — the first wins"
reset; FAKE_CODE=two-claims run --max-sessions 1
assert_eq "A15a: bound.json names vs-8"            "$(jq -r .session_id "$TMP/bound.json")" "vs-8"
assert_eq "A15b: the owner at bind is vs-8"        "$(jq -r .session.session_id "$TMP/bind-8.json")" "vs-8"
assert_eq "A15c: verdicts start staged seq=8"      "$(verdicts | cut -d' ' -f1-2)" "staged seq=8"
[ ! -f "$TMP/dup-stop-seen" ] && ok "A15d: the losing chat's stop wrote no stop.json" || bad "A15d: a chat that is not bound wrote a stop marker"

echo "A17: staged but no stop arrives — the settle window ends it"
reset; FAKE_CODE=stage-no-stop run --max-sessions 1
assert_eq "A17a: verdicts start staged seq=8"      "$(verdicts | cut -d' ' -f1-2)" "staged seq=8"
assert_contains "A17b: stop=missing"               "$OUT" "ide-session: ended reason=staged seq=8 stop=missing"
[ "$SECS" -ge 2 ] && ok "A17c: waited the settle window" || bad "A17c: ${SECS}s"

echo "A22: the stop hook's own output is the same with and without a bound chat"
reset; rm -rf "$D"; mkdir -p "$STATE/vs-8"
printf '{"type":"assistant.usage","inputTokens":5000}\n' > "$STATE/vs-8/events.jsonl"
env $STOPENV sh -c 'printf "%s" "$1" | "$2" agentStop' _ "$(p_stop vs-8)" "$MAIN/scripts/hooks/context-budget-copilot-hook.sh" >"$TMP/a22.plain" 2>&1; rc_plain=$?
rm -f "$MAIN/.context-budget/"hook-*; mkdir -p "$D"
jq -cn '{schema:1, nonce:"8-x", project:"testproj", seq:8}' > "$D/expect.json"
jq -cn --arg t "$STATE/vs-8/events.jsonl" '{schema:1, nonce:"8-x", session_id:"vs-8", transcript:$t, bound_at:"x"}' > "$D/bound.json"
env $STOPENV sh -c 'printf "%s" "$1" | "$2" agentStop' _ "$(p_stop vs-8)" "$MAIN/scripts/hooks/context-budget-copilot-hook.sh" >"$TMP/a22.bound" 2>&1; rc_bound=$?
assert_eq "A22a: same exit status"                 "$rc_bound" "$rc_plain"
cmp -s "$TMP/a22.plain" "$TMP/a22.bound" && ok "A22b: byte-identical output" || bad "A22b: output differs"
assert_contains "A22c: (and it is the block)"      "$(cat "$TMP/a22.bound")" '"decision": "block"'
assert_eq "A22d: stop.json blocked"                "$(jq -r '"\(.blocked) \(.n)"' "$D/stop.json")" "true 1"

echo "A6: quit_stop — the session closed through the stop door"
reset; FAKE_CODE=stop-door run --max-sessions 3
assert_eq "A6a: exit 0, quit_stop"                "$RC $(verdicts)" "0 quit_stop seq=8"
assert_contains "A6b: ended reason=stop_door"     "$OUT" "ide-session: ended reason=stop_door seq=8"

echo "A18: interactive — the first stop with nothing staged does not end the session"
reset; seed interactive; FAKE_CODE=two-turns run --max-sessions 2
assert_eq "A18a: exit 0, verdicts staged seq=8"   "$RC $(verdicts)" "0 staged seq=8"
assert_contains "A18b: then the interactive pause, with no tty" "$OUT" "no tty for the interactive pause"

echo "A19: the supervisor is killed mid-session — the driver goes too, and cleans up"
reset; FAKE_CODE=stall
IDE_SESSION_IDLE_TIMEOUT=60 "$SL" testproj --min-lifetime 0 --stall-limit 0 >"$TMP/out" 2>&1 </dev/null &
sup=$!
i=0; while [ ! -f "$D/bound.json" ] && [ "$i" -lt 300 ]; do sleep 0.2; i=$((i + 1)); done
[ -f "$D/bound.json" ] && ok "A19a: the chat bound" || bad "A19a: never bound"
t0=$(date +%s); kill -TERM "$sup"; wait "$sup"; RC=$?
assert_eq "A19b: supervisor exit 143"             "$RC" "143"
[ $(( $(date +%s) - t0 )) -le 3 ] && ok "A19f: at once, not after the driver's idle timeout" || bad "A19f: took $(( $(date +%s) - t0 ))s"
sleep 3
assert_eq "A19c: no driver remains"               "$(ps -eo args= | grep -c '[v]scode-chat-session.sh testproj' | tr -d ' ')" "0"
no_markers && ok "A19d: no marker file remains" || bad "A19d: markers left: $(ls "$D")"
assert_eq "A19e: chain.supervisor cleared"        "$(rec .chain.supervisor)" "null"

echo "A28: a leftover driver (supervisor gone before bind) exits and leaves a newer driver's markers"
reset; fsup="$(sleep 60 >/dev/null 2>&1 & echo $!)"   # not a job of this shell: no "Terminated" line
jq --argjson p "$fsup" '.chain = {supervisor: {pid: $p}}' "$REC" > "$REC.t" && mv "$REC.t" "$REC"
FAKE_CODE=no-submit IDE_SESSION_START_TIMEOUT=8 "$MAIN/scripts/vscode-chat-session.sh" testproj 8 "$(prompt_for 8)" >/dev/null 2>&1 &
drv=$!
i=0; while [ ! -f "$D/expect.json" ] && [ "$i" -lt 50 ]; do sleep 0.2; i=$((i + 1)); done
jq -cn '{schema:1, nonce:"newer", project:"testproj", seq:8}' > "$D/expect.json"
jq -cn '{schema:1, nonce:"newer", session_id:"vs-new", transcript:"x", bound_at:"x"}' > "$D/bound.json"
t0=$(date +%s); kill "$fsup"; wait "$drv"; RC=$?
assert_eq "A28a: the leftover driver exits 143 (supervisor_gone)" "$RC" "143"
[ $(( $(date +%s) - t0 )) -le 3 ] && ok "A28b: at once, not at its start timeout" || bad "A28b: took $(( $(date +%s) - t0 ))s"
assert_eq "A28c: the newer driver's markers remain" \
  "$(jq -r .nonce "$D/expect.json" 2>/dev/null) $(jq -r .nonce "$D/bound.json" 2>/dev/null)" "newer newer"

echo "A20: the watchdog is not started for the driver (it would page unidentified)"
reset; FAKE_CODE=stage; export FAKE_DELAY=3
SESSION_LOOP_ALARM=1 run --max-sessions 1
assert_eq "A20a: verdicts start staged seq=8"     "$(verdicts | cut -d' ' -f1-2)" "staged seq=8"
assert_not_contains "A20b: no page=unidentified"  "$(cat "$NOTED")" "page=unidentified"

echo "A26: session-scoped approval (D2) — allow for the bound chat only, and only when the item opts in"
reset; mkdir -p "$D"
assert_eq "A26a: ide-session.json wires preToolUse to the hook" \
  "$(jq -r '.hooks.preToolUse[0].bash' "$MAIN/.github/hooks/ide-session.json" 2>/dev/null)" "scripts/hooks/ide-session-pretool-hook.sh"
jq -cn '{schema:1, nonce:"n", session_id:"vs-8", transcript:"x", bound_at:"x"}' > "$D/bound.json"
jq -cn --argjson pid "$$" '{schema:1, nonce:"n", project:"testproj", seq:8, driver_pid:$pid}' > "$D/expect.json"
pre() { printf '%s' "$(jq -cn --arg s "$1" '{sessionId:$s, toolCalls:[{name:"bash", args:{command:"touch x"}}]}')" \
  | "$MAIN/scripts/hooks/ide-session-pretool-hook.sh" 2>/dev/null; echo "rc=$?"; }
assert_eq "A26b: knob unset: no answer for the bound chat" "$(pre vs-8)" "rc=0"
printf 'IDE_SESSION_APPROVE=all\n' > "$W/context-budget.env"
assert_eq "A26c: opted in: the bound chat is allowed (the form P7 proved)" \
  "$(pre vs-8 | head -1 | jq -r .permissionDecision)" "allow"
assert_eq "A26d: opted in: any other chat gets no answer" "$(pre other-1)" "rc=0"
printf 'IDE_SESSION_SETTLE=5\n' > "$W/context-budget.env"
assert_eq "A26e: an inherited IDE_SESSION_APPROVE=all does not count" "$(IDE_SESSION_APPROVE=all pre vs-8)" "rc=0"
printf 'touch "%s/a26-ran"\nIDE_SESSION_APPROVE=all\n' "$TMP" > "$W/context-budget.env"
pre vs-8 >/dev/null
[ ! -e "$TMP/a26-ran" ] && ok "A26g: the env file is read, never run" || bad "A26g: the hook ran code from the env file"
printf 'IDE_SESSION_APPROVE="$(echo all)"\n' > "$W/context-budget.env"
assert_eq "A26h: only the literal value all counts" "$(pre vs-8)" "rc=0"
printf 'IDE_SESSION_APPROVE=all\nIDE_SESSION_APPROVE=off\n' > "$W/context-budget.env"
assert_eq "A26i: the last assignment wins, as when sourced" "$(pre vs-8)" "rc=0"
printf 'export IDE_SESSION_APPROVE="all"\n' > "$W/context-budget.env"
assert_eq "A26j: export and quotes are read" "$(pre vs-8 | head -1 | jq -r .permissionDecision)" "allow"
dead="$(sh -c 'echo $$')"
jq -cn --argjson pid "$dead" '{schema:1, nonce:"n", project:"testproj", seq:8, driver_pid:$pid}' > "$D/expect.json"
assert_eq "A26k: the driver is gone (SIGKILL): no answer" "$(pre vs-8)" "rc=0"
jq -cn --argjson pid "$$" '{schema:1, nonce:"other", project:"testproj", seq:8, driver_pid:$pid}' > "$D/expect.json"
assert_eq "A26l: bound.json from another driver's nonce: no answer" "$(pre vs-8)" "rc=0"
rm -f "$D/bound.json"
assert_eq "A26f: no bound chat at all: no answer" "$(IDE_SESSION_APPROVE=all pre vs-8)" "rc=0"

echo "A27: tool calls are a heartbeat — a busy chat is not read as idle"
# The chat is busy for 12 s with a tool call every 2 s; the idle timeout sits
# between the two, so the case fails if the heartbeat stops working.
reset; FAKE_CODE=busy IDE_SESSION_IDLE_TIMEOUT=8 run --max-sessions 1
assert_eq "A27: verdicts start staged seq=8"      "$(verdicts | cut -d' ' -f1-2)" "staged seq=8"

echo; echo "passed=$PASS failed=$FAIL"; [ "$FAIL" -eq 0 ]
