#!/usr/bin/env bash
# File: scripts/tests/test-commit-msg-hook.sh
# Purpose: Tests for scripts/git-hooks/commit-msg: a warning, never a refusal,
#          for a commit message with no Decision: line.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
HOOK="$SRC_ROOT/scripts/git-hooks/commit-msg"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
# t <label> <warn|quiet> <message>
t() {
  local out rc got
  printf '%b' "$3" > "$TMP/msg"; out="$("$HOOK" "$TMP/msg" 2>&1)"; rc=$?
  case "$out" in *"no Decision: line"*) got=warn ;; "") got=quiet ;; *) got="[$out]" ;; esac
  [ "$rc" = 0 ] && [ "$got" = "$2" ] && ok "$1" || bad "$1 (want $2 rc=0, got $got rc=$rc)"
}
[ -x "$HOOK" ] && ok "hook is executable" || bad "hook missing or not executable"
t "no trailer warns"                 warn  'Fix a thing\n\nBody.\n'
t "a trailer is quiet"               quiet 'Fix a thing\n\nDecision: smaller option.\n'
t "a commented-out trailer warns"    warn  'Fix a thing\n\n# Decision: x\n'
t "an empty trailer warns"           warn  'Fix a thing\n\nDecision:   \n'
t "text below the scissors is not the message" warn 'Fix\n\n# ------------------------ >8 ------------------------\nDecision: in the diff\n'
t "a merge is quiet"                 quiet 'Merge pull request #1 from a/b\n'
t "a revert is quiet"                quiet 'Revert "x"\n\nThis reverts commit abc.\n'
t "fixup! is quiet"                  quiet 'fixup! Fix a thing\n'
t "work-item bookkeeping is quiet"   quiet 'work(item): ledger\n'
# Through git: the commit lands.
G="$TMP/r"; git init -q "$G"; mkdir -p "$G/h"; cp "$HOOK" "$G/h/commit-msg" 2>/dev/null
out="$(git -C "$G" -c core.hooksPath=h -c user.name=t -c user.email=t@t commit --allow-empty -m 'No trailer' 2>&1)"; rc=$?
[ "$rc" = 0 ] && ok "git commit still lands" || bad "git commit refused: $out"
case "$out" in *"no Decision: line"*) ok "git shows the warning" ;; *) bad "git shows no warning: $out" ;; esac
echo; echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
