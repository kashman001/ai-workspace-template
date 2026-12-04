#!/usr/bin/env bash
# run-checks: slow
# File: scripts/tests/test-session-lib.sh
# Purpose: Contract of the record helper (scripts/lib/session-lib.sh,
#          `session_record_update`): concurrent writers under the owner-named lock
#          leave exactly one valid record with the exact expected total; a lost
#          compare-and-set race is a silent no-op; a false precondition leaves
#          the record byte-identical; wrong schema / unreadable / empty or
#          invalid filter results are refused with their reason and the record
#          untouched; a lock is reclaimed only from an owner provably dead in
#          this PID namespace, or when it stays ownerless (empty) for 2 s
#          (N1-N19). Runs against a temp directory.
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
no_leftovers() { # no temp file, lock, or reclaim claim beside the record
  if ls "$REC".tmp.* >/dev/null 2>&1; then bad "$1: temp file left behind"
  elif [ -e "$REC.lock" ]; then bad "$1: lock left behind"
  elif ls "$REC".lock.reap.* >/dev/null 2>&1; then bad "$1: reclaim claim left behind"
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

echo "S10: lock — a held lock is waited for; a live owner's lock times out"
MY_START="$(LC_ALL=C TZ=UTC0 ps -o lstart= -p $$ | LC_ALL=C sed 's/^ *//;s/ *$//')"
assert_eq "S10 timezone: start time ignores caller timezone" "$(TZ=GMT+12 _session_ps_start "$$")" "$(_session_ps_start "$$")"
MY_NS="$(readlink /proc/self/ns/pid 2>/dev/null)"; MY_NS="${MY_NS:--}"
LIVE_LINE="v2 ${HOSTNAME:-localhost} $MY_NS $$ 4242 $MY_START"          # a live foreign owner: this test shell
printf '{"schema":1,"seq":1}\n' > "$REC"
printf '%s\n' "$LIVE_LINE" > "$REC.lock"
( sleep 0.5; rm -f "$REC.lock" ) &
session_record_update "$REC" 'true' '.seq += 1'; rc=$?
wait
assert_eq "S10a: waited for release, return 0" "$rc" "0"
assert_eq "S10b: seq == 2"         "$(jq -r '.seq' "$REC")" "2"
no_leftovers "S10e"
printf '%s\n' "$LIVE_LINE" > "$REC.lock"; cp "$REC" "$TMP/before"
out="$(SESSION_RECORD_LOCK_WAIT_SECS=1 session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
rm -f "$REC.lock"
assert_eq       "S10f: live lock beyond the wait → 4" "$rc" "4"
assert_contains "S10g: reason"     "$out" "reason=lock_timeout"
assert_contains "S10g2: owner details" "$out" "owner='$LIVE_LINE' owner alive or unknown"
cmp -s "$REC" "$TMP/before" && ok "S10h: byte-identical" || bad "S10h: record changed"
# The lost race (three flake sightings in S8/S10a): the holder released the
# lock between this writer's failed create and its existence check.
# Deterministic here: the create fails once without creating anything.
( . "$LIB"; _n=0
  _session_excl_create() { case "$1" in *.lock) _n=$((_n+1)); [ "$_n" -gt 1 ] || return 1 ;; esac
    set -C; { printf '%s\n' "$2" > "$1"; } 2>/dev/null; _r=$?; set +C; return $_r; }
  session_record_update "$REC" 'true' '.seq += 1' 2>"$TMP/s10i.err" ); rc=$?
