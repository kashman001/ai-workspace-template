#!/usr/bin/env bash
# File: scripts/context-budget.sh
# Purpose: Measure the current agent session's context-window usage from its
#          on-disk transcript and compare it against the workspace "dumb zone"
#          threshold. Agents invoke this at checkpoints — they never estimate
#          their own usage (they can't; the numbers live in the API envelope).
# Usage:   context-budget.sh check|register|record|watch|release|close|supervised
#            [--runtime claude|codex|copilot-vscode|copilot-cli|gemini|opencode|antigravity|auto]
#            [--transcript <path>] [--project <work-item>] [--label "<text>"]
#            [--parent-session <sid>] [--agent-id <id>] [--takeover]
#            [--interval <secs>] [--quiet]
#            [--session-id <sid>]   (check/record only; pin on a NAMED session)
#            [--check]              (close only; run the checks, write nothing)
#          The fleet verbs (children, dispatch-*) live in scripts/fleet.sh.
#          register/release/close write the work item's session record
#          (work/<item>/session-state.json, block `session`) through
#          scripts/lib/session-lib.sh; seq-sync/opts-sync/rollover-complete
#          were retired with the side files they wrote (Stage 4 phase 3).
# Output:  runtime= method= tokens= threshold= warn= pct= status= cache= artifact=
# Exit:    0 OK / 1 WARN / 2 STOP / 3 error / 4 refused (`reason=<code>` on
#          stderr: jq_missing, not_owner, ledger_seq_mismatch, ledger_shape,
#          and the record library's codes). release exits 1 for a non-owner.
# Design notes: D1–D9 in docs/archive/context-budget-design.html + docs/context-budget.md.

set -u

# Workspace identity = repository identity, not checkout path (issue 05):
# resolve through git's common dir so every worktree converges on the main
# checkout's coordination state. Fallbacks: not a git repo (template pre-
# `git init`), or the git root is not this workspace (workspace nested in an
# unrelated repo) — then the checkout containing the script is the root.
resolve_workspace_root() {  # $1 = script-relative candidate root
  local root common repo
  root="$(cd "$1" && pwd -P)"
  if common="$(git -C "$root" rev-parse --git-common-dir 2>/dev/null)"; then
    case "$common" in /*) : ;; *) common="$root/$common" ;; esac
    repo="$(cd "$common/.." 2>/dev/null && pwd -P)"
    if [ -n "$repo" ] && [ -f "$repo/scripts/context-budget.sh" ]; then
      printf '%s' "$repo"; return
    fi
  fi
  printf '%s' "$root"
}
WORKSPACE_ROOT="$(resolve_workspace_root "$(dirname "$0")/..")"
STATE_DIR="$WORKSPACE_ROOT/.context-budget"
LEDGER="$STATE_DIR/context-ledger.jsonl"
# The record helper: one function, `session_record_update` (Stage 4 phase 1).
# Sourced from beside this script, so a worktree copy finds its own.
. "$(cd "$(dirname "$0")" && pwd -P)/lib/session-lib.sh"
# One-time migration (2026-08-11, backlog M19): the ledger used to live in
# work/context-decay/ — a research dir adopters prune. Fold any old ledger
# into the new location so measurement history stays in one file.
_cb_old_ledger="$WORKSPACE_ROOT/work/context-decay/context-ledger.jsonl"
if [ -f "$_cb_old_ledger" ]; then
  mkdir -p "$STATE_DIR"
  cat "$_cb_old_ledger" >> "$LEDGER" && rm -f "$_cb_old_ledger"
fi

# Precedence is per-variable: explicit env > work/<item>/context-budget.env >
# context-budget.env > built-in default (same capture/restore pattern as
# launch-next-session.sh). The item layer is applied later, once the session
# is known: apply_item_thresholds.
EXPLICIT_TOTAL="${CONTEXT_DUMB_ZONE_TOKENS:-}"
EXPLICIT_WARN="${CONTEXT_DUMB_ZONE_WARN_TOKENS:-}"
EXPLICIT_STALE="${CONTEXT_LOCK_STALE_SECS:-}"
if [ -f "$WORKSPACE_ROOT/context-budget.env" ]; then
  . "$WORKSPACE_ROOT/context-budget.env" >/dev/null 2>&1 || true
fi
[ -n "$EXPLICIT_TOTAL" ] && CONTEXT_DUMB_ZONE_TOKENS="$EXPLICIT_TOTAL"
[ -n "$EXPLICIT_WARN" ] && CONTEXT_DUMB_ZONE_WARN_TOKENS="$EXPLICIT_WARN"
[ -n "$EXPLICIT_STALE" ] && CONTEXT_LOCK_STALE_SECS="$EXPLICIT_STALE"
THRESHOLD="${CONTEXT_DUMB_ZONE_TOKENS:-200000}"
WARN="${CONTEXT_DUMB_ZONE_WARN_TOKENS:-$(( THRESHOLD * 80 / 100 ))}"
LOCK_STALE="${CONTEXT_LOCK_STALE_SECS:-10800}"

COMMAND="check"; RUNTIME="auto"; ARTIFACT=""; PROJECT=""; LABEL=""; INTERVAL=30; QUIET=0
PARENT_SESSION=""; AGENT_ID=""; TAKEOVER=0; CHECK=0
# --session-id: ask the budget question about a NAMED session. check, or
# record (an agent shell with no id var naming its own) — see the guard below.
PIN_SESSION_ID=""
case "${1:-}" in
  check|register|record|watch|release|close|supervised) COMMAND="$1"; shift ;;
  children|dispatch-contract|dispatch-open|dispatch-close|dispatch-list)
    echo "error: $1 moved to scripts/fleet.sh — run: scripts/fleet.sh $1 [options]" >&2; exit 3 ;;
  seq-sync|opts-sync|rollover-complete)
    echo "error: $1 was retired (Stage 4 phase 3) — the session record work/<item>/session-state.json replaced the counter, the options file and the sentinel; see register/release/close" >&2; exit 3 ;;
esac
while [ $# -gt 0 ]; do
  case "$1" in
    --runtime) RUNTIME="$2"; shift 2 ;;
    --transcript) ARTIFACT="$2"; shift 2 ;;
    --project) PROJECT="$2"; shift 2 ;;
    --parent-session) PARENT_SESSION="$2"; shift 2 ;;
    --session-id) PIN_SESSION_ID="$2"; shift 2 ;;
    --agent-id) AGENT_ID="$2"; shift 2 ;;
    --takeover) TAKEOVER=1; shift ;;
    --check) CHECK=1; shift ;;
    --label) LABEL="$2"; shift 2 ;;
    --interval) INTERVAL="$2"; shift 2 ;;
    --quiet) QUIET=1; shift ;;
    *) echo "unknown option: $1" >&2; exit 3 ;;
  esac
done

note() { [ "$QUIET" -eq 1 ] || echo "$@" >&2; }
die()  { echo "error: $*" >&2; exit 3; }
# Refusal: exit 4 with a reason code, detail as key=value on the same line.
refuse() { echo "context-budget: refused reason=$1${2:+ $2}" >&2; exit 4; }
# jq is a hard requirement (phase 0), checked before anything is read or written.
command -v jq >/dev/null 2>&1 || refuse jq_missing "jq is required"
[ "$CHECK" -eq 0 ] || [ "$COMMAND" = close ] \
  || die "--check is the dry run of close only (got: $COMMAND)"

# The pin may name a session other than this one, so register/release/close are
# refused: they would stamp this process's identity onto a foreign record, which
# is M13 with extra steps. record is allowed (node 10): it measures the named
# session's own artifact, so its ledger row is that session's -- the way out for
# an agent shell with no id var that knows its id (e.g. from a hook payload). And
# two identities in one invocation is ambiguous -- silently preferring either is
# how a read ends up measuring a session nobody asked about.
if [ -n "$PIN_SESSION_ID" ]; then
  [ "$COMMAND" = check ] || [ "$COMMAND" = record ] \
    || die "--session-id is a pin for check and record only (got: $COMMAND)"
  [ -z "$ARTIFACT" ] \
    || die "--session-id and --transcript both name a session; pass one"
fi

newest_of() { ls -t "$@" 2>/dev/null | head -1; }

# The discovery fallback (no runtime id var) must never guess. Reads candidate
# paths on stdin, newest first, and keeps those whose head names the cwd as a
# whole JSON string ("cwd":"/x/ws"; a bare substring lets /x/ws match /x/ws2).
# More than one written in the last 2 min means a sibling session is live and
# newest-mtime may bind it (the false-STOP bug): return 2, print nothing.
# Else print the newest; rc 1 when none match.
pick_unambiguous() {
  local f first="" live=0
  while IFS= read -r f; do
    head -c 8192 "$f" 2>/dev/null | grep -qF "\"$(pwd)\"" || continue
    [ -n "$first" ] || first="$f"
    [ -n "$(find "$f" -mmin -2 2>/dev/null)" ] && live=$((live+1))
  done
  [ "$live" -gt 1 ] && return 2
  [ -n "$first" ] || return 1
  echo "$first"
}

glob_artifact_for() {
  # $1 = runtime, $2 = session id. Id-keyed artifact resolution across every
  # project slug dir — survives EnterWorktree relocating a claude transcript
  # to the worktree's slug mid-session (M16). The id is unique, so this never
  # binds a sibling; the newest match wins when a stale copy remains at the
  # old path. rc 1 when the runtime's artifacts don't relocate or no match.
  local rt="$1" sid="$2" f
  [ -n "$sid" ] || return 1
  case "$rt" in
    claude) f=$(newest_of "$HOME"/.claude/projects/*/"$sid".jsonl) ;;
    *) return 1 ;;
  esac
  [ -n "$f" ] && [ -f "$f" ] && echo "$f"
}

