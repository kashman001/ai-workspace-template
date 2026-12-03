#!/usr/bin/env bash
# run-checks: slow
# (~60s: ~30 board.sh runs over a 26-item sandbox, each forking plan.sh
# per open plan; reconciles and node verifies run it directly.)
# File: scripts/tests/test-board.sh
# Purpose: Contract of scripts/board.sh (work/workspace-board spec S1-S6,
#          S10-S12, S14; tickets 02, 03, 05, 06): one row per work item
#          directory with status (the README's `**Status:**` line, `—` when
#          missing), live owner (`<runtime> <seq>` or `none`, liveness checked,
#          never the recorded pid alone; `created, not started` with no record
#          or seq 0), loop `y`/`n` (a stale supervisor pid is `n`), the plan
#          column from plan.sh (open, bound, closed, legacy, unloadable) and
#          created_by from `Created by:`; `--json` gives the same rows per the
#          spec's row model; a default run leaves every file byte-identical;
#          `--write-readme` rewrites only the marked block of work/README.md,
#          idempotently, leaving git-ignored items out. Needs me (S7-S9,
#          ticket 04): hitl frontier nodes, an unresumed interactive pause and
#          BLOCKED / NEEDS_CONTEXT dispatch returns count; open dispatches and
#          pending inbox files (the INBOX column) do not; `--needs-me` lists
#          each entry with a pointer; rows sort needs-me, live loop, rest.
#          --html (S13): a kit page with every row and needs-me entry.
#          Exit 3 when the page cannot be written; a failing source
#          (fleet.sh) is named on stderr, never a silent empty count.
#          Self-contained: throwaway workspace in mktemp -d.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; TMP="$(cd "$TMP" && pwd -P)"
LIVE_PID=""
trap '[ -n "$LIVE_PID" ] && { kill "$LIVE_PID"; wait "$LIVE_PID"; } 2>/dev/null; rm -rf "$TMP"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq() { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }

# Sandbox workspace: the script and its library, a work/README.md index (a
# file, not an item), and one item per state.
mkdir -p "$TMP/scripts/lib" "$TMP/work"
[ -f "$SRC_ROOT/scripts/board.sh" ] && cp "$SRC_ROOT/scripts/board.sh" "$TMP/scripts/"
cp "$SRC_ROOT/scripts/plan.sh" "$SRC_ROOT/scripts/fleet.sh" "$TMP/scripts/"
cp "$SRC_ROOT/scripts/lib/session-lib.sh" "$TMP/scripts/lib/"
BOARD="$TMP/scripts/board.sh"
echo "# Work index" > "$TMP/work/README.md"

sleep 300 & LIVE_PID=$!
LIVE_START="$(ps -o lstart= -p "$LIVE_PID" | sed 's/^ *//;s/ *$//')"
sh -c 'exit 0' & DEAD_PID=$!; wait "$DEAD_PID"

item() { # <name> <status line or ""> [session-state json]
  mkdir -p "$TMP/work/$1"
  { echo "# $1 — fixture"; echo; [ -n "$2" ] && echo "$2"; echo "Body."; } > "$TMP/work/$1/README.md"
  [ $# -ge 3 ] && printf '%s\n' "$3" > "$TMP/work/$1/session-state.json"
  return 0
}
rec() { # <session pid> <session pid_start> <supervisor pid or ""> <supervisor pid_start>
  jq -n --arg p "$1" --arg ps "$2" --arg sp "$3" --arg sps "$4" \
    '{schema:1, seq:7,
      session:{seq:7, runtime:"claude", session_id:"sid", pid:($p|tonumber), pid_start:$ps, ended:null},
      chain:(if $sp == "" then null else {supervisor:{pid:($sp|tonumber), pid_start:$sps}} end)}'
}