assert_eq       "S10i: lock gone by the existence check → retried, return 0" "$rc" "0"
assert_eq       "S10j: seq == 3"   "$(jq -r '.seq' "$REC")" "3"
no_leftovers "S10k"
# The second lost race (L74): after the holder released, a third writer took
# the lock before this writer's directory check. Deterministic here: the
# create fails once without creating anything, and dirname (called between
# the two checks) plants a live owner's lock, released 0.3 s later.
( . "$LIB"; _n=0
  _session_excl_create() { case "$1" in *.lock) _n=$((_n+1)); [ "$_n" -gt 1 ] || return 1 ;; esac
    set -C; { printf '%s\n' "$2" > "$1"; } 2>/dev/null; _r=$?; set +C; return $_r; }
  dirname() { printf '%s\n' "$LIVE_LINE" > "$REC.lock"; ( sleep 0.3; rm -f "$REC.lock" ) >/dev/null 2>&1 & command dirname "$@"; }
  session_record_update "$REC" 'true' '.seq += 1' 2>"$TMP/s10r.err" ); rc=$?
assert_eq       "S10r: lock re-taken before the path check → waited, return 0" "$rc" "0"
assert_eq       "S10s: seq == 4"   "$(jq -r '.seq' "$REC")" "4"
_i=0; while [ -e "$REC.lock" ] && [ $_i -lt 20 ]; do sleep 0.05; _i=$((_i+1)); done  # planted lock's release, if refused early
no_leftovers "S10t"
t0=$(date +%s)
out="$(session_record_update "$TMP/nodir/session-state.json" 'true' '.seq = 1' 2>&1)"; rc=$?
assert_eq       "S10l: a record whose directory does not exist → 4" "$rc" "4"
assert_contains "S10m: reason"     "$out" "reason=record_unwritable"
[ $(( $(date +%s) - t0 )) -lt 5 ] && ok "S10n: refused at once, not after the lock wait" || bad "S10n: waited for a lock that cannot exist"
cp "$REC" "$TMP/before"
( mv() { echo "mv: simulated rename failure" >&2; return 1; }
  session_record_update "$REC" 'true' '.seq += 1' ) >"$TMP/rename.out" 2>&1; rc=$?
assert_eq       "S10u: rename failure → 4" "$rc" "4"
assert_contains "S10v: underlying rename error" "$(cat "$TMP/rename.out")" "mv: simulated rename failure"
cmp -s "$REC" "$TMP/before" && ok "S10w: record unchanged after rename failure" || bad "S10w: record changed"
no_leftovers "S10x"

# ---- Lock ownership (work/session-lib-lock-race, fix-proposal.md §4 N1-N9;
# N11-N19: work/session-lib-lock-hardening, review follow-ups on PRs #73/#74).
# The lock is a file naming its owner; only the owner unlocks it; it is
# reclaimed only when that owner is provably dead, never by age.
sh -c 'exit 0' & GONE_PID=$!; wait "$GONE_PID"
DEAD_LINE="v2 ${HOSTNAME:-localhost} $MY_NS $GONE_PID 4243 Wed Jan  1 00:00:00 2020"
wait_for() { # <path> [tries of 0.02 s, default 250]; 0 once it exists
  local n=0; while [ ! -e "$1" ] && [ "$n" -lt "${2:-250}" ]; do sleep 0.02; n=$((n+1)); done; [ -e "$1" ]
}
hold() { # background writer that blocks just before its rename until $TMP/release; sets HP
  rm -f "$TMP/in" "$TMP/release"
  ( . "$LIB"
    mv() { : > "$TMP/in"; while [ ! -e "$TMP/release" ]; do sleep 0.02; done; command mv "$@"; }
    session_record_update "$REC" 'true' '.seq += 1' 2>"$TMP/hold.err" ) & HP=$!
  wait_for "$TMP/in" || bad "hold: the holder never entered the critical section"
}

echo "N1: non-atomic mkdir (uutils behaviour) — 3 writers x 20, exact total"
printf '{"schema":1,"seq":0}\n' > "$REC"; rm -f "$TMP/n1.go" "$TMP"/n1.bad
for w in 1 2 3; do
  ( . "$LIB"
    mkdir() { [ -e "$1" ] && return 1; command mkdir "$1" 2>/dev/null || [ -d "$1" ]; }
    wait_for "$TMP/n1.go"
    i=0; while [ $i -lt 20 ]; do
      session_record_update "$REC" 'true' '.seq += 1' >/dev/null 2>>"$TMP/n1.bad" || echo "w=$w i=$i rc=$?" >> "$TMP/n1.bad"
      i=$((i+1)); done ) &
