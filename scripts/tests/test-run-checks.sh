#!/usr/bin/env bash
# File: scripts/tests/test-run-checks.sh
# Purpose: run-checks.sh contract — finds every scripts/tests/test-* suite and
#          scripts/check-* script under RUN_CHECKS_ROOT, runs each with the
#          right interpreter (exec bit not needed), prints one line per check
#          plus a total, exits 0 only when nothing failed. Exit 77 is a skip
#          with a reason locally, but a FAIL under CI unless the check carries
#          `# run-checks: may-skip-in-ci`; `# run-checks: slow` drops a check
#          from --fast. --tier light|docs|full runs the checks tagged
#          `# run-checks: tier=<t>` at or below that tier (untagged = full;
#          light ⊂ docs ⊂ full). Without --tier: CI runs full; locally the
#          tier is what ci-change-scope.sh --checkout says. --all is full.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
RC="$SRC_ROOT/scripts/run-checks.sh"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }
assert_absent()   { case "$2" in *"$3"*) bad "$1 (found [$3])" ;; *) ok "$1" ;; esac; }

# fixture <dir>: a workspace root with one check of each kind.
fixture() {
  mkdir -p "$1/scripts/tests"
  printf '#!/usr/bin/env bash\necho fine\n' > "$1/scripts/tests/test-pass.sh"
  printf '#!/usr/bin/env bash\necho fine\n' > "$1/scripts/tests/test-noexec.sh"
  printf 'import sys\nprint("py ok")\nsys.exit(0)\n' > "$1/scripts/tests/test-py.py"
  printf '#!/usr/bin/env bash\n# run-checks: slow\necho slow ok\n' > "$1/scripts/tests/test-slow.sh"
  printf '#!/usr/bin/env bash\necho fine\n' > "$1/scripts/check-ok.sh"
  chmod +x "$1/scripts/tests/test-pass.sh" "$1/scripts/tests/test-slow.sh" "$1/scripts/check-ok.sh"
  chmod -x "$1/scripts/tests/test-noexec.sh" "$1/scripts/tests/test-py.py"
}

echo "R1: all pass — one PASS line per check, a total, exit 0"
fixture "$TMP/a"
out="$(RUN_CHECKS_ROOT="$TMP/a" bash "$RC" 2>&1)"; rc=$?
assert_eq "R1 exit" "$rc" "0"
for n in test-pass.sh test-noexec.sh test-py.py test-slow.sh check-ok.sh; do
  assert_contains "R1 PASS $n" "$out" "PASS  $n"
done
assert_contains "R1 total" "$out" "5 passed, 0 failed, 0 skipped"

echo "R2: one failing check — FAIL line with its output tail, others still run, exit 1"
fixture "$TMP/b"
printf '#!/usr/bin/env bash\necho "boom: widget missing" >&2\nexit 3\n' > "$TMP/b/scripts/tests/test-fail.sh"
out="$(RUN_CHECKS_ROOT="$TMP/b" bash "$RC" 2>&1)"; rc=$?
assert_eq "R2 exit" "$rc" "1"
assert_contains "R2 FAIL line" "$out" "FAIL  test-fail.sh"
assert_contains "R2 exit code shown" "$out" "rc=3"
assert_contains "R2 output tail shown" "$out" "boom: widget missing"
assert_contains "R2 later checks still run" "$out" "PASS  test-slow.sh"
assert_contains "R2 total" "$out" "5 passed, 1 failed, 0 skipped"

echo "R2b: failing check output is complete, including multiline diagnostics"
{
  printf '#!/usr/bin/env bash\n'
  printf 'echo "  FAIL: first assertion"\necho "writer 1: rc=4"\necho "reason=lock_timeout"\n'
  printf 'echo "  FAIL: second assertion"\n'
  printf 'echo "filler"\n%.0s' {1..25}
  printf 'exit 1\n'
} > "$TMP/b/scripts/tests/test-fail.sh"
out="$(RUN_CHECKS_ROOT="$TMP/b" bash "$RC" 2>&1)"; rc=$?
assert_eq "R2b exit" "$rc" "1"
assert_contains "R2b first assertion" "$out" "FAIL: first assertion"
assert_contains "R2b writer status" "$out" "writer 1: rc=4"
assert_contains "R2b refusal reason" "$out" "reason=lock_timeout"
assert_contains "R2b second assertion" "$out" "FAIL: second assertion"
assert_contains "R2b output tail" "$out" "filler"

