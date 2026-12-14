#!/usr/bin/env bash
# File: scripts/run-checks.sh
# Purpose: Run every scripts/tests/test-* suite and every scripts/check-* script,
#          one pass/fail line each plus a total. Exit 0 only when nothing failed.
#          The pre-commit hook (scripts/git-hooks/pre-commit) runs --fast when
#          opted in (workspace.precommitChecks); CI
#          (.github/workflows/checks.yml) runs the full set.
# Conventions a check can use:
#   - a line `# run-checks: slow` anywhere in it → left out of --fast
#     (mark anything that takes more than ~3s, needs the network, or can
#     start failing with no commit, like check-drift.sh)
#   - exit 77 → SKIP, not FAIL; its last output line is printed as the reason
#     (for a check that needs something this machine lacks: a CLI, a keychain)
#   - bookkeeping-only change (local runs, not CI, not --all): when every file
#     changed against the upstream branch (committed, staged or not; untracked
#     files ignored) is a work/<item>/ handoff.md, handoff-archive.md,
#     next-session.md or decisions.md (scripts/ci-change-scope.sh says `light`),
#     only the checks that apply to those files run: check-ledger.py,
#     check-bookkeeping.sh, check-secrets.sh. --all runs everything.
#   - under CI (CI set non-empty) a skip is a FAIL — a check that silently
#     stops running there would look like a pass — unless the check carries
#     a line `# run-checks: may-skip-in-ci` (it needs what no runner has)
# Every new check ships with a scripts/tests/ suite that makes it fail
# (docs/workspace-structure.md → "Authoring a Team Capability").
# See: docs/workspace-structure.md → "scripts/ — Bootstrap and Utility Scripts"
set -uo pipefail

ROOT="${RUN_CHECKS_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
FAST=0; LIST=0; ALL=0
for a in "$@"; do
  case "$a" in
    --fast) FAST=1 ;;
    --list) LIST=1 ;;
    --all)  ALL=1 ;;
    -h|--help) sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "run-checks: unknown argument: $a (use --fast, --list, --all)" >&2; exit 2 ;;
  esac
done


LIGHT=0
if [ "$ALL" -eq 0 ] && [ -z "${CI:-}" ] && [ -f "$ROOT/scripts/ci-change-scope.sh" ] \
   && [ -f "$ROOT/scripts/lib/change-base.sh" ] && . "$ROOT/scripts/lib/change-base.sh" \
   && [ -f "$ROOT/scripts/check-ledger.py" ] && [ -f "$ROOT/scripts/check-secrets.sh" ] \
   && [ -f "$ROOT/scripts/check-bookkeeping.sh" ] \
   && files="$(changed_files "$ROOT")" \
   && [ "$(printf '%s\n' "$files" | bash "$ROOT/scripts/ci-change-scope.sh")" = light ]; then
  LIGHT=1
fi

checks=()
[ "$LIGHT" -eq 1 ] && checks=("$ROOT/scripts/check-ledger.py" "$ROOT/scripts/check-bookkeeping.sh" "$ROOT/scripts/check-secrets.sh")
[ "$LIGHT" -eq 1 ] || for f in "$ROOT"/scripts/tests/test-* "$ROOT"/scripts/check-*; do
  [ -f "$f" ] || continue
  [ "$FAST" -eq 1 ] && grep -q '^# run-checks: slow' "$f" && continue
  checks+=("$f")
done

if [ "$LIST" -eq 1 ]; then
  for f in "${checks[@]}"; do echo "${f#"$ROOT"/}"; done
  exit 0
fi

[ "$LIGHT" -eq 1 ] && echo "run-checks: bookkeeping-only change — bookkeeping format and secret checks only (--all runs everything)"
LOG="$(mktemp -d)"; trap 'rm -rf "$LOG"' EXIT
passed=0; failed=0; skipped=0
start_all=$SECONDS
for f in "${checks[@]}"; do
  n="$(basename "$f")"
  case "$f" in *.py) run=(python3 "$f") ;; *) run=(bash "$f") ;; esac
  t0=$SECONDS
  (cd "$ROOT" && "${run[@]}") </dev/null >"$LOG/$n" 2>&1; rc=$?
  dt=$((SECONDS - t0))
  if [ "$rc" -eq 0 ]; then
    passed=$((passed+1)); printf 'PASS  %s  (%ss)\n' "$n" "$dt"
  elif [ "$rc" -eq 77 ] && [ -n "${CI:-}" ] && ! grep -q '^# run-checks: may-skip-in-ci' "$f"; then
    failed=$((failed+1)); printf 'FAIL  %s  (skipped in CI — mark it may-skip-in-ci if that is expected)\n' "$n"
    tail -1 "$LOG/$n" | sed 's/^/      | /'
  elif [ "$rc" -eq 77 ]; then
    skipped=$((skipped+1)); printf 'SKIP  %s  — %s\n' "$n" "$(tail -1 "$LOG/$n")"
  else
    failed=$((failed+1)); printf 'FAIL  %s  (rc=%s, %ss)\n' "$n" "$rc" "$dt"
    sed 's/^/      | /' "$LOG/$n"
  fi
done

printf '\nrun-checks%s%s: %d passed, %d failed, %d skipped (%ss)\n' \
  "$([ "$FAST" -eq 1 ] && echo ' --fast')" "$([ "$LIGHT" -eq 1 ] && echo ' (bookkeeping only)')" "$passed" "$failed" "$skipped" "$((SECONDS - start_all))"
[ "$failed" -eq 0 ]
