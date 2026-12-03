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
#          Needs me counts hitl nodes on each open plan's frontier (`plan.sh
#          frontier --json`), an unresumed interactive pause (the record's
#          launch.mode is interactive, no live owner, no live supervisor,
#          chain not closed) and BLOCKED / NEEDS_CONTEXT returns as the last
#          generation in `fleet.sh dispatch-list`; inbox is the pending
#          work/<item>/inbox/*.md count (inbox.sh count's rule), not needs-me.
#          Rows sort needs-me first, then live loops, then the rest, each
#          group by item; --needs-me prints `<item> <kind> <pointer>` per
#          entry (kind hitl|pause|blocked|needs_context).
#          One row model, three renderers (table, --json, --needs-me). Writes no files,
#          except --write-readme: it rewrites only the block between
#          `<!-- board:begin items -->` / `<!-- board:end items -->` in
#          work/README.md (item, purpose, status; git-ignored items left out;
#          alphabetical, not the board's sort), and --html: a static
#          docs/kit page (needs-me list, then every column) at <path>, default
#          tmp/board.html (git-ignored); prints the path it wrote.
#          Spec: work/workspace-board/spec.md S1-S14.
#          Test: scripts/tests/test-board.sh.
# Usage:   board.sh [--json | --needs-me | --write-readme | --html [<path>]]
# Exit:    0 OK (a source that fails — plan.sh frontier, fleet.sh
#          dispatch-list — is named on stderr, its entries missing); 1
#          work/README.md lacks a marker (nothing written); 2 usage; 3 a
#          prerequisite or write failed (jq, python3 for --html, the page).
set -u
export LC_ALL=C   # items sort byte-wise

WORKSPACE_ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
. "$WORKSPACE_ROOT/scripts/lib/session-lib.sh"

JSON=0 WRITE=0 NEEDS=0 HTML=0 PAGE="$WORKSPACE_ROOT/tmp/board.html"
while [ $# -gt 0 ]; do
  case "$1" in
    --json) JSON=1 ;;
    --needs-me) NEEDS=1 ;;
    --write-readme) WRITE=1 ;;
    --html) HTML=1; case "${2-}" in ""|-*) ;; *) PAGE="$2"; shift ;; esac ;;
    -h|--help) sed -n '2,36p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "board.sh: unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done
[ "$HTML" -eq 1 ] && [ $((JSON + WRITE + NEEDS)) -gt 0 ] \
  && { echo "board.sh: --html does not combine with another output flag" >&2; exit 2; }
command -v jq >/dev/null 2>&1 || { echo "board.sh: jq is required" >&2; exit 3; }

# Every plan's status, once, from plan.sh's JSON form (exit 1 just means an
# error row is in it). Unusable output marks every item that has a plan as
# an error rather than hiding its plans.
plans="$("$WORKSPACE_ROOT/scripts/plan.sh" plans --json 2>/dev/null)"
printf '%s' "$plans" | jq -e 'type == "array"' >/dev/null 2>&1 \
  || plans="$(for f in "$WORKSPACE_ROOT"/work/*/plans/[0-9]*/plan.md; do [ -f "$f" ] || continue
       f="${f%/plan.md}"; i="${f%/plans/*}"
       jq -nc --arg item "${i##*/}" --arg plan "${f##*/}" '{item: $item, plan: $plan, error: "plan.sh plans gave no JSON"}'; done | jq -s -c .)"

