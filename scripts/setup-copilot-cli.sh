#!/usr/bin/env bash
# File: scripts/setup-copilot-cli.sh
# Purpose: Wire Copilot CLI user settings for this workspace — footer status
#          line, assisted approvals — and verify the repo's guard hook is in
#          place. Idempotent; never overwrites a key that is already set
#          unless --force. `--check` only reports (exit 1 when something is
#          missing). Edits ~/.copilot/settings.json (user-global; these keys
#          are not repo-overridable).
# See: docs/runbooks/copilot-cli.md; docs/recommended-tooling.md §1a
# Usage: scripts/setup-copilot-cli.sh [--check] [--force]
set -uo pipefail

ROOT="${CHECK_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
SETTINGS="${COPILOT_HOME:-$HOME/.copilot}/settings.json"
MODE=apply FORCE=0
for a in "$@"; do
  case "$a" in
    --check) MODE=check ;;
    --force) FORCE=1 ;;
    *) echo "usage: $0 [--check] [--force]"; exit 2 ;;
  esac
done

command -v jq >/dev/null || { echo "setup-copilot-cli: FAIL — jq not on PATH"; exit 1; }

INSTR='Trust routine local work in the current repository: reads, edits, builds, tests, and read-only git/gh/kubectl queries. Never write or print credentials, kubeconfigs or tokens into files. Require approval for: git push (especially to main/default or release branches), anything touching a target named prod or production as a whole word, IAM/RBAC/networking/quota/node-pool or other infrastructure applies, kubectl/az/aws mutations, deploys, sending data to public paste/gist services or unknown hosts, and destructive deletes outside the current repository.'
CMD="$ROOT/scripts/statusline-copilot.sh"

CUR='{}'; [ -f "$SETTINGS" ] && CUR=$(cat "$SETTINGS")
printf '%s' "$CUR" | jq -e . >/dev/null 2>&1 \
  || { echo "setup-copilot-cli: FAIL — $SETTINGS is not valid JSON"; exit 1; }

missing=0
report() { echo "setup-copilot-cli: $1"; }

# Desired values; each is applied only if absent (or --force).
NEW=$(printf '%s' "$CUR" | jq --arg cmd "$CMD" --arg i "$INSTR" --argjson f "$FORCE" '
  def put(k; v): if $f == 1 or (has(k) | not) then .[k] = v else . end;
  put("statusLine"; {type:"command", command:$cmd, padding:0, refreshInterval:60})
  | put("defaultPermissionMode"; "assisted")
  | put("assistedApprovalInstructions"; $i)')

if [ "$NEW" != "$(printf '%s' "$CUR" | jq .)" ]; then
  missing=1
  if [ "$MODE" = check ]; then
    report "MISSING — $SETTINGS lacks statusLine / defaultPermissionMode / assistedApprovalInstructions (run without --check)"
  else
    mkdir -p "$(dirname "$SETTINGS")"
    printf '%s\n' "$NEW" > "$SETTINGS.tmp.$$" && mv "$SETTINGS.tmp.$$" "$SETTINGS" \
      && report "wrote missing keys to $SETTINGS (existing keys kept)"
  fi
else
  report "OK — user settings already wired"
fi

# An existing statusLine pointing elsewhere is left alone; say so.
have=$(jq -r '.statusLine.command // empty' "$SETTINGS" 2>/dev/null)
if [ -n "$have" ] && [ "$have" != "$CMD" ]; then
  report "NOTE — statusLine.command is '$have', not this repo's script (use --force to replace)"
fi

for f in scripts/statusline-copilot.sh .github/hooks/guard-shell.sh .github/hooks/workspace-guard.json; do
  [ -f "$ROOT/$f" ] || { report "MISSING — $f"; missing=1; }
done
[ -x "$ROOT/scripts/statusline-copilot.sh" ] || { report "MISSING — scripts/statusline-copilot.sh is not executable"; missing=1; }
report "reminder — trust this folder in Copilot CLI, then confirm the hook shows in /env"

[ "$MODE" = check ] && exit "$missing"
exit 0
