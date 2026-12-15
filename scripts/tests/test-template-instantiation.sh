#!/usr/bin/env bash
# run-checks: tier=docs  (reads real-tree Markdown outside code)
# File: scripts/tests/test-template-instantiation.sh
# Purpose: Clean-room template instantiation test (usage-scenarios Gap 6).
#          Clones the workspace repo into mktemp -d, runs setup.sh and
#          check-workspace-structure.sh, and asserts exit codes + produced
#          structure. Also pins the two doc claims previously caught false
#          (work/usage-scenarios/gaps-and-coverage.md, Gap 6), and that a
#          pruned instance passes check-drift and CI's skip rule (T12). Offline; only
#          committed state is tested — commit before running.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
# run-checks: may-skip-in-ci (template-only fixture; an instance prunes it, template-usage.md §5)
[ -f "$SRC_ROOT/docs/template-usage.md" ] || { echo "SKIP: template-only docs/template-usage.md absent"; exit 77; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
# setup.sh writes per-machine state under $HOME (~/.copilot trust seed) —
# sandbox HOME for every setup.sh run so the test never touches the real one.
SANDBOX_HOME="$TMP/home"; mkdir -p "$SANDBOX_HOME"

PASS=0; FAIL=0
ok()   { PASS=$((PASS+1)); echo "  ok: $1"; }
bad()  { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq() { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }

echo "T1: clean-room clone + setup.sh exits 0 and produces per-user copies"
git clone --quiet "$SRC_ROOT" "$TMP/ws" \
  || { bad "T1a: git clone of template"; echo "passed=$PASS failed=$FAIL"; exit 1; }
cd "$TMP/ws"
out=$(HOME="$SANDBOX_HOME" scripts/setup.sh 2>&1); rc=$?
assert_eq "T1a: setup.sh exit 0" "$rc" "0"
assert_contains "T1b: copilot trust seed skipped (no ~/.copilot)" "$out" "skipping trust seed"
assert_contains "T1c: prune reminder while backlog pair present (L36)" "$out" "template-usage.md §5"
for f in .env .mcp.json .claude/settings.local.json; do
  [ -f "$f" ] && ok "T1: created $f" || bad "T1: missing $f"
done
for l in CLAUDE.md AGENTS.md GEMINI.md repos/README.md; do
  { [ -L "$l" ] && [ -e "$l" ]; } && ok "T1: symlink $l resolves" || bad "T1: symlink $l broken"
done

echo "T2: check-workspace-structure.sh passes in the fresh instantiation"
out=$(scripts/check-workspace-structure.sh 2>&1); rc=$?
assert_eq "T2a: exit 0" "$rc" "0"
assert_contains "T2b: all checks passed" "$out" "All checks passed."

echo "T3: setup.sh is idempotent (second run changes nothing)"
out=$(HOME="$SANDBOX_HOME" scripts/setup.sh 2>&1); rc=$?
assert_eq "T3a: exit 0" "$rc" "0"
case "$out" in *"linked "*|*"created "*) bad "T3b: second run re-created something" ;; \
  *) ok "T3b: no re-links/re-copies" ;; esac
[ ! -e CLAUDE.md.bak ] && ok "T3c: no stray CLAUDE.md.bak" || bad "T3c: stray CLAUDE.md.bak"

echo "T4: setup.sh repairs a symlink flattened to a regular file"
rm CLAUDE.md
echo "flattened by a copy-based template flow" > CLAUDE.md
out=$(HOME="$SANDBOX_HOME" scripts/setup.sh 2>&1); rc=$?
assert_eq "T4a: exit 0" "$rc" "0"
{ [ -L CLAUDE.md ] && [ -e CLAUDE.md ]; } && ok "T4b: CLAUDE.md re-linked" || bad "T4b: CLAUDE.md not re-linked"
[ -f CLAUDE.md.bak ] && ok "T4c: flattened file backed up" || bad "T4c: no CLAUDE.md.bak"
rm -f CLAUDE.md.bak

echo "T5: --clone-repos with a placeholder registry is a no-op, exit 0"
printf '# Repos Registry\n\nNo repos onboarded yet.\n' > docs/repos-registry.md
out=$(HOME="$SANDBOX_HOME" scripts/setup.sh --clone-repos 2>&1); rc=$?
assert_eq "T5a: exit 0" "$rc" "0"
assert_contains "T5b: reports no URLs" "$out" "no clone URLs found"
git checkout --quiet docs/repos-registry.md

echo "T6: doc-accuracy pins for claims previously caught false"
if grep -q "the registry matches the on-disk repos" docs/workspace-structure.md; then
  bad "T6a: workspace-structure.md again claims registry<->disk reconciliation (check-workspace-structure.sh does no such check)"
else
  ok "T6a: no registry<->disk reconciliation claim"
fi
if grep -q "regardless of tier" docs/workspace-structure.md; then
  ok "T6b: --clone-repos tier behavior documented honestly"
else
  bad "T6b: missing note that --clone-repos ignores tiers (it clones every registry URL)"
fi

