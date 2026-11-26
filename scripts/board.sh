#!/usr/bin/env bash
# File: scripts/board.sh
# Purpose: The workspace board — one row per work item directory under work/:
#          status (the README's `**Status:**` line, `—` when missing), the
#          live owner session (`<runtime> <seq>` or `none`) and whether its
#          chain supervisor is alive (loop `y`/`n`). Liveness is checked with
#          session-lib's session_owner_live (pid running and started when the
#          record says), never read from the recorded pid alone; the
#          supervisor block {pid, pid_start} goes through the same check,
#          which is what session-loop.sh's supervisor_live does. Plan
#          column from `plan.sh plans --json` (legacy single-file plans are
#          not read). No session record or seq 0 is `created, not started`;
#          created_by is the parent from the README's `Created by:` line.
#          One row model, two renderers (table, --json). Writes no files,
#          except --write-readme: it rewrites only the block between
#          `<!-- board:begin items -->` / `<!-- board:end items -->` in
#          work/README.md (item, purpose, status; git-ignored items left out).
#          Spec: work/workspace-board/spec.md S1-S6, S10-S12, S14.
#          Test: scripts/tests/test-board.sh.
# Usage:   board.sh [--json | --write-readme]
# Exit:    0 OK; 1 work/README.md lacks a marker (nothing written); 2 usage.
set -u
export LC_ALL=C   # items sort byte-wise

WORKSPACE_ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
. "$WORKSPACE_ROOT/scripts/lib/session-lib.sh"

JSON=0 WRITE=0
for a in "$@"; do
  case "$a" in
    --json) JSON=1 ;;
    --write-readme) WRITE=1 ;;
    -h|--help) sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "board.sh: unknown argument: $a" >&2; exit 2 ;;
  esac
done

# Every plan's status, once, from plan.sh's JSON form (exit 1 just means an
# error row is in it). Unusable output marks every item that has a plan as
# an error rather than hiding its plans.
plans="$("$WORKSPACE_ROOT/scripts/plan.sh" plans --json 2>/dev/null)"
printf '%s' "$plans" | jq -e 'type == "array"' >/dev/null 2>&1 \
  || plans="$(for f in "$WORKSPACE_ROOT"/work/*/plans/[0-9]*/plan.md; do [ -f "$f" ] || continue
       f="${f%/plan.md}"; i="${f%/plans/*}"
       jq -nc --arg item "${i##*/}" --arg plan "${f##*/}" '{item: $item, plan: $plan, error: "plan.sh plans gave no JSON"}'; done | jq -s -c .)"

