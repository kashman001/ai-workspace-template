#!/usr/bin/env bash
# Deny-only workspace guard for Copilot CLI shell calls (preToolUse).
# Blocks `git push` to protected branches; anything else passes through to
# normal approval. Set PROTECTED_BRANCHES (regex alternation, e.g.
# "main|release/x") through the "env" of workspace-guard.json; default below.
set -u
PROTECTED="${PROTECTED_BRANCHES:-main|master}"
IN=$(cat)
CMD=$(printf '%s' "$IN" | jq -r '(.toolArgs | if type == "string" then (fromjson? // {}) else . end) | .command // empty' 2>/dev/null)
[ -n "$CMD" ] || CMD="$IN"
if printf '%s' "$CMD" | grep -Eq 'git[^|;&]*[[:space:]]push([[:space:]]|$)[^|;&]*('"$PROTECTED"')([[:space:]]|$|:)'; then
  jq -cn --arg b "$PROTECTED" '{permissionDecision:"deny",permissionDecisionReason:("Workspace guard: do not push \($b) directly. Push a feature branch and open a PR; direct pushes only on the user\u0027s explicit word.")}'
fi
exit 0