claude_discover() {
  local slug proj t
  slug="$(pwd | tr '/.' '--')"
  proj="$HOME/.claude/projects/$slug"
  # Transcript basename = the exported session id; newest-mtime alone races
  # with a concurrent session in the same workspace. The id-keyed glob also
  # finds a transcript EnterWorktree relocated out of the cwd slug (M16).
  if [ -n "${CLAUDE_CODE_SESSION_ID:-}" ]; then
    t=$(glob_artifact_for claude "$CLAUDE_CODE_SESSION_ID") && { echo "$t"; return 0; }
  fi
  [ -d "$proj" ] || return 1
  newest_of "$proj"/*.jsonl
}

codex_discover() {
  local base f
  base="$HOME/.codex/sessions"
  [ -d "$base" ] || return 1
  # CODEX_THREAD_ID is exported to every shell Codex spawns and equals the UUID
  # suffix of this session's own rollout filename; newest-mtime alone races with
  # a concurrent session in the same workspace.
  if [ -n "${CODEX_THREAD_ID:-}" ]; then
    f="$(find "$base" -name "rollout-*-${CODEX_THREAD_ID}.jsonl" 2>/dev/null | head -1)"
    [ -n "$f" ] && [ -f "$f" ] && { echo "$f"; return 0; }
  fi
  # No cwd-matching rollout: fail rather than bind another project's session.
  find "$base" -name 'rollout-*.jsonl' -mtime -7 2>/dev/null | xargs ls -t 2>/dev/null \
    | pick_unambiguous
}

copilot_vscode_discover() {
  # Copilot terminal sessions export VSCODE_TARGET_SESSION_LOG. On some builds it
  # is the token .jsonl itself; on others (Copilot 0.58+/VS Code 1.130) it is a
  # debug-logs dir whose basename is the session id — and the chatSessions token
  # file is named after that same id. Either way we pin the live session
  # deterministically instead of racing on newest-mtime, which pins a stale
  # sibling session whose log happened to flush later (the silent-freeze bug),
  # or — at session start, before VS Code has flushed our own token file — a
  # *larger* sibling, producing a false STOP (fresh-session false-STOP bug).
  # Agent mode on the Copilot CLI runtime (probed s5) exports only
  # COPILOT_AGENT_SESSION_ID; its transcript is the CLI's session-state file.
  # Authoritative id: return it existing or not, as below.
  if [ -n "${COPILOT_AGENT_SESSION_ID:-}" ]; then
    echo "${COPILOT_STATE_DIR:-${COPILOT_HOME:-$HOME/.copilot}/session-state}/$COPILOT_AGENT_SESSION_ID/events.jsonl"
    return 0
  fi
  local t="${VSCODE_TARGET_SESSION_LOG:-}" sid=""
  if [ -n "$t" ]; then
    [ -f "$t" ] && { echo "$t"; return 0; }
    sid="$(basename "$t")"; sid="${sid%.jsonl}"
    # Authoritative id in hand: the token file is
    # <workspaceStorage>/<hash>/chatSessions/<sid>.jsonl, fully determined by $t
    # (exact root, no workspaceStorage listing — sandboxed terminals block
    # readdir on that parent). Return it whether or not it exists yet: a fresh
    # session must measure as ITSELF (0 tokens), never a sibling by newest-mtime
    # (fatal with concurrent sessions).
    case "$t" in
      */workspaceStorage/*/GitHub.copilot-chat/debug-logs/*)
        echo "${t%/GitHub.copilot-chat/debug-logs/*}/chatSessions/$sid.jsonl"
        return 0 ;;
    esac
  fi
  local root ws d
  for root in "Code" "Code - Insiders" "VSCodium"; do
    ws="$HOME/Library/Application Support/$root/User/workspaceStorage"
    [ -d "$ws" ] || continue
    for d in "$ws"/*/; do
      [ -f "$d/workspace.json" ] || continue
      if grep -qF "\"file://$(pwd)\"" "$d/workspace.json" 2>/dev/null; then
        # Authoritative sid (VSCODE_TARGET_SESSION_LOG in .jsonl form): its own
        # token file, existing or not. Only with NO sid may we fall back to
        # newest-mtime — a last resort unsafe across concurrent sessions, so it
        # never runs once an sid is known.
        [ -n "$sid" ] && { echo "$d""chatSessions/$sid.jsonl"; return 0; }
        # No authoritative id (VSCODE_TARGET_SESSION_LOG absent — e.g. an agent's
        # run_in_terminal shell, which does not export it). If >1 chatSessions
        # file was written in the last 2 min, sibling sessions are live and
        # newest-mtime would pin the wrong one (false STOP off another context):
        # rc 2, and resolve_session refuses.
        local n
        n=$(find "${d}chatSessions" -name '*.jsonl' -mmin -2 2>/dev/null | wc -l | tr -d ' ')
        [ "$n" -gt 1 ] && return 2
        newest_of "$d"chatSessions/*.jsonl "$d"chatSessions/*.json && return 0
      fi
    done
  done
  return 1
}

copilot_cli_discover() {
  # Best-effort/unverified against a live install: paths + env var are sourced
  # from the CLI changelog, not probed. COPILOT_AGENT_SESSION_ID (CLI >=1.0.29)
  # is exported to shell commands and names this session's session-state dir;
  # newest-mtime alone races a concurrent session.
  local root state d
  root="${COPILOT_HOME:-$HOME/.copilot}"
  state="${COPILOT_STATE_DIR:-$root/session-state}"
  if [ -n "${COPILOT_AGENT_SESSION_ID:-}" ]; then
    local t="$state/$COPILOT_AGENT_SESSION_ID/events.jsonl"
    [ -f "$t" ] && { echo "$t"; return 0; }
  fi
  # Current format: one session-state/<id>/events.jsonl per session, cwd in
  # its first line. Legacy (history-session-state/) keeps newest-mtime.
  local rc
  ls -t "$state"/*/events.jsonl 2>/dev/null | pick_unambiguous; rc=$?
  [ "$rc" -eq 1 ] || return "$rc"
  d="$root/history-session-state"
  [ -d "$d" ] \
    && find "$d" -type f \( -name '*.json' -o -name '*.jsonl' \) 2>/dev/null | xargs ls -t 2>/dev/null | head -1 \
    && return 0
  return 1
}

gemini_discover() {
  # Workspace telemetry log first (exact counts; wired in .gemini/settings.json),
  # else the global chat log (estimate-only).
  local t="$WORKSPACE_ROOT/.gemini/telemetry.log"
  [ -s "$t" ] && { echo "$t"; return 0; }
  local base="$HOME/.gemini/tmp"
  [ -d "$base" ] || return 1
  find "$base" -name 'logs.json' 2>/dev/null | xargs ls -t 2>/dev/null | head -1
}

estimate_from_size() {
  local bytes
  bytes=$(stat -f%z "$1" 2>/dev/null || stat -c%s "$1" 2>/dev/null) || return 1
  echo "$(( bytes / 4 )) estimate"
}

claude_measure() {
  local f="$1" jq_prog tokens
  # Sidechain (sub-agent) entries excluded — separate windows. tail-then-full
  # keeps multi-MB transcripts fast. Prints "<total> <cache_read>".
  jq_prog='[.[] | select(.message.usage.input_tokens != null) | select(.isSidechain != true)]
    | last | if . == null then empty else .message.usage
      | "\(.input_tokens + (.cache_read_input_tokens // 0)
          + (.cache_creation_input_tokens // 0)) \(.cache_read_input_tokens // 0)" end'
  tokens=$(tail -n 2000 "$f" | jq -s -r "$jq_prog" 2>/dev/null)
  [ -z "$tokens" ] && tokens=$(jq -s -r "$jq_prog" "$f" 2>/dev/null)
  [ -n "$tokens" ] && echo "${tokens% *} exact ${tokens#* }" || estimate_from_size "$f"
}

codex_measure() {
  local f="$1" usage tokens cached
  usage=$(grep -o '"last_token_usage":{[^}]*}' "$f" 2>/dev/null | tail -1)
  tokens=$(printf '%s' "$usage" | grep -o '"total_tokens":[0-9]*' | grep -o '[0-9]*$')
  cached=$(printf '%s' "$usage" | grep -o '"cached_input_tokens":[0-9]*' | grep -o '[0-9]*$')
  [ -n "$tokens" ] && echo "$tokens exact $cached" || estimate_from_size "$f"
}

copilot_vscode_measure() {
  local f="$1"
  # Authoritative token file not flushed yet (fresh session at register time):
  # report empty context, never fail or bind a sibling's transcript.
  [ -f "$f" ] || { echo "0 fresh"; return 0; }
  # chatSessions carry promptTokens; a session-state events.jsonl (the agent's
  # transcript since node 05) carries inputTokens, or in VS Code only the
  # usage_checkpoint's prompt_tokens — the CLI measure reads all three.
  copilot_cli_measure "$f"
}

copilot_cli_measure() {
  local f="$1" tokens
  # prompt_tokens (session.usage_checkpoint) equals the last call's inputTokens
  # in CLI transcripts; the last match in file order is the newest event.
  # Checkpoint and shutdown lines end in session-cumulative inputTokens under
  # *Metrics keys (after prompt_tokens), so each line is cut at the first one.
  tokens=$(sed 's/"[A-Za-z]*Metrics":.*//' "$f" 2>/dev/null \
    | grep -o '"\(promptTokens\|input_tokens\|inputTokens\|prompt_tokens\)":[0-9]*' \
    | tail -1 | grep -o '[0-9]*$')
  [ -n "$tokens" ] && echo "$tokens exact" || estimate_from_size "$f"
}

gemini_measure() {
  local f="$1" tokens
  case "$f" in *telemetry.log)
    # OTLP file export: last response's input tokens = live context. Two attribute
    # spellings: legacy api_response `input_token_count`, OTel semconv
    # `gen_ai.usage.input_tokens` (0.46 logs use gen_ai.* names).
    tokens=$(grep -o '"\(input_token_count\|gen_ai\.usage\.input_tokens\)": *[0-9]*' "$f" 2>/dev/null \
      | tail -1 | grep -o '[0-9]*$')
    [ -n "$tokens" ] && { echo "$tokens exact"; return 0; }
    # No completed response yet — the telemetry log's size says nothing about
    # context; estimate from the newest chat log instead.
    f=$(find "$HOME/.gemini/tmp" -name 'logs.json' 2>/dev/null | xargs ls -t 2>/dev/null | head -1)
    # Fresh session with no responses and no chat log: context is empty.
    [ -n "$f" ] || { echo "0 estimate"; return 0; } ;;
  esac
  estimate_from_size "$f"
}

