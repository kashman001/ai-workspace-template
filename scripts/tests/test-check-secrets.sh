#!/usr/bin/env bash
# File: scripts/tests/test-check-secrets.sh
# Purpose: check-secrets.sh scans what a checkout changes against its upstream —
#          unpushed commits and uncommitted edits to tracked files — and fails
#          on a finding there; history already on the upstream is not its
#          concern, even in a file the change touches; no gitleaks is a
#          failure, not a pass. Uses the real gitleaks.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }

command -v gitleaks >/dev/null 2>&1 || { echo "SKIP: gitleaks not installed"; exit 77; }

# A GitHub-token-shaped string, assembled so this file holds no match itself.
TOKEN="ghp_""a1B2c3D4e5F6g7H8i9J0""k1L2m3N4o5P6q7R8"

# repo: a checkout of a bare origin, with the check and its lib copied in.
W="$TMP/w"; O="$TMP/origin.git"
g() { git -C "$W" -c user.name=t -c user.email=t@t -c core.hooksPath=/dev/null "$@"; }
git init -q --bare -b main "$O"
mkdir -p "$W/scripts/lib" "$W/work/item"
cp "$SRC_ROOT/scripts/check-secrets.sh" "$W/scripts/"
cp "$SRC_ROOT/scripts/lib/change-base.sh" "$W/scripts/lib/"
cp "$SRC_ROOT/.gitleaks.toml" "$W/" 2>/dev/null || true
printf 'notes\n' > "$W/work/item/handoff.md"
git init -q -b main "$W"; g add -A; g commit -qm init; g remote add origin "$O"; g push -q origin main 2>/dev/null
g fetch -q origin
run() { (bash "$W/scripts/check-secrets.sh" 2>&1); }

echo "S1: nothing changed against origin — pass"
out="$(run)"; rc=$?
assert_eq "S1 exit" "$rc" "0"
assert_contains "S1 scanned nothing" "$out" "scanned 0 changed file(s)"

echo "S2: a clean uncommitted edit — pass"
printf 'notes\nmore notes\n' > "$W/work/item/handoff.md"
out="$(run)"; rc=$?
assert_eq "S2 exit" "$rc" "0"
assert_contains "S2 scanned the file" "$out" "scanned 1 changed file(s)"

echo "S3: a token in an uncommitted edit to a tracked file — fail"
printf 'notes\ntoken: %s\n' "$TOKEN" > "$W/work/item/handoff.md"
out="$(run)"; rc=$?
assert_eq "S3 exit" "$rc" "1"
assert_contains "S3 reports the leak" "$out" "leaks found"

g add -A; out="$(run)"; rc=$?
assert_eq "S3b same edit staged: fail" "$rc" "1"
g reset -q

echo "S4: a token committed but not pushed, then removed from the tree — fail (commit scan)"
g commit -qam "leak"
printf 'notes\n' > "$W/work/item/handoff.md"; g commit -qam "unleak"
out="$(run)"; rc=$?
assert_eq "S4 exit" "$rc" "1"
assert_contains "S4 scanned the commits" "$out" "scanning commits"

echo "S5: the same commits once pushed — not this check's concern, pass"
g push -q origin main 2>/dev/null; g fetch -q origin
out="$(run)"; rc=$?
assert_eq "S5 exit" "$rc" "0"

echo "S7: a token already upstream, file edited elsewhere — only new lines count, pass"
printf 'old: %s\n' "$TOKEN" > "$W/work/item/decisions.md"; g add -A
g -c core.hooksPath=/dev/null commit -qm "old token"; g push -q origin main 2>/dev/null; g fetch -q origin
printf 'old: %s\nclean addition\n' "$TOKEN" > "$W/work/item/decisions.md"
out="$(run)"; rc=$?
assert_eq "S7 exit" "$rc" "0"
g checkout -q -- .

echo "S6: no gitleaks on PATH — fail, not pass"
out="$(PATH="/usr/bin:/bin" bash "$W/scripts/check-secrets.sh" 2>&1)"; rc=$?
assert_eq "S6 exit" "$rc" "1"
assert_contains "S6 says why" "$out" "gitleaks is not installed"

echo; echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