done
: > "$TMP/n1.go"; wait
assert_eq "N1a: seq == 60"         "$(jq -r '.seq' "$REC")" "60"
[ -s "$TMP/n1.bad" ] && bad "N1b: refusals: $(head -3 "$TMP/n1.bad" | tr '\n' ' ')" || ok "N1b: every increment returned 0"
no_leftovers "N1c"

echo "N2: sibling subshells (shared \$\$) write through distinct temp files"
rm -f "$TMP/n2.log"
for w in a b; do
  ( . "$LIB"; mv() { printf '%s\n' "$2" >> "$TMP/n2.log"; command mv "$@"; }
    session_record_update "$REC" 'true' '.seq += 1' )
done
assert_eq "N2a: two distinct temp paths" "$(sort -u "$TMP/n2.log" | wc -l | tr -d ' ')" "2"
grep -qxF "$REC.tmp.$$" "$TMP/n2.log" && bad "N2b: a temp named after the shared \$\$" || ok "N2b: no temp named after the shared \$\$"
no_leftovers "N2c"

echo "N3: a paused live owner keeps its lock however old; the waiter times out"
printf '{"schema":1,"seq":0}\n' > "$REC"
hold; touch -t 202001010000 "$REC.lock"; kill -STOP "$HP"
out="$(SESSION_RECORD_LOCK_WAIT_SECS=2 session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
kill -CONT "$HP"; : > "$TMP/release"; wait "$HP"; hrc=$?
assert_eq       "N3a: waiter → 4"   "$rc" "4"
assert_contains "N3b: reason"       "$out" "reason=lock_timeout"
assert_eq       "N3c: owner → 0"    "$hrc" "0"
assert_eq       "N3d: seq == 1"     "$(jq -r '.seq' "$REC")" "1"
no_leftovers "N3e"

echo "N4: crash recovery — a killed owner's lock is reclaimed at once"
hold; kill -9 "$HP"; wait "$HP" 2>/dev/null
t0=$(date +%s)
SESSION_RECORD_LOCK_WAIT_SECS=3 session_record_update "$REC" 'true' '.seq += 1' 2>"$TMP/n4.err"; rc=$?
assert_eq "N4a: next writer → 0"   "$rc" "0"
[ $(( $(date +%s) - t0 )) -lt 3 ] && ok "N4b: within 3 s" || bad "N4b: took $(( $(date +%s) - t0 )) s"
assert_eq "N4c: seq == 2"          "$(jq -r '.seq' "$REC")" "2"
no_leftovers "N4d"

echo "N5: 5 writers race to reclaim one dead owner's lock — exact total"
printf '{"schema":1,"seq":0}\n' > "$REC"; printf '%s\n' "$DEAD_LINE" > "$REC.lock"
rm -f "$TMP/n5.go" "$TMP/n5.bad"
for w in 1 2 3 4 5; do
  ( . "$LIB"; wait_for "$TMP/n5.go"
    i=0; while [ $i -lt 10 ]; do
      session_record_update "$REC" 'true' '.seq += 1' >/dev/null 2>>"$TMP/n5.bad" || echo "w=$w i=$i rc=$?" >> "$TMP/n5.bad"
      i=$((i+1)); done ) &
done
: > "$TMP/n5.go"; wait
assert_eq "N5a: seq == 50"         "$(jq -r '.seq' "$REC")" "50"
[ -s "$TMP/n5.bad" ] && bad "N5b: refusals: $(head -3 "$TMP/n5.bad" | tr '\n' ' ')" || ok "N5b: every increment returned 0"
rm -f "$REC.lock" "$REC".lock.reap.*   # if red, do not poison later tests
no_leftovers "N5c"

