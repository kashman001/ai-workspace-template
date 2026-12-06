#!/usr/bin/env bash
# File: scripts/tests/test-setup-vscode-rules.sh
# Purpose: Regression tests for scripts/setup-vscode-rules.py — merges the
#          reference chat.tools.terminal.autoApprove rules from
#          .vscode/settings.json into a VS Code USER settings.json (JSONC),
#          adding only missing rules, keeping comments and the user's own
#          entries, backing up before a write. Self-contained: every run
#          targets a throwaway file via --settings.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TOOL="$SRC_ROOT/scripts/setup-vscode-rules.py"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# The reference rules (whole-line // comments only in that file).
RULES="$(grep -v '^[[:space:]]*//' "$SRC_ROOT/.vscode/settings.json" \
  | jq -r '."chat.tools.terminal.autoApprove" | keys[]')"
NRULES="$(printf '%s\n' "$RULES" | grep -c .)"
PLAN_RULE='/^(\.\/)?scripts\/plan\.sh(\s|$)/'

# Parse a JSONC file the way VS Code does (comments + trailing commas) and
# print the autoApprove object as compact JSON.
aa() { python3 -I - "$1" <<'EOF'
import json, re, sys
t = open(sys.argv[1]).read()
out, i, n = [], 0, len(t)
while i < n:
    c = t[i]
    if c == '"':
        j = i + 1
        while t[j] != '"':
            j += 2 if t[j] == '\\' else 1
        out.append(t[i:j+1]); i = j + 1
    elif t.startswith('//', i):
        i = t.find('\n', i) if '\n' in t[i:] else n
    elif t.startswith('/*', i):
        i = t.index('*/', i) + 2
    else:
        out.append(c); i += 1
s = re.sub(r',(\s*[}\]])', r'\1', ''.join(out))
print(json.dumps(json.loads(s).get("chat.tools.terminal.autoApprove"), sort_keys=True))
EOF
}
nbak() { ls "$1".bak-* 2>/dev/null | wc -l | tr -d ' '; }

echo "S1: missing settings.json is created with every rule"
f="$TMP/s1/settings.json"; mkdir -p "$TMP/s1"
out="$("$TOOL" --settings "$f" 2>&1)"; rc=$?
check "S1a: exit 0" '[ "$rc" -eq 0 ]'
check "S1b: all $NRULES rules, all true" \
  '[ "$(aa "$f" | jq "[.[] | select(.==true)] | length")" = "$NRULES" ]'

echo "S2: existing file without the key — comments and other keys kept"
mkdir -p "$TMP/s2"; f="$TMP/s2/settings.json"
cat > "$f" <<'EOF'
// my comment
{
  /* block */ "editor.fontSize": 13, // trailing comment
  "a.b": [1, 2,],
}
EOF
out="$("$TOOL" --settings "$f" 2>&1)"; rc=$?
check "S2a: exit 0" '[ "$rc" -eq 0 ]'
check "S2b: comments kept" 'grep -q "// my comment" "$f" && grep -q "/\* block \*/" "$f" && grep -q "// trailing comment" "$f"'
check "S2c: all rules added" '[ "$(aa "$f" | jq length)" = "$NRULES" ]'
check "S2d: other keys kept" 'grep -q "\"editor.fontSize\": 13" "$f"'
check "S2e: one backup written" '[ "$(nbak "$f")" = 1 ]'