antigravity_discover() {
  # The conversation id names its own brain/<id>/ dir; ANTIGRAVITY_APP_DATA_DIR
  # is the CLI/IDE/app root (antigravity-cli/, -ide/, antigravity/). The IDE
  # agent shell lacks that var, so try each root; the id is unique, so the
  # first hit is not a guess. No id var: fail rather than guess by mtime.
  local id="${ANTIGRAVITY_CONVERSATION_ID:-}" root t
  [ -n "$id" ] || return 1
  if [ -n "${ANTIGRAVITY_APP_DATA_DIR:-}" ]; then set -- "$ANTIGRAVITY_APP_DATA_DIR"
  else set -- "$HOME/.gemini/antigravity-cli" "$HOME/.gemini/antigravity-ide" "$HOME/.gemini/antigravity"; fi
  for root in "$@"; do
    t="$root/brain/$id/.system_generated/logs/transcript_full.jsonl"
    [ -f "$t" ] && { echo "$t"; return 0; }
  done
  return 1
}

antigravity_measure() {
  # Last PLANNER_RESPONSE: input_tokens (uncached) + cache_read_tokens = live
  # context. jq, not grep: tool output in `content` can quote those keys.
  local f="$1" jq_prog tokens
  jq_prog='[.[] | select(.type == "PLANNER_RESPONSE" and .input_tokens != null)] | last
    | if . == null then empty
      else "\(.input_tokens + (.cache_read_tokens // 0)) \(.cache_read_tokens // 0)" end'
  tokens=$(tail -n 2000 "$f" | jq -s -r "$jq_prog" 2>/dev/null)
  [ -z "$tokens" ] && tokens=$(jq -s -r "$jq_prog" "$f" 2>/dev/null)
  [ -n "$tokens" ] && echo "${tokens% *} exact ${tokens#* }" || estimate_from_size "$f"
}

opencode_discover() {
  local db="$HOME/.local/share/opencode/opencode.db"
  [ -f "$db" ] && echo "$db"
}

opencode_measure() {
  # $1 = opencode.db (sqlite, verified v1.18.14). Context size = last assistant
  # message's tokens.total (= input+output+reasoning+cache.read) for the
  # session in OPENCODE_SESSION_ID (exported by the chat.message plugin);
  # fallback: newest session for this cwd. No size-estimate fallback — the
  # shared db spans all sessions, its size says nothing about one context.
  local db="$1" sid="${OPENCODE_SESSION_ID:-}" tokens dir_sql sid_sql
  command -v sqlite3 >/dev/null 2>&1 || return 1
  dir_sql="${PWD//\'/\'\'}"  # SQL-escape embedded single quotes
  [ -n "$sid" ] || sid=$(sqlite3 "$db" \
    "select id from session where directory='$dir_sql' order by time_updated desc limit 1" 2>/dev/null)
  [ -n "$sid" ] || return 1
  sid_sql="${sid//\'/\'\'}"
  tokens=$(sqlite3 "$db" "select json_extract(data,'\$.tokens.total')||' '||
    ifnull(json_extract(data,'\$.tokens.cache.read'),'') from message
    where session_id='$sid_sql' and json_extract(data,'\$.tokens.total') is not null
    order by rowid desc limit 1" 2>/dev/null)
  if [ -z "$tokens" ]; then
    tokens=$(sqlite3 "$db" "select (tokens_input+tokens_output+tokens_reasoning+tokens_cache_read)
      ||' '||tokens_cache_read from session where id='$sid_sql'" 2>/dev/null)
  fi
  [ -n "$tokens" ] && echo "${tokens%% *} exact ${tokens#* }" || return 1
}

detect_runtime() {
  # A runtime's own session id var first: a runtime nested in another (Codex or
  # Antigravity launched from a Claude Code shell) inherits the outer runtime's
  # vars, e.g. CLAUDECODE, but only it sets its own id var.
  if [ -n "${ANTIGRAVITY_CONVERSATION_ID:-}" ]; then echo "antigravity"; return; fi
  if [ -n "${COPILOT_AGENT_SESSION_ID:-}" ]; then echo "copilot-cli"; return; fi
  if [ -n "${CODEX_THREAD_ID:-}" ]; then echo "codex"; return; fi
  if [ -n "${CLAUDECODE:-}" ] || [ -n "${CLAUDE_CODE_ENTRYPOINT:-}" ]; then echo "claude"; return; fi
  if [ -n "${CODEX_SANDBOX:-}" ] || [ -n "${CODEX_HOME:-}" ]; then echo "codex"; return; fi
  if [ -n "${OPENCODE_SESSION_ID:-}" ]; then echo "opencode"; return; fi
  # VSCODE_TARGET_SESSION_LOG is Copilot-chat-terminal specific and
  # authoritative; trust it over the newest-file heuristic, which at session
  # start (our token file not flushed) would misdetect a stale sibling runtime.
  if [ -n "${VSCODE_TARGET_SESSION_LOG:-}" ]; then echo "copilot-vscode"; return; fi
  local best_rt="" best_file="" f
  for rt in claude codex copilot-vscode copilot-cli gemini; do
    f=$(discover_for "$rt") || continue
    [ -n "$f" ] || continue
    if [ -z "$best_file" ] || [ "$f" -nt "$best_file" ]; then best_rt="$rt"; best_file="$f"; fi
  done
  [ -n "$best_rt" ] && echo "$best_rt"
}

discover_for() {
  case "$1" in
    claude) claude_discover ;; codex) codex_discover ;;
    copilot-vscode) copilot_vscode_discover ;; copilot-cli) copilot_cli_discover ;;
    gemini) gemini_discover ;; opencode) opencode_discover ;;
    antigravity) antigravity_discover ;; *) return 1 ;;
  esac
}

measure_for() {
  case "$1" in
    claude) claude_measure "$2" ;; codex) codex_measure "$2" ;;
    copilot-vscode) copilot_vscode_measure "$2" ;; copilot-cli) copilot_cli_measure "$2" ;;
    gemini) gemini_measure "$2" ;; opencode) opencode_measure "$2" ;;
    antigravity) antigravity_measure "$2" ;; *) return 1 ;;
  esac
}

session_id_for() {
  # $1 = runtime, $2 = artifact path or empty. Env-var identity first (exact,
  # exported by the runtime itself), else derived from the artifact path so the
  # same session resolves to the same id either way. rc 1 when underivable.
  local rt="$1" af="${2:-}" b
  case "$rt" in
    claude)  [ -n "${CLAUDE_CODE_SESSION_ID:-}" ] && { echo "$CLAUDE_CODE_SESSION_ID"; return 0; } ;;
    codex)   [ -n "${CODEX_THREAD_ID:-}" ] && { echo "$CODEX_THREAD_ID"; return 0; } ;;
    copilot-cli) [ -n "${COPILOT_AGENT_SESSION_ID:-}" ] && { echo "$COPILOT_AGENT_SESSION_ID"; return 0; } ;;
    copilot-vscode)
      [ -n "${COPILOT_AGENT_SESSION_ID:-}" ] && { echo "$COPILOT_AGENT_SESSION_ID"; return 0; }
      if [ -n "${VSCODE_TARGET_SESSION_LOG:-}" ]; then
        session_id_for_artifact_only copilot-vscode "$VSCODE_TARGET_SESSION_LOG"; return 0
      fi ;;
    gemini)  echo "workspace"; return 0 ;;  # no per-session identity exists (see docs)
    opencode) [ -n "${OPENCODE_SESSION_ID:-}" ] && { echo "$OPENCODE_SESSION_ID"; return 0; } ;;
    antigravity) [ -n "${ANTIGRAVITY_CONVERSATION_ID:-}" ] && { echo "$ANTIGRAVITY_CONVERSATION_ID"; return 0; } ;;
  esac
  [ -n "$af" ] || return 1
  session_id_for_artifact_only "$rt" "$af"
}