echo "N6: a late reclaimer never removes the newer live lock"
printf '{"schema":1,"seq":0}\n' > "$REC"; printf '%s\n' "$DEAD_LINE" > "$REC.lock"
rm -f "$TMP/n6.judged" "$TMP/n6.go"
( . "$LIB"   # L: stalls right after asking ps about the dead owner (or after date, the age check)
  stall() { [ -e "$TMP/n6.judged" ] && return; : > "$TMP/n6.judged"; while [ ! -e "$TMP/n6.go" ]; do sleep 0.02; done; }
  ps() { command ps "$@"; local r=$?; case " $* " in *" $GONE_PID "*) stall ;; esac; return $r; }
  date() { command date "$@"; stall; }
  session_record_update "$REC" 'true' '.seq += 1' 2>"$TMP/n6.err" ) & LP=$!
if wait_for "$TMP/n6.judged"; then
  hold; live="$(cat "$REC.lock" 2>/dev/null)"
  : > "$TMP/n6.go"; sleep 0.5
  assert_eq "N6a: the holder's lock survives the late reclaimer" "$(cat "$REC.lock" 2>/dev/null)" "$live"
  : > "$TMP/release"; wait "$HP"; assert_eq "N6b: holder → 0" "$?" "0"
else
  bad "N6a: the late reclaimer never judged the dead lock ($(cat "$TMP/n6.err"))"; : > "$TMP/n6.go"
fi
wait "$LP"; assert_eq "N6c: late reclaimer → 0" "$?" "0"
assert_eq "N6d: seq == 2"          "$(jq -r '.seq' "$REC")" "2"
rm -rf "$REC.lock"; no_leftovers "N6e"

echo "N7: a writer whose lock was replaced refuses (lock_lost) and leaves the new lock"
printf '{"schema":1,"seq":0}\n' > "$REC"; cp "$REC" "$TMP/before"
out="$( ( . "$LIB"
  cat() { rm -rf "$REC.lock"; printf '%s\n' "$LIVE_LINE" > "$REC.lock"; command cat "$@"; }
  session_record_update "$REC" 'true' '.seq += 1' ) 2>&1)"; rc=$?
assert_eq       "N7a: → 4"          "$rc" "4"
assert_contains "N7b: reason"       "$out" "reason=lock_lost"
cmp -s "$REC" "$TMP/before" && ok "N7c: record unchanged" || bad "N7c: record changed"
assert_eq       "N7d: foreign lock kept" "$(cat "$REC.lock" 2>/dev/null)" "$LIVE_LINE"
rm -rf "$REC.lock"; no_leftovers "N7e"

echo "N8: an ownerless (empty) lock seen for under 2 s is kept; the writer times out naming it"
: > "$REC.lock"
out="$(SESSION_RECORD_LOCK_WAIT_SECS=1 session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
assert_eq       "N8a: → 4"          "$rc" "4"
assert_contains "N8b: reason"       "$out" "reason=lock_timeout"
assert_contains "N8c: names the lock" "$out" "$REC.lock"
[ -f "$REC.lock" ] && ok "N8d: empty lock still present" || bad "N8d: empty lock removed"
rm -f "$REC.lock"

echo "N13: an empty lock seen for 2 s (creator killed before its owner line) is reclaimed"
: > "$REC.lock"; seq0="$(jq -r '.seq' "$REC")"; t0=$(date +%s)
SESSION_RECORD_LOCK_WAIT_SECS=10 session_record_update "$REC" 'true' '.seq += 1' 2>"$TMP/n13.err"; rc=$?
assert_eq "N13a: → 0"              "$rc" "0"
assert_eq "N13b: seq advanced"     "$(jq -r '.seq' "$REC")" "$((seq0 + 1))"
# ~2 s expected; whole-second clock, so allow slack far below the 10 s budget.
[ $(( $(date +%s) - t0 )) -le 4 ] && ok "N13c: well within the wait" || bad "N13c: took $(( $(date +%s) - t0 )) s"
no_leftovers "N13d"

