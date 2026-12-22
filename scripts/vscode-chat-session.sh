#!/usr/bin/env bash
# File: scripts/vscode-chat-session.sh
# Purpose: the session driver for the copilot-vscode runtime under the
#          session-loop supervisor (work/ide-supervised-sessions/design.html
#          §4.3). `code chat` returns at once; this starts the chat and stays in
#          the foreground until the chat's session is over, so the supervisor's
#          gate, verdicts and record checks apply unchanged. The launcher stages
#          it under --emit:
#            WORKSPACE_SESSION_PROJECT=<item> WORKSPACE_SESSION_SEQ=<n> scripts/vscode-chat-session.sh <item> <n> '<prompt>'
#          The chat is tied to this session by a tag appended to the prompt,
#          [ide-session:<item>:<nonce>], and by marker files in
#          work/<item>/.ide-session/ that the hooks write
#          (scripts/hooks/ide-session-hook-lib.sh). It never relies on env to
#          tell the chat anything: a running VS Code keeps its start-time env.
# Usage:   vscode-chat-session.sh <item> <seq> <prompt>
#            [--start-timeout S] [--idle-timeout S] [--settle S] [--poll S] [--code BIN]
# Knobs:   IDE_SESSION_START_TIMEOUT (120) IDE_SESSION_IDLE_TIMEOUT (1800, 0 = off,
#          hands-off only) IDE_SESSION_SETTLE (60) IDE_SESSION_POLL (2)
#          IDE_SESSION_CODE (code). Precedence: flag > explicit env >
#          work/<item>/context-budget.env > global context-budget.env > default.
# Exit:    0 ended (staged | stop_door | turn_end | chat_deleted) / 3 usage /
#          4 jq missing / 10 code_missing / 11 start_failed / 12 no_start /
#          13 idle / 143 the supervisor is gone. Lines, on stderr and in
#          work/<item>/.session-loop.log (the code is the contract, not the prose):
#            ide-session: started seq=N nonce=…
#            ide-session: bound seq=N session=<id>
#            ide-session: ended reason=<code> seq=N [stop=missing]
#            ide-session: failed reason=<code> seq=N — <remedy>
set -u
SCRIPT_ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
resolve_workspace_root() {   # same resolver as session-loop.sh
  local common repo
  if common="$(git -C "$SCRIPT_ROOT" rev-parse --git-common-dir 2>/dev/null)"; then
    case "$common" in /*) : ;; *) common="$SCRIPT_ROOT/$common" ;; esac
    repo="$(cd "$common/.." 2>/dev/null && pwd -P)"
    if [ -n "$repo" ] && [ -f "$repo/scripts/vscode-chat-session.sh" ]; then printf '%s' "$repo"; return; fi
  fi
  printf '%s' "$SCRIPT_ROOT"
}
ROOT="$(resolve_workspace_root)"
usage() { echo "usage: vscode-chat-session.sh <item> <seq> <prompt> [--start-timeout S] [--idle-timeout S] [--settle S] [--poll S] [--code BIN]${1:+ — $1}" >&2; exit 3; }
[ $# -ge 3 ] || usage
ITEM="$1"; SEQ="$2"; PROMPT="$3"; shift 3
case "$ITEM" in ''|.*|*[!A-Za-z0-9._-]*) usage "bad item name: $ITEM" ;; esac
case "$SEQ" in ''|*[!0-9]*) usage "seq must be a number: $SEQ" ;; esac
S="$ROOT/work/$ITEM"
[ -d "$S" ] || usage "no such work directory: work/$ITEM"

# Knobs: explicit env beats the env files, which are sourced here because the
# supervisor reads them without exporting.
_e_start="${IDE_SESSION_START_TIMEOUT:-}"; _e_idle="${IDE_SESSION_IDLE_TIMEOUT:-}"
_e_settle="${IDE_SESSION_SETTLE:-}"; _e_poll="${IDE_SESSION_POLL:-}"; _e_code="${IDE_SESSION_CODE:-}"
[ -f "$ROOT/context-budget.env" ] && . "$ROOT/context-budget.env" >/dev/null 2>&1
[ -f "$S/context-budget.env" ] && . "$S/context-budget.env" >/dev/null 2>&1
START_TIMEOUT="${_e_start:-${IDE_SESSION_START_TIMEOUT:-120}}"; IDLE="${_e_idle:-${IDE_SESSION_IDLE_TIMEOUT:-1800}}"
SETTLE="${_e_settle:-${IDE_SESSION_SETTLE:-60}}"; POLL="${_e_poll:-${IDE_SESSION_POLL:-2}}"; CODE="${_e_code:-${IDE_SESSION_CODE:-code}}"
while [ $# -gt 0 ]; do
  [ $# -ge 2 ] || usage "$1 needs a value"
  case "$1" in
    --start-timeout) START_TIMEOUT="$2" ;; --idle-timeout) IDLE="$2" ;;
    --settle) SETTLE="$2" ;; --poll) POLL="$2" ;; --code) CODE="$2" ;;
    *) usage "unknown option: $1" ;;
  esac; shift 2
done
for _v in "$START_TIMEOUT" "$IDLE" "$SETTLE" "$POLL"; do
  case "$_v" in ''|*[!0-9]*) usage "timeouts are whole seconds, got '$_v'" ;; esac
done
[ "$POLL" -ge 1 ] || POLL=1
command -v jq >/dev/null 2>&1 || { echo "ide-session: failed reason=jq_missing seq=$SEQ — jq is required" >&2; exit 4; }

D="$S/.ide-session"; REC="$S/session-state.json"; LOGF="$S/.session-loop.log"
say()  { printf 'ide-session: %s\n' "$*" >&2; printf '%s ide-session: %s\n' "$(date -u +%FT%TZ)" "$*" >> "$LOGF" 2>/dev/null; }
fail() { say "failed reason=$1 seq=$SEQ — $3"; exit "$2"; }
# At start, every marker is a leftover (one supervisor per item; a driver whose
# supervisor is gone exits within a second). At exit, remove only markers that
# carry this driver's nonce: a newer driver may already own the directory.
NONCE=""
cleanup() {
  local f
  for f in "$D/expect.json" "$D/bound.json" "$D/stop.json"; do
    [ -n "$NONCE" ] && [ "$(jq -r '.nonce // empty' "$f" 2>/dev/null)" = "$NONCE" ] && rm -f "$f"
  done
  rm -f "$D"/*.tmp.$$ 2>/dev/null
}
mtime() { stat -f%m "$1" 2>/dev/null || stat -c%Y "$1" 2>/dev/null; }
mkdir -p "$D" || fail markers_unwritable 3 "cannot create $D"
rm -f "$D/expect.json" "$D/bound.json" "$D/stop.json" "$D"/*.tmp.* 2>/dev/null
trap cleanup EXIT
trap 'exit 143' TERM; trap 'exit 129' HUP; trap 'exit 130' INT

command -v "$CODE" >/dev/null 2>&1 \
  || fail code_missing 10 "'$CODE' is not on PATH; macOS: run \"Shell Command: Install 'code' command in PATH\" in VS Code (or set IDE_SESSION_CODE)"
NONCE="$SEQ-$(date +%s)-$$-$RANDOM"
MODE="$(jq -r '.launch.mode // "handsoff"' "$REC" 2>/dev/null)"; [ -n "$MODE" ] || MODE=handsoff
SUP="$(jq -r '.chain.supervisor.pid // empty' "$REC" 2>/dev/null)"
# The supervisor that started us is gone (killed): nothing will read our verdict.
sup_gone() { [ -n "$SUP" ] && { [ "$(jq -r '.chain.supervisor.pid // empty' "$REC" 2>/dev/null)" != "$SUP" ] || ! kill -0 "$SUP" 2>/dev/null; }; }
gone() { say "failed reason=supervisor_gone seq=$SEQ — the supervisor (pid $SUP) ended${1:-}"; exit 143; }
jq -cn --arg n "$NONCE" --arg p "$ITEM" --argjson s "$SEQ" --arg at "$(date -u +%FT%TZ)" --argjson pid "$$" \
  '{schema:1, nonce:$n, project:$p, seq:$s, started_at:$at, driver_pid:$pid}' > "$D/expect.json.tmp.$$" \
  && mv -f "$D/expect.json.tmp.$$" "$D/expect.json" || fail markers_unwritable 3 "cannot write $D/expect.json"

# Env-leak guard (decisions.md): `code chat` cold-starts VS Code when it is not
# running, and every chat then inherits this shell's env — a session identity
# (me_identity reads CLAUDE_CODE_SESSION_ID first) and the chain's WORKSPACE_SESSION_*
# (the turn-end hook would SIGTERM VS Code itself). Scrub them.
scrub=()
for _v in $(compgen -e); do
  case "$_v" in
    CLAUDE_CODE_*|CLAUDECODE|CODEX_*|COPILOT_AGENT_SESSION_ID|WORKSPACE_SESSION_*|OPENCODE_SESSION_ID|ANTIGRAVITY_CONVERSATION_ID|VSCODE_TARGET_SESSION_LOG)
      scrub+=(-u "$_v") ;;
  esac
done
( cd "$ROOT" && env ${scrub[@]+"${scrub[@]}"} "$CODE" chat -r -m agent "$PROMPT [ide-session:$ITEM:$NONCE]" ) </dev/null >&2 \
  || fail start_failed 11 "'$CODE chat' exited non-zero; run it by hand to see why"
say "started seq=$SEQ nonce=$NONCE"

# ---- wait for the chat to bind -------------------------------------------------
t0=$(date +%s); SID=""; TX=""
while :; do
  if [ "$(jq -r '.nonce // empty' "$D/bound.json" 2>/dev/null)" = "$NONCE" ]; then
    SID="$(jq -r '.session_id // empty' "$D/bound.json")"; TX="$(jq -r '.transcript // empty' "$D/bound.json")"
    break
  fi
  sup_gone && gone
  [ $(( $(date +%s) - t0 )) -lt "$START_TIMEOUT" ] \
    || fail no_start 12 "no chat bound within ${START_TIMEOUT}s; is VS Code open on this folder (started from the Dock or OS launcher), the workspace trusted, chat hooks enabled and Copilot signed in?"
  sleep 1
done
say "bound seq=$SEQ session=$SID"

# ---- wait for the session to end ---------------------------------------------
last_n=0; staged_at=""; blocked_noted=""; tx_seen=""; [ -n "$TX" ] && [ -f "$TX" ] && tx_seen=1
while :; do
  sleep "$POLL"
  now=$(date +%s)
  R="$(cat "$REC" 2>/dev/null)"
  rq() { printf '%s' "$R" | jq -r "$@" 2>/dev/null; }
  # a. the supervisor that started us is gone
  sup_gone && gone "; the chat keeps running in VS Code"
  newstop=""; M=""
  if [ -f "$D/stop.json" ]; then
    M="$(jq -c --arg n "$NONCE" --arg s "$SID" 'select(.nonce == $n and .session_id == $s)' "$D/stop.json" 2>/dev/null)"
    if [ -n "$M" ] && [ "$(printf '%s' "$M" | jq -r '.n // 0')" -gt "$last_n" ]; then
      newstop=1; last_n="$(printf '%s' "$M" | jq -r '.n')"
    fi
  fi
  # b. this chat staged its successor: done once it stops (or SETTLE passes)
  if [ "$(rq '.seq // empty')" = "$((SEQ + 1))" ] && [ "$(rq '.staged.by // empty')" = "$SID" ]; then
    [ -n "$staged_at" ] || staged_at="$now"
    if [ -n "$newstop" ]; then say "ended reason=staged seq=$SEQ"; exit 0; fi
    if [ $(( now - staged_at )) -ge "$SETTLE" ]; then say "ended reason=staged seq=$SEQ stop=missing"; exit 0; fi
    continue
  fi
  if [ -n "$newstop" ]; then
    # c. the stop hook blocked the stop (context budget): the agent takes another turn
    if [ "$(printf '%s' "$M" | jq -r '.blocked')" = true ]; then
      [ -n "$blocked_noted" ] || say "blocked seq=$SEQ — the stop hook asked the chat to continue"
      blocked_noted=1; continue
    fi
    # d. the session closed through the stop door
    if [ "$(rq '.session.seq // empty')" = "$SEQ" ] && [ "$(rq '.session.ended // null')" != null ]; then
      say "ended reason=stop_door seq=$SEQ"; exit 0
    fi
    # e. hands-off: one prompt, one turn — the turn's end is the session's end
    [ "$MODE" = interactive ] || { say "ended reason=turn_end seq=$SEQ"; exit 0; }
    # f. interactive: a person is in the chat; keep waiting
  fi
  # The user deleted the chat: VS Code removes its session-state dir (P5).
  if [ -n "$TX" ]; then
    if [ -f "$TX" ]; then tx_seen=1
    elif [ -n "$tx_seen" ]; then say "ended reason=chat_deleted seq=$SEQ — the chat was deleted in VS Code"; exit 0
    fi
  fi
  # g. silence: nothing touched the transcript or the markers for IDLE seconds
  if [ "$MODE" != interactive ] && [ "$IDLE" -gt 0 ]; then
    last=0
    for f in "$D/bound.json" "$D/stop.json" "$TX"; do
      m="$(mtime "$f")"; [ -n "$m" ] && [ "$m" -gt "$last" ] && last="$m"
    done
    if [ $(( now - last )) -ge "$IDLE" ]; then
      # A tool approval asked and never answered is the usual cause (P6).
      why="nothing happened for ${IDLE}s (IDE_SESSION_IDLE_TIMEOUT)"
      [ -f "$TX" ] && [ "$(grep -c '"type": *"permission\.requested"' "$TX")" -gt "$(grep -c '"type": *"permission\.completed"' "$TX")" ] \
        && why="an approval prompt is waiting in the chat (approval=pending); answer it, or see IDE_SESSION_APPROVE"
      fail idle 13 "$why"
    fi
  fi
done
