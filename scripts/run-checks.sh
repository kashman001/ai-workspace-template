#!/usr/bin/env bash
# File: scripts/run-checks.sh
# Purpose: Run every scripts/tests/test-* suite and every scripts/check-* script,
#          one pass/fail line each plus a total. Exit 0 only when nothing failed.
#          The pre-commit hook (scripts/git-hooks/pre-commit) runs --fast when
#          opted in (workspace.precommitChecks); CI
#          (.github/workflows/checks.yml) runs --tier <what ci-change-scope.sh says>.
# Conventions a check can use:
#   - a line `# run-checks: slow` anywhere in it → left out of --fast
#     (mark anything that takes more than ~3s, needs the network, or can
#     start failing with no commit, like check-drift.sh)
#   - exit 77 → SKIP, not FAIL; its last output line is printed as the reason
#     (for a check that needs something this machine lacks: a CLI, a keychain)
#   - a line `# run-checks: tier=light` or `tier=docs` → the lowest tier the
#     check runs in (untagged, or any other value, = full). Tiers nest:
#     light ⊂ docs ⊂ full. --tier <t> runs the checks at or below <t>.
#     Without --tier: under CI, full; locally, the tier
#     scripts/ci-change-scope.sh --checkout gives for what changed against
#     the upstream branch (committed, staged or not; untracked files
#     ignored). CI passes --tier from the same script. --all is full.
#   - under CI (CI set non-empty) a skip is a FAIL — a check that silently
#     stops running there would look like a pass — unless the check carries
#     a line `# run-checks: may-skip-in-ci` (it needs what no runner has)
# Every new check ships with a scripts/tests/ suite that makes it fail
# (docs/workspace-structure.md → "Authoring a Team Capability").
# See: docs/workspace-structure.md → "scripts/ — Bootstrap and Utility Scripts"
set -uo pipefail

ROOT="${RUN_CHECKS_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
FAST=0; LIST=0; ALL=0; TIER=""; want_tier=0
for a in "$@"; do
  if [ "$want_tier" -eq 1 ]; then TIER="$a"; want_tier=0; continue; fi
  case "$a" in
    --fast) FAST=1 ;;
    --list) LIST=1 ;;
    --all)  ALL=1 ;;
    --tier) want_tier=1 ;;
    --tier=*) TIER="${a#--tier=}" ;;
    -h|--help) sed -n '2,25p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "run-checks: unknown argument: $a (use --fast, --list, --all, --tier light|docs|full)" >&2; exit 2 ;;
  esac
done
rank() { case "$1" in light) echo 1 ;; docs) echo 2 ;; full) echo 3 ;; *) echo 0 ;; esac; }
[ "$want_tier" -eq 1 ] && { echo "run-checks: --tier needs a value (light, docs, full)" >&2; exit 2; }
[ -n "$TIER" ] && [ "$(rank "$TIER")" -eq 0 ] && { echo "run-checks: unknown tier: $TIER (use light, docs, full)" >&2; exit 2; }
[ "$ALL" -eq 1 ] && [ -n "$TIER" ] && [ "$TIER" != full ] && { echo "run-checks: --all runs every check; it cannot be combined with --tier $TIER" >&2; exit 2; }

WHY="--tier given"
if [ "$ALL" -eq 1 ]; then TIER=full
elif [ -z "$TIER" ] && [ -n "${CI:-}" ]; then TIER=full
elif [ -z "$TIER" ]; then
  TIER=full
  if [ -f "$ROOT/scripts/ci-change-scope.sh" ] && [ -f "$ROOT/scripts/lib/change-base.sh" ]; then
    { read -r TIER; read -r WHY; } < <(bash "$ROOT/scripts/ci-change-scope.sh" --checkout --explain 2>/dev/null)
    [ "$(rank "${TIER:-}")" -eq 0 ] && TIER=full
    WHY="${WHY#*: }"
  fi
fi

# check_tier <file>: the lowest tier the check runs in (its tier= tag; else full).
check_tier() {
  local t; t="$(sed -n 's/^# run-checks: tier=\([a-z]*\).*/\1/p' "$1" | head -1)"
  case "$t" in light|docs) echo "$t" ;; *) echo full ;; esac
}

checks=()
for f in "$ROOT"/scripts/tests/test-* "$ROOT"/scripts/check-*; do
  [ -f "$f" ] || continue
  [ "$FAST" -eq 1 ] && grep -q '^# run-checks: slow' "$f" && continue
  [ "$(rank "$(check_tier "$f")")" -le "$(rank "$TIER")" ] || continue
  checks+=("$f")
done

if [ "$LIST" -eq 1 ]; then
  for f in "${checks[@]}"; do echo "${f#"$ROOT"/}"; done
  exit 0
fi

[ "$TIER" != full ] && echo "run-checks: $TIER tier — $WHY; only checks tagged for it run (--all runs everything)"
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
  "$([ "$FAST" -eq 1 ] && echo ' --fast')" "$([ "$TIER" != full ] && echo " ($TIER tier)")" "$passed" "$failed" "$skipped" "$((SECONDS - start_all))"
[ "$failed" -eq 0 ]