echo "N14: a leftover empty-lock claim fails closed"
: > "$REC.lock"; : > "$REC.lock.reap.empty"; cp "$REC" "$TMP/before"
out="$(SESSION_RECORD_LOCK_WAIT_SECS=3 session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
assert_eq       "N14a: → 4"         "$rc" "4"
assert_contains "N14b: reason"      "$out" "reason=lock_timeout"
{ [ -f "$REC.lock" ] && [ -f "$REC.lock.reap.empty" ]; } && ok "N14c: lock and claim untouched" || bad "N14c: lock or claim removed"
cmp -s "$REC" "$TMP/before" && ok "N14d: record unchanged" || bad "N14d: record changed"
rm -f "$REC.lock" "$REC.lock.reap.empty"; no_leftovers "N14e"

echo "N15: an empty lock that gains its owner line just before the reclaim is kept"
# The creator writes and accepts its line between the reclaimer's empty check
# and its removal: the removal (rm or rename) must not cost the creator its lock.
printf '{"schema":1,"seq":0}\n' > "$REC"; : > "$REC.lock"; cp "$REC" "$TMP/before"; rm -f "$TMP/n15.hit"
out="$( ( . "$LIB"
  late_line() { local a; for a in "$@"; do
      [ "$a" = "$REC.lock" ] && [ ! -e "$TMP/n15.hit" ] && { : > "$TMP/n15.hit"; printf '%s\n' "$LIVE_LINE" > "$REC.lock"; }
    done; }
  rm() { late_line "$@"; command rm "$@"; }
  mv() { late_line "$@"; command mv "$@"; }
  SESSION_RECORD_LOCK_WAIT_SECS=3 session_record_update "$REC" 'true' '.seq += 1' ) 2>&1)"; rc=$?
[ -e "$TMP/n15.hit" ] && ok "N15a: the reclaim was attempted" || bad "N15a: the empty lock was never reclaimed"
assert_eq       "N15b: → 4"         "$rc" "4"
assert_contains "N15c: reason"      "$out" "reason=lock_timeout"
assert_eq       "N15d: creator's lock kept" "$(cat "$REC.lock" 2>/dev/null)" "$LIVE_LINE"
cmp -s "$REC" "$TMP/before" && ok "N15e: record unchanged" || bad "N15e: record changed"
rm -f "$REC.lock"; no_leftovers "N15f"

echo "N16: an unreadable non-empty lock is not counted as empty"
printf '%s\n' "$LIVE_LINE" > "$REC.lock"; chmod 000 "$REC.lock"; cp "$REC" "$TMP/before"
out="$(SESSION_RECORD_LOCK_WAIT_SECS=3 session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
assert_eq       "N16a: → 4"         "$rc" "4"
assert_contains "N16b: reason"      "$out" "reason=lock_timeout"
[ -s "$REC.lock" ] && ok "N16c: lock kept" || bad "N16c: lock removed"
cmp -s "$REC" "$TMP/before" && ok "N16d: record unchanged" || bad "N16d: record changed"
rm -f "$REC.lock"; no_leftovers "N16e"

echo "N17: an empty lock is still there 1.8 s in, then reclaimed"
: > "$REC.lock"; cp "$REC" "$TMP/before"
( SESSION_RECORD_LOCK_WAIT_SECS=10 session_record_update "$REC" 'true' '.seq += 1' 2>"$TMP/n17.err" ) & WP=$!
sleep 1.8   # catches a threshold cut to ~1.5 s (25 polls); polls run ~0.06 s each
{ [ -f "$REC.lock" ] && [ ! -s "$REC.lock" ]; } && ok "N17a: empty lock kept before 2 s" || bad "N17a: empty lock reclaimed before 2 s"
cmp -s "$REC" "$TMP/before" && ok "N17b: record unchanged before 2 s" || bad "N17b: record changed before 2 s"
wait "$WP"; assert_eq "N17c: then → 0" "$?" "0"
no_leftovers "N17d"

