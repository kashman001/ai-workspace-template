#!/usr/bin/env bash
# run-checks: slow
# File: scripts/tests/test-session-lib.sh
# Purpose: Contract of the record helper (scripts/lib/session-lib.sh,
#          `session_record_update`): concurrent writers under the mkdir lock
#          leave exactly one valid record with the exact expected total; a lost
#          compare-and-set race is a silent no-op; a false precondition leaves
#          the record byte-identical; wrong schema / unreadable / empty or
#          invalid filter results are refused with their reason and the record
#          untouched; a stale lock is reclaimed. Runs against a temp directory.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LIB="$SRC_ROOT/scripts/lib/session-lib.sh"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
REC="$TMP/session-state.json"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }
no_leftovers() { # no temp file, no lock dir beside the record
  if ls "$REC".tmp.* >/dev/null 2>&1; then bad "$1: temp file left behind"
  elif [ -e "$REC.lock" ]; then bad "$1: lock left behind"
  else ok "$1: no temp file or lock left"; fi
}

[ -f "$LIB" ] || { echo "FAIL: $LIB does not exist" >&2; exit 1; }
. "$LIB"

echo "S1: usage — fewer than three arguments returns 3"
session_record_update "$REC" 'true' 2>/dev/null; assert_eq "S1a: two args" "$?" "3"

echo "S2: absent record — a write creates it as schema 1 with the block"
rm -f "$REC"
session_record_update "$REC" '.seq == null' '.seq = $n' --argjson n 7; rc=$?
assert_eq "S2a: return 0"          "$rc" "0"
assert_eq "S2b: schema"            "$(jq -r '.schema' "$REC")" "1"
assert_eq "S2c: seq"               "$(jq -r '.seq' "$REC")" "7"
no_leftovers "S2d"

echo "S3: precondition false — return 1, silent, record byte-identical"
cp "$REC" "$TMP/before"
out="$(session_record_update "$REC" '.seq == null' '.seq = 99' 2>&1)"; rc=$?
assert_eq "S3a: return 1"          "$rc" "1"
assert_eq "S3b: nothing printed"   "$out" ""
cmp -s "$REC" "$TMP/before" && ok "S3c: byte-identical" || bad "S3c: record changed"
no_leftovers "S3d"

echo "S4: a block writer — session block written, other blocks kept, values via --arg"
session_record_update "$REC" '.seq == 7' \
  '.session = {seq: .seq, runtime: $rt, session_id: $sid}' --arg rt claude --arg sid abc; rc=$?
assert_eq "S4a: return 0"          "$rc" "0"
assert_eq "S4b: session.runtime"   "$(jq -r '.session.runtime' "$REC")" "claude"
assert_eq "S4c: seq kept"          "$(jq -r '.seq' "$REC")" "7"

echo "S5: wrong schema — return 4, reason=schema_mismatch, record untouched"
printf '{"schema":2,"seq":7}\n' > "$REC"; cp "$REC" "$TMP/before"
out="$(session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
assert_eq       "S5a: return 4"    "$rc" "4"
assert_contains "S5b: reason"      "$out" "reason=schema_mismatch"
cmp -s "$REC" "$TMP/before" && ok "S5c: byte-identical" || bad "S5c: record changed"
printf '{"seq":7}\n' > "$REC"
out="$(session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
assert_eq       "S5d: no schema field is a mismatch" "$rc" "4"
assert_contains "S5e: reason"      "$out" "reason=schema_mismatch"

