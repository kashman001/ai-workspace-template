#!/usr/bin/env bash
# run-checks: slow
# File: scripts/tests/test-check-dependencies.sh
# Purpose: Regression tests for the runtime-aware context-budget hooks check in
#          check-dependencies.sh (backlog M24): committed non-Claude wiring must
#          satisfy the check on a pristine clone, the tracked Claude wiring
#          (.claude/settings.json) is required only when `claude` is installed,
#          and a tree with no wiring at all still fails. D6: gitleaks and the
#          secret-scan hook (core.hooksPath=scripts/git-hooks) are required.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Sandbox workspace: the script under test resolves ROOT from its own path,
# so a copy under $TMP/ws/scripts sees $TMP/ws as the workspace.
WS="$TMP/ws"
mkdir -p "$WS/scripts"
cp "$ROOT/scripts/check-dependencies.sh" "$WS/scripts/"

# A PATH without user-local/homebrew dirs, so a real `claude` install on this
# machine can't leak into the "claude absent" scenarios. Core tools the script
# needs (grep, ls, uname, head, git) live in /usr/bin:/bin.
BASE_PATH="/usr/bin:/bin"
STUB="$TMP/stub-bin"
mkdir -p "$STUB"
printf '#!/bin/sh\necho claude stub 1.0\n' > "$STUB/claude"
chmod +x "$STUB/claude"

wire_committed() {  # the wiring a pristine clone ships
  mkdir -p "$WS/.codex" "$WS/.gemini" "$WS/.opencode/plugins" "$WS/.github/hooks"
  echo 'command = "scripts/hooks/context-budget-codex-hook.sh"' > "$WS/.codex/config.toml"
  echo '{"command": "scripts/hooks/context-budget-gemini-hook.sh"}' > "$WS/.gemini/settings.json"
  : > "$WS/.opencode/plugins/context-budget.js"
  : > "$WS/.github/hooks/context-budget.json"
}
unwire_all() {
  rm -rf "$WS/.codex" "$WS/.gemini" "$WS/.opencode" "$WS/.github" "$WS/.claude"
}

echo "D1: pristine clone, claude not installed — committed wiring satisfies the hooks check"
unwire_all; wire_committed
out="$(PATH="$BASE_PATH" "$WS/scripts/check-dependencies.sh" 2>&1)"
if echo "$out" | grep -q 'hooks.*wired:.*codex.*gemini.*opencode.*copilot'; then
  ok "D1: hooks reported wired for the committed runtimes"
else
  bad "D1: expected committed wiring to pass; got: $(echo "$out" | grep hooks)"
fi
if echo "$out" | grep -qE 'hooks +MISSING'; then
  bad "D1: hooks flagged MISSING on a pristine clone"
else
  ok "D1: no hooks MISSING line"
fi

echo "D2: claude installed but its tracked settings absent — required failure"
out="$(PATH="$STUB:$BASE_PATH" "$WS/scripts/check-dependencies.sh" 2>&1)"; rc=$?
if [ "$rc" -ne 0 ] && echo "$out" | grep -q 'claude is installed but its context-budget hooks are not wired'; then
  ok "D2: exit $rc with the claude-specific MISSING message"
else
  bad "D2: expected exit 1 + claude MISSING message; rc=$rc, hooks line: $(echo "$out" | grep hooks)"
fi

echo "D3: claude installed and tracked settings wired — check passes and lists claude"
mkdir -p "$WS/.claude"
echo '{"hooks": "context-budget-claude-hook"}' > "$WS/.claude/settings.json"
out="$(PATH="$STUB:$BASE_PATH" "$WS/scripts/check-dependencies.sh" 2>&1)"
if echo "$out" | grep -q 'hooks.*wired:.*claude'; then
  ok "D3: hooks wired line includes claude"
else
  bad "D3: expected wired line including claude; got: $(echo "$out" | grep hooks)"
fi

echo "D4: no wiring for any runtime — required failure"
unwire_all
out="$(PATH="$BASE_PATH" "$WS/scripts/check-dependencies.sh" 2>&1)"; rc=$?
if [ "$rc" -ne 0 ] && echo "$out" | grep -q 'no runtime has context-budget hooks wired'; then
  ok "D4: exit $rc with the no-runtime MISSING message"
else
  bad "D4: expected exit 1 + no-runtime message; rc=$rc, hooks line: $(echo "$out" | grep hooks)"
fi

