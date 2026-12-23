#!/usr/bin/env bash
# File: scripts/tests/test-copilot-allow-hook.sh
# Purpose: Regression tests for scripts/hooks/copilot-allow-workspace-scripts.sh —
#          the Copilot CLI preToolUse hook that pre-approves a lone call to a
#          workspace script. Self-contained: throwaway workspace in mktemp -d;
#          asserts the hook's stdout (allow JSON or nothing) and exit 0 always.
set -u
unset WORKSPACE_ROOT   # else the sandbox hooks write to the inherited root
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/scripts/hooks" "$TMP/scripts/lib"
cp "$SRC_ROOT/scripts/hooks/copilot-allow-workspace-scripts.sh" "$TMP/scripts/hooks/" 2>/dev/null || true
cp "$SRC_ROOT/scripts/lib/copilot-rules.sh" "$TMP/scripts/lib/" 2>/dev/null || true
HOOK="$TMP/scripts/hooks/copilot-allow-workspace-scripts.sh"
printf '#!/bin/sh\n' > "$TMP/scripts/plan.sh"; chmod +x "$TMP/scripts/plan.sh"
printf '#!/bin/sh\n' > "$TMP/scripts/notes.txt"                      # not executable
for n in copilot.sh setup-vscode-rules.py remote-ide.sh vscode-chat-session.sh; do                         # never pre-approved
  printf '#!/bin/sh\n' > "$TMP/scripts/$n"; chmod +x "$TMP/scripts/$n"
done
printf '#!/bin/sh\n' > "$TMP/scripts/lib/x.sh"; chmod +x "$TMP/scripts/lib/x.sh"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq() { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }

# run <command> -> "allow", "silent", or "rc=<n>" when the hook fails
run() {
  [ -x "$HOOK" ] || { echo "missing"; return; }
  local out rc
  out="$(jq -cn --arg c "$1" '{toolName:"bash", toolArgs:{command:$c}}' | "$HOOK" 2>/dev/null)"; rc=$?
  [ "$rc" -eq 0 ] || { echo "rc=$rc"; return; }
  case "$out" in
    "") echo silent ;;
    *) [ "$(printf '%s' "$out" | jq -r .permissionDecision 2>/dev/null)" = allow ] && echo allow || echo "bad:$out" ;;
  esac
}

echo "A: a lone workspace script call is allowed"
assert_eq "A1: plain"               "$(run 'scripts/plan.sh status --project p')" allow
assert_eq "A2: ./ prefix"           "$(run './scripts/plan.sh --help')" allow
assert_eq "A3: quoted args"         "$(run 'scripts/plan.sh record --label "a b"')" allow
assert_eq "A4: trailing 2>&1"       "$(run 'scripts/plan.sh --help 2>&1')" allow

echo "B: anything that could run something else stays with Copilot"
assert_eq "B1: ; chain"             "$(run 'scripts/plan.sh x; rm -rf /tmp/y')" silent
assert_eq "B2: && chain"            "$(run 'scripts/plan.sh x && git push')" silent
assert_eq "B3: pipe"                "$(run 'scripts/plan.sh x | sh')" silent
assert_eq "B4: command substitution" "$(run 'scripts/plan.sh $(curl evil)')" silent
assert_eq "B5: backticks"           "$(run 'scripts/plan.sh `id`')" silent
assert_eq "B6: redirect to a file"  "$(run 'scripts/plan.sh x > ~/.bashrc')" silent
assert_eq "B7: newline"             "$(run $'scripts/plan.sh x\nrm -rf /')" silent
assert_eq "B8: background &"        "$(run 'scripts/plan.sh x & rm y')" silent
assert_eq "B9: path traversal"      "$(run 'scripts/../../evil.sh')" silent
assert_eq "B10: subdirectory"       "$(run 'scripts/lib/x.sh')" silent
assert_eq "B11: not executable"     "$(run 'scripts/notes.txt')" silent
assert_eq "B12: missing script"     "$(run 'scripts/nope.sh')" silent
assert_eq "B13: env prefix"         "$(run 'FOO=1 scripts/plan.sh x')" silent
assert_eq "B14: other command"      "$(run 'git status')" silent
assert_eq "B15: the Copilot wrapper" "$(run 'scripts/copilot.sh -p hi')" silent
assert_eq "B16: the User-settings writer" "$(run 'scripts/setup-vscode-rules.py')" silent
assert_eq "B17: the remote IDE service (licence, purge)" "$(run 'scripts/remote-ide.sh up --accept-license')" silent
assert_eq "B18: the chat driver (would start an approving chat)" "$(run 'scripts/vscode-chat-session.sh --project x')" silent

echo "C: never fails (a failing preToolUse hook denies the call)"
out="$(printf 'not json' | "$HOOK" 2>/dev/null)"; rc=$?
assert_eq "C1: garbage stdin exits 0" "$rc" 0
assert_eq "C2: garbage stdin is silent" "$out" ""
out="$(printf '{"toolName":"edit","toolArgs":{"path":"a"}}' | "$HOOK" 2>/dev/null)"; rc=$?
assert_eq "C3: non-shell tool exits 0 silent" "$rc:$out" "0:"

echo "D: the hook config wires it for Copilot CLI"
CFG="$SRC_ROOT/.github/hooks/workspace-scripts.json"
assert_eq "D1: preToolUse runs the hook" \
  "$(jq -r '.hooks.preToolUse[0].bash' "$CFG" 2>/dev/null)" "scripts/hooks/copilot-allow-workspace-scripts.sh"

echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
