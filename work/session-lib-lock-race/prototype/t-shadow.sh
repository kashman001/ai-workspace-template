#!/bin/bash
# S8 shape; optional uutils-style non-atomic mkdir shadow (MODE=shadow); optional planted dead-owner lock (MODE=dead)
LIB="$1"; MODE="$2"; N="${3:-20}"; W="${4:-3}"; T="$(mktemp -d)"; REC="$T/session-state.json"
printf '{"schema":1,"seq":0}\n' > "$REC"
if [ "$MODE" = dead ]; then sleep 0 & d=$!; wait $d; printf 'v1 %s %s 1 Thu Jan  1 00:00:00 2020\n' "${HOSTNAME:-localhost}" "$d" > "$REC.lock"; fi
for w in $(seq 1 $W); do
  ( . "$LIB"
    [ "$MODE" = shadow ] && mkdir() { [ -e "$1" ] && return 1; command mkdir "$1" 2>/dev/null || [ -d "$1" ]; }
    while [ ! -e "$T/go" ]; do sleep 0.01; done
    i=0; while [ $i -lt $N ]; do session_record_update "$REC" true '.seq += 1' >/dev/null 2>>"$T/err.$w" || echo "rc=$? w=$w i=$i" >> "$T/bad"; i=$((i+1)); done ) &
done
: > "$T/go"; wait
seq=$(jq -r .seq "$REC"); if [ "$seq" = $((N*W)) ] && [ ! -s "$T/bad" ] && [ -z "$(ls "$T" | grep -E 'lock|tmp')" ]; then echo OK; else echo "FAIL seq=$seq/$((N*W)) refusals=$(cat "$T/bad" 2>/dev/null | wc -l | tr -d ' ') $(cat "$T"/err.* 2>/dev/null | sed 's/.*reason=\([a-z_]*\).*/\1/' | sort | uniq -c | tr '\n' ' ')"; fi
rm -rf "$T"