echo "S6: unreadable record — reason=record_unreadable, record untouched"
printf 'not json\n' > "$REC"; cp "$REC" "$TMP/before"
out="$(session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
assert_eq       "S6a: return 4"    "$rc" "4"
assert_contains "S6b: reason"      "$out" "reason=record_unreadable"
cmp -s "$REC" "$TMP/before" && ok "S6c: byte-identical" || bad "S6c: record changed"
printf '[1,2]\n' > "$REC"
out="$(session_record_update "$REC" 'true' '.seq += 1' 2>&1)"
assert_contains "S6d: not an object" "$out" "reason=record_unreadable"
: > "$REC"
out="$(session_record_update "$REC" 'true' '.seq += 1' 2>&1)"
assert_contains "S6e: empty file"  "$out" "reason=record_unreadable"
printf '{"schema":1,"seq":7}\n' > "$REC"; chmod 000 "$REC"
out="$(session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
chmod 644 "$REC"
if [ "$(id -u)" = "0" ]; then ok "S6f: skipped (root reads anything)"
else assert_contains "S6f: unreadable file" "$out" "reason=record_unreadable"; fi
no_leftovers "S6g"

echo "S7: empty or invalid filter result — refused, record untouched"
printf '{"schema":1,"seq":7}\n' > "$REC"; cp "$REC" "$TMP/before"
out="$(session_record_update "$REC" 'true' 'empty' 2>&1)"; rc=$?
assert_eq       "S7a: empty → 4"   "$rc" "4"
assert_contains "S7b: reason"      "$out" "reason=filter_empty"
out="$(session_record_update "$REC" 'true' '.seq' 2>&1)"; rc=$?
assert_eq       "S7c: scalar → 4"  "$rc" "4"
assert_contains "S7d: reason"      "$out" "reason=filter_invalid"
out="$(session_record_update "$REC" 'true' '.seq +' 2>&1)"; rc=$?
assert_eq       "S7e: jq error → 4" "$rc" "4"
assert_contains "S7f: reason"      "$out" "reason=filter_invalid"
out="$(session_record_update "$REC" 'true' '., .' 2>&1)"
assert_contains "S7g: two values"  "$out" "reason=filter_invalid"
out="$(session_record_update "$REC" 'true' '.schema = 2' 2>&1)"
assert_contains "S7h: schema changed" "$out" "reason=filter_invalid"
out="$(session_record_update "$REC" '.seq ==' '.seq += 1' 2>&1)"; rc=$?
assert_eq       "S7i: bad precondition → 4" "$rc" "4"
assert_contains "S7j: reason"      "$out" "reason=precondition_invalid"
cmp -s "$REC" "$TMP/before" && ok "S7k: byte-identical after all refusals" || bad "S7k: record changed"
no_leftovers "S7l"

echo "S8: race — 3 concurrent writers x 20 increments each, one valid record, exact total"
printf '{"schema":1,"seq":0,"chain":{"used":0}}\n' > "$REC"
rm -f "$TMP/race.go"
race_failures=$FAIL
race_pids=()
for w in 1 2 3; do
  ( . "$LIB"
    rmdir() {
      local result mt now
      if [ "${FUNCNAME[1]:-}" = "_session_record_lock" ]; then
        mt="$(stat -f%m "$1" 2>/dev/null || stat -c%Y "$1" 2>/dev/null)" || mt=unknown
        now="$(date +%s)"
        command rmdir "$@"; result=$?
        printf 'stale-reclaim writer=%s now=%s lock_mtime=%s rmdir_rc=%s\n' "$w" "$now" "$mt" "$result" >> "$TMP/race.$w.trace"
        return "$result"
      fi
      command rmdir "$@"
    }
    while [ ! -e "$TMP/race.go" ]; do sleep 0.01; done   # start barrier: all writers contend at once
    i=0; while [ $i -lt 20 ]; do
      session_record_update "$REC" 'true' '.seq += 1' >/dev/null 2> "$TMP/race.$w.$i.stderr"; rc=$?
      printf 'writer=%s iteration=%s rc=%s\n' "$w" "$i" "$rc" >> "$TMP/race.$w.results"
      i=$((i+1)); done ) &
  race_pids+=("$!")
done
: > "$TMP/race.go"
race_workers_ok=1
for w in 1 2 3; do
  wait "${race_pids[$((w-1))]}"; rc=$?
  printf 'writer=%s process_rc=%s\n' "$w" "$rc" > "$TMP/race.$w.process"
  [ "$rc" -eq 0 ] || race_workers_ok=0