session_id_for_artifact_only() {
  # $1 = runtime, $2 = artifact path. Artifact-derived identity only (used
  # directly for parent-side child registration, where env identity is the
  # parent's, not the child's).
  local rt="$1" af="$2" b
  b="$(basename "$af")"
  case "$rt" in
    claude)         echo "${b%.jsonl}" ;;
    codex)          b="${b%.jsonl}"; echo "${b#rollout-????-??-??T??-??-??-}" ;;
    copilot-cli)    basename "$(dirname "$af")" ;;
    copilot-vscode)
      case "$af" in  # Copilot CLI runtime: the id is the session-state dir
        */session-state/*/events.jsonl) basename "$(dirname "$af")" ;;
        *) b="${b%.jsonl}"; echo "${b%.json}" ;;
      esac ;;
    antigravity)    basename "$(dirname "$(dirname "$(dirname "$af")")")" ;;  # brain/<id>/.system_generated/logs/
    *) return 1 ;;
  esac
}

resolve_session() {
  # The --session-id pin (P4a plumbing, session-chain-observability spec.md 4.1).
  # A supervisor needs its child's budget level, and it cannot get it by running
  # check in its own environment: that resolves to the caller, or -- when no env
  # identity matches -- to the newest artifact by mtime, which is the false-STOP
  # bug. The pin answers about the session NAMED, or refuses; it never guesses.
  # Writes no record: it returns before the re-pin below; register/release/
  # close were refused at the guard after die(), and record only touches it.
  if [ -n "$PIN_SESSION_ID" ]; then
    local rec cand
    if [ "$RUNTIME" = "auto" ]; then
      # NOT detect_runtime: that reads the ASKER's environment, and a claude
      # supervisor can be running a codex child. The record knows its own.
      rec=$(parent_record_path "$PIN_SESSION_ID") \
        || die "no registered session $PIN_SESSION_ID in $STATE_DIR/sessions"
      RUNTIME=$(jq -r '.runtime // empty' "$rec" 2>/dev/null)
      [ -n "$RUNTIME" ] || die "session record ${rec##*/} names no runtime"
    else
      rec="$STATE_DIR/sessions/$RUNTIME-$PIN_SESSION_ID.json"
      [ -f "$rec" ] || die "no registered session $RUNTIME-$PIN_SESSION_ID in $STATE_DIR/sessions"
    fi
    SESSION_ID="$PIN_SESSION_ID"
    ARTIFACT=$(jq -r '.artifact // empty' "$rec" 2>/dev/null)
    # M16: the recorded path stales when a transcript is relocated mid-session.
    # Adopt the freshest id-keyed match as the read below does -- but do not
    # write the record back, which is the one thing the pinned path must not do.
    if cand=$(glob_artifact_for "$RUNTIME" "$SESSION_ID") \
       && { [ ! -f "$ARTIFACT" ] || [ "$cand" -nt "$ARTIFACT" ]; }; then
      ARTIFACT="$cand"
    fi
    [ -n "$ARTIFACT" ] && [ -f "$ARTIFACT" ] \
      || die "session $RUNTIME-$PIN_SESSION_ID has no readable artifact"
    return 0
  fi
  if [ "$RUNTIME" = "auto" ]; then
    RUNTIME=$(detect_runtime)
    [ -n "$RUNTIME" ] || die "could not detect runtime; pass --runtime"
  fi
  # Child registration is parent-side: the registering process is the parent,
  # so the child's identity must come from its artifact, never the env.
  if [ -n "$PARENT_SESSION" ]; then
    [ -n "$ARTIFACT" ] && [ -f "$ARTIFACT" ] \
      || die "--parent-session requires --transcript <child artifact>"
    SESSION_ID="$(session_id_for_artifact_only "$RUNTIME" "$ARTIFACT")" \
      || die "cannot derive child session id from $ARTIFACT"
    return 0
  fi
  SESSION_ID="$(session_id_for "$RUNTIME" "")" || SESSION_ID=""
  # Resolve-self: only this session's own file is ever trusted — the scalar
  # per-runtime registry let session A measure session B's artifact (M13).
  # register must always re-discover; the registry is what it's there to (re)write.
  if [ -z "$ARTIFACT" ] && [ "$COMMAND" != "register" ] && [ -n "$SESSION_ID" ]; then
    local reg="$STATE_DIR/sessions/$RUNTIME-$SESSION_ID.json" cand
    if [ -f "$reg" ]; then
      ARTIFACT=$(jq -r '.artifact // empty' "$reg" 2>/dev/null)
      # M16: EnterWorktree relocates a claude transcript mid-session, staling
      # the pinned path (a stale copy may remain behind). The session id is
      # stable across the move: adopt the freshest id-keyed match and re-pin
      # the record so other sessions' liveness checks read a live path again.
      if cand=$(glob_artifact_for "$RUNTIME" "$SESSION_ID") \
         && [ "$cand" != "$ARTIFACT" ] \
         && { [ ! -f "$ARTIFACT" ] || [ "$cand" -nt "$ARTIFACT" ]; }; then
        ARTIFACT="$cand"
        if jq --arg af "$ARTIFACT" '.artifact = $af' "$reg" > "$reg.tmp" \
           && mv "$reg.tmp" "$reg"; then
          note "artifact moved — re-pinned $RUNTIME-$SESSION_ID to $ARTIFACT"
        else
          rm -f "$reg.tmp"
        fi
      fi
      [ -f "$ARTIFACT" ] || ARTIFACT=""
    fi
  fi
  if [ -z "$ARTIFACT" ]; then
    local drc=0 f
    # No id var: >1 registered session of this runtime live in this cwd is the
    # same ambiguity, whatever discovery would pick (claude's takes the newest).
    if [ -z "$SESSION_ID" ]; then
      for f in "$STATE_DIR/sessions/$RUNTIME"-*.json; do
        [ -f "$f" ] && jq -r 'select(.parent_session_id == null) | .artifact // empty' "$f" 2>/dev/null
      done | pick_unambiguous >/dev/null
      [ $? -eq 2 ] && drc=2
    fi
    [ "$drc" -eq 2 ] || ARTIFACT=$(discover_for "$RUNTIME") || drc=$?
    # Discovery found several live transcripts for this cwd and no id var to
    # choose: refuse rather than measure, or pin, a sibling's context.
    [ "$drc" -eq 2 ] && refuse ambiguous_artifact "runtime=$RUNTIME — several sessions are live in $(pwd) and this one's id var is unset; pass --session-id <own id> or --transcript <own transcript>"
    [ -n "$ARTIFACT" ] || die "no session artifact found for runtime=$RUNTIME"
    # copilot-vscode may return an authoritative-but-not-yet-flushed path at
    # session start; accept it (measures as fresh) rather than dying or, worse,
    # rediscovering into a sibling. Every other runtime requires it to exist.
    [ -f "$ARTIFACT" ] || [ "$RUNTIME" = copilot-vscode ] \
      || die "no session artifact found for runtime=$RUNTIME"
  fi
  # One registry name per Copilot session (decisions.md, node 03): on the
  # Copilot CLI runtime, VS Code agent mode included, the CLI hook config
  # auto-registers copilot-cli-<sid>; a copilot-vscode twin of the same
  # session-state transcript would own the work item and refuse it owner_live.
  # Keyed on the path, not COPILOT_AGENT_SESSION_ID: env vars leak into nested
  # launches, and discovery already turns that var into this path.
  if [ "$RUNTIME" = copilot-vscode ]; then
    case "$ARTIFACT" in */session-state/*/events.jsonl) RUNTIME=copilot-cli ;; esac
  fi
  [ -n "$SESSION_ID" ] || SESSION_ID="$(session_id_for "$RUNTIME" "$ARTIFACT")" || SESSION_ID="unknown"
}

emit_check() {
  local tokens method cached status pct share=null cache=-
  # Third field: cache-read tokens, only where the runtime records them (L50).
  read -r tokens method cached < <(measure_for "$RUNTIME" "$ARTIFACT") || die "measurement failed"
  [ -n "$tokens" ] || die "measurement failed for $ARTIFACT"
  if [ "$tokens" -ge "$THRESHOLD" ]; then status="STOP"
  elif [ "$tokens" -ge "$WARN" ]; then status="WARN"
  else status="OK"; fi
  pct=$(( tokens * 100 / THRESHOLD ))
  if [ -n "$cached" ] && [ "$tokens" -gt 0 ]; then
    share=$(jq -n --argjson c "$cached" --argjson t "$tokens" '($c * 100 / $t | round) / 100')
    cache="$(( cached * 100 / tokens ))%"
  fi
  echo "runtime=$RUNTIME method=$method tokens=$tokens threshold=$THRESHOLD warn=$WARN pct=$pct status=$status cache=$cache artifact=$ARTIFACT"
  LAST_TOKENS="$tokens"; LAST_METHOD="$method"; LAST_STATUS="$status"; LAST_SHARE="$share"
  case "$status" in OK) return 0 ;; WARN) return 1 ;; STOP) return 2 ;; esac
}

# P1' (session-chain-observability, B1) — a supervised session that is past its
# budget with nothing staged cannot see, from the inside, that its chain is
# about to strand: the handshake it believes it completed left no successor.
# record/register are the two commands the workspace discipline already makes an
# agent run at every boundary, so the fact is delivered there rather than in a
# skill file that three incidents show is not opened at the moment of need.
#
# Three legs, all necessary. The budget leg is load-bearing: without it the
# predicate is "supervisor live AND nothing staged", which is true of every
# healthy session for its whole life, because session-loop.sh consumes the
# record's `staged` block BEFORE the run. Neither of the other two is
# agent-authored -- `staged` is written only by --emit, the budget is measured
# from the transcript -- so there is nothing here to talk your way past.
#
# stderr only (like note(), and suppressed by --quiet), and exit codes are
# untouched: 0/1/2 keep meaning OK/WARN/STOP. That is deliberate, and it is the
# difference from the rejected P5 -- this never tells a compliant rollover it
# did something wrong.
#
# NOT in emit_check(): cmd_watch calls that for OTHER sessions,
# where the record's `staged` says nothing about the caller.
successor_advisory() {
  case "$LAST_STATUS" in WARN|STOP) ;; *) return 0 ;; esac
  local proj="$PROJECT" rec="$STATE_DIR/sessions/$RUNTIME-$SESSION_ID.json"
  # `record --label "<checkpoint>"` is prescribed without --project, so fall
  # back to this session's OWN record -- cmd_release's idiom, never a
  # newest-mtime guess at whose project this is.
  [ -n "$proj" ] || proj=$(jq -r '.project // empty' "$rec" 2>/dev/null)
  [ -n "$proj" ] || return 0
  # A sub-agent is not the chain: it has no successor to stage, and telling it
  # to stage the parent's would be the wrong signal.
  [ -n "$(jq -r '.parent_session_id // empty' "$rec" 2>/dev/null)" ] && return 0
  # Strictly 0. An ambiguous 2 stays silent: a spurious advisory is cheap, but a
  # wrong one trains the reader to ignore the signal. Subshell so a die() inside
  # the query cannot take the caller down with it.
  ( PROJECT="$proj" cmd_supervised ) >/dev/null 2>&1 || return 0
  jq -e '.staged != null' "$(record_path "$proj")" >/dev/null 2>&1 && return 0
  # Two-sided by necessity: the predicate is also true throughout H3, a session
  # that has decided to END the chain -- which is a correct ending, not a fault.
  note "successor: NOT STAGED — this chain continues only if you stage one."
  note "  to continue: scripts/launch-next-session.sh $proj --emit --loop-mode <interactive|handsoff> --loop-reason \"<why>\""
  note "  to end it:   quit. A deliberate quit with nothing staged ends the chain (that is a correct ending)."
}

lock_holder_age() {
  # Age in seconds of the lock holder's artifact (its liveness signal), via the
  # holder's own session file; rc 1 when unknowable (treated as stale — a
  # holder with no artifact anywhere cannot be confirmed live). The recorded
  # path can be stale mid-session (EnterWorktree relocation, M16): trust the
  # freshest of the recorded path and the id-keyed glob.
  local rt="$1" sid="$2" af mt cand
  af=$(jq -r '.artifact // empty' "$STATE_DIR/sessions/$rt-$sid.json" 2>/dev/null)
  if cand=$(glob_artifact_for "$rt" "$sid") \
     && { [ ! -f "$af" ] || [ "$cand" -nt "$af" ]; }; then
    af="$cand"
  fi
  [ -n "$af" ] && [ -f "$af" ] || return 1
  mt=$(stat -f%m "$af" 2>/dev/null || stat -c%Y "$af" 2>/dev/null) || return 1
  echo $(( $(date +%s) - mt ))
}

parent_record_path() {
  # $1 = parent session id -> its registry record path (any runtime; mixed
  # fleets register children under a parent from another runtime).
  local f
  for f in "$STATE_DIR/sessions/"*.json; do
    [ -f "$f" ] || continue
    [ "$(jq -r '.session_id // empty' "$f" 2>/dev/null)" = "$1" ] && { echo "$f"; return 0; }
  done
  return 1
}

# Per-item WARN/STOP: work/<item>/context-budget.env of the item the graded
# session is bound to (--project, else its own record, else its parent's
# record). Never a guess from mtimes or the cwd; no item or no file = return.
# An item file that sets STOP also owns WARN (80% of the effective STOP when it
# sets none); one that sets only WARN keeps the workspace STOP. Explicit env
# still wins per variable. Does not assign PROJECT.
apply_item_thresholds() {
  local proj="$PROJECT" rec="$STATE_DIR/sessions/$RUNTIME-$SESSION_ID.json" psid prec f iT iW
  [ -n "$proj" ] || proj=$(jq -r '.project // empty' "$rec" 2>/dev/null)
  if [ -z "$proj" ]; then
    psid=$(jq -r '.parent_session_id // empty' "$rec" 2>/dev/null)
    [ -n "$psid" ] && prec=$(parent_record_path "$psid") \
      && proj=$(jq -r '.project // empty' "$prec" 2>/dev/null)
  fi
  f="$WORKSPACE_ROOT/work/$proj/context-budget.env"
  [ -n "$proj" ] && [ -f "$f" ] || return 0
  # Subshell: the item file's other knobs (ROLLOVER_*, CONTEXT_LOCK_STALE_SECS,
  # which is global-only) must not leak into this process.
  read -r iT iW <<EOF
$(unset CONTEXT_DUMB_ZONE_TOKENS CONTEXT_DUMB_ZONE_WARN_TOKENS
  . "$f" >/dev/null 2>&1
  printf '%s %s' "${CONTEXT_DUMB_ZONE_TOKENS:--}" "${CONTEXT_DUMB_ZONE_WARN_TOKENS:--}")
EOF
  [ "$iT" = - ] && iT=""; [ "$iW" = - ] && iW=""
  if [ -n "$iT" ]; then
    [ -n "$EXPLICIT_TOTAL" ] || THRESHOLD="$iT"
    [ -n "$EXPLICIT_WARN" ]  || WARN="${iW:-$(( THRESHOLD * 80 / 100 ))}"
  elif [ -n "$iW" ]; then
    [ -n "$EXPLICIT_WARN" ]  || WARN="$iW"
  fi
}
# D8/R2.10 — give the project lock a process identity. The refusal in
# launch-next-session.sh ("held by LIVE session …, roll over from the holding
# session instead") is correct but unactionable when the holder is a detached
# child the operator never started: liveness here is artifact-mtime based, so
# nothing in the machinery held a handle on the holder at all.
#
# $PPID is useless — register runs from a SessionStart hook whose parent is a
# throwaway shell — so walk the ancestry for the runtime binary. Measured shape
# (session 23, live chain): hook shell -> `claude …` -> `bash scripts/session-loop.sh`.
# The runtime's PARENT is therefore the supervisor when there is one, because
# session-loop.sh runs its child in the foreground; that gives the refusal the
# "is anything supervising it" half for free.
#
# This adds a NAME, not a second liveness authority: artifact mtime stays the
# predicate for who holds the lock (TE6 R1). Never fails the caller — an
# unresolvable pid degrades to today's message.
RUNTIME_PID=""; RUNTIME_PID_START=""; SUPERVISOR_PID=""
resolve_runtime_pid() {
  RUNTIME_PID=""; RUNTIME_PID_START=""; SUPERVISOR_PID=""
  # copilot-vscode has no runtime process to find: the "session" is VS Code
  # itself, which an operator must not be told to kill.
  [ "$RUNTIME" = "copilot-vscode" ] && return 0
  local p="$$" hops=0 ppid cmd argv0
  while [ "${p:-0}" -gt 1 ] && [ "$hops" -lt 12 ]; do
    hops=$((hops + 1))
    ppid=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')
    [ -n "$ppid" ] || return 0
    cmd=$(ps -o command= -p "$p" 2>/dev/null)
    argv0=${cmd%% *}; argv0=${argv0##*/}
    if [ "$argv0" = "$RUNTIME" ]; then
      # codex 0.169+ runs hooks under a `codex app-server` child of the TUI;
      # SIGTERMing that child leaves the TUI (the process the supervisor
      # waits on) open (V9d). Step up to the same-named parent only for an
      # app-server: a genuinely nested session (`claude -p` run inside a
      # claude session) must keep naming itself, not its parent.
      case "$cmd" in
        *" app-server"*)
          local pcmd; pcmd=$(ps -o command= -p "$ppid" 2>/dev/null)
          argv0=${pcmd%% *}; argv0=${argv0##*/}
          if [ "$argv0" = "$RUNTIME" ]; then
            p="$ppid"
            ppid=$(ps -o ppid= -p "$p" 2>/dev/null | tr -d ' ')
          fi ;;
      esac
      RUNTIME_PID="$p"
      # pid_start is not decoration: pids are recycled and a lock record
      # outlives its process by construction, so a bare pid would eventually
      # name an unrelated process with confidence.
      RUNTIME_PID_START=$(ps -o lstart= -p "$p" 2>/dev/null | sed 's/^ *//;s/ *$//')
      cmd=$(ps -o command= -p "$ppid" 2>/dev/null)
      case "$cmd" in *session-loop.sh*) SUPERVISOR_PID="$ppid" ;; esac
      return 0
    fi
    p="$ppid"
  done
  return 0
}

