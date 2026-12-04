#!/usr/bin/env bash
# S8 shape: 3 subshell writers x N increments. Prints "OK" or "LOST seq=<n>" + stderr.
LIB="$1"; N="${2:-20}"; W="${3:-3}"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
REC="$TMP/session-state.json"
. "$LIB"
printf '{"schema":1,"seq":0}\n' > "$REC"
for w in $(seq 1 $W); do
  ( while [ ! -e "$TMP/go" ]; do sleep 0.01; done
    i=0; while [ $i -lt $N ]; do
      session_record_update "$REC" 'true' '.seq += 1' >/dev/null 2>>"$TMP/err.$w" || echo "rc=$? w=$w i=$i" >>"$TMP/bad"
      i=$((i+1)); done ) &
done
: > "$TMP/go"; wait
seq=$(jq -r .seq "$REC"); want=$((N*W))
if [ "$seq" = "$want" ] && [ ! -s "$TMP/bad" ]; then echo OK; else echo "LOST seq=$seq want=$want"; cat "$TMP/bad" "$TMP"/err.* 2>/dev/null; fi