item alpha-live  '**Status:** active — tracer'  "$(rec "$LIVE_PID" "$LIVE_START" "$LIVE_PID" "$LIVE_START")"
item bravo-dead  '- **Status:** paused'         "$(rec "$DEAD_PID" "$LIVE_START" "" "")"
item charlie-stale '**Status:** looping'        "$(rec "$DEAD_PID" "$LIVE_START" "$DEAD_PID" "$LIVE_START")"
item delta-recycled '**Status:** recycled pid'  "$(rec "$LIVE_PID" "Mon Jan  1 00:00:00 2001" "$LIVE_PID" "Mon Jan  1 00:00:00 2001")"
item echo-norecord '**Status:** new'
item foxtrot-nostatus ''
printf 'Text mentioning `**Status:** done` mid-line.\n' >> "$TMP/work/foxtrot-nostatus/README.md"

# Plans (S6), via plan.sh: open (fixture: wave 3 of 3, done 6/9, blocked 0),
# two open with the second bound by chain.plan, all closed, legacy single
# file only, and one that fails to load.
PLAN_FIX="$SRC_ROOT/scripts/tests/fixtures/plan-01-concept"
plan_fix() { # <item> <plan name> [status]
  mkdir -p "$TMP/work/$1/plans"; cp -R "$PLAN_FIX" "$TMP/work/$1/plans/$2"
  sed "s/^plan: .*/plan: $2/;s/^status: open\$/status: ${3:-open}/" "$PLAN_FIX/plan.md" > "$TMP/work/$1/plans/$2/plan.md"
}
item golf-open    '**Status:** planning'; plan_fix golf-open 01-concept
item hotel-bound  '**Status:** two plans' '{"schema":1,"seq":2,"chain":{"plan":"01-first"}}'
plan_fix hotel-bound 01-first; plan_fix hotel-bound 02-second
item india-closed '**Status:** done';     plan_fix india-closed 01-a closed; plan_fix india-closed 02-b closed
item juliet-legacy '**Status:** old';     mkdir -p "$TMP/work/juliet-legacy/plans"; echo "# old plan" > "$TMP/work/juliet-legacy/plans/old.md"
item kilo-broken  '**Status:** broken';   plan_fix kilo-broken 01-concept
sed 's/^status: todo$/status: pending/' "$PLAN_FIX/nodes/08-tickets.md" > "$TMP/work/kilo-broken/plans/01-concept/nodes/08-tickets.md"
item lima-an-item-name-longer-than-24 '**Status:** wide'

# Provenance (S10): seq 0 record, a parent link, a free session (the
# create-work-item template's `Created by:` line).
item mike-seq0 '**Status:** Scaffolded — new' '{"schema":1,"seq":0}'
item november-child "$(printf '**Status:** Scaffolded\n\nCreated by: `work/golf-open` session 4 — split out')"
item oscar-free "$(printf '**Status:** Scaffolded\n\nCreated by: free session — exploring')"

# README table (S12): an item without an H1 subtitle (purpose = first
# paragraph), a status with a pipe, a gitignored item and one excluded via
# .git/info/exclude; work/README.md with the markers around a stale table.
mkdir -p "$TMP/work/romeo-nosub"
printf '%s\n' '# romeo-nosub' '' '**Status:** Standing' '' 'Created by: free session — why it' 'wraps here.' '' \
  'Ongoing upkeep of' '  the thing.' '' 'Later paragraph.' > "$TMP/work/romeo-nosub/README.md"
