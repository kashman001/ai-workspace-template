#!/usr/bin/env bash
# File: scripts/ci-change-scope.sh
# Purpose: Decide how much CI a change needs. Reads changed paths, one per line,
#          on stdin and prints `light` when every one is work-item bookkeeping
#          (a work/<item>/ handoff.md, handoff-archive.md, next-session.md or
#          decisions.md), `full` otherwise. `light` needs a non-empty list that
#          is all bookkeeping; anything else, an empty list included, is `full`.
#          .github/workflows/checks.yml runs only the ledger check and the
#          secret scan on `light`; on `full`, every job runs.
# Usage:   git diff --no-renames --name-only A...B | scripts/ci-change-scope.sh
#          scripts/ci-change-scope.sh --checkout   # this checkout's changes vs
#            its upstream (scripts/lib/change-base.sh); `full` if git can't say
# See: docs/workspace-structure.md → "scripts/ — Bootstrap and Utility Scripts"
set -uo pipefail

if [ "${1:-}" = --checkout ]; then
  ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  . "$ROOT/scripts/lib/change-base.sh"
  files="$(changed_files "$ROOT")" || { echo full; exit 0; }
  printf '%s\n' "$files" | bash "${BASH_SOURCE[0]}"; exit 0
fi

BOOKKEEPING='^work/[^/]+/(handoff|handoff-archive|next-session|decisions)\.md$'

n=0
while IFS= read -r p || [ -n "$p" ]; do
  [ -z "$p" ] && continue
  n=$((n+1))
  if ! printf '%s\n' "$p" | grep -qE "$BOOKKEEPING"; then
    echo full; exit 0
  fi
done

if [ "$n" -gt 0 ]; then echo light; else echo full; fi
