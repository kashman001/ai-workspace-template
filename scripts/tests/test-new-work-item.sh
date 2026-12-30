#!/usr/bin/env bash
# File: scripts/tests/test-new-work-item.sh
# Purpose: Contract of scripts/new-work-item.sh: it writes work/<name>/
#          README.md, next-session.md and handoff.md from the create-work-item
#          templates, with the name, purpose and date filled in literally;
#          the ledger passes check-ledger.py and carries its PURPOSE comment,
#          the launcher carries the START HERE heading check-bookkeeping.sh
#          wants, and board.sh --write-readme registers the item in
#          work/README.md. --plan appends the plan position markers; an
#          existing item exits 1 untouched; a bad name or a missing name
#          exits 2 with nothing written.
#          Self-contained: throwaway workspace in mktemp -d.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; TMP="$(cd "$TMP" && pwd -P)"
trap 'rm -rf "$TMP"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

mkdir -p "$TMP/scripts/lib" "$TMP/skills/create-work-item" "$TMP/work"
cp "$SRC_ROOT/scripts/new-work-item.sh" "$SRC_ROOT/scripts/board.sh" "$SRC_ROOT/scripts/plan.sh" \
   "$SRC_ROOT/scripts/fleet.sh" "$SRC_ROOT/scripts/check-ledger.py" "$TMP/scripts/"
cp "$SRC_ROOT/scripts/lib/session-lib.sh" "$TMP/scripts/lib/"
cp -R "$SRC_ROOT/skills/create-work-item/templates" "$TMP/skills/create-work-item/"
printf '# Work index\n\n<!-- board:begin items -->\n<!-- board:end items -->\n' > "$TMP/work/README.md"
NEW="$TMP/scripts/new-work-item.sh"
W="$TMP/work/alpha"

echo "scaffold with a purpose"
PURPOSE='a & b / c \1 $HOME'
bash "$NEW" alpha --purpose "$PURPOSE" >/dev/null 2>&1; check "exit 0" "[ $? -eq 0 ]"
check "three backbone files" "[ -f '$W/README.md' ] && [ -f '$W/next-session.md' ] && [ -f '$W/handoff.md' ]"
check "README H1 carries name and literal purpose" "[ \"\$(head -1 '$W/README.md')\" = '# alpha — $PURPOSE' ]"
check "README has one Status line and a Created by line" \
  "[ \"\$(grep -c '^\*\*Status:\*\* ' '$W/README.md')\" = 1 ] && grep -q '^Created by:' '$W/README.md'"
check "ledger opens with the PURPOSE comment" "[ \"\$(head -1 '$W/handoff.md')\" = '<!--' ] && grep -q 'PURPOSE:' '$W/handoff.md'"
check "ledger heading is session 1 dated today" \
  "grep -qx '# Session Handoff — 1 ($(date +%F)): work item scaffolded' '$W/handoff.md'"
check "ledger passes check-ledger.py" "python3 '$TMP/scripts/check-ledger.py' '$W' >/dev/null 2>&1"
check "launcher has the START HERE heading" "grep -qE '^#{1,6}[[:space:]].*START HERE' '$W/next-session.md'"
check "no name placeholder left" "! grep -q '<[Pp]roject>' '$W'/*.md"
check "no plan markers by default" "! grep -q 'plan:begin' '$W/next-session.md'"
check "registered in work/README.md" "grep -qF '| [\`alpha\`](alpha/README.md) | $PURPOSE |' '$TMP/work/README.md'"

echo "--plan, no purpose"
bash "$NEW" beta --plan >/dev/null 2>&1; check "exit 0" "[ $? -eq 0 ]"
check "plan markers appended" "grep -q '^<!-- plan:begin position -->' '$TMP/work/beta/next-session.md' && grep -q '^<!-- plan:end position -->' '$TMP/work/beta/next-session.md'"
check "purpose placeholder kept" "grep -q '^# beta — <one-line what-it-is>' '$TMP/work/beta/README.md'"

echo "refusals"
before="$(cat "$W/README.md")"
bash "$NEW" alpha >/dev/null 2>&1; check "existing item exits 1" "[ $? -eq 1 ]"
check "existing item untouched" "[ \"\$(cat '$W/README.md')\" = \"\$before\" ]"
bash "$NEW" 'bad name' >/dev/null 2>&1; check "bad name exits 2" "[ $? -eq 2 ]"
check "bad name wrote nothing" "[ ! -e '$TMP/work/bad name' ]"
bash "$NEW" >/dev/null 2>&1; check "missing name exits 2" "[ $? -eq 2 ]"
bash "$NEW" gamma --purpose "$(printf 'two\nlines')" >/dev/null 2>&1; check "multi-line purpose exits 2" "[ $? -eq 2 ] && [ ! -e '$TMP/work/gamma' ]"

echo "PASS: $PASS  FAIL: $FAIL"
[ "$FAIL" -eq 0 ]
