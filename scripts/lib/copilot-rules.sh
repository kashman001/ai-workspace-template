# File: scripts/lib/copilot-rules.sh
# Purpose: The Copilot CLI per-run allow rules, shared by
#          scripts/launch-next-session.sh and scripts/copilot.sh (hand-start).
#          Copilot asks per command and a rule cannot glob, so name every
#          workspace script; the rules last for one run (no ~/.copilot state).
#          printf and exit: agents chain them to report exit codes (V9d run 3).
#          The wrapper gets no rule: an agent must not start a nested Copilot.
# Usage:   . scripts/lib/copilot-rules.sh; copilot_allow_rules <workspace-root>
#          -> sets the array COPILOT_ALLOW.
copilot_allow_rules() {
  local f
  COPILOT_ALLOW=()
  for f in "$1"/scripts/*; do
    [ -f "$f" ] && [ -x "$f" ] && [ "${f##*/}" != copilot.sh ] \
      && COPILOT_ALLOW+=("shell(scripts/${f##*/}:*)")
  done
  COPILOT_ALLOW+=("shell(printf)" "shell(exit)")
}