echo "N18: on Linux, an unknown PID namespace never matches (no dead-owner judgement)"
for ns in - '?'; do
  line="v2 ${HOSTNAME:-localhost} $ns $GONE_PID 4246 Wed Jan  1 00:00:00 2020"
  printf '%s\n' "$line" > "$REC.lock"; cp "$REC" "$TMP/before"
  out="$( ( . "$LIB"; OSTYPE=linux-gnu; readlink() { return 1; }
    SESSION_RECORD_LOCK_WAIT_SECS=1 session_record_update "$REC" 'true' '.seq += 1' ) 2>&1)"; rc=$?
  assert_eq       "N18a: owner ns $ns → 4" "$rc" "4"
  assert_eq       "N18b: owner ns $ns lock kept" "$(cat "$REC.lock" 2>/dev/null)" "$line"
  cmp -s "$REC" "$TMP/before" && ok "N18c: owner ns $ns record unchanged" || bad "N18c: owner ns $ns record changed"
  rm -f "$REC.lock"; no_leftovers "N18d: owner ns $ns"
done

echo "N19: a lock found naming this writer (put back by an empty-lock reclaim) is held"
printf '{"schema":1,"seq":0}\n' > "$REC"; rm -f "$REC.lock"
( . "$LIB"   # the first exclusive create "loses", yet the lock ends up with this writer's line
  _session_excl_create() { case "$1" in "$REC.lock") [ -e "$TMP/n19.once" ] || { : > "$TMP/n19.once"; printf '%s\n' "$2" > "$1"; return 1; } ;; esac
    local rc=0; set -C; { printf '%s\n' "$2" > "$1"; } 2>/dev/null || rc=1; set +C; return $rc; }
  SESSION_RECORD_LOCK_WAIT_SECS=2 session_record_update "$REC" 'true' '.seq += 1' 2>"$TMP/n19.err" ); rc=$?
assert_eq "N19a: → 0"              "$rc" "0"
assert_eq "N19b: seq == 1"         "$(jq -r '.seq' "$REC")" "1"
rm -f "$TMP/n19.once"; no_leftovers "N19c"

echo "N9: a leftover reclaim claim fails closed"
printf '%s\n' "$DEAD_LINE" > "$REC.lock"; cp "$REC" "$TMP/before"
claim="$REC.lock.reap.${DEAD_LINE//[^A-Za-z0-9]/_}"; : > "$claim"
out="$(SESSION_RECORD_LOCK_WAIT_SECS=1 session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
assert_eq       "N9a: → 4"          "$rc" "4"
assert_contains "N9b: reason"       "$out" "reason=lock_timeout"
{ [ -f "$REC.lock" ] && [ -f "$claim" ]; } && ok "N9c: lock and claim untouched" || bad "N9c: lock or claim removed"
cmp -s "$REC" "$TMP/before" && ok "N9d: record unchanged" || bad "N9d: record changed"
rm -f "$REC.lock" "$claim"; no_leftovers "N9e"

echo "R1: stale-lock removal failure — refuse without leaving a reclaim claim"
printf '{"schema":1,"seq":0}\n' > "$REC"
printf '%s\n' "$DEAD_LINE" > "$REC.lock"; cp "$REC" "$TMP/before"
out="$( ( . "$LIB"
  rm() {
    for path in "$@"; do [ "$path" = "$REC.lock" ] && return 1; done
    command rm "$@"
  }
  SESSION_RECORD_LOCK_WAIT_SECS=1 session_record_update "$REC" 'true' '.seq += 1' ) 2>&1 )"; rc=$?
assert_eq       "R1a: removal failure → 4" "$rc" "4"
assert_contains "R1b: reason"             "$out" "reason=record_unwritable"
assert_contains "R1c: names the lock"     "$out" "cannot remove stale lock $REC.lock"
[ -f "$REC.lock" ] && ok "R1d: stale lock remains" || bad "R1d: stale lock disappeared"
[ ! -e "$REC.lock.reap.${DEAD_LINE//[^A-Za-z0-9]/_}" ] && ok "R1e: reclaim claim removed" || bad "R1e: reclaim claim left behind"
cmp -s "$REC" "$TMP/before" && ok "R1f: record unchanged" || bad "R1f: record changed"