# ---- the work item's session record (work/<item>/session-state.json) --------
record_path() { printf '%s' "$WORKSPACE_ROOT/work/$1/session-state.json"; }

# Ledger grammar, copied from launch-next-session.sh (which mirrors
# check-ledger.py): the top "# Session Handoff" heading's session number.
ledger_file() {  # $1 = project
  local hf
  for hf in "$WORKSPACE_ROOT/work/$1/handoff.md" "$WORKSPACE_ROOT/work/$1/session_handoff.md"; do
    [ -f "$hf" ] && { printf '%s' "$hf"; return 0; }
  done
  return 1
}
top_ledger_session() {
  grep -m1 -E '^#[[:space:]]*Session Handoff' "$1" 2>/dev/null \
    | sed -E 's/[0-9]{4}-[0-9]{2}-[0-9]{2}//g' \
    | grep -oiE 'session[[:space:]]+#?[0-9]+|^#[[:space:]]*session handoff[[:space:]]*(—|-)[[:space:]]*s?[0-9]+' \
    | head -1 | grep -oE '[0-9]+' | head -1 || true
}

launcher_hash() {  # $1 = project; digest of next-session.md, empty when absent
  local f="$WORKSPACE_ROOT/work/$1/next-session.md"
  [ -f "$f" ] || return 0
  if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$f" | cut -d' ' -f1
  elif command -v sha256sum >/dev/null 2>&1; then sha256sum "$f" | cut -d' ' -f1
  else cksum "$f" | cut -d' ' -f1; fi
}