item sierra-pipe '**Status:** a | b'
item papa-local  '**Status:** private'
item quebec-excluded '**Status:** private too'
# Needs me (S7, S7a): a hitl frontier node; an interactive pause nobody
# resumed, and four that do not count (chain closed, handsoff, live
# supervisor, live owner); dispatch returns BLOCKED and NEEDS_CONTEXT (count)
# beside DONE, open, and BLOCKED-then-reopened (do not); pending inbox files
# (inbox column only; .tmp- and done/ are not pending).
hitl_front() { # <item>: 07-spec done, so the frontier is 08-tickets made hitl
  local n="$TMP/work/$1/plans/01-concept/nodes"
  sed 's/^status: doing$/status: done/' "$n/07-spec.md" > "$n/x" && mv "$n/x" "$n/07-spec.md"
  sed 's/^kind: work$/kind: hitl/' "$n/08-tickets.md" > "$n/x" && mv "$n/x" "$n/08-tickets.md"
}
prec() { # <session pid> <supervisor pid or ""> <launch mode> <closed 0|1>
  jq -n --arg p "$1" --arg sp "$2" --arg m "$3" --arg c "$4" --arg ps "$LIVE_START" \
    '{schema:1, seq:3,
      session:{seq:3, runtime:"codex", session_id:"sid", pid:($p|tonumber), pid_start:$ps, ended:null},
      launch:{mode:$m},
      chain:({closed:(if $c == "1" then {at:"t", by_seq:3, reason:"quit_stop"} else null end)}
             + (if $sp == "" then {} else {supervisor:{pid:($sp|tonumber), pid_start:$ps}} end))}'
}
item tango-hitl '**Status:** waits on me'; plan_fix tango-hitl 01-concept; hitl_front tango-hitl
item uniform-paused   '**Status:** paused for me' "$(prec "$DEAD_PID" "" interactive 0)"
item victor-closed    '**Status:** quit'          "$(prec "$DEAD_PID" "" interactive 1)"
item whiskey-handsoff '**Status:** crashed'       "$(prec "$DEAD_PID" "" handsoff 0)"
item yankee-supervised '**Status:** supervised'   "$(prec "$DEAD_PID" "$LIVE_PID" interactive 0)"
item zulu-owned       '**Status:** resumed'       "$(prec "$LIVE_PID" "" interactive 0)"
item xray-dispatch '**Status:** dispatching'
disp() { # <item> <task> <status>...: one record, a generation per status
  mkdir -p "$TMP/work/$1/.agent-dispatch"; local i="$1" t="$2"; shift 2
  printf '%s\n' "$@" | jq -R . | jq -s --arg t "$t" --arg i "$i" \
    '{task:$t, project:$i, report:"r.md", generations:(to_entries | map({gen:(.key + 1), status:.value}))}' \
    > "$TMP/work/$i/.agent-dispatch/$t.json"
}
disp xray-dispatch t-blocked BLOCKED
disp xray-dispatch t-context ROLLOVER_NEEDED NEEDS_CONTEXT
disp xray-dispatch t-done DONE
disp xray-dispatch t-open open
disp xray-dispatch t-was-blocked BLOCKED open
mkdir -p "$TMP/work/xray-dispatch/inbox/done" "$TMP/work/bravo-dead/inbox"
for f in xray-dispatch/inbox/20261126T000000Z-aaaa-0001.md xray-dispatch/inbox/20261126T000001Z-aaaa-0002.md \
  xray-dispatch/inbox/done/20261125T000000Z-aaaa-0003.md xray-dispatch/inbox/.tmp-20261126T000002Z-aaaa-0004.md \
  bravo-dead/inbox/20261126T000000Z-bbbb-0001.md; do echo "steer" > "$TMP/work/$f"; done

(cd "$TMP" && git init -q . && echo 'work/papa-local/' > .gitignore && echo 'work/quebec-excluded/' >> .git/info/exclude)
printf '%s\n' '# Work index' '' 'Hand-written preamble.' '' '<!-- board:begin items -->' '| OLDROW | table | row |' \
  '<!-- board:end items -->' '' 'Trailer text.' > "$TMP/work/README.md"

snapshot() { (cd "$TMP" && find . -type f | LC_ALL=C sort | while read -r f; do cksum "$f"; done; find . | LC_ALL=C sort); }
BEFORE="$(snapshot)"

