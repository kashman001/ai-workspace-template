#!/usr/bin/env bash
# run-checks: tier=docs  (reads real-tree Markdown outside code)
# File: scripts/tests/test-inbox.sh
# Purpose: Contract of scripts/inbox.sh (work/concurrent-sessions spec S1-S3,
#          S10, S12; ticket 02): `add` writes one well-formed entry file,
#          parallel adds never collide, `done`/`decline` close and move an
#          entry, an unclosed entry stays pending, a worktree writes to the
#          main checkout's inbox, the temp file name is git-ignored, and
#          `--help` and docs/inbox.md name the same verbs; `brief` prints
#          the advisory helper rules and `helper` makes a detached helper
#          worktree under .worktrees/ (S6, S11; ticket 03); the rollover
#          skill carries the inbox step and steer rule, and the docs list
#          register's inbox line (S4, S5, S12; ticket 04).
#          Self-contained: throwaway `git init` sandbox + worktree in mktemp -d.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; TMP="$(cd "$TMP" && pwd -P)"
MAIN="$TMP/main"; WT="$TMP/wt"
HWT="$MAIN/.worktrees/helper-demo"
trap 'git -C "$MAIN" worktree remove --force "$WT" >/dev/null 2>&1; git -C "$MAIN" worktree remove --force "$HWT" >/dev/null 2>&1; rm -rf "$TMP"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }
assert_absent()   { case "$2" in *"$3"*) bad "$1 (found [$3])" ;; *) ok "$1" ;; esac; }

# Sandbox workspace: the script, the real .gitignore, one work item.
mkdir -p "$MAIN/scripts" "$MAIN/work/demo"
[ -f "$SRC_ROOT/scripts/inbox.sh" ] && cp "$SRC_ROOT/scripts/inbox.sh" "$MAIN/scripts/"
cp "$SRC_ROOT/.gitignore" "$MAIN/.gitignore"
echo demo > "$MAIN/work/demo/README.md"
git -C "$MAIN" init -q -b main
git -C "$MAIN" -c user.name=t -c user.email=t@t add -A
git -C "$MAIN" -c user.name=t -c user.email=t@t commit -qm init
INBOX="$MAIN/scripts/inbox.sh"
BOX="$MAIN/work/demo/inbox"

# One known session; clear any runtime ids the caller's shell carries.
run() {
  env -u CODEX_THREAD_ID -u COPILOT_AGENT_SESSION_ID -u OPENCODE_SESSION_ID \
    CLAUDE_CODE_SESSION_ID="${SID:-696beffa-1111-2222-3333-444455556666}" bash "$@"
}
pending() { ls "$BOX" 2>/dev/null | grep -c '\.md$'; }

