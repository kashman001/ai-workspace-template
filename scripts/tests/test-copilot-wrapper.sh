#!/usr/bin/env bash
# File: scripts/tests/test-copilot-wrapper.sh
# Purpose: Regression tests for the hand-started Copilot allow rules:
#          scripts/copilot.sh (Copilot CLI wrapper, rules from
#          scripts/lib/copilot-rules.sh) and the chat.tools.terminal.autoApprove
#          rules in .vscode/settings.json (Copilot in VS Code). Self-contained:
#          a throwaway workspace and a stub `copilot` on PATH that prints argv.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/ws/scripts/lib" "$TMP/bin"
cp "$SRC_ROOT/scripts/copilot.sh" "$TMP/ws/scripts/" 2>/dev/null || true
cp "$SRC_ROOT/scripts/lib/copilot-rules.sh" "$TMP/ws/scripts/lib/" 2>/dev/null || true
printf '#!/bin/sh\n' > "$TMP/ws/scripts/plan.sh"; chmod +x "$TMP/ws/scripts/plan.sh"
printf '#!/bin/sh\n' > "$TMP/ws/scripts/notes.txt"                      # not executable
printf '#!/bin/sh\n' > "$TMP/ws/scripts/setup-vscode-rules.py"; chmod +x "$TMP/ws/scripts/setup-vscode-rules.py"
printf '#!/bin/sh\n' > "$TMP/ws/scripts/lib/x.sh"; chmod +x "$TMP/ws/scripts/lib/x.sh"
printf '#!/bin/sh\nfor a in "$@"; do echo "ARG:$a"; done\nexit 7\n' > "$TMP/bin/copilot"
chmod +x "$TMP/bin/copilot"
WRAP="$TMP/ws/scripts/copilot.sh"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
has()    { printf '%s\n' "$2" | grep -qxF "$3" && ok "$1" || bad "$1 (no line [$3])"; }
hasnt()  { printf '%s\n' "$2" | grep -qF "$3" && bad "$1 (found [$3])" || ok "$1"; }

echo "W: scripts/copilot.sh"
if [ -x "$WRAP" ]; then
  out="$(cd "$TMP" && PATH="$TMP/bin:$PATH" "$WRAP" --resume "two words" 2>&1)"; rc=$?
else
  out="missing"; rc=127
fi
first="$(printf '%s\n' "$out" | head -2 | tr '\n' '|')"
[ "$first" = "ARG:--resume|ARG:two words|" ] && ok "W1: user args first, intact" || bad "W1: user args first, intact (got [$first])"
has   "W2a: --allow-tool passed"            "$out" "ARG:--allow-tool"
has   "W2b: rule for each workspace script" "$out" "ARG:shell(scripts/plan.sh:*)"
hasnt "W2c: no rule for a subdirectory"     "$out" "scripts/lib"
hasnt "W2d: no rule for a non-executable"   "$out" "notes.txt"
hasnt "W2e: no rule for the wrapper itself" "$out" "scripts/copilot.sh"
hasnt "W2f: no rule for the User-settings writer" "$out" "setup-vscode-rules"
has   "W3a: printf allowed"                 "$out" "ARG:shell(printf)"
has   "W3b: exit allowed"                   "$out" "ARG:shell(exit)"
[ "$rc" -eq 7 ] && ok "W4: exits with copilot's status" || bad "W4: exits with copilot's status (rc=$rc)"

echo "V: .vscode/settings.json chat.tools.terminal.autoApprove"
# JSONC: drop whole-line // comments (rule regexes contain \\/, never //).
rules="$(grep -v '^[[:space:]]*//' "$SRC_ROOT/.vscode/settings.json" \
  | jq -r '."chat.tools.terminal.autoApprove" // {} | to_entries[] | select(.value==true) | .key' 2>/dev/null)"
key_for() { printf '/^(\\.\\/)?scripts\\/%s(\\s|$)/' "$(printf '%s' "$1" | sed 's/\./\\./g')"; }
. "$SRC_ROOT/scripts/lib/copilot-rules.sh"
want=""; for f in "$SRC_ROOT"/scripts/*; do
  n="${f##*/}"; [ -f "$f" ] && [ -x "$f" ] && ! copilot_no_rule "$n" && want="$want$(key_for "$n")"$'\n'
done
got_scripts="$(printf '%s\n' "$rules" | grep 'scripts' | sort)"
want_scripts="$(printf '%s' "$want" | sort)"
[ -n "$want_scripts" ] && [ "$got_scripts" = "$want_scripts" ] \
  && ok "V1: one rule per executable script, no extras" \
  || bad "V1: rules out of sync with scripts/ — diff: $(diff <(printf '%s\n' "$want_scripts") <(printf '%s\n' "$got_scripts") | grep '^[<>]' | head -5 | tr '\n' ' ')"
hasnt "V1b: no rule for the User-settings writer" "$rules" "setup-vscode-rules"
hasnt "V1c: no rule for the remote IDE service script" "$rules" "remote-ide"
hasnt "V1d: no rule for the chat driver" "$rules" "vscode-chat-session"
has "V2a: printf allowed" "$rules" "printf"
has "V2b: exit allowed"   "$rules" "exit"
# The regexes are JS; perl agrees on this subset.
k="$(key_for plan.sh)"; re="${k#/}"; re="${re%/}"
m() { printf '%s' "$1" | perl -ne "exit(/$re/ ? 0 : 1)"; }
m "scripts/plan.sh status"   && ok "V3a: matches a call with args" || bad "V3a: matches a call with args"
m "./scripts/plan.sh"        && ok "V3b: matches ./scripts/"       || bad "V3b: matches ./scripts/"
m "scripts/plan.shx"         && bad "V3c: rejects a longer name"   || ok "V3c: rejects a longer name"
m "scripts/lib/plan.sh"      && bad "V3d: rejects a subdirectory"  || ok "V3d: rejects a subdirectory"
m "x scripts/plan.sh"        && bad "V3e: anchored at the start"   || ok "V3e: anchored at the start"

echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