ORDER="tango-hitl uniform-paused xray-dispatch alpha-live yankee-supervised bravo-dead charlie-stale delta-recycled echo-norecord foxtrot-nostatus golf-open hotel-bound india-closed juliet-legacy kilo-broken lima-an-item-name-longer-than-24 mike-seq0 november-child oscar-free papa-local quebec-excluded romeo-nosub sierra-pipe victor-closed whiskey-handsoff zulu-owned "
echo "B1: --json is a valid array, one row per item directory (S1, S11)"
json="$("$BOARD" --json 2>&1)"; rc=$?
assert_eq "B1a: exit 0" "$rc" "0"
printf '%s' "$json" | jq -e 'type == "array"' >/dev/null 2>&1 && ok "B1b: valid JSON array" || bad "B1b: not a JSON array: $json"
assert_eq "B1c: items sorted needs-me, live loop, rest (S9); index file not a row" \
  "$(printf '%s' "$json" | jq -r '.[].item' 2>/dev/null | tr '\n' ' ')" \
  "$ORDER"
row() { printf '%s' "$json" | jq -c --arg i "$1" ".[] | select(.item == \$i) | $2" 2>/dev/null; }

echo "B2: status from the **Status:** line, — when missing (S2, S3)"
assert_eq "B2a: plain line"            "$(row alpha-live .status)"       '"active — tracer"'
assert_eq "B2b: bulleted line"         "$(row bravo-dead .status)"       '"paused"'
assert_eq "B2c: missing -> —"          "$(row foxtrot-nostatus .status)" '"—"'

echo "B3: owner liveness is checked, not read (S4)"
assert_eq "B3a: live owner"            "$(row alpha-live .owner)"     '{"live":true,"runtime":"claude","seq":7}'
assert_eq "B3b: dead owner not live"   "$(row bravo-dead .owner.live)" 'false'
assert_eq "B3c: recycled pid not live" "$(row delta-recycled .owner.live)" 'false'
assert_eq "B3d: no record -> null"     "$(row echo-norecord .owner)"  'null'

echo "B4: loop is the supervisor process being alive (S5)"
assert_eq "B4a: live supervisor"       "$(row alpha-live .loop.live)"     'true'
assert_eq "B4b: stale supervisor pid"  "$(row charlie-stale .loop.live)"  'false'
assert_eq "B4c: recycled supervisor"   "$(row delta-recycled .loop.live)" 'false'
assert_eq "B4d: no chain -> null"      "$(row bravo-dead .loop)"          'null'

echo "B5: row model carries the stage 2 fields as null (S11)"
assert_eq "B5a: keys" "$(row alpha-live 'keys')" \
  '["created_by","inbox","item","loop","needs_me","owner","plan","purpose","started","status"]'
assert_eq "B5b: stage 2 fields null" \
  "$(row alpha-live '[.loop.worktree, .loop.branch, .loop.ahead]')" \
  '[null,null,null]'

echo "B6: terminal rows match --json (S1, S11)"
out="$("$BOARD" 2>&1)"; rc=$?
assert_eq "B6a: exit 0" "$rc" "0"
assert_eq "B6b: one body row per json row" "$(printf '%s\n' "$out" | sed 1d | grep -c .)" "$(printf '%s' "$json" | jq length)"
assert_eq "B6c: header" "$(printf '%s\n' "$out" | sed -n 1p | tr -s ' ')" "ITEM NEEDS ME INBOX LOOP OWNER PLAN CREATED BY STATUS"
assert_eq "B6d: alpha row" "$(printf '%s\n' "$out" | grep '^alpha-live ' | tr -s ' ')" "alpha-live 0 0 y claude 7 — — active — tracer"
assert_eq "B6e: charlie row" "$(printf '%s\n' "$out" | grep '^charlie-stale ' | tr -s ' ')" "charlie-stale 0 0 n none — — looping"
assert_eq "B6f: foxtrot row" "$(printf '%s\n' "$out" | grep '^foxtrot-nostatus ' | tr -s ' ')" "foxtrot-nostatus 0 0 n created, not started — — —"
assert_eq "B6g: columns align past the longest item" \
  "$(printf '%s\n' "$out" | awk '{ match($0, /^[^ ]+ +/); print RLENGTH }' | sort -u)" "33"
