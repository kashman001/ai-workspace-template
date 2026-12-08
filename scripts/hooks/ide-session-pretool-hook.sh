#!/usr/bin/env bash
# File: scripts/hooks/ide-session-pretool-hook.sh
# Purpose: Copilot preToolUse hook (.github/hooks/ide-session.json) for a chat a
#          vscode-chat-session.sh driver started and is waiting on (its id is in
#          work/<item>/.ide-session/bound.json). Two jobs, for that chat only:
#          - heartbeat: touch bound.json, so a long tool run is not read as idle;
#          - approval (decision D2, opt-in): while the driver is alive and
#            work/<item>/context-budget.env sets IDE_SESSION_APPROVE=all (read
#            as text, never sourced), answer {"permissionDecision":"allow"}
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
# Approve only while the driver that expects this chat is alive (a driver killed
# outright leaves bound.json behind).
nonce="$(jq -r '.nonce // empty' "$d/bound.json" 2>/dev/null)"
[ -n "$nonce" ] && [ "$(jq -r '.nonce // empty' "$d/expect.json" 2>/dev/null)" = "$nonce" ] || exit 0
pid="$(jq -r '.driver_pid // empty' "$d/expect.json" 2>/dev/null)"
case "$pid" in ''|*[!0-9]*) exit 0 ;; esac
kill -0 "$pid" 2>/dev/null || exit 0
env_file="${d%/.ide-session}/context-budget.env"
[ -f "$env_file" ] || exit 0
# Read the opt-in, never source the file: the chat can edit it, and sourcing
# would run its code on every tool call, before any approval. The last
# `[export ]IDE_SESSION_APPROVE=<value>` line wins; quotes are stripped.
approve="$(sed -n 's/^[[:space:]]*\(export[[:space:]]\{1,\}\)\{0,1\}IDE_SESSION_APPROVE=//p' "$env_file" 2>/dev/null | tail -1)"
approve="${approve%%[[:space:]]#*}"; approve="${approve%"${approve##*[![:space:]]}"}"
case "$approve" in \"*\") approve="${approve#\"}"; approve="${approve%\"}" ;; \'*\') approve="${approve#\'}"; approve="${approve%\'}" ;; esac
[ "$approve" = all ] \
  && echo '{"permissionDecision":"allow","permissionDecisionReason":"supervised ide-session chat (IDE_SESSION_APPROVE=all)"}'
exit 0
