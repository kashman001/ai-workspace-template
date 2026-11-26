#!/usr/bin/env bash
# File: scripts/board.sh
# Purpose: The workspace board — one row per work item directory under work/:
#          status (the README's `**Status:**` line, `—` when missing), the
#          live owner session (`<runtime> <seq>` or `none`) and whether its
#          chain supervisor is alive (loop `y`/`n`). Liveness is checked with
#          session-lib's session_owner_live (pid running and started when the
#          record says), never read from the recorded pid alone; the
#          supervisor block {pid, pid_start} goes through the same check,
#          which is what session-loop.sh's supervisor_live does.
#          One row model, two renderers (table, --json). Writes no files.
#          Spec: work/workspace-board/spec.md S1-S5, S11, S14.
#          Test: scripts/tests/test-board.sh.
# Usage:   board.sh [--json]
# Exit:    0 OK; 2 usage.
set -u
export LC_ALL=C   # items sort byte-wise

WORKSPACE_ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
. "$WORKSPACE_ROOT/scripts/lib/session-lib.sh"

JSON=0
for a in "$@"; do
  case "$a" in
    --json) JSON=1 ;;
    -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "board.sh: unknown argument: $a" >&2; exit 2 ;;
  esac
done

row_json() { # <item dir>; prints one row object
  local dir="$1" status rec blk owner="null" sup loop="null" live
  status="$(sed -n 's/^[[:space:]]*\(- \)\{0,1\}\*\*Status:\*\*[[:space:]]*//p' "$dir/README.md" 2>/dev/null | head -1 | sed 's/[[:space:]]*$//')"
  [ -n "$status" ] || status="—"
  rec="$dir/session-state.json"
  if blk="$(session_record_owner "$rec")"; then
    live=false; session_owner_live "$blk" && live=true
    owner="$(printf '%s' "$blk" | jq -c --argjson live "$live" '{live:$live, runtime, seq}')"
  fi
  sup="$(jq -c '.chain.supervisor // empty | select(type == "object")' "$rec" 2>/dev/null)"
  if [ -n "$sup" ]; then
    live=false; session_owner_live "$sup" && live=true
    loop="{\"live\":$live,\"worktree\":null,\"branch\":null,\"ahead\":null}"
  fi
  jq -nc --arg item "${dir##*/}" --arg status "$status" --argjson owner "$owner" --argjson loop "$loop" \
    '{item:$item, status:$status, purpose:null, created_by:null, started:null,
      owner:$owner, loop:$loop, plan:null, needs_me:null, inbox:null}'
}

rows="$(for d in "$WORKSPACE_ROOT"/work/*/; do [ -d "$d" ] && row_json "${d%/}"; done | jq -s -c .)"

if [ "$JSON" -eq 1 ]; then
  printf '%s\n' "$rows" | jq .
  exit 0
fi
printf '%-24s %-4s %-12s %s\n' ITEM LOOP OWNER STATUS
printf '%s' "$rows" | jq -r '.[] | [.item,
    (if .loop.live then "y" else "n" end),
    (if .owner.live then "\(.owner.runtime) \(.owner.seq)" else "none" end),
    .status] | @tsv' | while IFS="$(printf '\t')" read -r i l o s; do
  printf '%-24s %-4s %-12s %s\n' "$i" "$l" "$o" "$s"
done