row_json() { # <item dir>; prints one row object
  local dir="$1" item="${1##*/}" status rec blk owner="null" sup loop="null" live owner_live=false loop_live=false
  local bound created seq purpose entries="" slug f n inbox=0
  status="$(sed -n 's/^[[:space:]]*\(- \)\{0,1\}\*\*Status:\*\*[[:space:]]*//p' "$dir/README.md" 2>/dev/null | head -1 | sed 's/[[:space:]]*$//')"
  [ -n "$status" ] || status="—"
  rec="$dir/session-state.json"
  if blk="$(session_record_owner "$rec")"; then
    live=false; session_owner_live "$blk" && live=true; owner_live=$live
    owner="$(printf '%s' "$blk" | jq -c --argjson live "$live" '{live:$live, runtime, seq}')"
  fi
  sup="$(jq -c '.chain.supervisor // empty | select(type == "object")' "$rec" 2>/dev/null)"
  if [ -n "$sup" ]; then
    live=false; session_owner_live "$sup" && live=true; loop_live=$live
    loop="{\"live\":$live,\"worktree\":null,\"branch\":null,\"ahead\":null}"
  fi
  bound="$(jq -r '.chain.plan // empty' "$rec" 2>/dev/null)"
  # Needs me, one JSON entry per line: hitl nodes on each open plan's frontier,
  # an unresumed interactive pause, BLOCKED / NEEDS_CONTEXT dispatch returns.
  # (An empty frontier exits 1 but still prints an array; no array is the failure.)
  for slug in $(printf '%s' "$plans" | jq -r --arg i "$item" '.[] | select(.item == $i and .status == "open") | .plan'); do
    f="$("$WORKSPACE_ROOT/scripts/plan.sh" frontier --json --project "$item" --plan "$slug" 2>/dev/null)"
    printf '%s' "$f" | jq -e 'type == "array"' >/dev/null 2>&1 \
      || { echo "board.sh: plan.sh frontier failed for $item/$slug; its hitl nodes are not counted" >&2; continue; }
    entries="$entries$(printf '%s' "$f" | jq -c --arg root "$WORKSPACE_ROOT/" '.[] | select(.kind == "hitl") | {kind: "hitl", pointer: (.path | ltrimstr($root))}')
"
  done
  [ "$owner_live" = false ] && [ "$loop_live" = false ] \
    && jq -e '.launch.mode == "interactive" and .chain.closed == null' "$rec" >/dev/null 2>&1 \
    && entries="$entries{\"kind\":\"pause\",\"pointer\":\"work/$item\"}
"
  # (dispatch-list exits 1 while a generation is open; only 3 is an error.)
  [ -d "$dir/.agent-dispatch" ] && entries="$entries$({ "$WORKSPACE_ROOT/scripts/fleet.sh" dispatch-list --project "$item" 2>/dev/null
      [ $? -ne 3 ] || echo "board.sh: fleet.sh dispatch-list failed for $item; its returns are not counted" >&2; } \
    | sed -nE 's/^task=([^ ]*) gen=[0-9]+ status=(BLOCKED|NEEDS_CONTEXT) .*/\1 \2/p' \
    | while read -r f n; do
        jq -nc --arg p "work/$item/.agent-dispatch/$f.json" --arg k "$(printf '%s' "$n" | tr 'A-Z' 'a-z')" '{kind: $k, pointer: $p}'
      done)"
  for f in "$dir"/inbox/*.md; do [ -f "$f" ] && inbox=$((inbox + 1)); done
  entries="$(printf '%s' "$entries" | jq -s -c .)"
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
  jq -nc --arg item "$item" --argjson entries "$entries" --argjson inbox "$inbox" --arg status "$status" --argjson owner "$owner" --argjson loop "$loop" \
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
      owner:$owner, loop:$loop, plan:$plan,
      needs_me:{hitl: ($entries | map(select(.kind == "hitl")) | length),
        unresumed_pause: ($entries | map(select(.kind == "pause")) | length),
        blocked_returns: ($entries | map(select(.kind == "blocked" or .kind == "needs_context")) | length),
        entries: $entries}, inbox:$inbox}'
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
    $0 == b { skip = 1 }' "$R" > "$R.tmp.$$" && mv "$R.tmp.$$" "$R" \
    || { rm -f "$R.tmp.$$"; echo "board.sh: could not write $R" >&2; exit 3; }
  exit 0
fi
# The board's order (S9): needs me, then a live loop, then the rest.
rows="$(printf '%s' "$rows" | jq -c 'sort_by([(if (.needs_me.entries | length) > 0 then 0 elif .loop.live then 1 else 2 end), .item])')"
if [ "$NEEDS" -eq 1 ]; then
  printf '%s' "$rows" | jq -r '.[] | .item as $i | .needs_me.entries[] | "\($i) \(.kind) \(.pointer)"'
  exit 0
fi
if [ "$JSON" -eq 1 ]; then
  printf '%s\n' "$rows" | jq .
  exit 0
fi
# One row's display cells, shared by the table and the page.
CELLS='def heads: ["ITEM", "NEEDS ME", "INBOX", "LOOP", "OWNER", "PLAN", "CREATED BY", "STATUS"];
  def cells: [.item, (.needs_me.entries | length | tostring), (.inbox | tostring),
      (if .loop.live then "y" else "n" end),
      (if .owner.live then "\(.owner.runtime) \(.owner.seq)" elif .started | not then "created, not started" else "none" end),
      (.plan | if . == null then "—" elif .state == "error" then "error" elif .state == "closed" then "closed"
               else "\(.slug) w\(.wave)/\(.total_waves) \(.done)/\(.total) \(.blocked)blk" end),
      (.created_by // "—"), .status];'
if [ "$HTML" -eq 1 ]; then
  # Links are relative to the page's folder: the kit, item READMEs, pointers.
  command -v python3 >/dev/null 2>&1 || { echo "board.sh: --html needs python3 (relative links)" >&2; exit 3; }
  mkdir -p "$(dirname "$PAGE")" || exit 3
  dir="$(cd "$(dirname "$PAGE")" && pwd -P)"; PAGE="$dir/${PAGE##*/}"
  up="$(python3 -c 'import os, sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' "$WORKSPACE_ROOT" "$dir")"
  printf '%s' "$rows" | jq -r --arg up "$up" --arg when "$(date '+%Y-%m-%d %H:%M')" "$CELLS"'
    def td: "<td>\(. | @html)</td>";
    [.[] | .item as $i | .needs_me.entries[] | {item: $i, kind, pointer}] as $nm
    | "<!doctype html>", "<html lang=\"en\">", "<head>", "<meta charset=\"utf-8\">",
      "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">", "<title>Workspace board</title>",
      "<link rel=\"stylesheet\" href=\"\($up)/docs/kit/kit.css\">", "<script src=\"\($up)/docs/kit/kit.js\" defer></script>",
      "</head>", "<body class=\"doc\">", "<main>", "<h1>Workspace board</h1>",
      "<p class=\"lede\">\(length) work items; \($nm | length) things need you. Written by <code>scripts/board.sh --html</code> at \($when).</p>",
      "<section id=\"needs-me\">", "<h2>Needs me</h2>",
      (if ($nm | length) == 0 then "<p>Nothing needs you.</p>" else
        "<table>", "<thead><tr><th>Item</th><th>Kind</th><th>Pointer</th></tr></thead>", "<tbody>",
        ($nm[] | "<tr><td><code>\(.item | @html)</code></td><td>\(.kind | @html)</td><td><a href=\"\($up)/\(.pointer | @html)\"><code>\(.pointer | @html)</code></a></td></tr>"),
        "</tbody>", "</table>" end),
      "</section>", "<section id=\"items\">", "<h2>Items</h2>", "<table>",
      "<thead><tr>\([heads[], "PURPOSE"] | map("<th>\(. | @html)</th>") | join(""))</tr></thead>", "<tbody>",
      (.[] | (cells | .[1:] | map(td) | join("")) as $rest
        | "<tr><td><a href=\"\($up)/work/\(.item | @html)/README.md\"><code>\(.item | @html)</code></a></td>\($rest)\(.purpose // "—" | td)</tr>"),
      "</tbody>", "</table>", "</section>", "</main>", "</body>", "</html>"' > "$PAGE.tmp.$$" \
    && mv "$PAGE.tmp.$$" "$PAGE" && printf '%s\n' "$PAGE" && exit 0
  rm -f "$PAGE.tmp.$$"; echo "board.sh: could not write $PAGE" >&2; exit 3
fi
# Table: every column but the last padded to its widest cell (jq counts
# characters, so — is one column wide).
printf '%s' "$rows" | jq -r "$CELLS"'
  def pad($n): . + (" " * ($n - length));
  [heads] + map(cells)
  | (transpose | map(map(length) | max)) as $w
  | .[] | [to_entries[] | .key as $k | .value | if $k < ($w | length) - 1 then pad($w[$k]) else . end] | join(" ")'