session_block_json() {  # $1 = seq -> this session's `session` block
  jq -cn --argjson seq "$1" --arg rt "$RUNTIME" --arg sid "$SESSION_ID" --arg af "$ARTIFACT" \
    --arg ts "$(date -u +%FT%TZ)" --arg lh "$(launcher_hash "$PROJECT")" \
    --arg user "${USER:-$(id -un)}@$(uname -n | cut -d. -f1)" --arg pid "$RUNTIME_PID" --arg pstart "$RUNTIME_PID_START" \
    '{seq:$seq, runtime:$rt, session_id:$sid}
     + (if $pid == "" then {} else {pid:($pid|tonumber), pid_start:$pstart} end)
     + {artifact:$af, registered_at:$ts, launcher_hash:$lh, user:$user, ended:null}'
}

# S7 refusal line. $1 = the action refused; reads the caller's $cur record.
supervised_refusal() {
  note "register: reason=supervised supervisor=$(printf '%s' "$cur" | jq -r '.chain.supervisor.pid // "?"') — work/$PROJECT is run by a live session loop; not bound ($1 refused). A helper: scripts/inbox.sh brief $PROJECT. To take over: stop the supervisor first (Ctrl-C the loop), then register --takeover"
}

# Liveness of a recorded owner: the pid is running AND started when the record
# says (pids recycle). A record without a pid (registered from outside the
# process tree: copilot-vscode, gemini, or a hook whose walk found nothing)
# falls back to the owner's transcript age, as the old lock did.
owner_live() {  # $1 = session block json; 0 live / 1 dead or unknowable
  local pid pstart cur rt sid age
  pid=$(printf '%s' "$1" | jq -r '.pid // empty')
  pstart=$(printf '%s' "$1" | jq -r '.pid_start // empty')
  if [ -n "$pid" ]; then
    kill -0 "$pid" 2>/dev/null || return 1
    cur=$(ps -o lstart= -p "$pid" 2>/dev/null | sed 's/^ *//;s/ *$//')
    [ -n "$cur" ] && [ "$cur" = "$pstart" ]
    return
  fi
  rt=$(printf '%s' "$1" | jq -r '.runtime // empty')
  sid=$(printf '%s' "$1" | jq -r '.session_id // empty')
  age=$(lock_holder_age "$rt" "$sid") || return 1
  [ "$age" -lt "$LOCK_STALE" ]
}

# How the successor finds its number (stage3-design-v2 "How the successor finds
# its number"): explicit --project; else WORKSPACE_SESSION_PROJECT + WORKSPACE_SESSION_SEQ
# (attached launch, supervisor); else a record whose launch.pending names this
# very process (in-place restart); else nothing — registered project-less,
# measures only. Never a guess from file mtimes.
BOUND=""
bind_work_item() {
  local via="" want_seq="" rec p
  if [ -n "$PROJECT" ]; then
    [ -d "$WORKSPACE_ROOT/work/$PROJECT" ] || die "no such work directory: work/$PROJECT"
    via="project"
  elif [ -n "${WORKSPACE_SESSION_PROJECT:-}" ]; then
    if [ -z "${WORKSPACE_SESSION_SEQ:-}" ]; then
      note "register: WORKSPACE_SESSION_PROJECT=$WORKSPACE_SESSION_PROJECT without WORKSPACE_SESSION_SEQ — not bound"
    elif [ ! -d "$WORKSPACE_ROOT/work/$WORKSPACE_SESSION_PROJECT" ]; then
      note "register: WORKSPACE_SESSION_PROJECT=$WORKSPACE_SESSION_PROJECT names no work directory — not bound"
    elif [ ! -f "$(record_path "$WORKSPACE_SESSION_PROJECT")" ]; then
      note "register: work/$WORKSPACE_SESSION_PROJECT has no record to bind WORKSPACE_SESSION_SEQ=$WORKSPACE_SESSION_SEQ to — not bound"
    else
      PROJECT="$WORKSPACE_SESSION_PROJECT"; via="env"; want_seq="$WORKSPACE_SESSION_SEQ"
    fi
  fi
  if [ -z "$via" ] && [ -n "$RUNTIME_PID" ]; then
    for rec in "$WORKSPACE_ROOT"/work/*/session-state.json; do
      [ -f "$rec" ] || continue
      jq -e --argjson pid "$RUNTIME_PID" --arg ps "$RUNTIME_PID_START" \
        '.session == null and .launch.pending.pid == $pid and .launch.pending.pid_start == $ps' \
        "$rec" >/dev/null 2>&1 || continue
      p="${rec%/session-state.json}"; PROJECT="${p##*/}"; via="pending"; break
    done
  fi
  [ -n "$via" ] || return 0
  bind_record "$via" "$want_seq"
  PROJECT="$BOUND"
}

# Fill the `session` block of work/$PROJECT's record, or leave it alone.
# Register never blocks: every outcome is a note, and the exit code stays the
# measurement's. Sets BOUND=$PROJECT when this session now owns the item.
bind_record() {  # $1 = via (project|env|pending), $2 = seq the env demands or empty
  local rec cur seq owner osid ort action loser="" seen_sid=null seen_seq=null hf top block rc=0 prompt=""
  rec="$(record_path "$PROJECT")"
  if [ -f "$rec" ]; then
    cur=$(cat "$rec" 2>/dev/null) || cur=""
    printf '%s' "$cur" | jq -e 'type=="object" and .schema == 1' >/dev/null 2>&1 \
      || { note "register: work/$PROJECT/session-state.json is unreadable or not schema 1 — not bound"; return 0; }
    seq=$(printf '%s' "$cur" | jq -r '.seq // empty')
    # The /clear seed (TADR-0009 as amended): the launcher's --clear left the
    # bootstrap prompt in launch.pending. Binding nulls the block, so the
    # prompt is taken here and printed once, below, for the pending binding
    # only — Claude Code adds SessionStart hook stdout to the session context.
    [ "$1" = pending ] && prompt=$(printf '%s' "$cur" | jq -r '.launch.pending.prompt // empty')
  else
    seq=""
  fi
  if [ -z "$seq" ]; then
    # Registration may open seq once, on an item that has no record yet, and
    # only when the item was named explicitly: ledger top block + 1, else 1.
    [ "$1" = project ] || { note "register: work/$PROJECT has no numbered record — not bound"; return 0; }
    seq=1
    if hf=$(ledger_file "$PROJECT"); then
      top=$(top_ledger_session "$hf"); [ -n "$top" ] && seq=$((top + 1))
    fi
    action="opened"
  else
    seen_seq="$seq"
    if [ -n "$2" ] && [ "$2" != "$seq" ]; then
      note "register: WORKSPACE_SESSION_SEQ=$2 but work/$PROJECT record seq=$seq — not bound"; return 0
    fi
    owner=$(printf '%s' "$cur" | jq -c '.session // null')
    if [ "$owner" = null ]; then
      action="filled"
    else
      osid=$(printf '%s' "$owner" | jq -r '.session_id // empty')
      ort=$(printf '%s' "$owner" | jq -r '.runtime // empty')
      seen_sid=$(printf '%s' "$osid" | jq -R .)
      loser="$ort-$osid"
      if [ "$loser" = "$RUNTIME-$SESSION_ID" ]; then
        action="refreshed"
      elif [ "$TAKEOVER" -eq 1 ]; then
        action="takeover"
      elif [ -n "$RUNTIME_PID" ] \
           && [ "$(printf '%s' "$owner" | jq -r '.pid // empty')" = "$RUNTIME_PID" ] \
           && [ "$(printf '%s' "$owner" | jq -r '.pid_start // empty')" = "$RUNTIME_PID_START" ]; then
        action="adopted"     # same process, new session id: an in-place restart
      elif owner_live "$owner"; then
        if ( QUIET=1 cmd_supervised ) >/dev/null 2>&1; then
          supervised_refusal "bind"   # S7: --takeover would be refused too
        else
          note "register: reason=owner_live owner=$loser — work/$PROJECT is measured, not owned by $RUNTIME-$SESSION_ID (--takeover to override). A helper: scripts/inbox.sh brief $PROJECT"
        fi
        return 0
      elif [ "$(printf '%s' "$owner" | jq -r '.ended.door // empty')" = stop ]; then
        action="minted"      # owner closed through the stop door: its session is
        seq=$((seq + 1))     # complete, so the next number is minted, never reused
      else
        action="adopted"     # owner dead: the number is kept, the slot is taken
      fi
    fi
  fi
  # S7 — while the item's supervisor is live (cmd_supervised's exit 0, nothing
  # weaker), only the supervisor's own child — the WORKSPACE_SESSION_PROJECT/
  # WORKSPACE_SESSION_SEQ pair it exports, matching this record — may change the owner.
  # The owner refreshing itself is not a change. No override flag, by design.
  if [ "$action" != refreshed ] && ( QUIET=1 cmd_supervised ) >/dev/null 2>&1 \
     && ! { [ "${WORKSPACE_SESSION_PROJECT:-}" = "$PROJECT" ] && [ "${WORKSPACE_SESSION_SEQ:-}" = "$seen_seq" ]; }; then
    supervised_refusal "$action"
    return 0
  fi
  block=$(session_block_json "$seq")
  # Compare-and-set on what was just read: a record that moved in between is a
  # silent no-op (rc 1), never a blind overwrite. Binding also empties
  # launch.pending — the one cross-block write registration is allowed.
  session_record_update "$rec" \
    '(.seq // null) == $seen_seq and ((.session.session_id) // null) == $seen_sid' \
    '.seq = $seq | .session = $s | (if (.launch | type) == "object" then .launch.pending = null else . end)' \
    --argjson seen_seq "$seen_seq" --argjson seen_sid "$seen_sid" \
    --argjson seq "$seq" --argjson s "$block" || rc=$?
  case "$rc" in
    0) BOUND="$PROJECT"
       case "$action" in
         takeover|adopted|minted) note "register: reason=$action loser=$loser seq=$seq" ;;
       esac
       note "register: bound work/$PROJECT seq=$seq via=$1 ($action)"
       [ -n "$prompt" ] && [ "$QUIET" -eq 0 ] && printf '%s\n' "$prompt"
       # Backup signal only (concurrent-sessions S4): the launcher's inbox
       # step is the mechanism, since the auto-register hook discards stdout.
       local n=0 f
       for f in "$WORKSPACE_ROOT/work/$PROJECT/inbox/"*.md; do [ -f "$f" ] && n=$((n + 1)); done
       [ "$n" -gt 0 ] && echo "inbox: pending=$n" ;;
    1) note "register: work/$PROJECT/session-state.json changed underneath — not bound" ;;
    *) note "register: could not write work/$PROJECT/session-state.json — not bound" ;;
  esac
  return 0
}

