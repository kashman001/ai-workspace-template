#!/usr/bin/env bash
# File: scripts/ci-change-scope.sh
# Purpose: Decide how much CI a change needs. Reads changed paths, one per line,
#          on stdin and prints `light` when every one is work-item bookkeeping
#          (a work/<item>/ handoff.md, handoff-archive.md, next-session.md or
#          decisions.md); else `docs` when every one is Markdown outside code
#          (any *.md not under skills/, scripts/, .claude/ or .github/);
#          `full` otherwise. `light` and `docs` need a non-empty list; an empty
#          list is `full`. .github/workflows/checks.yml runs only the ledger
#          check and the secret scan on `light`, only the checks marked
#          `# run-checks: docs` on `docs` (scripts/run-checks.sh --docs), and
#          every job on `full`. Tiers nest: light ⊂ docs ⊂ full.
#          --explain adds a second line naming the path that set the tier.
# Usage:   git diff --no-renames --name-only A...B | scripts/ci-change-scope.sh
#          scripts/ci-change-scope.sh --checkout   # this checkout's changes vs
#            its upstream (scripts/lib/change-base.sh); `full` if git can't say
#          scripts/ci-change-scope.sh [--checkout] --explain
# See: docs/workspace-structure.md → "scripts/ — Bootstrap and Utility Scripts"
set -uo pipefail

EXPLAIN=""; CHECKOUT=0
for a in "$@"; do
  case "$a" in
    --checkout) CHECKOUT=1 ;;
    --explain)  EXPLAIN=--explain ;;
    *) echo "ci-change-scope: unknown argument: $a (use --checkout, --explain)" >&2; exit 2 ;;
  esac
done
say() { echo "$1"; [ -n "$EXPLAIN" ] && echo "$1: $2"; exit 0; }

if [ "$CHECKOUT" -eq 1 ]; then
  ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  . "$ROOT/scripts/lib/change-base.sh"
  files="$(changed_files "$ROOT")" || say full "git could not list this checkout's changes"
  printf '%s\n' "$files" | bash "${BASH_SOURCE[0]}" $EXPLAIN; exit 0
fi

BOOKKEEPING='^work/[^/]+/(handoff|handoff-archive|next-session|decisions)\.md$'
CODE='^(skills|scripts|\.claude|\.github)/'

n=0; scope=light; why="every path is work-item bookkeeping"
while IFS= read -r p || [ -n "$p" ]; do
  [ -z "$p" ] && continue
  n=$((n+1))
  printf '%s\n' "$p" | grep -qE "$BOOKKEEPING" && continue
  if printf '%s\n' "$p" | grep -qE '\.md$' && ! printf '%s\n' "$p" | grep -qE "$CODE"; then
    [ "$scope" = light ] && { scope=docs; why="$p is Markdown outside code"; }
    continue
  fi
  say full "$p is not Markdown outside code"
done

[ "$n" -gt 0 ] || say full "no changed paths"
say "$scope" "$why"
