#!/bin/bash
# crash recovery + paused live owner, against lib $1
LIB="$1"; T="$(mktemp -d)"; REC="$T/session-state.json"; . "$LIB"
printf '{"schema":1,"seq":0}\n' > "$REC"
# writer that blocks inside the critical section (mv shadow) until $T/release exists
hold() { rm -f "$T/in" "$T/release"; ( . "$LIB"; mv() { : > "$T/in"; while [ ! -e "$T/release" ]; do sleep 0.02; done; command mv "$@"; }
           session_record_update "$REC" true '.seq += 1' ) & HP=$!; n=0; while [ ! -e "$T/in" ] && [ $n -lt 150 ]; do sleep 0.02; n=$((n+1)); done; [ -e "$T/in" ] || echo "HOLDER NEVER ENTERED"; }
echo "== crash: kill -9 the holder"
hold; kill -9 $HP; wait $HP 2>/dev/null; ls "$T" | tr '\n' ' '; echo
t0=$(date +%s); SESSION_RECORD_LOCK_WAIT_SECS=4 session_record_update "$REC" true '.seq += 1'; echo "next writer rc=$? secs=$(( $(date +%s)-t0 )) seq=$(jq .seq "$REC") left: $(ls "$T" | tr '\n' ' ')"

echo "== paused live owner, lock aged to 2020"
hold; touch -t 202001010000 "$REC.lock"; kill -STOP $HP
out=$(SESSION_RECORD_LOCK_WAIT_SECS=2 session_record_update "$REC" true '.seq += 1' 2>&1); echo "waiter rc=$? $out"
kill -CONT $HP; : > "$T/release"; wait $HP; echo "owner rc=$? seq=$(jq .seq "$REC") left: $(ls "$T" | tr '\n' ' ')"
rm -rf "$T"