# Phantom records (node 8c): the Claude Code VS Code extension pre-spawns idle
# sessions whose SessionStart registers a transcript that is never written.
# A record whose artifact is still missing an hour after it was last written
# names no session to measure: drop it so it never shadows a real one. Artifact
# existence only — never the pid (the idle process is alive; sandboxed codex
# and agy records carry none). The id-keyed glob keeps a relocated one (M16).
prune_phantoms() {
  local f rt sid af
  find "$STATE_DIR/sessions" -name '*.json' -mmin +60 2>/dev/null | while IFS= read -r f; do
    rt=$(jq -r '.runtime // empty' "$f" 2>/dev/null)
    sid=$(jq -r '.session_id // empty' "$f" 2>/dev/null)
    [ "$rt-$sid" = "$RUNTIME-$SESSION_ID" ] && continue
    af=$(jq -r '.artifact // empty' "$f" 2>/dev/null)
    [ -n "$af" ] && [ -e "$af" ] && continue
    glob_artifact_for "$rt" "$sid" >/dev/null && continue
    rm -f "$f"
  done
}

cmd_register() {
  resolve_session
  # D8/R2.10 — resolved once, here, and used by the session block, the
  # registry record and the pending-pid binding below.
  resolve_runtime_pid
  # From a worktree, share local-only work/<item>/ dirs in before the session
  # reads its launcher (backlog L45); prints one line per new link.
  [ -x "$WORKSPACE_ROOT/scripts/link-local-work.sh" ] \
    && "$WORKSPACE_ROOT/scripts/link-local-work.sh" "$PWD" 2>/dev/null
  # Session boundary: the workspace telemetry log is shared append-only and
  # single-session — normally reset it so a new session never reads the previous
  # session's counts. But a non-empty log written in the last 10 min means
  # another live gemini session owns it — don't corrupt its counts; this session
  # degrades to estimate-only from the chat log (docs: "a second concurrent
  # gemini session falls back to estimate-only").
  if [ "$RUNTIME" = "gemini" ] && [ "$ARTIFACT" = "$WORKSPACE_ROOT/.gemini/telemetry.log" ]; then
    local mt age
    mt=$(stat -f%m "$ARTIFACT" 2>/dev/null || stat -c%Y "$ARTIFACT" 2>/dev/null || echo 0)
    age=$(( $(date +%s) - mt ))
    if [ -s "$ARTIFACT" ] && [ "$age" -lt 600 ]; then
      note "gemini: telemetry log active ${age}s ago — concurrent session suspected; falling back to estimate-only"
      ARTIFACT=$(find "$HOME/.gemini/tmp" -name 'logs.json' 2>/dev/null | xargs ls -t 2>/dev/null | head -1)
      [ -n "$ARTIFACT" ] || die "no gemini chat log to fall back to"
    else
      : > "$ARTIFACT"
    fi
  fi
  mkdir -p "$STATE_DIR/sessions"
  rm -f "$STATE_DIR/session-$RUNTIME.json"                      # legacy scalar registry
  find "$STATE_DIR/sessions" -name '*.json' -mtime +7 -delete 2>/dev/null  # dead sessions
  prune_phantoms
  DEPTH=0
  if [ -n "$PARENT_SESSION" ]; then
    local prec
    prec=$(parent_record_path "$PARENT_SESSION") \
      || die "parent session $PARENT_SESSION is not registered"
    DEPTH=$(( $(jq -r '.depth // 0' "$prec" 2>/dev/null) + 1 ))
  else
    # Children never own a work item (fleet is its own module): only a
    # top-level registration binds.
    bind_work_item
    # SessionStart also fires on resume/compact (the claude hook's matcher is
    # `*`) with no binding input. Keep a manual binding while the item still
    # names this session as its open owner; never carry one forward otherwise.
    if [ -z "$BOUND" ]; then
      local prev prec
      prev=$(jq -r '.project // empty' "$STATE_DIR/sessions/$RUNTIME-$SESSION_ID.json" 2>/dev/null)
      if [ -n "$prev" ]; then
        prec="$(record_path "$prev")"
        [ "$(record_owner "$prec")" = "$RUNTIME-$SESSION_ID" ] \
          && jq -e '.session.ended == null' "$prec" >/dev/null 2>&1 \
          && BOUND="$prev"
      fi
    fi
  fi
  # The per-session measurement record: what check/record measure from, what
  # the launcher, the supervisor and fleet.sh read. `project` names the item
  # this session OWNS (bound above), never one it merely asked about.
  jq -n --arg rt "$RUNTIME" --arg sid "$SESSION_ID" --arg af "$ARTIFACT" \
    --arg proj "$BOUND" --arg ts "$(date -u +%FT%TZ)" \
    --arg psid "$PARENT_SESSION" --arg aid "$AGENT_ID" --argjson depth "$DEPTH" \
    --arg user "${USER:-$(id -un)}@$(uname -n | cut -d. -f1)" \
    --arg pid "$RUNTIME_PID" --arg pstart "$RUNTIME_PID_START" \
    --arg sup "$SUPERVISOR_PID" \
    '{runtime:$rt, session_id:$sid, artifact:$af, project:$proj, registered_at:$ts, user:$user}
     + (if $pid == "" then {} else {pid:($pid|tonumber), pid_start:$pstart} end)
     + (if $sup == "" then {} else {supervisor_pid:($sup|tonumber)} end)
     + (if $psid == "" then {} else {parent_session_id:$psid, depth:$depth} end)
     + (if $aid == "" then {} else {agent_id:$aid} end)' \
    > "$STATE_DIR/sessions/$RUNTIME-$SESSION_ID.json"
  note "registered $RUNTIME session $SESSION_ID artifact: $ARTIFACT"
  # Machine-switch sync check: a line only when behind/ahead/diverged or work/
  # is dirty (docs/work-directory-conventions.md → "Switching machines"). Its
  # exit code is informational and never changes register's. After the record
  # write: hooks are killed at 30s, and a slow fetch must not cost the record.
  [ -x "$WORKSPACE_ROOT/scripts/sync-check.sh" ] \
    && { "$WORKSPACE_ROOT/scripts/sync-check.sh" --quiet "$PWD" 2>/dev/null || true; }
  apply_item_thresholds
  # SessionStart hooks fire before the runtime writes its first transcript
  # bytes — a missing/empty artifact at register time is expected, not an error.
  if [ ! -s "$ARTIFACT" ]; then
    echo "runtime=$RUNTIME method=deferred tokens=0 threshold=$THRESHOLD warn=$WARN pct=0 status=OK cache=- artifact=$ARTIFACT"
    return 0
  fi
  local rc=0
  emit_check || rc=$?
  successor_advisory
  return $rc
}