done
if [ "$race_workers_ok" -eq 1 ] && ! grep -h -v ' rc=0$' "$TMP"/race.*.results | grep -q .; then
  ok "S8a: every increment returned 0"
else
  bad "S8a: a writer or increment failed"
fi
jq -e 'type=="object"' "$REC" >/dev/null 2>&1 && ok "S8b: one valid JSON record" || bad "S8b: record is not valid JSON"
assert_eq "S8c: seq == 60"         "$(jq -r '.seq' "$REC")" "60"
assert_eq "S8d: other block kept"  "$(jq -r '.chain.used' "$REC")" "0"
no_leftovers "S8e"
if [ "$FAIL" -gt "$race_failures" ]; then
  for w in 1 2 3; do
    echo "S8 diagnostics: writer $w results:"
    cat "$TMP/race.$w.process"
    cat "$TMP/race.$w.results" 2>/dev/null || echo "no results"
    for err in "$TMP"/race."$w".*.stderr; do
      [ -s "$err" ] || continue
      echo "S8 diagnostics: ${err##*/}:"
      cat "$err"
    done
    echo "S8 diagnostics: writer $w stale reclaim attempts:"
    cat "$TMP/race.$w.trace" 2>/dev/null || echo "none recorded"
  done
fi

echo "S9: compare-and-set race — two writers on the same precondition, exactly one wins"
printf '{"schema":1,"seq":0}\n' > "$REC"
for w in a b; do
  ( . "$LIB"; session_record_update "$REC" '.seq == 0' '.seq = 1 | .launch = {by: $w}' --arg w "$w"
    echo "$?" > "$TMP/cas.$w" ) &
done
wait
codes="$(cat "$TMP/cas.a" "$TMP/cas.b" | sort | tr '\n' ' ')"
assert_eq "S9a: one 0 and one 1"   "$codes" "0 1 "
assert_eq "S9b: seq == 1"          "$(jq -r '.seq' "$REC")" "1"
winner="$(jq -r '.launch.by' "$REC")"
assert_eq "S9c: winner is the one that returned 0" "$(cat "$TMP/cas.$winner")" "0"

echo "S10: lock — a held lock is waited for; a stale lock is reclaimed; timeout is refused"
printf '{"schema":1,"seq":1}\n' > "$REC"
mkdir "$REC.lock"
( sleep 0.5; rmdir "$REC.lock" ) &
session_record_update "$REC" 'true' '.seq += 1'; rc=$?
wait
assert_eq "S10a: waited for release, return 0" "$rc" "0"
assert_eq "S10b: seq == 2"         "$(jq -r '.seq' "$REC")" "2"
mkdir "$REC.lock"; touch -t 202001010000 "$REC.lock"
session_record_update "$REC" 'true' '.seq += 1'; rc=$?
assert_eq "S10c: stale lock reclaimed, return 0" "$rc" "0"
assert_eq "S10d: seq == 3"         "$(jq -r '.seq' "$REC")" "3"
no_leftovers "S10e"
mkdir "$REC.lock"; cp "$REC" "$TMP/before"
out="$(SESSION_RECORD_LOCK_WAIT_SECS=1 session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
rmdir "$REC.lock"
assert_eq       "S10f: live lock beyond the wait → 4" "$rc" "4"
assert_contains "S10g: reason"     "$out" "reason=lock_timeout"
assert_contains "S10g2: lock age details" "$out" "stale_after=10s"
cmp -s "$REC" "$TMP/before" && ok "S10h: byte-identical" || bad "S10h: record changed"
# The lost race (three flake sightings in S8/S10a): the holder released the
# lock between this writer's failed mkdir and its `-d` check. Deterministic
# here: a mkdir shadow fails once without creating anything, then defers.
( . "$LIB"; _n=0
  mkdir() { _n=$((_n+1)); [ "$_n" -gt 1 ] || return 1; command mkdir "$@"; }
  session_record_update "$REC" 'true' '.seq += 1' 2>"$TMP/s10i.err" ); rc=$?