echo "R2: unsuccessful reclaim retries — wait budget is enforced"
out="$( ( . "$LIB"
  rm() {
    for path in "$@"; do [ "$path" = "$REC.lock" ] && return 0; done
    command rm "$@"
  }
  SESSION_RECORD_LOCK_WAIT_SECS=1 session_record_update "$REC" 'true' '.seq += 1' ) 2>&1 )"; rc=$?
assert_eq       "R2a: exhausted reclaim budget → 4" "$rc" "4"
assert_contains "R2b: reason"             "$out" "reason=lock_timeout"
[ -f "$REC.lock" ] && ok "R2c: stale lock remains" || bad "R2c: stale lock disappeared"
rm -f "$REC.lock"; no_leftovers "R2d"

echo "N11: an owner in another PID namespace is never judged dead, even when ps cannot see it"
# A container sharing the host name (e.g. --network host) and the workspace
# bind mount: its pids are invisible here, which must not read as "dead".
for line in "v2 ${HOSTNAME:-localhost} pid:[1] $GONE_PID 4244 Wed Jan  1 00:00:00 2020" \
            "v1 ${HOSTNAME:-localhost} $GONE_PID 4245 Wed Jan  1 00:00:00 2020"; do
  printf '%s\n' "$line" > "$REC.lock"; cp "$REC" "$TMP/before"
  out="$(SESSION_RECORD_LOCK_WAIT_SECS=1 session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
  assert_eq       "N11a: ${line%% *} foreign-or-unknown owner → 4" "$rc" "4"
  assert_contains "N11b: ${line%% *} reason" "$out" "reason=lock_timeout"
  assert_contains "N11f: ${line%% *} names the lock" "$out" "$REC.lock "
  assert_eq       "N11c: ${line%% *} lock kept" "$(cat "$REC.lock" 2>/dev/null)" "$line"
  cmp -s "$REC" "$TMP/before" && ok "N11d: ${line%% *} record unchanged" || bad "N11d: ${line%% *} record changed"
  rm -f "$REC.lock"; no_leftovers "N11e: ${line%% *}"
done

echo "N12: a legacy lock directory (pre-upgrade mkdir lock) is kept and named in the timeout"
mkdir "$REC.lock"; cp "$REC" "$TMP/before"
out="$(SESSION_RECORD_LOCK_WAIT_SECS=1 session_record_update "$REC" 'true' '.seq += 1' 2>&1)"; rc=$?
assert_eq       "N12a: → 4"         "$rc" "4"
assert_contains "N12b: reason"      "$out" "reason=lock_timeout"
assert_contains "N12c: says legacy directory" "$out" "legacy lock directory"
assert_contains "N12g: names the lock" "$out" "$REC.lock "
[ -d "$REC.lock" ] && ok "N12d: directory kept" || bad "N12d: directory removed"
cmp -s "$REC" "$TMP/before" && ok "N12e: record unchanged" || bad "N12e: record changed"
rmdir "$REC.lock"; no_leftovers "N12f"

echo "N10: ps unusable — the write is refused (lock_unavailable), nothing taken or written"
out="$( ( . "$LIB"; ps() { echo "ps: unsupported option" >&2; return 1; }
  session_record_update "$REC" 'true' '.seq += 1' ) 2>&1)"; rc=$?
assert_eq       "N10a: → 4"         "$rc" "4"
assert_contains "N10b: reason"      "$out" "reason=lock_unavailable"
cmp -s "$REC" "$TMP/before" && ok "N10c: record unchanged" || bad "N10c: record changed"
no_leftovers "N10d"

echo "S11: jq missing — refused before anything is read or written"
mkdir -p "$TMP/bin"
for t in bash sleep mkdir rmdir mv rm cat ls cmp stat date ps sed sh dirname; do p="$(command -v "$t")" && ln -sf "$p" "$TMP/bin/$t"; done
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