echo "D5: jq is a hard requirement (Stage 4 phase 0 pin) — absent fails, present passes"
# A PATH with everything in /usr/bin and /bin except jq: macOS ships /usr/bin/jq
# since 15, so BASE_PATH alone cannot prove absence.
NOJQ="$TMP/nojq"; mkdir -p "$NOJQ"
for p in /usr/bin/* /bin/*; do
  [ -x "$p" ] && [ "$(basename "$p")" != jq ] && ln -s "$p" "$NOJQ/$(basename "$p")" 2>/dev/null
done
unwire_all; wire_committed
out="$(PATH="$NOJQ" "$WS/scripts/check-dependencies.sh" 2>&1)"; rc=$?
if [ "$rc" -ne 0 ] && echo "$out" | grep -q 'jq .*MISSING (required)'; then
  ok "D5a: jq absent -> exit $rc with the required-MISSING line"
else
  bad "D5a: expected exit 1 + 'jq ... MISSING (required)'; rc=$rc, jq line: $(echo "$out" | grep jq)"
fi
printf '#!/bin/sh\necho jq-1.7 stub\n' > "$STUB/jq"; chmod +x "$STUB/jq"
out="$(PATH="$STUB:$NOJQ" "$WS/scripts/check-dependencies.sh" 2>&1)"
if echo "$out" | grep -q 'jq .*MISSING'; then
  bad "D5b: jq present but still reported MISSING: $(echo "$out" | grep jq)"
else
  ok "D5b: jq present -> no MISSING line for jq"
fi
rm -f "$STUB/jq"

echo "D6: secret-scan hook — gitleaks and core.hooksPath=scripts/git-hooks are both required"
unwire_all; wire_committed
git -C "$WS" init -q; mkdir -p "$WS/scripts/git-hooks"   # a real clone ships it
printf '#!/bin/sh\necho gitleaks stub 8\n' > "$STUB/gitleaks"; chmod +x "$STUB/gitleaks"
out="$(PATH="$STUB:$BASE_PATH" "$WS/scripts/check-dependencies.sh" 2>&1)"; rc=$?
if [ "$rc" -ne 0 ] && echo "$out" | grep -q 'hooksPath .*MISSING (required)'; then
  ok "D6a: hooksPath unset -> exit $rc with the hooksPath MISSING line"
else
  bad "D6a: expected exit 1 + hooksPath MISSING; rc=$rc, line: $(echo "$out" | grep hooksPath)"
fi
git -C "$WS" config core.hooksPath scripts/git-hooks
out="$(PATH="$STUB:$BASE_PATH" "$WS/scripts/check-dependencies.sh" 2>&1)"
if echo "$out" | grep -q 'hooksPath .*hook enabled' && ! echo "$out" | grep -q 'gitleaks.*MISSING'; then
  ok "D6b: hooksPath set + gitleaks present -> enabled, no gitleaks MISSING"
else
  bad "D6b: expected enabled line; got: $(echo "$out" | grep -E 'hooksPath|gitleaks')"
fi
# D6d/e: an absolute core.hooksPath naming this clone's scripts/git-hooks is
# the same hook (git honours it); one naming any other dir is not.
mkdir -p "$TMP/other-hooks"
git -C "$WS" config core.hooksPath "$WS/scripts/git-hooks"
out="$(PATH="$STUB:$BASE_PATH" "$WS/scripts/check-dependencies.sh" 2>&1)"
if echo "$out" | grep -q 'hooksPath .*hook enabled'; then
  ok "D6d: absolute hooksPath to this clone's scripts/git-hooks -> enabled"
else
  bad "D6d: expected enabled line; got: $(echo "$out" | grep hooksPath)"
fi
git -C "$WS" config core.hooksPath "$TMP/other-hooks"
out="$(PATH="$STUB:$BASE_PATH" "$WS/scripts/check-dependencies.sh" 2>&1)"
if echo "$out" | grep -q 'hooksPath .*MISSING (required)'; then
  ok "D6e: absolute hooksPath to another dir -> MISSING"
else
  bad "D6e: expected MISSING line; got: $(echo "$out" | grep hooksPath)"
fi
rm -f "$STUB/gitleaks"
out="$(PATH="$NOJQ" "$WS/scripts/check-dependencies.sh" 2>&1)"; rc=$?
if [ "$rc" -ne 0 ] && echo "$out" | grep -q 'gitleaks .*MISSING (required)'; then
  ok "D6c: gitleaks absent -> exit $rc with the required-MISSING line"
else
  bad "D6c: expected exit 1 + gitleaks MISSING; rc=$rc, line: $(echo "$out" | grep gitleaks)"
fi

echo "D7: rsync absent (slim Linux) — reported as recommended, naming its user (L113)"
NORSYNC="$TMP/norsync"; mkdir -p "$NORSYNC"
for p in /usr/bin/* /bin/*; do
  [ -x "$p" ] && [ "$(basename "$p")" != rsync ] && ln -s "$p" "$NORSYNC/$(basename "$p")" 2>/dev/null
done
out="$(PATH="$NORSYNC" "$WS/scripts/check-dependencies.sh" 2>&1)"
if echo "$out" | grep -q 'rsync .*needed for:.*sync-vendored-skills'; then
  ok "D7: rsync absent -> recommended line names sync-vendored-skills.sh"
else
  bad "D7: expected an rsync 'needed for: ... sync-vendored-skills' line; got: $(echo "$out" | grep rsync)"
fi

echo
echo "check-dependencies tests: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