cmd_record() {
  resolve_session
  apply_item_thresholds
  # Record-file mtime = time of last measured activity: register's 7-day
  # `-mtime +7` purge must never collect a live, record-ing session's record
  # (R9). `record` at boundaries is the standing workspace discipline, so
  # this one touch keeps every disciplined session's record alive.
  [ -f "$STATE_DIR/sessions/$RUNTIME-$SESSION_ID.json" ] \
    && touch "$STATE_DIR/sessions/$RUNTIME-$SESSION_ID.json"
  prune_phantoms
  local rc=0
  emit_check || rc=$?
  mkdir -p "$(dirname "$LEDGER")"
  jq -cn --arg ts "$(date -u +%FT%TZ)" --arg rt "$RUNTIME" \
    --arg session "$(basename "$ARTIFACT")" --arg method "$LAST_METHOD" \
    --arg status "$LAST_STATUS" --arg label "$LABEL" \
    --argjson tokens "$LAST_TOKENS" --argjson threshold "$THRESHOLD" \
    --argjson share "$LAST_SHARE" \
    '{ts:$ts, runtime:$rt, session:$session, tokens:$tokens, method:$method,
      threshold:$threshold, status:$status, cache_read_share:$share, label:$label}' >> "$LEDGER"
  successor_advisory
  return $rc
}
# C1 — the supervision query. Read-only: it reads the record's chain.supervisor
# block (written by session-loop.sh at start, nulled at its exit) and NEVER
# clears a stale one — an agent clearing a block mid-start would create the
# exact failure this work item exists to remove. Liveness is the supervisor's
# own rule: pid running and started when the record says.
#
# Exit 0 supervised / 1 not supervised / 2 ambiguous. Ambiguity resolves to
# "stage" at the caller (R3): a spurious staged command is harmless, a missing
# one strands the chain. Note die() exits 3, so ambiguity must return, not die.
cmd_supervised() {
  [ -n "$PROJECT" ] || die "supervised: --project is required"
  local rec pid="" pstart="" started="" cur kerr=""
  rec="$(record_path "$PROJECT")"
  if jq -e '.chain.supervisor != null' "$rec" >/dev/null 2>&1; then
    pid="$(jq -r '.chain.supervisor.pid // empty' "$rec" 2>/dev/null)"
    pstart="$(jq -r '.chain.supervisor.pid_start // empty' "$rec" 2>/dev/null)"
    started="$(jq -r '.chain.supervisor.started_at // empty' "$rec" 2>/dev/null)"
    if [ -n "$pid" ] && kerr=$(kill -0 "$pid" 2>&1); then
      cur=$(ps -o lstart= -p "$pid" 2>/dev/null | sed 's/^ *//;s/ *$//')
      if [ "$cur" = "$pstart" ]; then
        [ "$QUIET" -eq 1 ] || echo "supervised pid=$pid project=$PROJECT started_at=$started"
        return 0
      fi
    fi
    # EPERM: the pid exists but this process may not probe it (e.g. Codex's
    # sandbox, which also blocks ps) — unknown, not dead.
    case "$kerr" in *"not permitted"*)
      [ "$QUIET" -eq 1 ] || echo "ambiguous work/$PROJECT/session-state.json names supervisor pid $pid, which exists but cannot be checked from here (sandboxed?) — stage with --emit; a live supervisor starts the successor"
      return 2 ;; esac
    [ "$QUIET" -eq 1 ] || echo "ambiguous work/$PROJECT/session-state.json names supervisor pid ${pid:-unknown} but it is not alive"
    return 2
  fi
  if [ "${WORKSPACE_SESSION_LOOP_PROJECT:-}" = "$PROJECT" ]; then
    [ "$QUIET" -eq 1 ] || echo "ambiguous WORKSPACE_SESSION_LOOP_PROJECT names $PROJECT but the record names no supervisor"
    return 2
  fi
  [ "$QUIET" -eq 1 ] || echo "unsupervised"
  return 1
}

# The item this session owns: --project, else its own registry record. The
# registry stamps `project` only on a binding registration, so a non-owner
# resolves nothing here (cmd_release's idiom, never a newest-mtime guess).
resolve_own_project() {
  [ -n "$PROJECT" ] && return 0
  PROJECT=$(jq -r '.project // empty' "$STATE_DIR/sessions/$RUNTIME-$SESSION_ID.json" 2>/dev/null)
  [ -n "$PROJECT" ]
}
record_owner() {  # $1 = record path -> "<rt>-<sid>" of the recorded owner ("-" when none)
  jq -r '"\(.session.runtime // "")-\(.session.session_id // "")"' "$1" 2>/dev/null
}

# release: the session-end door (SessionEnd hook, `|| true`). Merges ended.at
# into the record iff it still names the caller; a non-owner is a no-op that
# says so (exit 1 — the lib's "answer was no"), never a write, never a
# refusal a hook would report as a failure.
cmd_release() {
  [ "$TAKEOVER" -eq 0 ] || die "release: --takeover is not a release option — takeover belongs to register (and the launcher)"
  resolve_session
  resolve_own_project || { note "release: no work item bound to $RUNTIME-$SESSION_ID — nothing to release"; return 0; }
  local rec rc=0
  rec="$(record_path "$PROJECT")"
  session_record_update "$rec" \
    '.session.runtime == $rt and .session.session_id == $sid' \
    '.session.ended = ((.session.ended // {}) + {at: $ts})' \
    --arg rt "$RUNTIME" --arg sid "$SESSION_ID" --arg ts "$(date -u +%FT%TZ)" || rc=$?
  case "$rc" in
    0) note "release: ended work/$PROJECT session $(jq -r '.session.seq // "?"' "$rec" 2>/dev/null) ($RUNTIME-$SESSION_ID)"; return 0 ;;
    1) note "release: no-op reason=not_owner owner=$(record_owner "$rec") — work/$PROJECT is not this session's ($RUNTIME-$SESSION_ID); nothing written"; return 1 ;;
    *) return "$rc" ;;
  esac
}

# close: the stop door. The ledger checks the launcher runs at a rollover run
# here, inline, at the moment the session ends the chain: the top block of
# work/<item>/handoff.md must carry this session's number. --check runs the
# same checks and writes nothing, for the agent to use while writing.
cmd_close() {
  resolve_session
  resolve_own_project || die "close: no --project given and none recorded for this session"
  local rec owner seq hf top rc=0
  rec="$(record_path "$PROJECT")"
  [ -f "$rec" ] || refuse not_owner "project=$PROJECT — no record; nothing registered on this item"
  owner=$(record_owner "$rec") || refuse record_unreadable "record=$rec"
  [ "$owner" = "$RUNTIME-$SESSION_ID" ] \
    || refuse not_owner "project=$PROJECT owner=${owner#-} me=$RUNTIME-$SESSION_ID"
  seq=$(jq -r '.seq // empty' "$rec" 2>/dev/null)
  [ -n "$seq" ] || refuse record_unreadable "record=$rec — no seq"
  hf=$(ledger_file "$PROJECT") \
    || refuse ledger_shape "project=$PROJECT — no handoff.md (nor session_handoff.md)"
  grep -q -E '^#[[:space:]]*Session Handoff' "$hf" 2>/dev/null \
    || refuse ledger_shape "file=$hf — no '# Session Handoff' heading"
  top=$(top_ledger_session "$hf")
  [ -n "$top" ] || refuse ledger_shape "file=$hf — the top heading carries no session number"
  [ "$top" = "$seq" ] || refuse ledger_seq_mismatch "ledger=$top seq=$seq file=$hf"
  if [ "$CHECK" -eq 1 ]; then
    echo "close: check ok seq=$seq project=$PROJECT"
    return 0
  fi
  session_record_update "$rec" \
    '.session.runtime == $rt and .session.session_id == $sid' \
    '.session.ended = ((.session.ended // {}) + {at: $ts, door: "stop"})' \
    --arg rt "$RUNTIME" --arg sid "$SESSION_ID" --arg ts "$(date -u +%FT%TZ)" || rc=$?
  case "$rc" in
    0) echo "close: ok seq=$seq project=$PROJECT door=stop"; return 0 ;;
    1) refuse not_owner "project=$PROJECT — the record changed underneath" ;;
    *) return "$rc" ;;
  esac
}

cmd_watch() {
  resolve_session
  apply_item_thresholds
  note "watching $RUNTIME session every ${INTERVAL}s; threshold=$THRESHOLD warn=$WARN"
  local prev="OK" rc
  while true; do
    rc=0; emit_check || rc=$?
    if { [ "$LAST_STATUS" = "WARN" ] && [ "$prev" = "OK" ]; } \
       || { [ "$LAST_STATUS" = "STOP" ] && [ "$prev" != "STOP" ]; }; then
      if command -v osascript >/dev/null 2>&1; then
        osascript -e "display notification \"$RUNTIME session at $LAST_TOKENS tokens (threshold $THRESHOLD)\" with title \"Context budget: $LAST_STATUS\" sound name \"Basso\"" || true
      fi
    fi
    prev="$LAST_STATUS"
    sleep "$INTERVAL"
  done
}

case "$COMMAND" in
  check) resolve_session; apply_item_thresholds; emit_check ;;
  register) cmd_register ;;
  record) cmd_record ;;
  watch) cmd_watch ;;
  release) cmd_release ;;
  close) cmd_close ;;
  supervised) cmd_supervised ;;
esac