echo "R3: exit 77 is a skip with the last output line as reason, and does not fail the run"
fixture "$TMP/c"
printf '#!/usr/bin/env bash\necho "probing"\necho "no claude CLI on PATH"\nexit 77\n' > "$TMP/c/scripts/tests/test-skip.sh"
out="$(env -u CI RUN_CHECKS_ROOT="$TMP/c" bash "$RC" 2>&1)"; rc=$?
assert_eq "R3 exit" "$rc" "0"
assert_contains "R3 SKIP line with reason" "$out" "SKIP  test-skip.sh"
assert_contains "R3 reason" "$out" "no claude CLI on PATH"
assert_contains "R3 total" "$out" "5 passed, 0 failed, 1 skipped"

echo "R3b: under CI a skip fails the run, unless the check is marked may-skip-in-ci"
out="$(CI=true RUN_CHECKS_ROOT="$TMP/c" bash "$RC" 2>&1)"; rc=$?
assert_eq "R3b unmarked skip in CI: exit" "$rc" "1"
assert_contains "R3b FAIL line names the skip" "$out" "FAIL  test-skip.sh  (skipped in CI"
assert_contains "R3b reason still shown" "$out" "no claude CLI on PATH"
assert_contains "R3b total" "$out" "5 passed, 1 failed, 0 skipped"
printf '#!/usr/bin/env bash\n# run-checks: may-skip-in-ci\necho "no keychain"\nexit 77\n' > "$TMP/c/scripts/tests/test-skip.sh"
out="$(CI=true RUN_CHECKS_ROOT="$TMP/c" bash "$RC" 2>&1)"; rc=$?
assert_eq "R3b marked skip in CI: exit" "$rc" "0"
assert_contains "R3b marked skip is a SKIP" "$out" "SKIP  test-skip.sh  — no keychain"

echo "R4: --fast leaves out checks marked slow"
out="$(RUN_CHECKS_ROOT="$TMP/a" bash "$RC" --fast 2>&1)"; rc=$?
assert_eq "R4 exit" "$rc" "0"
assert_absent "R4 slow check not run" "$out" "test-slow.sh"
assert_contains "R4 total" "$out" "4 passed, 0 failed, 0 skipped"

echo "R5: --list names the checks without running them; unknown flag exits 2"
out="$(RUN_CHECKS_ROOT="$TMP/a" bash "$RC" --fast --list 2>&1)"; rc=$?
assert_eq "R5 list exit" "$rc" "0"
assert_contains "R5 lists a fast check" "$out" "scripts/tests/test-py.py"
assert_absent "R5 nothing ran" "$out" "PASS"
assert_absent "R5 slow not listed under --fast" "$out" "test-slow.sh"
RUN_CHECKS_ROOT="$TMP/a" bash "$RC" --bogus >/dev/null 2>&1; assert_eq "R5 unknown flag" "$?" "2"

echo "R6: every real check here is listed, and --fast is a strict subset"
full="$(bash "$RC" --all --list)"; fast="$(bash "$RC" --all --fast --list)"
for f in "$SRC_ROOT"/scripts/tests/test-* "$SRC_ROOT"/scripts/check-*; do
  assert_contains "R6 lists ${f#"$SRC_ROOT"/}" "$full" "${f#"$SRC_ROOT"/}"
done
[ "$(printf '%s\n' "$fast" | wc -l)" -lt "$(printf '%s\n' "$full" | wc -l)" ] \
  && ok "R6 --fast is smaller" || bad "R6 --fast is not smaller than the full run"