starts="$(printf '%s' "$json" | jq -r '.[] | "\(.item)\t\(.status)"' | while IFS="$(printf '\t')" read -r i st; do
  l="$(printf '%s\n' "$out" | grep "^$i " | sed 's/—/-/g')"; st="$(printf '%s' "$st" | sed 's/—/-/g')"
  echo $(( ${#l} - ${#st} )); done | sort -u)"
hdr="$(printf '%s\n' "$out" | sed -n 1p)"; hdr_status="${hdr%STATUS}"
assert_eq "B6h: STATUS column aligned in characters (— is one)" "$starts" "${#hdr_status}"

echo "B9: plan column from plan.sh (S6)"
assert_eq "B9a: open plan" "$(row golf-open .plan)" \
  '{"slug":"01-concept","state":"open","wave":3,"total_waves":3,"done":6,"total":9,"blocked":0}'
assert_eq "B9b: bound plan wins over a later open one" "$(row hotel-bound .plan.slug)" '"01-first"'
assert_eq "B9c: all closed -> closed" "$(row india-closed .plan.state)" '"closed"'
assert_eq "B9d: legacy single-file plan -> null" "$(row juliet-legacy .plan)" 'null'
assert_eq "B9e: no plans -> null" "$(row alpha-live .plan)" 'null'
assert_eq "B9f: unloadable plan -> error" "$(row kilo-broken .plan.state)" '"error"'
assert_eq "B9g: golf terminal" "$(printf '%s\n' "$out" | grep '^golf-open ' | tr -s ' ')" "golf-open 0 0 n created, not started 01-concept w3/3 6/9 0blk — planning"
assert_eq "B9h: india terminal" "$(printf '%s\n' "$out" | grep '^india-closed ' | tr -s ' ')" "india-closed 0 0 n created, not started closed — done"
assert_eq "B9i: juliet terminal" "$(printf '%s\n' "$out" | grep '^juliet-legacy ' | tr -s ' ')" "juliet-legacy 0 0 n created, not started — — old"
assert_eq "B9j: kilo terminal, error marker" "$(printf '%s\n' "$out" | grep '^kilo-broken ' | tr -s ' ')" "kilo-broken 0 0 n created, not started error — broken"
assert_eq "B9k: rows after the broken one still print" "$(printf '%s\n' "$out" | grep -c '^lima-')" "1"

echo "B10: created, not started and the parent link (S10)"
assert_eq "B10a: no record -> not started"  "$(row echo-norecord .started)" 'false'
assert_eq "B10b: seq 0 -> not started"      "$(row mike-seq0 .started)" 'false'
assert_eq "B10c: seq > 0 -> started"        "$(row hotel-bound .started)" 'true'
assert_eq "B10d: started, owner dead"       "$(row bravo-dead .started)" 'true'
assert_eq "B10e: parent from Created by:"   "$(row november-child .created_by)" '"work/golf-open"'
assert_eq "B10f: free session"              "$(row oscar-free .created_by)" '"free session"'
assert_eq "B10g: no line -> null"           "$(row alpha-live .created_by)" 'null'
assert_eq "B10h: unstarted terminal row" "$(printf '%s\n' "$out" | grep '^echo-norecord ' | tr -s ' ')" "echo-norecord 0 0 n created, not started — — new"
assert_eq "B10i: seq 0 terminal row" "$(printf '%s\n' "$out" | grep '^mike-seq0 ' | tr -s ' ')" "mike-seq0 0 0 n created, not started — — Scaffolded — new"
assert_eq "B10j: parent terminal row" "$(printf '%s\n' "$out" | grep '^november-child ' | tr -s ' ')" "november-child 0 0 n created, not started — work/golf-open Scaffolded"
assert_eq "B10k: started, dead owner stays none" "$(printf '%s\n' "$out" | grep '^bravo-dead ' | tr -s ' ')" "bravo-dead 0 1 n none — — paused"

echo "B12: needs me and inbox (S7, S7a, S8)"
nm() { row "$1" '.needs_me | [.hitl, .unresumed_pause, .blocked_returns, (.entries | length)]'; }
assert_eq "B12a: hitl frontier node" "$(row tango-hitl .needs_me)" \
  '{"hitl":1,"unresumed_pause":0,"blocked_returns":0,"entries":[{"kind":"hitl","pointer":"work/tango-hitl/plans/01-concept/nodes/08-tickets.md"}]}'
assert_eq "B12b: unresumed interactive pause" "$(row uniform-paused .needs_me)" \
  '{"hitl":0,"unresumed_pause":1,"blocked_returns":0,"entries":[{"kind":"pause","pointer":"work/uniform-paused"}]}'
assert_eq "B12c: BLOCKED and NEEDS_CONTEXT returns; DONE, open, reopened do not count" "$(row xray-dispatch .needs_me)" \
  '{"hitl":0,"unresumed_pause":0,"blocked_returns":2,"entries":[{"kind":"blocked","pointer":"work/xray-dispatch/.agent-dispatch/t-blocked.json"},{"kind":"needs_context","pointer":"work/xray-dispatch/.agent-dispatch/t-context.json"}]}'
assert_eq "B12d: chain closed is not a pause"    "$(nm victor-closed)"     '[0,0,0,0]'
assert_eq "B12e: handsoff launch is not a pause" "$(nm whiskey-handsoff)"  '[0,0,0,0]'
assert_eq "B12f: live supervisor is not a pause" "$(nm yankee-supervised)" '[0,0,0,0]'
assert_eq "B12g: live owner is not a pause"      "$(nm zulu-owned)"        '[0,0,0,0]'
assert_eq "B12h: no sources -> zero counts"      "$(nm echo-norecord)"     '[0,0,0,0]'
assert_eq "B12i: pending inbox counted (.tmp- and done/ not)" "$(row xray-dispatch .inbox)" '2'
assert_eq "B12j: inbox alone is not needs-me"    "$(row bravo-dead '[.inbox, .needs_me.entries]')" '[1,[]]'
assert_eq "B12k: no inbox folder -> 0"           "$(row alpha-live .inbox)" '0'
assert_eq "B12l: xray terminal row" "$(printf '%s\n' "$out" | grep '^xray-dispatch ' | tr -s ' ')" "xray-dispatch 2 2 n created, not started — — dispatching"
assert_eq "B12m: tango terminal row" "$(printf '%s\n' "$out" | grep '^tango-hitl ' | tr -s ' ')" "tango-hitl 1 0 n created, not started 01-concept w3/3 7/9 0blk — waits on me"
assert_eq "B12n: terminal order = --json order (S9)" "$(printf '%s\n' "$out" | sed 1d | awk '{ printf "%s ", $1 }')" "$ORDER"
nmout="$("$BOARD" --needs-me 2>&1)"; rc=$?
assert_eq "B12o: --needs-me exit 0" "$rc" "0"
assert_eq "B12p: --needs-me lists each entry with its pointer (S8)" "$nmout" "$(printf '%s\n' \
  'tango-hitl hitl work/tango-hitl/plans/01-concept/nodes/08-tickets.md' \
  'uniform-paused pause work/uniform-paused' \
  'xray-dispatch blocked work/xray-dispatch/.agent-dispatch/t-blocked.json' \
  'xray-dispatch needs_context work/xray-dispatch/.agent-dispatch/t-context.json')"

echo "B7: a run writes nothing (S14)"
assert_eq "B7a: fixture byte-identical" "$(snapshot)" "$BEFORE"

echo "B8: usage"
"$BOARD" --bogus >/dev/null 2>&1; assert_eq "B8a: unknown flag exits 2" "$?" "2"

echo "B11: --write-readme regenerates only the marked block (S12)"
assert_eq "B11a: purpose from the H1 subtitle" "$(row alpha-live .purpose)" '"fixture"'
assert_eq "B11b: purpose from the first paragraph" "$(row romeo-nosub .purpose)" '"Ongoing upkeep of the thing."'
R="$TMP/work/README.md"
outside() { sed '/^<!-- board:begin items -->$/,/^<!-- board:end items -->$/d' "$R"; }
OUT_BEFORE="$(outside)"
"$BOARD" --write-readme >/dev/null 2>&1; rc=$?
assert_eq "B11c: exit 0" "$rc" "0"
assert_eq "B11d: outside the markers untouched" "$(outside)" "$OUT_BEFORE"
block="$(sed -n '/^<!-- board:begin items -->$/,/^<!-- board:end items -->$/p' "$R")"
assert_eq "B11e: header" "$(printf '%s\n' "$block" | grep -m1 '^|')" '| Work item | What it is | Status |'
assert_eq "B11f: item row" "$(printf '%s\n' "$block" | grep 'golf-open')" '| [`golf-open`](golf-open/README.md) | fixture | planning |'
assert_eq "B11g: first-paragraph purpose row" "$(printf '%s\n' "$block" | grep 'romeo-nosub')" '| [`romeo-nosub`](romeo-nosub/README.md) | Ongoing upkeep of the thing. | Standing |'
assert_eq "B11h: pipes escaped" "$(printf '%s\n' "$block" | grep 'sierra-pipe')" '| [`sierra-pipe`](sierra-pipe/README.md) | fixture | a \| b |'
assert_eq "B11i: gitignored and excluded items left out" "$(printf '%s\n' "$block" | grep -c 'papa-local\|quebec-excluded')" "0"
assert_eq "B11j: stale row gone" "$(printf '%s\n' "$block" | grep -c OLDROW)" "0"
assert_eq "B11k: one row per committed item" "$(printf '%s\n' "$block" | grep -c '^| \[')" \
  "$(printf '%s' "$json" | jq '[.[] | select(.item != "papa-local" and .item != "quebec-excluded")] | length')"
first="$(cksum < "$R")"; "$BOARD" --write-readme >/dev/null 2>&1
assert_eq "B11l: idempotent" "$(cksum < "$R")" "$first"
printf '# no markers\n' > "$R"
"$BOARD" --write-readme >/dev/null 2>&1; rc=$?
assert_eq "B11m: missing markers exit 1" "$rc" "1"
assert_eq "B11n: ... and write nothing" "$(cat "$R")" "# no markers"

echo "B13: the column changes when a hitl node appears or the pause is resumed (S7)"
hitl_front golf-open
item uniform-paused '**Status:** paused for me' "$(prec "$LIVE_PID" "" interactive 0)"
json="$("$BOARD" --json 2>/dev/null)"; out="$("$BOARD" 2>/dev/null)"
assert_eq "B13a: golf gains a hitl entry" "$(row golf-open '[.needs_me.hitl, .needs_me.entries[0].pointer]')" \
  '[1,"work/golf-open/plans/01-concept/nodes/08-tickets.md"]'
assert_eq "B13b: golf terminal NEEDS ME 1" "$(printf '%s\n' "$out" | grep '^golf-open ' | tr -s ' ' | cut -d' ' -f1-3)" "golf-open 1 0"
assert_eq "B13c: resumed pause no longer counts" "$(nm uniform-paused)" '[0,0,0,0]'
assert_eq "B13d: resumed terminal NEEDS ME 0" "$(printf '%s\n' "$out" | grep '^uniform-paused ' | tr -s ' ' | cut -d' ' -f1-3)" "uniform-paused 0 0"
assert_eq "B13e: order follows (golf up, uniform down)" "$(printf '%s' "$json" | jq -r '.[].item' | head -5 | tr '\n' ' ')" \
  "golf-open tango-hitl xray-dispatch alpha-live yankee-supervised "
assert_eq "B13f: --needs-me follows" "$("$BOARD" --needs-me 2>/dev/null | cut -d' ' -f1,2 | tr '\n' ' ')" \
  "golf-open hitl tango-hitl hitl xray-dispatch blocked xray-dispatch needs_context "

echo "B14: --html writes a kit page with every row and needs-me entry (S13, S14)"
mkdir -p "$TMP/docs/kit"; cp "$SRC_ROOT"/docs/kit/kit.css "$SRC_ROOT"/docs/kit/kit.js "$TMP/docs/kit/"
json="$("$BOARD" --json 2>/dev/null)"; nmout="$("$BOARD" --needs-me 2>/dev/null)"
pre="$(snapshot | grep -v '\./tmp')"
out="$(cd "$TMP/work" && "$BOARD" --html 2>&1)"; rc=$?
PAGE="$TMP/tmp/board.html"
assert_eq "B14a: exit 0, prints the default path" "$rc $out" "0 $PAGE"
assert_eq "B14b: default path is git-ignored in the template" \
  "$(git -C "$SRC_ROOT" check-ignore -q tmp/board.html && echo ignored)" "ignored"
assert_eq "B14c: writes only the page" "$(snapshot | grep -v '\./tmp')" "$pre"
missing=""; for i in $(printf '%s' "$json" | jq -r '.[].item'); do grep -q "<code>$i</code>" "$PAGE" 2>/dev/null || missing="$missing $i"; done
assert_eq "B14d: every row on the page" "${missing:-none}" "none"
assert_eq "B14e: one items-table row per item, linked to its README" "$(grep -c '^<tr><td><a href="../work/[^"]*/README.md"><code>' "$PAGE" 2>/dev/null)" "$(printf '%s' "$json" | jq length)"
missing=""; while read -r i k p; do grep -q "<td><code>$i</code></td><td>$k</td><td><a href=\"../$p\">" "$PAGE" 2>/dev/null || missing="$missing $i/$k"; done <<EOF
$nmout
EOF
assert_eq "B14f: every needs-me entry on the page, linked" "${missing:-none}" "none"
assert_eq "B14g: page passes check-links" "$("$SRC_ROOT/docs/kit/check-links.sh" "$PAGE" >/dev/null 2>&1; echo $?)" "0"
assert_eq "B14h: kit rules (no style, no extra script)" \
  "$(grep -cE '<style|style=|fill=|stroke=|font-[a-z]+=|<defs' "$PAGE" 2>/dev/null)/$(grep -c '<script' "$PAGE" 2>/dev/null)" "0/1"
assert_eq "B14i: status text kept verbatim" "$(grep -c 'a | b' "$PAGE" 2>/dev/null)" "1"
"$BOARD" --html "$TMP/out/deep/b.html" >/dev/null 2>&1; rc=$?
assert_eq "B14j: explicit path, kit link re-pointed" "$rc $(grep -o 'href="[^"]*kit.css"' "$TMP/out/deep/b.html" 2>/dev/null)" '0 href="../../docs/kit/kit.css"'
assert_eq "B14k: explicit page passes check-links" "$("$SRC_ROOT/docs/kit/check-links.sh" "$TMP/out/deep/b.html" >/dev/null 2>&1; echo $?)" "0"
"$BOARD" --html --json >/dev/null 2>&1; assert_eq "B14l: --html with another output flag exits 2" "$?" "2"

echo "B15: failures are loud (exit 3, stderr), never a silent success"
"$BOARD" --html "$TMP/work/README.md/x.html" >/dev/null 2>&1
assert_eq "B15a: page that cannot be written exits 3" "$?" "3"
mv "$TMP/scripts/fleet.sh" "$TMP/scripts/fleet.sh.real"
printf '#!/bin/sh\nexit 3\n' > "$TMP/scripts/fleet.sh"; chmod +x "$TMP/scripts/fleet.sh"
err="$("$BOARD" --needs-me 2>&1 >/dev/null)"; rc=$?
mv "$TMP/scripts/fleet.sh.real" "$TMP/scripts/fleet.sh"
assert_eq "B15b: failing dispatch-list named on stderr, exit 0" "$rc $(printf '%s\n' "$err" | grep -c 'fleet.sh dispatch-list failed for xray-dispatch')" "0 1"

echo
echo "test-board: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