assert_eq       "S10i: lock gone by the existence check → retried, return 0" "$rc" "0"
assert_eq       "S10j: seq == 4"   "$(jq -r '.seq' "$REC")" "4"
no_leftovers "S10k"
# The second lost race (L74): after the holder released, a third writer took
# the lock before this writer's "nothing else sits at the lock path" check, so
# a live lock directory read as an unwritable path. Deterministic here: mkdir
# fails once without creating anything, and dirname (called between the two
# checks) plants the lock, released 0.3 s later.
( . "$LIB"; _n=0
  mkdir() { _n=$((_n+1)); [ "$_n" -gt 1 ] || return 1; command mkdir "$@"; }
  dirname() { command mkdir "$REC.lock"; ( sleep 0.3; rmdir "$REC.lock" ) >/dev/null 2>&1 & command dirname "$@"; }
  session_record_update "$REC" 'true' '.seq += 1' 2>"$TMP/s10r.err" ); rc=$?
assert_eq       "S10r: lock re-taken before the path check → waited, return 0" "$rc" "0"
assert_eq       "S10s: seq == 5"   "$(jq -r '.seq' "$REC")" "5"
_i=0; while [ -d "$REC.lock" ] && [ $_i -lt 20 ]; do sleep 0.05; _i=$((_i+1)); done  # planted lock's release, if refused early
no_leftovers "S10t"
t0=$(date +%s)
out="$(session_record_update "$TMP/nodir/session-state.json" 'true' '.seq = 1' 2>&1)"; rc=$?
assert_eq       "S10l: a record whose directory does not exist → 4" "$rc" "4"
assert_contains "S10m: reason"     "$out" "reason=record_unwritable"
[ $(( $(date +%s) - t0 )) -lt 5 ] && ok "S10n: refused at once, not after the lock wait" || bad "S10n: waited for a lock that cannot exist"
touch "$REC.lock"; cp "$REC" "$TMP/before"
out="$(session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
rm -f "$REC.lock"
assert_eq       "S10o: a file at the lock path → 4" "$rc" "4"
assert_contains "S10p: reason"     "$out" "reason=record_unwritable"
cmp -s "$REC" "$TMP/before" && ok "S10q: byte-identical" || bad "S10q: record changed"
( mv() { echo "mv: simulated rename failure" >&2; return 1; }
  session_record_update "$REC" 'true' '.seq += 1' ) >"$TMP/rename.out" 2>&1; rc=$?
assert_eq       "S10u: rename failure → 4" "$rc" "4"
assert_contains "S10v: underlying rename error" "$(cat "$TMP/rename.out")" "mv: simulated rename failure"
cmp -s "$REC" "$TMP/before" && ok "S10w: record unchanged after rename failure" || bad "S10w: record changed"
no_leftovers "S10x"

echo "S11: jq missing — refused before anything is read or written"
mkdir -p "$TMP/bin"
for t in bash sleep mkdir rmdir mv rm cat ls cmp stat date; do p="$(command -v "$t")" && ln -sf "$p" "$TMP/bin/$t"; done
cp "$REC" "$TMP/before"
out="$( (PATH="$TMP/bin"; hash -r; session_record_update "$REC" 'true' '.seq += 1') 2>&1 )"; rc=$?
assert_eq       "S11a: return 4"   "$rc" "4"
assert_contains "S11b: reason"     "$out" "reason=jq_missing"
cmp -s "$REC" "$TMP/before" && ok "S11c: byte-identical" || bad "S11c: record changed"