echo "R7: the pre-commit hook always secret-scans; it blocks a failing check only after opting in"
HOOK="$SRC_ROOT/scripts/git-hooks/pre-commit"
[ -x "$HOOK" ] && ok "R7 hook is executable" || bad "R7 hook missing or not executable"
G="$TMP/repo"; fixture "$G"; cp "$RC" "$G/scripts/run-checks.sh"; mkdir -p "$G/scripts/git-hooks"; cp "$HOOK" "$G/scripts/git-hooks/"
printf '#!/usr/bin/env bash\necho "boom: widget missing"\nexit 1\n' > "$G/scripts/tests/test-fail.sh"
# gitleaks stub: exits with $GITLEAKS_RC (default 0), so the hook's scan step is controllable.
GLS="$TMP/gitleaks-stub"; mkdir -p "$GLS"
printf '#!/bin/sh\necho "leaks found: stub" >&2\nexit "${GITLEAKS_RC:-0}"\n' > "$GLS/gitleaks"; chmod +x "$GLS/gitleaks"
gc() { PATH="$GLS:$PATH" git -C "$G" -c user.name=t -c user.email=t@t "$@"; }
gc init -q; gc add -A
gc commit -qm "hook not enabled" >/dev/null 2>&1; assert_eq "R7 hook not enabled: commit goes through" "$?" "0"
gc config core.hooksPath scripts/git-hooks
echo w > "$G/w"; gc add w
gc commit -qm "enabled, checks not opted in" >/dev/null 2>&1; assert_eq "R7 hook enabled, checks not opted in: failing check does not block" "$?" "0"
echo v > "$G/v"; gc add v
err="$(GITLEAKS_RC=1 gc commit -qm "secret" 2>&1)"; rc=$?
assert_eq "R7 hook enabled: a gitleaks finding refuses the commit" "$rc" "1"
assert_contains "R7 shows the gitleaks output" "$err" "leaks found"
gc config workspace.precommitChecks true
echo x > "$G/f"; gc add f
err="$(gc commit -qm "opted in" 2>&1)"; rc=$?
assert_eq "R7 opted in: failing check refuses the commit" "$rc" "1"
assert_contains "R7 names the failing check" "$err" "FAIL  test-fail.sh"
rm "$G/scripts/tests/test-fail.sh"; gc add -A
gc commit -qm "fixed" >/dev/null 2>&1; assert_eq "R7 opted in, all green: commit goes through" "$?" "0"

echo "R8: a staged work-item ledger is shape-checked on every commit (no opt-in)"
gc config --unset workspace.precommitChecks
cp "$SRC_ROOT/scripts/check-ledger.py" "$G/scripts/"
L="$G/work/item"; mkdir -p "$L"
printf '# Session Handoff — 2 (2026-12-13): two\n\nb\n\n# Session Handoff — 1 (2026-12-12): one\n\na\n' > "$L/handoff.md"
gc add -A; gc commit -qm "good ledger" >/dev/null 2>&1; assert_eq "R8 well-formed ledger: commit goes through" "$?" "0"
printf '# Handoff archive — item\n\n# Session Handoff — 0 (2026-12-11): zero\n\nz\n' > "$L/handoff-archive.md"
gc add -A; err="$(gc commit -qm "bad archive" 2>&1)"; rc=$?
assert_eq "R8 archive with a title line: commit refused" "$rc" "1"
assert_contains "R8 names the bad heading" "$err" "not a well-formed session block heading"
assert_contains "R8 shows the expected shape" "$err" "expected '# Session Handoff — <n> (<YYYY-MM-DD>): <summary>'"
printf '# Session Handoff — 0 (2026-12-11): zero\n\nz\n' > "$L/handoff-archive.md"
gc add -A; gc commit -qm "fixed archive" >/dev/null 2>&1; assert_eq "R8 fixed archive: commit goes through" "$?" "0"

echo "R10: a staged launcher or decision log is format-checked on every commit (no opt-in)"
cp "$SRC_ROOT/scripts/check-bookkeeping.sh" "$G/scripts/"; mkdir -p "$G/scripts/lib"; cp "$SRC_ROOT/scripts/lib/change-base.sh" "$G/scripts/lib/"
printf '# Next\n\n## >>> START HERE <<<\n' > "$L/next-session.md"
gc add -A; gc commit -qm "good launcher" >/dev/null 2>&1; assert_eq "R10 launcher with START HERE: commit goes through" "$?" "0"
printf '# Next\n\n## First actions\n' > "$L/next-session.md"
gc add -A; err="$(gc commit -qm "bad launcher" 2>&1)"; rc=$?
assert_eq "R10 launcher without START HERE: commit refused" "$rc" "1"
assert_contains "R10 says why" "$err" "no START HERE heading"
gc checkout -q -- . ; gc reset -q
printf '## Undated note\n' > "$L/decisions.md"
gc add -A; err="$(gc commit -qm "bad decision" 2>&1)"; rc=$?
assert_eq "R10 undated decision heading: commit refused" "$rc" "1"
rm -f "$L/decisions.md"; gc reset -q

