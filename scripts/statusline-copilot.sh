#!/usr/bin/env bash
# File: scripts/statusline-copilot.sh
# Purpose: Copilot CLI statusLine command — Claude-Code-style rows:
#   1 session  model · ctx% · cost/premium · elapsed
#   2 git      branch · worktree
#   3 context  tokens
#   4 work     ROLE · project · ctx%   (from .context-budget state, read-only)
# Input:   Copilot CLI status JSON on stdin (session_id, cwd, model, cost,
#          context_window, ai_used). Never reads the transcript.
# Wire-up: ~/.copilot/settings.json → "statusLine": {"type":"command",
#          "command":"/absolute/path/to/scripts/statusline-copilot.sh",
#          "refreshInterval":60}
# Debug:   STATUSLINE_DUMP=/tmp/x.json saves the last payload.
set -u
IN=$(cat 2>/dev/null || true)
[ -n "${STATUSLINE_DUMP:-}" ] && printf '%s' "$IN" > "$STATUSLINE_DUMP"
j() { printf '%s' "$IN" | jq -r "$1 // empty" 2>/dev/null; }

SID=$(j .session_id); CWD=$(j .cwd); [ -n "$CWD" ] || CWD=$(pwd)
MODEL=$(j '.model.display_name // .model.id')
PCT=$(j '.context_window.current_context_used_percentage // .context_window.used_percentage | if . != null then floor else empty end')
TOK=$(j '.context_window.current_context_tokens')
PREM=$(j '.cost.total_premium_requests')
AIU=$(j '.ai_used.formatted')
DUR_MS=$(j '.cost.total_duration_ms')

c() { printf '\033[%sm%s\033[0m' "$1" "$2"; }
fmt_dur() { s=$(($1 / 1000)); printf '%dh%02dm' $((s / 3600)) $((s % 3600 / 60)); }

# Elapsed: payload if present, else session registration time (cheap file stat).
REGROOT=""
if common=$(git -C "$CWD" rev-parse --git-common-dir 2>/dev/null); then
  case "$common" in /*) : ;; *) common="$CWD/$common" ;; esac
  REGROOT=$(cd "$common/.." 2>/dev/null && pwd -P)
fi
REC="$REGROOT/.context-budget/sessions/copilot-cli-$SID.json"
ELAPSED=""
if [ -n "$DUR_MS" ]; then ELAPSED=$(fmt_dur "$DUR_MS")
elif [ -f "$REC" ]; then
  T0=$(jq -r '.registered_at // empty' "$REC" 2>/dev/null)
  E=$(date -j -u -f '%Y-%m-%dT%H:%M:%SZ' "$T0" +%s 2>/dev/null || date -u -d "$T0" +%s 2>/dev/null)
  [ -n "$E" ] && ELAPSED=$(fmt_dur $((($(date +%s) - E) * 1000)))
fi

# Row 1
r1="$(c 36 "${MODEL:-model?}")"
[ -n "$PCT" ] && r1="$r1 · $(c 33 "${PCT}%")"
[ -n "$PREM" ] && r1="$r1 · $(c 32 "${PREM} prem")"
[ -n "$AIU" ] && r1="$r1 · $(c 32 "${AIU} aiu")"
[ -n "$ELAPSED" ] && r1="$r1 · $(c 35 "$ELAPSED")"
echo "$r1"

# Row 2
BR=$(git -C "$CWD" branch --show-current 2>/dev/null)
WT=""
gd=$(git -C "$CWD" rev-parse --git-dir 2>/dev/null); gc=$(git -C "$CWD" rev-parse --git-common-dir 2>/dev/null)
if [ -n "$gd" ] && [ "$(cd "$CWD" && cd "$gd" && pwd -P)" != "$(cd "$CWD" && cd "$gc" && pwd -P)" ]; then
  WT=$(basename "$(git -C "$CWD" rev-parse --show-toplevel)")
fi
echo "$(c 34 "⎇ ${BR:-no branch}")${WT:+ · $(c 35 "wt:$WT")}"

# Row 3
if [ -n "$TOK" ]; then echo "$(c 33 "ctx ${TOK} tok")"; else echo "$(c 90 'ctx n/a')"; fi

# Row 4
PROJECT=""
[ -f "$REC" ] && PROJECT=$(jq -r '.project // empty' "$REC" 2>/dev/null)
if [ -z "$PROJECT" ]; then echo "$(c 90 'no work item')"; exit 0; fi
ROLE=$(jq -r '.role // "none"' "$REC" 2>/dev/null)
LIB="$REGROOT/scripts/lib/session-lib.sh"
if [ -f "$LIB" ] && . "$LIB" 2>/dev/null \
   && OWNER=$(session_record_owner "$REGROOT/work/$PROJECT/session-state.json") \
   && [ "$(printf '%s' "$OWNER" | jq -r '.session_id // empty' 2>/dev/null)" = "$SID" ] \
   && session_owner_live "$OWNER"; then ROLE=primary; fi
# Ledger keys copilot sessions by the shared basename "events.jsonl", so it
# cannot identify this session; use the live % from the payload instead.
echo "$(c 1 "$(printf '%s' "$ROLE" | tr '[:lower:]' '[:upper:]')") · $PROJECT${PCT:+ · ${PCT}%}"
