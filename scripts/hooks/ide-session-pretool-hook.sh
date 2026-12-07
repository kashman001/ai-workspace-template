#!/usr/bin/env bash
# File: scripts/hooks/ide-session-pretool-hook.sh
# Purpose: Copilot preToolUse hook (.github/hooks/ide-session.json) for a chat a
#          vscode-chat-session.sh driver started and is waiting on (its id is in
#          work/<item>/.ide-session/bound.json). Two jobs, for that chat only:
#          - heartbeat: touch bound.json, so a long tool run is not read as idle;
#          - approval (decision D2, opt-in): when work/<item>/context-budget.env
#            sets IDE_SESSION_APPROVE=all, answer {"permissionDecision":"allow"}
#            — proven live to skip the approval prompt (feasibility.md P7).
#          Every other chat gets no answer, so Copilot asks as usual. VS Code
#          User settings are never touched.
#          Never fails: a failing preToolUse hook DENIES the call.
HOOK_DIR="$(cd "$(dirname "$0")" 2>/dev/null && pwd)" || exit 0
command -v jq >/dev/null 2>&1 || exit 0
. "$HOOK_DIR/context-budget-hook-lib.sh" 2>/dev/null || exit 0     # WORKSPACE_ROOT
set -- "$WORKSPACE_ROOT"/work/*/.ide-session/bound.json
[ -f "$1" ] || exit 0                                              # no supervised chat: nothing to do
. "$HOOK_DIR/ide-session-hook-lib.sh" 2>/dev/null || exit 0
sid="$(jq -r '.sessionId // .session_id // empty' 2>/dev/null)" || exit 0
[ -n "$sid" ] || exit 0
d="$(ide_session_dir_of "$sid")" || exit 0
touch "$d/bound.json" 2>/dev/null
env_file="${d%/.ide-session}/context-budget.env"
[ -f "$env_file" ] || exit 0
approve="$(unset IDE_SESSION_APPROVE; . "$env_file" >/dev/null 2>&1; printf '%s' "${IDE_SESSION_APPROVE:-}")"
[ "$approve" = all ] \
  && echo '{"permissionDecision":"allow","permissionDecisionReason":"supervised ide-session chat (IDE_SESSION_APPROVE=all)"}'
exit 0