echo "R9: a bookkeeping-only change runs only the bookkeeping and secret checks; anything else, --all, or CI runs all"
B="$TMP/scope"; BO="$TMP/scope-origin.git"; fixture "$B"
printf '#!/usr/bin/env bash\necho "full run reached"\nexit 1\n' > "$B/scripts/tests/test-fail.sh"
mkdir -p "$B/scripts/lib" "$B/work/item"
cp "$RC" "$SRC_ROOT/scripts/ci-change-scope.sh" "$SRC_ROOT/scripts/check-ledger.py" "$SRC_ROOT/scripts/check-secrets.sh" "$SRC_ROOT/scripts/check-bookkeeping.sh" "$B/scripts/"
cp "$SRC_ROOT/scripts/lib/change-base.sh" "$B/scripts/lib/"
printf '# Session Handoff — 1 (2026-12-12): one\n\na\n' > "$B/work/item/handoff.md"
bg() { git -C "$B" -c user.name=t -c user.email=t@t -c core.hooksPath=/dev/null "$@"; }
git init -q --bare -b main "$BO"; git init -q -b main "$B"; bg add -A; bg commit -qm init
bg remote add origin "$BO"; bg push -q origin main 2>/dev/null; bg fetch -q origin
rcb() { (cd "$B" && PATH="$GLS:$PATH" env -u CI bash scripts/run-checks.sh "$@" 2>&1); }
printf '# Session Handoff — 2 (2026-12-13): two\n\nb\n\n# Session Handoff — 1 (2026-12-12): one\n\na\n' > "$B/work/item/handoff.md"
bg commit -qam "ledger"; echo "scratch" > "$B/untracked.txt"
out="$(rcb --list)"
assert_eq "R9 light: lists only the bookkeeping and secret checks" "$out" "$(printf 'scripts/check-bookkeeping.sh\nscripts/check-ledger.py\nscripts/check-secrets.sh')"
out="$(rcb)"; rc=$?
assert_eq "R9 light: exit 0 (the failing suite is not run)" "$rc" "0"
assert_contains "R9 light: says so" "$out" "light tier — every path is work-item bookkeeping"
out="$(rcb --all)"; rc=$?
assert_eq "R9 --all: full run, failing suite reached" "$rc" "1"
out="$(cd "$B" && PATH="$GLS:$PATH" CI=true bash scripts/run-checks.sh --list 2>&1)"
assert_contains "R9 CI: full list" "$out" "scripts/tests/test-fail.sh"
echo "x" > "$B/scripts/check-ok.sh"
out="$(rcb --list)"
assert_contains "R9 uncommitted code edit: full list" "$out" "scripts/tests/test-fail.sh"
bg checkout -q -- scripts/check-ok.sh; bg remote remove origin
out="$(rcb --list)"
assert_contains "R9 no remote, clean tree: full list" "$out" "scripts/tests/test-fail.sh"

