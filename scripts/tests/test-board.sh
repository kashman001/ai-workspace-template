#!/usr/bin/env bash
# File: scripts/tests/test-board.sh
# Purpose: Contract of scripts/board.sh (work/workspace-board spec S1-S5, S11,
#          S14; ticket 02): one row per work item directory with status (the
#          README's `**Status:**` line, `—` when missing), live owner
#          (`<runtime> <seq>` or `none`, liveness checked, never the recorded
#          pid alone) and loop `y`/`n` (a stale supervisor pid is `n`);
#          `--json` gives the same rows per the spec's row model; a run leaves
#          every file byte-identical.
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

snapshot() { (cd "$TMP" && find . -type f | LC_ALL=C sort | while read -r f; do cksum "$f"; done; find . | LC_ALL=C sort); }
BEFORE="$(snapshot)"

echo "B1: --json is a valid array, one row per item directory (S1, S11)"
json="$("$BOARD" --json 2>&1)"; rc=$?
assert_eq "B1a: exit 0" "$rc" "0"
printf '%s' "$json" | jq -e 'type == "array"' >/dev/null 2>&1 && ok "B1b: valid JSON array" || bad "B1b: not a JSON array: $json"
assert_eq "B1c: items, sorted, index file not a row" \
  "$(printf '%s' "$json" | jq -r '.[].item' 2>/dev/null | tr '\n' ' ')" \
  "alpha-live bravo-dead charlie-stale delta-recycled echo-norecord foxtrot-nostatus "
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

echo "B5: row model carries the later fields as null (S11)"
assert_eq "B5a: keys" "$(row alpha-live 'keys')" \
  '["created_by","inbox","item","loop","needs_me","owner","plan","purpose","started","status"]'
assert_eq "B5b: later fields null" \
  "$(row alpha-live '[.purpose, .created_by, .started, .plan, .needs_me, .inbox, .loop.worktree, .loop.branch, .loop.ahead]')" \
  '[null,null,null,null,null,null,null,null,null]'

echo "B6: terminal rows match --json (S1, S11)"
out="$("$BOARD" 2>&1)"; rc=$?
assert_eq "B6a: exit 0" "$rc" "0"
want="$(printf '%s' "$json" | jq -r '.[] | [.item,
    (if .loop.live then "y" else "n" end),
    (if .owner.live then "\(.owner.runtime) \(.owner.seq)" else "none" end),
    .status] | @tsv' 2>/dev/null | while IFS="$(printf '\t')" read -r i l o s; do printf '%-24s %-4s %-12s %s\n' "$i" "$l" "$o" "$s"; done)"
assert_eq "B6b: body rows = json rows" "$(printf '%s\n' "$out" | sed 1d)" "$want"
assert_eq "B6c: header" "$(printf '%s\n' "$out" | sed -n 1p)" "$(printf '%-24s %-4s %-12s %s' ITEM LOOP OWNER STATUS)"
assert_eq "B6d: alpha row" "$(printf '%s\n' "$out" | grep '^alpha-live ' | tr -s ' ')" "alpha-live y claude 7 active — tracer"
assert_eq "B6e: charlie row" "$(printf '%s\n' "$out" | grep '^charlie-stale ' | tr -s ' ')" "charlie-stale n none looping"
assert_eq "B6f: foxtrot row" "$(printf '%s\n' "$out" | grep '^foxtrot-nostatus ' | tr -s ' ')" "foxtrot-nostatus n none —"

echo "B7: a run writes nothing (S14)"
assert_eq "B7a: fixture byte-identical" "$(snapshot)" "$BEFORE"

echo "B8: usage"
"$BOARD" --bogus >/dev/null 2>&1; assert_eq "B8a: unknown flag exits 2" "$?" "2"

echo
echo "test-board: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
