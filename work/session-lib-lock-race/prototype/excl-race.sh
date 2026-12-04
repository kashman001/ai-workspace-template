#!/bin/bash
# Primitive check: K processes race to noclobber-create one path; exactly one must win each round.
K="${1:-8}"; R="${2:-300}"; D="$(mktemp -d)"; bad=0
r=0; while [ $r -lt $R ]; do
  rm -f "$D/l" "$D/go" "$D"/w.*
  for k in $(seq 1 $K); do ( while [ ! -e "$D/go" ]; do :; done; set -C; { echo $k > "$D/l"; } 2>/dev/null && : > "$D/w.$k" ) & done
  : > "$D/go"; wait
  n=$(ls "$D"/w.* 2>/dev/null | wc -l | tr -d ' '); [ "$n" = 1 ] || { bad=$((bad+1)); echo "round $r winners=$n"; }
  r=$((r+1)); done
echo "rounds=$R procs=$K rounds_with_winners!=1: $bad"; rm -rf "$D"
