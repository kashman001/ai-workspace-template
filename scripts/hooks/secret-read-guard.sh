#!/usr/bin/env bash
# File: scripts/hooks/secret-read-guard.sh
# Purpose: Pre-tool-use hook for every runtime: refuses a shell command that
#          prints a secret value, which would put it in the agent's transcript:
#          `secret.sh get`, `security find-…-password` with -w or -g,
#          `security dump-keychain -d`, `secret-tool lookup|search`. A script
#          that reads a secret internally is not matched, nor is text that only
#          mentions a command (`grep "secret.sh get" docs`). A line of a
#          here-document that starts with one is refused: write that file with
#          the file tool. It stops a slip, not a determined bypass.
# Usage:   <payload on stdin> secret-read-guard.sh <runtime>
#          claude|codex|gemini   reason on stderr, exit 2
#          copilot               permissionDecision JSON (CLI and VS Code), exit 0
#          antigravity           {"decision":"deny"} JSON, exit 0 (a failing
#                                hook is ignored there)
#          opencode              as claude; .opencode/plugins/secret-read-guard.js throws
#          Silent otherwise (gemini and antigravity: `{}`).
# See: docs/service-access.md → "Secrets and agents". Tests: scripts/tests/test-secret-read-guard.sh
set -u
rt="${1:-claude}"
pass() { case "$rt" in gemini|antigravity) echo '{}' ;; esac; exit 0; }
in="$(cat)"
case "$in" in *secret*|*security*) ;; *) pass ;; esac   # the common case: no parsing

if command -v jq >/dev/null 2>&1; then
  cmd="$(printf '%s' "$in" | jq -r '
    ((.toolArgs | if type == "string" then (fromjson? // {}) else . end | .command?)
     // .tool_input.command? // .toolCall.args.CommandLine?) | strings' 2>/dev/null)"
else   # no jq: treat every JSON string in the payload as a command
  cmd="$(printf '%s' "$in" | sed 's/\\n/"/g' | tr '"' '\n')"
fi
[ -n "$cmd" ] || pass
cmd="$(printf '%s\n' "$cmd" | sed -e ':a' -e '/\\$/{N' -e 's/\\\n/ /' -e 'ta' -e '}')"   # join continued lines

S='[[:space:]]'
# Where a command can start: line start, after an operator, inside sh -c "…" or eval.
start="(^|[;&|(){\`!]|-[a-z]*c$S+[\"']|eval$S+[\"']?)$S*"
# Words that can stand before the command proper: wrappers (with flags), VAR=value.
pre="((env|exec|command|builtin|sudo|nohup|time|nice|then|do|else|if|while|until|xargs|source|\\.|bash|sh|zsh)($S+-[^[:space:]]+($S+[0-9]+)?)*$S+|[A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*$S+)*"
path="[\"']?([^[:space:];|&\"']*/)?"
end="([^A-Za-z0-9_-]|$)"
if printf '%s\n' "$cmd" | grep -Eq \
  -e "$start$pre${path}secret\\.sh[\"']?$S+[\"']?get$end" \
  -e "$start$pre${path}security$S([^;|&]*$S)?find-(generic|internet)-password$S([^;|&]*$S)?-[a-z]*[wg][a-z]*$end" \
  -e "$start$pre${path}security$S([^;|&]*$S)?dump-keychain$S([^;|&]*$S)?-[a-z]*d[a-z]*$end" \
  -e "$start$pre${path}secret-tool$S+(lookup|search)$end"
then :; else pass; fi

why='Refused: this command prints a secret value into the session transcript. Run a script that reads the secret itself and prints nothing but names and exit codes; to see whether an item exists, use scripts/secret.sh list, or security find-generic-password without -w. A one-off read is for the user to run. See docs/service-access.md, "Secrets and agents".'
j="$(printf '%s' "$why" | sed 's/"/\\"/g')"
case "$rt" in
  copilot) printf '{"permissionDecision":"deny","permissionDecisionReason":"%s","hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$j" "$j"; exit 0 ;;
  antigravity) printf '{"decision":"deny","reason":"%s"}\n' "$j"; exit 0 ;;
  *) printf '%s\n' "$why" >&2; exit 2 ;;
esac