echo "R11: --tier picks checks by tag; a docs-only change selects docs locally; --all or CI without --tier runs all"
D="$TMP/docs"; DO="$TMP/docs-origin.git"; fixture "$D"
printf '#!/usr/bin/env bash\necho "full run reached"\nexit 1\n' > "$D/scripts/tests/test-fail.sh"
printf '#!/usr/bin/env bash\n# run-checks: tier=docs\necho doc ok\n' > "$D/scripts/tests/test-doc.sh"
printf '#!/usr/bin/env bash\n# run-checks: tier=docs\n# run-checks: slow\necho slow doc ok\n' > "$D/scripts/check-slowdoc.sh"
printf '#!/usr/bin/env bash\n# run-checks: tier=light\necho light ok\n' > "$D/scripts/check-lite.sh"
printf '#!/usr/bin/env bash\n# run-checks: tier=bogus\necho bogus\n' > "$D/scripts/tests/test-bogus.sh"
mkdir -p "$D/scripts/lib" "$D/docs"
cp "$RC" "$SRC_ROOT/scripts/ci-change-scope.sh" "$D/scripts/"
cp "$SRC_ROOT/scripts/lib/change-base.sh" "$D/scripts/lib/"
printf '# Doc\n' > "$D/docs/guide.md"
dg() { git -C "$D" -c user.name=t -c user.email=t@t -c core.hooksPath=/dev/null "$@"; }
git init -q --bare -b main "$DO"; git init -q -b main "$D"; dg add -A; dg commit -qm init
dg remote add origin "$DO"; dg push -q origin main 2>/dev/null; dg fetch -q origin
rcd() { (cd "$D" && env -u CI bash scripts/run-checks.sh "$@" 2>&1); }
docs_list="$(printf 'scripts/tests/test-doc.sh\nscripts/check-lite.sh\nscripts/check-slowdoc.sh')"
assert_eq "R11 --tier docs: docs- and light-tagged checks" "$(rcd --tier docs --list)" "$docs_list"
assert_eq "R11 --tier=light: light-tagged only" "$(rcd --tier=light --list)" "scripts/check-lite.sh"
assert_eq "R11 --tier docs --fast: drops the slow one" "$(rcd --tier docs --fast --list)" "$(printf 'scripts/tests/test-doc.sh\nscripts/check-lite.sh')"
assert_contains "R11 an unknown tier tag counts as full" "$(rcd --tier full --list)" "scripts/tests/test-bogus.sh"
assert_absent "R11 ... and is not in docs" "$(rcd --tier docs --list)" "test-bogus.sh"
out="$(cd "$D" && CI=true bash scripts/run-checks.sh --tier docs 2>&1)"; rc=$?
assert_eq "R11 --tier docs under CI: exit 0 (the failing suite is not run)" "$rc" "0"
assert_contains "R11 --tier docs: total names the tier" "$out" "run-checks (docs tier): 3 passed, 0 failed, 0 skipped"
assert_contains "R11 --tier given: says so" "$out" "docs tier — --tier given"
printf 'more\n' >> "$D/docs/guide.md"; dg commit -qam "doc edit"
assert_eq "R11 docs-only change: selects docs" "$(rcd --list)" "$docs_list"
assert_contains "R11 docs-only change: names the path" "$(rcd)" "docs tier — docs/guide.md is Markdown outside code"
out="$(rcd --all)"; rc=$?
assert_eq "R11 --all: full run, failing suite reached" "$rc" "1"
assert_contains "R11 CI without --tier: full list" "$(cd "$D" && CI=true bash scripts/run-checks.sh --list 2>&1)" "scripts/tests/test-fail.sh"
echo "x" >> "$D/scripts/check-ok.sh"
assert_contains "R11 doc + uncommitted code edit: full list" "$(rcd --list)" "scripts/tests/test-fail.sh"
dg checkout -q -- scripts/check-ok.sh
out="$(rcd --tier docs --all)"; rc=$?
assert_eq "R11 --tier docs with --all: refused" "$rc" "2"
out="$(rcd --tier nope)"; rc=$?
assert_eq "R11 unknown --tier: refused" "$rc" "2"

echo "R12: this repo's tier tags — the checks known to read real-tree docs run in the docs tier"
# Found by running the full suite twice, once with every Markdown file outside
# code replaced by junk: a check whose result changes reads real docs. Re-run
# that audit (docs/workspace-structure.md → run-checks.sh) when adding one.
LIGHT_CHECKS="check-bookkeeping.sh check-ledger.py check-secrets.sh"
DOCS_CHECKS="check-drift.sh check-plans.sh check-workspace-structure.sh check-repo-context.sh
  tests/test-agent-entrypoints.sh tests/test-doc-consistency.sh tests/test-inbox.sh
  tests/test-template-instantiation.sh tests/test-template-version.sh tests/test-context-prefix-stability.sh"
tag() { sed -n 's/^# run-checks: tier=\([a-z]*\).*/\1/p' "$SRC_ROOT/scripts/$1" | head -1; }
for c in $LIGHT_CHECKS; do assert_eq "R12 $c is tier=light" "$(tag "$c")" "light"; done
for c in $DOCS_CHECKS; do
  [ -f "$SRC_ROOT/scripts/$c" ] || { ok "R12 $c absent here (pruned)"; continue; }
  assert_eq "R12 $c is tier=docs" "$(tag "$c")" "docs"
done

echo
echo "pass=$PASS fail=$FAIL"
[ "$FAIL" -eq 0 ]
