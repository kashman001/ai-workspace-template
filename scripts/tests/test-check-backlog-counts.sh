#!/usr/bin/env bash
# File: scripts/tests/test-check-backlog-counts.sh
# Purpose: check-backlog-counts.sh fails when the backlog scorecard disagrees
#          with the cards (the clean-auto-merge case: a card arrives, the number
#          does not move), counts both files, ignores the badges in the rules
#          text, and passes when the template backlog is gone.
set -u
CHECK="$(cd "$(dirname "$0")/.." && pwd)/check-backlog-counts.sh"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }

num()  { printf '<div class="sc"><div class="num">%s</div><div class="lab">%s</div></div>\n' "$2" "$1"; }
card() { printf '<h3><span class="id">%s</span> t\n<span class="sev low">Low</span><span class="status %s">x</span></h3>\n' "$1" "$2"; }
LIVE="$TMP/docs/template-workspace-backlog.html"; ARCH="$TMP/docs/template-workspace-backlog-archive.html"
fixture() { # <resolved number on the scorecard>
  mkdir -p "$TMP/docs"
  { num Open 1; num Resolved "$1"; num Decided 1; num "Won't fix" 0
    echo '<li>badges: <span class="status open">Open</span> <span class="status resolved">Resolved</span></li>'
    card L3 open; } > "$LIVE"
  { card L1 resolved; card L2 resolved; card D1 decided; } > "$ARCH"
}
run() { bash "$CHECK" "$TMP" 2>&1; }

echo "C1: no backlog (adapted workspace) — pass"
out="$(run)"; assert_eq "C1 exit" "$?" "0"

echo "C2: numbers match the cards — pass, bare badges in the rules text not counted"
fixture 2; out="$(run)"; assert_eq "C2 exit" "$?" "0"

echo "C3: a card arrived, the number did not move — fail, says what to set"
card L4 resolved >> "$ARCH"; out="$(run)"; assert_eq "C3 exit" "$?" "1"
assert_contains "C3 names both numbers" "$out" "Resolved: scorecard says 2, cards say 3"

echo "C4: an open card added without the count — fail"
fixture 2; card L5 open >> "$LIVE"; out="$(run)"; assert_eq "C4 exit" "$?" "1"
assert_contains "C4 names Open" "$out" "Open: scorecard says 1, cards say 2"

echo "C5: scorecard number unreadable — fail, not a silent pass"
fixture 2; grep -v Decided "$LIVE" > "$LIVE.t"; mv "$LIVE.t" "$LIVE"
out="$(run)"; assert_eq "C5 exit" "$?" "1"; assert_contains "C5 reason" "$out" "Decided: no scorecard number"

echo "C6: archive missing — fail"
fixture 2; rm "$ARCH"; out="$(run)"; assert_eq "C6 exit" "$?" "1"

echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
