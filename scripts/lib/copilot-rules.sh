# File: scripts/lib/copilot-rules.sh
# Purpose: The Copilot CLI per-run allow rules, shared by
#          scripts/launch-next-session.sh and scripts/copilot.sh (hand-start).
#          Copilot asks per command and a rule cannot glob, so name every
#          workspace script; the rules last for one run (no ~/.copilot state).
#          printf and exit: agents chain them to report exit codes (V9d run 3).
# Usage:   . scripts/lib/copilot-rules.sh; copilot_allow_rules <workspace-root>
#          -> sets the array COPILOT_ALLOW.

# Scripts no agent may run unprompted, under any auto-approve mechanism (this
# list, scripts/hooks/copilot-allow-workspace-scripts.sh, and the reference
# rules in .vscode/settings.json): copilot.sh would start a nested Copilot;
# setup-vscode-rules.py writes approvals into VS Code USER settings, which
# cover every folder (PR #78 review), so a person must approve each run;
# remote-ide.sh `up --accept-license` accepts a licence for the user and
# `down --purge` unpairs every device (work/remote-ide-access/decisions.md);
# vscode-chat-session.sh starts a chat that may run unprompted
# (IDE_SESSION_APPROVE=all) and its start-up clears driver markers (PR #86);
# secret.sh `get` prints a secret value, which would land in the agent's
# context unprompted.
# setup-copilot-cli.sh rewrites ~/.copilot/settings.json incl. the permission mode — never unprompted.
copilot_no_rule() {
  case "$1" in copilot.sh|setup-copilot-cli.sh|setup-vscode-rules.py|remote-ide.sh|vscode-chat-session.sh|secret.sh) return 0 ;; esac
  return 1
}

copilot_allow_rules() {
  local f
  COPILOT_ALLOW=()
  for f in "$1"/scripts/*; do
    [ -f "$f" ] && [ -x "$f" ] && ! copilot_no_rule "${f##*/}" \
      && COPILOT_ALLOW+=("shell(scripts/${f##*/}:*)")
  done
  COPILOT_ALLOW+=("shell(printf)" "shell(exit)")
}
