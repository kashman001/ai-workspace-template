#!/usr/bin/env bash
# run-checks: tier=light  (bookkeeping files and secrets: runs in every tier)
# File: scripts/check-secrets.sh
# Purpose: Secret-scan what this checkout changes against its upstream, with
#          .gitleaks.toml: the commits not yet on it, and the uncommitted
#          edits, staged and not — changed lines only (gitleaks git). Runs in every run-checks.sh pass, the
#          bookkeeping-only one included. Nothing changed → nothing to scan.
#          Exit 1 on a finding, or when gitleaks is missing (a required
#          dependency: scripts/check-dependencies.sh).
# See: docs/workspace-structure.md → "scripts/ — Bootstrap and Utility Scripts"
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$ROOT/scripts/lib/change-base.sh"

command -v gitleaks >/dev/null 2>&1 || {
  echo "check-secrets: gitleaks is not installed — brew install gitleaks (docs/runbooks/dependencies.md)" >&2
  exit 1
}
cfg=(); [ -f "$ROOT/.gitleaks.toml" ] && cfg=(--config "$ROOT/.gitleaks.toml")

base="$(change_base "$ROOT")" || { echo "check-secrets: not a git checkout — nothing to scan"; exit 0; }
rc=0
if [ "$(git -C "$ROOT" rev-parse HEAD)" != "$base" ]; then
  echo "scanning commits $base..HEAD"
  (cd "$ROOT" && gitleaks git --redact --no-banner ${cfg[@]+"${cfg[@]}"} --log-opts="$base..HEAD" .) || rc=1
fi
# Uncommitted edits, staged and not: only the changed lines, as the pre-commit
# hook scans them (a whole-file scan would re-flag text already upstream).
(cd "$ROOT" && gitleaks git --pre-commit --staged --redact --no-banner ${cfg[@]+"${cfg[@]}"} .) || rc=1
(cd "$ROOT" && gitleaks git --pre-commit --redact --no-banner ${cfg[@]+"${cfg[@]}"} .) || rc=1
echo "scanned $(changed_files "$ROOT" | grep -c .) changed file(s)"
[ "$rc" -eq 0 ] && echo "check-secrets: no leaks found"
exit "$rc"
