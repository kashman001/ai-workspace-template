#!/usr/bin/env bash
# File: scripts/tests/test-check-bookkeeping.sh
# Purpose: check-bookkeeping.sh holds only the bookkeeping files a change
#          touches to their format: a touched launcher needs START HERE; a
#          touched decisions.md may add only dated note headings and remove
#          none (an in-place heading edit is allowed). Untouched legacy files
#          pass. CHANGE_BASE (as CI sets it) picks the base with no remote.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }

W="$TMP/w"; O="$TMP/origin.git"
g() { git -C "$W" -c user.name=t -c user.email=t@t -c core.hooksPath=/dev/null "$@"; }
mkdir -p "$W/scripts/lib" "$W/work/a" "$W/work/old" "$W/work/a/sub"
cp "$SRC_ROOT/scripts/check-bookkeeping.sh" "$W/scripts/"
cp "$SRC_ROOT/scripts/lib/change-base.sh" "$W/scripts/lib/"
printf '# Next\n\n## >>> START HERE <<< — First actions\n\n1. go\n' > "$W/work/a/next-session.md"
printf '# Next\n\nno heading here\n' > "$W/work/old/next-session.md"   # legacy, never touched
printf '# Decisions\n\n## 2026-12-01 — First\n**Chose:** a\n\n## 2026-12-02 — Second\n**Chose:** b\n' > "$W/work/a/decisions.md"
git init -q --bare -b main "$O"; git init -q -b main "$W"; g add -A; g commit -qm init
g remote add origin "$O"; g push -q origin main 2>/dev/null; g fetch -q origin
INIT="$(g rev-parse HEAD)"
run() { (bash "$W/scripts/check-bookkeeping.sh" 2>&1); }
reset() { g checkout -q -- . ; g clean -qfd work; }

echo "B1: nothing changed — pass (the untouched legacy launcher is not checked)"
out="$(run)"; rc=$?
assert_eq "B1 exit" "$rc" "0"; assert_contains "B1 checked none" "$out" "checked 0"

echo "B2: launcher edited, START HERE kept — pass"
printf '\n2. more\n' >> "$W/work/a/next-session.md"
out="$(run)"; rc=$?; assert_eq "B2 exit" "$rc" "0"; reset

echo "B3: launcher edited, START HERE lost — fail"
printf '# Next\n\n## First actions\n' > "$W/work/a/next-session.md"
out="$(run)"; rc=$?; assert_eq "B3 exit" "$rc" "1"; assert_contains "B3 says why" "$out" "no START HERE heading"; reset

echo "B4: legacy launcher touched — now held to the rule"
printf 'edit\n' >> "$W/work/old/next-session.md"
out="$(run)"; rc=$?; assert_eq "B4 exit" "$rc" "1"; reset

echo "B5: dated note appended — pass"
printf '\n## 2026-12-14 — Third\n**Chose:** c\n' >> "$W/work/a/decisions.md"
out="$(run)"; rc=$?; assert_eq "B5 exit" "$rc" "0"; reset

echo "B6: undated note heading appended — fail"
printf '\n## Third thoughts\n**Chose:** c\n' >> "$W/work/a/decisions.md"
out="$(run)"; rc=$?; assert_eq "B6 exit" "$rc" "1"; assert_contains "B6 names it" "$out" "without a leading date: ## Third thoughts"; reset

echo "B7: a note heading deleted — fail"
printf '# Decisions\n\n## 2026-12-02 — Second\n**Chose:** b\n' > "$W/work/a/decisions.md"
out="$(run)"; rc=$?; assert_eq "B7 exit" "$rc" "1"; assert_contains "B7 names it" "$out" "note heading removed"; reset

echo "B8: a note heading's text fixed in place (same date) — pass"
sed -i.bak 's/— First$/— First (typo fixed)/' "$W/work/a/decisions.md"; rm -f "$W/work/a/decisions.md.bak"
out="$(run)"; rc=$?; assert_eq "B8 exit" "$rc" "0"; reset

echo "B9: a nested look-alike is not bookkeeping — not checked"
mkdir -p "$W/work/a/sub"; printf 'no heading\n' > "$W/work/a/sub/next-session.md"; g add -A
out="$(run)"; rc=$?; assert_eq "B9 exit" "$rc" "0"; g rm -q --cached work/a/sub/next-session.md; reset

echo "B10: no remote, CHANGE_BASE set (as in CI) — committed changes since it are checked"
printf '# Next\n' > "$W/work/a/next-session.md"; g commit -qam "drop START HERE"
g remote remove origin
out="$(bash "$W/scripts/check-bookkeeping.sh" 2>&1)"; rc=$?
assert_eq "B10a without CHANGE_BASE: base is HEAD, nothing to check" "$rc" "0"
out="$(CHANGE_BASE="$INIT" bash "$W/scripts/check-bookkeeping.sh" 2>&1)"; rc=$?
assert_eq "B10b with CHANGE_BASE: caught" "$rc" "1"

echo; echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