# ---- Readers (ticket 01, work/session-management-followups): the owner is
# the record's `session` block; alive while its pid runs and was started when
# `pid_start` says; a pid-less block falls back to its artifact's age.
LIVE_PID=$$
LIVE_START="$(ps -o lstart= -p "$LIVE_PID" | sed 's/^ *//;s/ *$//')"
sh -c 'exit 0' & DEAD_PID=$!; wait "$DEAD_PID"
OREC="$TMP/owner-record.json"
owner_json() { # $1=pid ("" = none) $2=pid_start $3=artifact $4=ended json
  jq -n --arg pid "$1" --arg ps "$2" --arg af "$3" --argjson ended "$4" \
    '{seq:4, runtime:"claude", session_id:"sid-o", artifact:$af, ended:$ended}
     + (if $pid == "" then {} else {pid:($pid|tonumber), pid_start:$ps} end)'
}

echo "O1: session_record_owner — absent, unreadable, or ownerless record -> 1, nothing printed"
rm -f "$OREC"
out="$(session_record_owner "$OREC" 2>&1)"; rc=$?
assert_eq "O1a: absent -> 1" "$rc" "1"; assert_eq "O1b: silent" "$out" ""
echo 'not json' > "$OREC"
out="$(session_record_owner "$OREC" 2>&1)"; rc=$?
assert_eq "O1c: unreadable -> 1" "$rc" "1"; assert_eq "O1d: silent" "$out" ""
echo '{"schema":1,"seq":3,"session":null}' > "$OREC"
session_record_owner "$OREC" >/dev/null 2>&1; assert_eq "O1e: session null -> 1" "$?" "1"
jq -n --argjson s "$(owner_json "$LIVE_PID" "$LIVE_START" "$TMP/none" '{"at":"2026-09-22T01:00:00Z","door":"stop"}')" \
  '{schema:1, seq:4, session:$s}' > "$OREC"
session_record_owner "$OREC" >/dev/null 2>&1; assert_eq "O1f: ended owner -> 1" "$?" "1"

echo "O2: session_record_owner — an open session block is printed as JSON"
jq -n --argjson s "$(owner_json "$LIVE_PID" "$LIVE_START" "$TMP/none" null)" \
  '{schema:1, seq:4, session:$s}' > "$OREC"
out="$(session_record_owner "$OREC")"; rc=$?
assert_eq "O2a: return 0" "$rc" "0"
assert_eq "O2b: the block" "$(printf '%s' "$out" | jq -r '.session_id')" "sid-o"

echo "O3: session_owner_live — pid rule"
session_owner_live "$(owner_json "$LIVE_PID" "$LIVE_START" "$TMP/none" null)"; assert_eq "O3a: live pid + matching start -> 0" "$?" "0"
session_owner_live "$(owner_json "$DEAD_PID" "$LIVE_START" "$TMP/none" null)"; assert_eq "O3b: dead pid -> 1" "$?" "1"
session_owner_live "$(owner_json "$LIVE_PID" "Mon Jan  1 00:00:00 2001" "$TMP/none" null)"; assert_eq "O3c: recycled pid (start differs) -> 1" "$?" "1"
session_owner_live "$(owner_json "$LIVE_PID" "$LIVE_START" "$TMP/none" '{"at":"x","door":"stop"}')"; assert_eq "O3d: ended -> 1 even with a live pid" "$?" "1"

echo "O4: session_owner_live — no pid falls back to the artifact's age against the stale window"
echo hi > "$TMP/fresh.jsonl"
echo hi > "$TMP/old.jsonl"; touch -t 202601010000 "$TMP/old.jsonl"
session_owner_live "$(owner_json "" "" "$TMP/fresh.jsonl" null)" 10800; assert_eq "O4a: fresh artifact -> 0" "$?" "0"
session_owner_live "$(owner_json "" "" "$TMP/old.jsonl" null)" 10800;   assert_eq "O4b: stale artifact -> 1" "$?" "1"
session_owner_live "$(owner_json "" "" "$TMP/missing.jsonl" null)" 10800; assert_eq "O4c: no artifact -> 1" "$?" "1"
session_owner_live "$(owner_json "" "" "$TMP/fresh.jsonl" null)"; assert_eq "O4d: default window (3 h) -> 0" "$?" "0"

echo
echo "test-session-lib: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