echo "S3: existing key — only missing rules added, user entries untouched"
mkdir -p "$TMP/s3"; f="$TMP/s3/settings.json"
cat > "$f" <<'EOF'
{
  "chat.tools.terminal.autoApprove": {
    // mine
    "printf": false,
    "ps": true
  }
}
EOF
out="$("$TOOL" --settings "$f" 2>&1)"; rc=$?
check "S3a: exit 0" '[ "$rc" -eq 0 ]'
check "S3b: user's printf=false kept" '[ "$(aa "$f" | jq ".printf")" = false ]'
check "S3c: user's own rule kept" '[ "$(aa "$f" | jq ".ps")" = true ]'
check "S3d: other rules added" '[ "$(aa "$f" | jq --arg k "$PLAN_RULE" ".[\$k]")" = true ]'
check "S3e: count = rules + user extra" '[ "$(aa "$f" | jq length)" = "$((NRULES + 1))" ]'
check "S3f: comment inside the object kept" 'grep -q "// mine" "$f"'
check "S3g: kept setting reported" 'printf "%s" "$out" | grep -q "printf"'

echo "S4: idempotent — second run changes nothing, no new backup"
before="$(cat "$f")"; nb="$(nbak "$f")"
out="$("$TOOL" --settings "$f" 2>&1)"; rc=$?
check "S4a: exit 0" '[ "$rc" -eq 0 ]'
check "S4b: file unchanged" '[ "$(cat "$f")" = "$before" ]'
check "S4c: no new backup" '[ "$(nbak "$f")" = "$nb" ]'

echo "S5: --dry-run lists, writes nothing, exit 3 when rules are missing"
mkdir -p "$TMP/s5"; f="$TMP/s5/settings.json"; printf '{\n  "x": 1\n}\n' > "$f"
before="$(cat "$f")"
out="$("$TOOL" --dry-run --settings "$f" 2>&1)"; rc=$?
check "S5a: exit 3" '[ "$rc" -eq 3 ]'
check "S5b: file unchanged, no backup" '[ "$(cat "$f")" = "$before" ] && [ "$(nbak "$f")" = 0 ]'
check "S5c: lists a rule" 'printf "%s" "$out" | grep -qF "scripts\\/plan\\.sh"'
"$TOOL" --settings "$f" >/dev/null 2>&1
"$TOOL" --dry-run --settings "$f" >/dev/null 2>&1; rc=$?
check "S5d: exit 0 once up to date" '[ "$rc" -eq 0 ]'

echo "S6: empty autoApprove object and empty file"
mkdir -p "$TMP/s6"; f="$TMP/s6/settings.json"
printf '{ "chat.tools.terminal.autoApprove": {} }\n' > "$f"
"$TOOL" --settings "$f" >/dev/null 2>&1; rc=$?
check "S6a: empty object filled" '[ "$rc" -eq 0 ] && [ "$(aa "$f" | jq length)" = "$NRULES" ]'
printf '{}' > "$f"
"$TOOL" --settings "$f" >/dev/null 2>&1; rc=$?
check "S6b: empty top-level object filled" '[ "$rc" -eq 0 ] && [ "$(aa "$f" | jq length)" = "$NRULES" ]'

echo "S7: unparseable or wrong-shaped file — refused, untouched"
mkdir -p "$TMP/s7"; f="$TMP/s7/settings.json"
printf '{ "a": \n' > "$f"; before="$(cat "$f")"
"$TOOL" --settings "$f" >/dev/null 2>&1; rc=$?
check "S7a: broken JSON refused" '[ "$rc" -ne 0 ] && [ "$rc" -ne 3 ] && [ "$(cat "$f")" = "$before" ]'
printf '{ "chat.tools.terminal.autoApprove": true }\n' > "$f"; before="$(cat "$f")"
"$TOOL" --settings "$f" >/dev/null 2>&1; rc=$?
check "S7b: non-object value refused" '[ "$rc" -ne 0 ] && [ "$rc" -ne 3 ] && [ "$(cat "$f")" = "$before" ]'

echo "S8: default discovery — no VS Code user dir means skip, exit 0"
out="$(HOME="$TMP/nohome" XDG_CONFIG_HOME= APPDATA= "$TOOL" 2>&1)"; rc=$?
check "S8: exit 0, says skipping" '[ "$rc" -eq 0 ] && printf "%s" "$out" | grep -qi "skip"'

echo
echo "test-setup-vscode-rules: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
