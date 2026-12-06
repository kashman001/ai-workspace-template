#!/usr/bin/env bash
# File: scripts/hooks/copilot-allow-workspace-scripts.sh
# Purpose: Copilot CLI preToolUse hook (.github/hooks/workspace-scripts.json).
#          Pre-approves a shell command that is one lone call to an executable
#          file directly under this workspace's scripts/, optionally ending in
#          2>&1. Anything else (chains, pipes, substitution, redirects) gets no
#          answer, so Copilot prompts as usual. Copilot documents only "deny"
#          and "ask" for preToolUse; "allow" was probed live (V9d run 2 notes).
#          Never fails: a failing preToolUse hook DENIES the call.
#          Scripts named by copilot_no_rule (scripts/lib/copilot-rules.sh) are
#          never answered.
ROOT="$(cd "$(dirname "$0")/../.." 2>/dev/null && pwd)" || exit 0
cmd="$(jq -r '.toolArgs.command // .tool_input.command // empty' 2>/dev/null)" || exit 0
cmd="${cmd% 2>&1}"
case "$cmd" in
  *';'*|*'&'*|*'|'*|*'`'*|*'$('*|*'>'*|*'<'*|*$'\n'*|*$'\r'*) exit 0 ;;
esac
first="${cmd%% *}"; first="${first#./}"
case "$first" in scripts/*) ;; *) exit 0 ;; esac
name="${first#scripts/}"
case "$name" in ""|*/*|.|..) exit 0 ;; esac
[ -f "$ROOT/scripts/$name" ] && [ -x "$ROOT/scripts/$name" ] || exit 0
. "$ROOT/scripts/lib/copilot-rules.sh" 2>/dev/null || exit 0
copilot_no_rule "$name" && exit 0
echo '{"permissionDecision":"allow","permissionDecisionReason":"workspace script"}'
exit 0