echo "T7: setup.sh seeds Copilot trustedFolders (JSONC-preserving, idempotent)"
if command -v jq >/dev/null 2>&1; then
  mkdir -p "$SANDBOX_HOME/.copilot"
  printf '// managed by copilot\n{"banner":"never"}\n' > "$SANDBOX_HOME/.copilot/config.json"
  out=$(HOME="$SANDBOX_HOME" scripts/setup.sh 2>&1); rc=$?
  assert_eq "T7a: exit 0" "$rc" "0"
  assert_contains "T7b: reports the seed" "$out" "added workspace to trustedFolders"
  cfg="$(cat "$SANDBOX_HOME/.copilot/config.json")"
  assert_contains "T7c: JSONC comment preserved" "$cfg" "// managed by copilot"
  assert_contains "T7d: existing keys preserved" "$cfg" '"banner"'
  if grep -vE '^[[:space:]]*//' "$SANDBOX_HOME/.copilot/config.json" \
       | jq -e --arg r "$(pwd)" '.trustedFolders | index($r)' >/dev/null 2>&1; then
    ok "T7e: workspace root present in trustedFolders"
  else
    bad "T7e: workspace root missing from trustedFolders"
  fi
  out=$(HOME="$SANDBOX_HOME" scripts/setup.sh 2>&1)
  assert_contains "T7f: second run takes the already-trusted path" "$out" "already in trustedFolders"
else
  echo "  skip: jq not installed"
fi

echo "T8: setup.sh never writes VS Code User settings unattended (non-tty → hint only)"
if command -v python3 >/dev/null 2>&1; then
  for d in "$SANDBOX_HOME/Library/Application Support/Code/User" "$SANDBOX_HOME/.config/Code/User"; do
    mkdir -p "$d"
  done
  out=$(HOME="$SANDBOX_HOME" XDG_CONFIG_HOME= scripts/setup.sh </dev/null 2>&1); rc=$?
  assert_eq "T8a: exit 0" "$rc" "0"
  assert_contains "T8b: prints the hint" "$out" "run scripts/setup-vscode-rules.py"
  n="$(find "$SANDBOX_HOME" -path '*Code/User/settings.json' | wc -l | tr -d ' ')"
  assert_eq "T8c: no settings.json written" "$n" "0"
else
  echo "  skip: python3 not installed"
fi

echo "T9: setup.sh restores a missing required .gitignore rule, idempotently"
grep -v '^work/\*/\.interactive$' .gitignore > .gitignore.new && mv .gitignore.new .gitignore
git check-ignore -q --no-index work/x/.interactive && bad "T9 precondition: rule still present" || ok "T9 precondition: rule removed"
out=$(HOME="$SANDBOX_HOME" scripts/setup.sh </dev/null 2>&1); rc=$?
assert_eq "T9a: exit 0" "$rc" "0"
assert_contains "T9b: announces the added rule" "$out" "work/*/.interactive"
git check-ignore -q --no-index work/x/.interactive && ok "T9c: rule restored" || bad "T9c: rule not restored"
before="$(cat .gitignore)"
HOME="$SANDBOX_HOME" scripts/setup.sh </dev/null >/dev/null 2>&1
assert_eq "T9d: second run leaves .gitignore unchanged" "$(cat .gitignore)" "$before"
out=$(scripts/check-workspace-structure.sh 2>&1); rc=$?
assert_eq "T9e: structure check passes after repair" "$rc" "0"

echo "T10: a rule only in .git/info/exclude is still added to .gitignore (PR #78 review #2)"
grep -v '^work/\*/\.hands-off$' .gitignore > .gitignore.new && mv .gitignore.new .gitignore
printf 'work/*/.hands-off\n' >> "$(git rev-parse --git-dir)/info/exclude"
out=$(HOME="$SANDBOX_HOME" scripts/setup.sh </dev/null 2>&1); rc=$?
assert_eq "T10a: exit 0" "$rc" "0"
grep -qxF 'work/*/.hands-off' .gitignore && ok "T10b: rule written to .gitignore" || bad "T10b: rule not in .gitignore"

echo "T11: a CRLF required-ignores.txt adds nothing to a complete .gitignore (review #9)"
cp scripts/lib/required-ignores.txt "$SANDBOX_HOME/ri.bak"
sed 's/$/\r/' "$SANDBOX_HOME/ri.bak" > scripts/lib/required-ignores.txt
before="$(cat .gitignore)"
HOME="$SANDBOX_HOME" scripts/setup.sh </dev/null >/dev/null 2>&1
assert_eq "T11: .gitignore unchanged" "$(cat .gitignore)" "$before"
cp "$SANDBOX_HOME/ri.bak" scripts/lib/required-ignores.txt

echo "T12: a pruned instance (template-usage.md §5) passes check-drift and CI's skip rule"
PRUNED_RE='docs/template-usage\.md|docs/template-workspace-backlog|work/template-'
git clone --quiet "$SRC_ROOT" "$TMP/pruned" && cd "$TMP/pruned" &&
  git rm -q -r work/*/ docs/template-workspace-backlog*.html docs/template-usage.md && rm -rf work/*/ \
  && ok "T12 precondition: pruned" || bad "T12 precondition: prune failed"
out=$(bash scripts/check-drift.sh 2>&1)
if grep -E "^DRIFT .*($PRUNED_RE)" <<< "$out"; then bad "T12a: check-drift flags a pruned template-only path"
else ok "T12a: check-drift ignores pruned template-only paths"; fi
# Tests whose exit-77 guard names a pruned path skip in every instance; under
# CI=1 run-checks fails such a skip unless the test is marked may-skip-in-ci.
mkdir -p "$TMP/rc/scripts/tests"; n=0
for f in scripts/tests/test-*; do
  grep -q -E "($PRUNED_RE).*exit 77" "$f" && { cp "$f" "$TMP/rc/scripts/tests/"; n=$((n+1)); }
done
[ "$n" -gt 0 ] && ok "T12b: found $n template-only skip guards" || bad "T12b: no template-only skip guards found"
out=$(CI=1 RUN_CHECKS_ROOT="$TMP/rc" bash scripts/run-checks.sh 2>&1); rc=$?
assert_eq "T12c: run-checks CI=1 exit 0 over them" "$rc" "0"
assert_contains "T12d: each one skips" "$out" "0 passed, 0 failed, $n skipped"

echo; echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