row_json() { # <item dir>; prints one row object
  local dir="$1" status rec blk owner="null" sup loop="null" live bound created seq purpose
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
  bound="$(jq -r '.chain.plan // empty' "$rec" 2>/dev/null)"
  seq="$(jq -r '.seq // 0' "$rec" 2>/dev/null)"
  # Purpose: the H1 text after ` — `, else the first paragraph past the
  # Status / Created by lines, joined into one line.
  purpose="$(awk 'NR == 1 { if (sub(/^# /, "")) { i = index($0, " — "); if (i) { print substr($0, i + 5); done = 1; exit } } next }
    /^[[:space:]]*$/ { if (p != "") { print p; done = 1; exit } skip = 0; next }
    skip { next }
    p == "" && (/^[[:space:]]*(- )?\*\*Status:\*\*/ || /^[[:space:]]*(- )?Created by:/ || /^#/ || /^<!--/) { skip = 1; next }
    { sub(/^[[:space:]]+/, ""); sub(/[[:space:]]+$/, ""); p = (p == "" ? $0 : p " " $0) }
    END { if (!done && p != "") print p }' "$dir/README.md" 2>/dev/null)"
  created="$(sed -n 's/^[[:space:]]*\(- \)\{0,1\}Created by:[[:space:]]*//p' "$dir/README.md" 2>/dev/null | head -1)"
  # Plan: an error if any plan fails to load; else the bound open plan, else
  # the latest open one, else the latest (closed) one; null when none.
  jq -nc --arg item "${dir##*/}" --arg status "$status" --argjson owner "$owner" --argjson loop "$loop" \
    --argjson plans "$plans" --arg bound "$bound" --arg seq "${seq:-0}" --arg created "$created" --arg purpose "$purpose" '
    ($plans | map(select(.item == $item))) as $p
    | ([$p[] | select(.status == "open")]) as $open
    | (if ($p | length) == 0 then null
       elif any($p[]; .error) then {slug: ([$p[] | select(.error)][0].plan), state: "error",
         wave: null, total_waves: null, done: null, total: null, blocked: null}
       else (if ($open | length) > 0 then ([$open[] | select(.plan == $bound)][0] // $open[-1]) else $p[-1] end)
         | {slug: .plan, state: .status, wave: .wave.current, total_waves: .wave.total,
            done: .counts.done, total: .counts.total, blocked: .counts.blocked} end) as $plan
    # created_by: the `work/<parent>` in the Created by: line, else its text
    # before ` — ` (e.g. `free session`); null when there is no line.
    | ($created | if . == "" then null else (split(" — ")[0] | gsub("`"; "") | sub("[[:space:]]+$"; "")) as $h
        | ($h | capture("(?<w>work/[^ ]+)").w // $h) end) as $created_by
    | {item:$item, status:$status, purpose:(if $purpose == "" then null else $purpose end), created_by:$created_by, started:($seq != "0" and $seq != ""),
      owner:$owner, loop:$loop, plan:$plan, needs_me:null, inbox:null}'
}

rows="$(for d in "$WORKSPACE_ROOT"/work/*/; do [ -d "$d" ] && row_json "${d%/}"; done | jq -s -c .)"

if [ "$WRITE" -eq 1 ]; then
  R="$WORKSPACE_ROOT/work/README.md" b="<!-- board:begin items -->" e="<!-- board:end items -->"
  { grep -qxF "$b" "$R" && grep -qxF "$e" "$R"; } 2>/dev/null \
    || { echo "board.sh: $R needs $b and $e around the table; nothing written" >&2; exit 1; }
  ignored="$(cd "$WORKSPACE_ROOT" && for d in work/*/; do git check-ignore -q "$d" 2>/dev/null && basename "$d"; done | jq -R . | jq -s -c .)"
  block="$(printf '%s' "$rows" | jq -r --argjson ignored "$ignored" '
    def cell: gsub("\\|"; "\\|");
    "", "| Work item | What it is | Status |", "|---|---|---|",
    (.[] | select(.item as $i | $ignored | index($i) | not)
      | "| [`\(.item)`](\(.item)/README.md) | \(.purpose // "—" | cell) | \(.status | cell) |"), ""')"
  BLOCK="$block" awk -v b="$b" -v e="$e" '
    $0 == e && skip { print ENVIRON["BLOCK"]; skip = 0 }
    !skip { print }
    $0 == b { skip = 1 }' "$R" > "$R.tmp.$$" && mv "$R.tmp.$$" "$R"
  exit 0
fi
if [ "$JSON" -eq 1 ]; then
  printf '%s\n' "$rows" | jq .
  exit 0
fi
# Table: every column but the last padded to its widest cell (jq counts
# characters, so — is one column wide).
printf '%s' "$rows" | jq -r '
  def pad($n): . + (" " * ($n - length));
  [["ITEM", "LOOP", "OWNER", "PLAN", "CREATED BY", "STATUS"]]
  + map([.item,
      (if .loop.live then "y" else "n" end),
      (if .owner.live then "\(.owner.runtime) \(.owner.seq)" elif .started | not then "created, not started" else "none" end),
      (.plan | if . == null then "—" elif .state == "error" then "error" elif .state == "closed" then "closed"
               else "\(.slug) w\(.wave)/\(.total_waves) \(.done)/\(.total) \(.blocked)blk" end),
      (.created_by // "—"), .status])
  | (transpose | map(map(length) | max)) as $w
  | .[] | [to_entries[] | .key as $k | .value | if $k < ($w | length) - 1 then pad($w[$k]) else . end] | join(" ")'