echo "I1: add writes one well-formed file (S1)"
out=$(cd "$MAIN" && run "$INBOX" add --project demo --kind steer "Skip the HTML twin this session." 2>&1); rc=$?
assert_eq "I1a: exit 0" "$rc" "0"
assert_eq "I1b: exactly one entry" "$(pending)" "1"
f="$(ls "$BOX"/*.md 2>/dev/null | head -1)"; id="$(basename "${f:-x}" .md)"
[[ "$id" =~ ^[0-9]{8}T[0-9]{6}Z-696beffa-[0-9a-f]{4}$ ]] && ok "I1c: id is <UTC>-<sid8>-<hex4> ($id)" || bad "I1c: id shape ($id)"
assert_eq "I1d: line 1 kind" "$(sed -n 1p "$f" 2>/dev/null)" "kind: steer"
assert_eq "I1e: line 2 from" "$(sed -n 2p "$f" 2>/dev/null)" "from: claude-696beffa"
[[ "$(sed -n 3p "$f" 2>/dev/null)" =~ ^created:\ [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$ ]] && ok "I1f: line 3 created (ISO UTC)" || bad "I1f: created line"
assert_eq "I1g: line 4 blank" "$(sed -n 4p "$f" 2>/dev/null)" ""
assert_eq "I1h: line 5 text" "$(sed -n 5p "$f" 2>/dev/null)" "Skip the HTML twin this session."
assert_contains "I1i: add prints the id" "$out" "$id"
assert_eq "I1j: no temp file left behind" "$(ls -A "$BOX" | grep -c '^\.tmp-')" "0"
out=$(cd "$MAIN" && run "$INBOX" add --project demo --kind bogus "x" 2>&1); rc=$?
assert_eq "I1k: unknown kind exits 2" "$rc" "2"
out=$(cd "$MAIN" && run "$INBOX" add --project nosuch --kind note "x" 2>&1); rc=$?
assert_eq "I1l: unknown work item exits 3" "$rc" "3"
assert_eq "I1m: refusals wrote nothing" "$(pending)" "1"
rm -f "$BOX"/*.md

echo "I2: 20 parallel adds from one session in one second give 20 files (S1)"
pids=""
for i in $(seq 1 20); do
  (cd "$MAIN" && INBOX_NOW=20261117T221504Z run "$INBOX" add --project demo --kind note "parallel $i" >/dev/null 2>&1) & pids="$pids $!"
done
wait $pids
assert_eq "I2a: 20 distinct entry files" "$(pending)" "20"
assert_eq "I2b: all share the forced second" "$(ls "$BOX" | grep -c '^20261117T221504Z-696beffa-')" "20"
assert_eq "I2c: every text landed once" "$(cat "$BOX"/*.md | grep -c '^parallel [0-9]*$')" "20"
assert_eq "I2d: no temp file left behind" "$(ls -A "$BOX" | grep -c '^\.tmp-')" "0"
a=$(cd "$MAIN" && INBOX_NOW=20261117T230000Z run "$INBOX" add --project demo --kind note "one" 2>/dev/null)
b=$(cd "$MAIN" && INBOX_NOW=20261117T230000Z run "$INBOX" add --project demo --kind note "two" 2>/dev/null)
[ -n "$a" ] && [ "$a" != "$b" ] && ok "I2e: two sequential adds in one second get different ids" || bad "I2e: ids [$a] [$b]"
rm -f "$BOX"/*.md

echo "I3: list is oldest first; done moves an entry out of list (S2)"
old=$(cd "$MAIN" && INBOX_NOW=20261117T100000Z run "$INBOX" add --project demo --kind review "older entry" 2>/dev/null)
new=$(cd "$MAIN" && INBOX_NOW=20261117T120000Z run "$INBOX" add --project demo --kind steer "newer entry" 2>/dev/null)
l=$(cd "$MAIN" && run "$INBOX" list --project demo 2>/dev/null)
assert_contains "I3a: list shows the older id" "$l" "$old"
assert_contains "I3b: list shows the entry text" "$l" "newer entry"
first=$(printf '%s\n' "$l" | grep -oE '[0-9]{8}T[0-9]{6}Z-[a-z0-9]+-[0-9a-f]{4}' | head -1)
assert_eq "I3c: oldest first" "$first" "$old"
assert_eq "I3d: count = 2" "$(cd "$MAIN" && run "$INBOX" count --project demo 2>/dev/null)" "2"
out=$(cd "$MAIN" && run "$INBOX" done --project demo "$old" --session 7 --note "folded into launcher" 2>&1); rc=$?
assert_eq "I3e: done exits 0" "$rc" "0"
[ -f "$BOX/done/$old.md" ] && [ ! -f "$BOX/$old.md" ] && ok "I3f: entry moved to inbox/done/" || bad "I3f: entry not moved"
assert_eq "I3g: done line appended" "$(tail -1 "$BOX/done/$old.md" 2>/dev/null)" "done: #7 — folded into launcher"
l=$(cd "$MAIN" && run "$INBOX" list --project demo 2>/dev/null)
assert_absent "I3h: list drops the done entry" "$l" "$old"
assert_contains "I3i: list keeps the pending entry" "$l" "$new"
la=$(cd "$MAIN" && run "$INBOX" list --project demo --all 2>/dev/null)
assert_contains "I3j: list --all still shows the done entry" "$la" "$old"
assert_contains "I3k: list --all shows its disposition" "$la" "done: #7 — folded into launcher"
assert_eq "I3l: count = 1" "$(cd "$MAIN" && run "$INBOX" count --project demo 2>/dev/null)" "1"
out=$(cd "$MAIN" && run "$INBOX" decline --project demo "$new" --session 7 --note "out of scope" 2>&1); rc=$?
assert_eq "I3m: decline exits 0" "$rc" "0"
assert_eq "I3n: declined line appended" "$(tail -1 "$BOX/done/$new.md" 2>/dev/null)" "declined: #7 — out of scope"
assert_eq "I3o: count = 0" "$(cd "$MAIN" && run "$INBOX" count --project demo 2>/dev/null)" "0"
out=$(cd "$MAIN" && run "$INBOX" done --project demo "$old" --session 7 --note "again" 2>&1); rc=$?
assert_eq "I3p: done on a closed/unknown id exits 3" "$rc" "3"
out=$(cd "$MAIN" && run "$INBOX" done --project demo "$old" --session 7 2>&1); rc=$?
assert_eq "I3q: done without --note exits 2" "$rc" "2"
# A move that fails leaves the entry untouched, so a retry adds one line, not two.
e=$(cd "$MAIN" && run "$INBOX" add --project demo --kind note "retry me" 2>/dev/null)
before=$(cksum < "$BOX/$e.md"); chmod 555 "$BOX/done"
out=$(cd "$MAIN" && run "$INBOX" done --project demo "$e" --session 7 --note "first" 2>&1); rc=$?
chmod 755 "$BOX/done"
assert_eq "I3r: done whose move fails exits 4" "$rc" "4"
assert_eq "I3s: and leaves the pending entry unchanged" "$(cksum < "$BOX/$e.md" 2>/dev/null)" "$before"
(cd "$MAIN" && run "$INBOX" done --project demo "$e" --session 7 --note "second" >/dev/null 2>&1)
assert_eq "I3t: the retry leaves exactly one disposition line" "$(grep -c '^done: ' "$BOX/done/$e.md" 2>/dev/null)" "1"
rm -rf "$BOX"

echo "I4: an entry nobody closed is listed again (S3)"
id=$(cd "$MAIN" && run "$INBOX" add --project demo --kind steer "not handled yet" 2>/dev/null)
l1=$(cd "$MAIN" && run "$INBOX" list --project demo 2>/dev/null)
l2=$(cd "$MAIN" && run "$INBOX" list --project demo 2>/dev/null)
assert_contains "I4a: first list shows it" "$l1" "$id"
assert_contains "I4b: second list still shows it" "$l2" "$id"
assert_eq "I4c: listing does not move it" "$(pending)" "1"
rm -rf "$BOX"

echo "I5: run from a worktree, the entry lands in the main checkout (S2)"
git -C "$MAIN" worktree add -q --detach "$WT" >/dev/null 2>&1 || bad "I5: cannot create worktree"
out=$(cd "$WT" && run "$WT/scripts/inbox.sh" add --project demo --kind review "from the worktree" 2>&1); rc=$?
assert_eq "I5a: exit 0" "$rc" "0"
assert_eq "I5b: entry in the main checkout's inbox" "$(cat "$BOX"/*.md 2>/dev/null | tail -1)" "from the worktree"
[ ! -d "$WT/work/demo/inbox" ] && ok "I5c: nothing written in the worktree" || bad "I5c: worktree has an inbox"

echo "I6: the add temp file name is git-ignored (S10)"
grep -q '\.tmp-' "$INBOX" 2>/dev/null && ok "I6a: script writes .tmp-<id>.md temp files" || bad "I6a: no .tmp- temp name in script"
git -C "$MAIN" check-ignore -q "work/demo/inbox/.tmp-20261117T221504Z-696beffa-0f0f.md" \
  && ok "I6b: check-ignore matches a temp file" || bad "I6b: temp file not ignored"
git -C "$MAIN" check-ignore -q "work/demo/inbox/20261117T221504Z-696beffa-0f0f.md" \
  && bad "I6c: a real entry is ignored" || ok "I6c: a real entry is tracked"

echo "I7: --help names every verb; docs/inbox.md names every verb --help lists (S12)"
h=$(run "$INBOX" --help 2>&1); rc=$?
assert_eq "I7a: --help exits 0" "$rc" "0"
for v in add list done decline count brief helper; do assert_contains "I7b: --help names $v" "$h" "$v"; done
verbs=$(printf '%s\n' "$h" | sed -nE 's/^  scripts\/inbox\.sh ([a-z]+).*/\1/p' | sort -u)
[ -n "$verbs" ] && ok "I7c: --help has a USAGE verb list" || bad "I7c: no verb lines in --help"
DOC="$SRC_ROOT/docs/inbox.md"
[ -f "$DOC" ] && ok "I7d: docs/inbox.md exists" || bad "I7d: docs/inbox.md missing"
for v in $verbs; do
  grep -q "inbox\.sh $v" "$DOC" 2>/dev/null && ok "I7e: docs/inbox.md shows inbox.sh $v" || bad "I7e: docs/inbox.md lacks inbox.sh $v"
done
out=$(run "$INBOX" frobnicate 2>&1); rc=$?
assert_eq "I7f: unknown verb exits 2" "$rc" "2"

echo "I8: the docs index the inbox (S12)"
grep -q '(inbox.md)' "$SRC_ROOT/docs/README.md" && ok "I8a: docs/README.md links inbox.md" || bad "I8a: docs/README.md"
grep -q 'inbox\.sh' "$SRC_ROOT/docs/workspace-structure.md" && ok "I8b: workspace-structure.md lists scripts/inbox.sh" || bad "I8b: workspace-structure.md"
sed -n '/^## Required and optional files/,/^## /p' "$SRC_ROOT/docs/work-directory-conventions.md" | grep -q '`inbox/`' \
  && ok "I8c: work-directory-conventions.md lists inbox/" || bad "I8c: work-directory-conventions.md"

echo "I9: brief prints the advisory helper rules (S6)"
b=$(cd "$MAIN" && run "$INBOX" brief demo 2>&1); rc=$?
assert_eq "I9a: brief exits 0" "$rc" "0"
assert_contains "I9b: names the item" "$b" "helper on demo"
assert_contains "I9c: names inbox.sh add" "$b" "inbox.sh add"
assert_contains "I9d: names inbox.sh helper" "$b" "inbox.sh helper"
assert_contains "I9e: says the rules are advisory" "$b" "advisory"
assert_contains "I9f: states the Gemini limit" "$b" "Gemini helper next to a Gemini owner"
assert_contains "I9g: do not follow the launcher" "$b" "next-session.md"
assert_contains "I9h: check the loop with supervised" "$b" "context-budget.sh supervised --project demo"
assert_eq "I9i: --project form prints the same text" "$(cd "$MAIN" && run "$INBOX" brief --project demo 2>&1)" "$b"
out=$(cd "$MAIN" && run "$INBOX" brief nosuch 2>&1); rc=$?
assert_eq "I9j: brief on an unknown item exits 3" "$rc" "3"
n=$(grep -c 'Gemini helper next to a Gemini owner' "$INBOX" 2>/dev/null)
assert_eq "I9k: the brief text lives in one place in the script" "$n" "1"

echo "I10: helper makes a worktree detached at the main checkout's HEAD (S11)"
H0=$(git -C "$MAIN" rev-parse HEAD)
out=$(cd "$MAIN" && run "$INBOX" helper demo 2>&1); rc=$?
assert_eq "I10a: helper exits 0" "$rc" "0"
[ -d "$HWT" ] && ok "I10b: worktree at .worktrees/helper-demo/" || bad "I10b: no worktree at $HWT"
assert_eq "I10c: worktree HEAD = main HEAD" "$(git -C "$HWT" rev-parse HEAD 2>/dev/null)" "$H0"
git -C "$HWT" symbolic-ref -q HEAD >/dev/null 2>&1 && bad "I10d: worktree is on a branch" || ok "I10d: worktree HEAD is detached"
assert_contains "I10e: prints the path" "$out" "$HWT"
assert_contains "I10f: prints the brief" "$out" "advisory"
assert_eq "I10g: main checkout does not see the worktree" "$(git -C "$MAIN" status --porcelain | grep -c worktrees)" "0"

echo "I11: a file written in the helper worktree stays out of the main checkout (S11)"
echo scratch > "$HWT/helper-scratch.txt"
[ ! -e "$MAIN/helper-scratch.txt" ] && ok "I11a: not in the main checkout" || bad "I11a: leaked into main"
rm -f "$HWT/helper-scratch.txt"

echo "I12: inbox.sh add inside the helper worktree lands in the main inbox (S2, S11)"
out=$(cd "$HWT" && run "$HWT/scripts/inbox.sh" add --project demo --kind note "from the helper" 2>&1); rc=$?
assert_eq "I12a: add exits 0" "$rc" "0"
grep -lq 'from the helper' "$BOX"/*.md 2>/dev/null && ok "I12b: entry in the main checkout's inbox" || bad "I12b: entry not in main inbox"
[ ! -d "$HWT/work/demo/inbox" ] && ok "I12c: nothing written in the helper worktree" || bad "I12c: helper worktree has an inbox"
rm -rf "$BOX"

echo "I13: helper again moves a clean worktree to HEAD, keeps a dirty one (S11)"
echo two > "$MAIN/work/demo/second.md"
git -C "$MAIN" -c user.name=t -c user.email=t@t add -A
git -C "$MAIN" -c user.name=t -c user.email=t@t commit -qm second
H1=$(git -C "$MAIN" rev-parse HEAD)
out=$(cd "$MAIN" && run "$INBOX" helper demo 2>&1); rc=$?
assert_eq "I13a: second helper exits 0" "$rc" "0"
assert_eq "I13b: clean worktree moved to the new HEAD" "$(git -C "$HWT" rev-parse HEAD 2>/dev/null)" "$H1"
echo "my edit" >> "$HWT/work/demo/README.md"
echo three > "$MAIN/work/demo/third.md"
git -C "$MAIN" -c user.name=t -c user.email=t@t add -A
git -C "$MAIN" -c user.name=t -c user.email=t@t commit -qm third
out=$(cd "$MAIN" && run "$INBOX" helper demo 2>&1); rc=$?
assert_eq "I13c: helper with local changes exits 0" "$rc" "0"
assert_eq "I13d: the local change is kept" "$(tail -1 "$HWT/work/demo/README.md" 2>/dev/null)" "my edit"
assert_eq "I13e: the dirty worktree is not moved" "$(git -C "$HWT" rev-parse HEAD 2>/dev/null)" "$H1"
assert_contains "I13f: says it left the changes alone" "$out" "local changes"
assert_contains "I13g: still prints the brief" "$out" "advisory"

echo "I14: helper worktrees are git-ignored (S11)"
git -C "$MAIN" check-ignore -q ".worktrees/helper-x/" && ok "I14a: check-ignore matches .worktrees/helper-x/ (sandbox)" || bad "I14a: .worktrees/ not ignored"
git -C "$SRC_ROOT" check-ignore -q --no-index ".worktrees/helper-x/" && ok "I14b: check-ignore matches .worktrees/helper-x/ (repo)" || bad "I14b: repo .gitignore lacks .worktrees/"

echo "I15: docs and context point to the brief and the helper (S6, S12)"
grep -q '^## Starting a helper' "$DOC" 2>/dev/null && ok "I15a: docs/inbox.md has Starting a helper" || bad "I15a: no Starting a helper section"
grep -qi 'advisory' "$DOC" 2>/dev/null && ok "I15b: docs/inbox.md says advisory" || bad "I15b: no advisory limit"
grep -q 'Gemini' "$DOC" 2>/dev/null && ok "I15c: docs/inbox.md states the Gemini limit" || bad "I15c: no Gemini limit"
grep -q 'inbox\.sh brief' "$SRC_ROOT/CONTEXT.md" && ok "I15d: CONTEXT.md points to inbox.sh brief" || bad "I15d: CONTEXT.md lacks the pointer"
sed -n '/^## `work\/`/,/^---/p' "$SRC_ROOT/docs/workspace-structure.md" | grep -q 'inbox/' \
  && ok "I15e: workspace-structure.md work/ layout lists inbox/" || bad "I15e: work/ layout lacks inbox/"

echo "I16: the rollover skill's launcher template carries the inbox step and the steer rule (S4, S5, S12)"
SKILL="$SRC_ROOT/skills/session-rollover/SKILL.md"
# Step 5's START HERE bullet: register, then the inbox step right after it.
fa=$(sed -n '/^   - \*\*>>> START HERE <<<\*\*/,/^   [^ -]/p' "$SKILL")
reg=$(printf '%s\n' "$fa" | grep -n 'context-budget.sh register --project <project>' | head -1 | cut -d: -f1)
ibx=$(printf '%s\n' "$fa" | grep -n 'scripts/inbox.sh list --project <project>' | head -1 | cut -d: -f1)
[ -n "$reg" ] && [ -n "$ibx" ] && [ "$ibx" -gt "$reg" ] \
  && ok "I16a: START HERE runs inbox.sh list after register" || bad "I16a: START HERE lacks the inbox step after register (reg=$reg inbox=$ibx)"
printf '%s\n' "$fa" | grep -qi 'never skip' && ok "I16b: the inbox step is never skippable" || bad "I16b: inbox step not marked never-skip"
printf '%s\n' "$fa" | grep -q 'before the rest of START HERE' && ok "I16c: handled before START HERE" || bad "I16c: no START HERE ordering"
flat=$(tr -s ' \n' '  ' < "$SKILL")
printf '%s' "$flat" | grep -q 'pending `steer` overrides START HERE' && ok "I16d: SKILL.md says a pending steer overrides START HERE" || bad "I16d: no steer-overrides-launcher rule"
printf '%s' "$flat" | grep -q 'inbox entry this session closed and its disposition' && ok "I16e: ledger guidance asks for closed entries and dispositions" || bad "I16e: ledger guidance lacks inbox dispositions"
grep -q '^## What the loop does with entries' "$DOC" 2>/dev/null && ok "I16f: docs/inbox.md has What the loop does with entries" || bad "I16f: no loop section"
grep -q 'inbox: pending=' "$SRC_ROOT/docs/context-budget.md" && ok "I16g: docs/context-budget.md lists register's inbox line" || bad "I16g: context-budget.md lacks inbox: pending="

echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
