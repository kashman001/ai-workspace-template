#!/usr/bin/env bash
# File: scripts/hooks/ide-session-hook-lib.sh
# Purpose: the hook side of a supervised VS Code chat (scripts/vscode-chat-session.sh,
#          work/ide-supervised-sessions/design.html §4.4). Sourced by the hook
#          dispatcher (context-budget-hook.sh) and the preToolUse hook; needs
#          WORKSPACE_ROOT and jq. Marker files live in work/<item>/.ide-session/
#          (git-ignored), single-line JSON, schema 1:
#            expect.json  driver  {nonce, project, seq, started_at, driver_pid}
#            bound.json   bind    {nonce, session_id, transcript, bound_at}
#            stop.json    stop    {nonce, session_id, n, at, blocked, stop_hook_active, stop_reason}
#          Fail-open: nothing on stdout, never changes the caller's exit code,
#          and every function returns at once when no work item has a marker.
#   ide_session_bind <session_id> <prompt> <transcript> <runtime>
#     On prompt-sent: a prompt tagged [ide-session:<item>:<nonce>] whose nonce
#     matches work/<item>/.ide-session/expect.json claims bound.json (first
#     claim wins) and registers the chat as that session's owner, with the
#     session number from expect.json (a running VS Code cannot pass it in env).
#   ide_session_stop <session_id> <blocked> <stop_hook_active> <stop_reason>
#     On every stop of a bound chat: replace stop.json, n counting up.
#   ide_session_dir_of <session_id>
#     Prints the .ide-session dir whose bound.json names the chat; rc 1 if none.

ide_session_dir_of() {
  local b
  for b in "$WORKSPACE_ROOT"/work/*/.ide-session/bound.json; do
    [ -f "$b" ] || continue
    [ "$(jq -r '.session_id // empty' "$b" 2>/dev/null)" = "$1" ] || continue
    printf '%s' "${b%/bound.json}"; return 0
  done
  return 1
}

ide_session_bind() {
  local sid="$1" prompt="$2" tx="$3" rt="$4" item nonce d seq line
  local re='\[ide-session:([A-Za-z0-9._-]+):([A-Za-z0-9._-]+)\]'
  [ -n "$sid" ] && [[ "$prompt" =~ $re ]] || return 0
  item="${BASH_REMATCH[1]}"; nonce="${BASH_REMATCH[2]}"
  case "$item" in .*) return 0 ;; esac          # no ., .. or hidden names: stay under work/
  d="$WORKSPACE_ROOT/work/$item/.ide-session"
  [ -f "$d/expect.json" ] || return 0
  [ "$(jq -r '.nonce // empty' "$d/expect.json" 2>/dev/null)" = "$nonce" ] || return 0
  seq="$(jq -r '.seq // empty' "$d/expect.json" 2>/dev/null)"
  line="$(jq -cn --arg n "$nonce" --arg s "$sid" --arg t "$tx" --arg at "$(date -u +%FT%TZ)" \
    '{schema:1, nonce:$n, session_id:$s, transcript:$t, bound_at:$at}')" || return 0
  # shellcheck source=../lib/session-lib.sh
  . "$WORKSPACE_ROOT/scripts/lib/session-lib.sh" 2>/dev/null || return 0
  _session_excl_create "$d/bound.json" "$line" || return 0     # another chat claimed it first
  WORKSPACE_SESSION_PROJECT="$item" WORKSPACE_SESSION_SEQ="$seq" COPILOT_AGENT_SESSION_ID="$sid" \
    "$WORKSPACE_ROOT/scripts/context-budget.sh" register --runtime "$rt" --transcript "$tx" \
    >/dev/null 2>&1 </dev/null || true
  return 0
}

ide_session_stop() {
  local sid="$1" d nonce prev
  [ -n "$sid" ] || return 0
  d="$(ide_session_dir_of "$sid")" || return 0
  nonce="$(jq -r '.nonce // empty' "$d/bound.json" 2>/dev/null)"
  prev="$(jq -r --arg n "$nonce" 'if .nonce == $n then .n else 0 end' "$d/stop.json" 2>/dev/null)"
  jq -cn --arg n "$nonce" --arg s "$sid" --argjson k "$(( ${prev:-0} + 1 ))" --arg at "$(date -u +%FT%TZ)" \
    --argjson b "${2:-false}" --argjson a "${3:-false}" --arg r "${4:-}" \
    '{schema:1, nonce:$n, session_id:$s, n:$k, at:$at, blocked:$b, stop_hook_active:$a,
      stop_reason:(if $r == "" then null else $r end)}' > "$d/stop.json.tmp.$$" 2>/dev/null \
    && mv -f "$d/stop.json.tmp.$$" "$d/stop.json" 2>/dev/null
  rm -f "$d/stop.json.tmp.$$" 2>/dev/null
  return 0
}
