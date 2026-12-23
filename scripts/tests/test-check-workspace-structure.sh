#!/usr/bin/env bash
# File: scripts/tests/test-check-workspace-structure.sh
# Purpose: check-workspace-structure.sh fails on a broken workspace: a minimal
#          valid fixture exits 0, then a missing dir, a broken entrypoint
#          symlink, a non-executable script, and a scripts/ tree entry in
#          docs/workspace-structure.md naming a missing file each exit 1 with a
#          ✗ reason; so does a .gitignore missing a required rule (W6) and a
#          tracked shebang script with no eol=lf .gitattributes rule (W7), a
#          rule present only in a machine-local exclude file (W8), and a file
#          already tracked under a required rule (W9). W10: CRLF rules file.
#          (The date-line warning is covered by test-context-prefix-stability.sh.)
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }

# fixture <dir>: the smallest workspace the check accepts.
fixture() {
  rm -rf "$1"
  mkdir -p "$1"/{docs/repo-context/_templates,skills,work,prompt-library,references,repos,scripts,.github}
  cp "$SRC_ROOT/scripts/check-workspace-structure.sh" "$1/scripts/"
  printf '# ctx\n' > "$1/CONTEXT.md"
  for l in CLAUDE.md AGENTS.md GEMINI.md; do ln -s CONTEXT.md "$1/$l"; done
  ln -s ../CONTEXT.md "$1/.github/copilot-instructions.md"
  printf '# registry\n' > "$1/docs/repos-registry.md"
  ln -s ../docs/repos-registry.md "$1/repos/README.md"
  for f in code-structure.md design.md api.md; do : > "$1/docs/repo-context/_templates/$f"; done
  mkdir -p "$1/scripts/lib"
  cp "$SRC_ROOT/scripts/lib/required-ignores.txt" "$SRC_ROOT/scripts/lib/required-ignores.sh" "$1/scripts/lib/" 2>/dev/null
}
run() { bash "$1/scripts/check-workspace-structure.sh" 2>&1; }

echo "W1: minimal valid workspace — exit 0"
fixture "$TMP/w"; out="$(run "$TMP/w")"; rc=$?
assert_eq "W1 exit 0" "$rc" "0"

echo "W2: missing required dir — exit 1"
fixture "$TMP/w"; rmdir "$TMP/w/references"; out="$(run "$TMP/w")"; rc=$?
assert_eq "W2 exit 1" "$rc" "1"
assert_contains "W2 reason" "$out" "missing dir references"

echo "W3: broken entrypoint symlink — exit 1"
fixture "$TMP/w"; rm "$TMP/w/AGENTS.md"; ln -s NOPE.md "$TMP/w/AGENTS.md"; out="$(run "$TMP/w")"; rc=$?
assert_eq "W3 exit 1" "$rc" "1"
assert_contains "W3 reason" "$out" "broken/missing symlink AGENTS.md — run scripts/setup.sh"

echo "W4: script not executable — exit 1"
fixture "$TMP/w"; printf '#!/bin/sh\n' > "$TMP/w/scripts/x.sh"; chmod -x "$TMP/w/scripts/x.sh"
out="$(run "$TMP/w")"; rc=$?
assert_eq "W4 exit 1" "$rc" "1"
assert_contains "W4 reason" "$out" "not executable scripts/x.sh"

echo "W5: scripts/ tree in workspace-structure.md names a missing script — exit 1"
fixture "$TMP/w"
cat > "$TMP/w/docs/workspace-structure.md" <<'MD'
## `scripts/` — Bootstrap and Utility Scripts

```
scripts/
├── check-workspace-structure.sh   # this check
├── gone.sh                        # removed long ago
├── hooks/                         # a dir
│   └── nested-*.sh                #   nested lines are not checked
└── tests/                         # suites
```
MD
mkdir -p "$TMP/w/scripts/hooks" "$TMP/w/scripts/tests"
out="$(run "$TMP/w")"; rc=$?
assert_eq "W5 exit 1" "$rc" "1"
assert_contains "W5 reason" "$out" "scripts/gone.sh"
# Byte locale (Linux POSIX/C): a [├└] bracket matches single bytes, so no
# tree line parsed and the check passed vacuously (L112).
out="$(LC_ALL=C LANG=C run "$TMP/w")"; rc=$?
assert_eq "W5c exit 1 under LC_ALL=C" "$rc" "1"
assert_contains "W5c reason under LC_ALL=C" "$out" "scripts/gone.sh"
touch "$TMP/w/scripts/gone.sh"; chmod +x "$TMP/w/scripts/gone.sh"
out="$(run "$TMP/w")"; rc=$?
assert_eq "W5 exit 0 once the script exists" "$rc" "0"

echo "W6: .gitignore misses a required rule — exit 1, names the rule"
fixture "$TMP/w"; git -C "$TMP/w" init -q
grep -v '^work/\*/\.interactive$' "$SRC_ROOT/.gitignore" > "$TMP/w/.gitignore"
out="$(run "$TMP/w")"; rc=$?
assert_eq "W6a exit 1" "$rc" "1"
assert_contains "W6b reason" "$out" "work/*/.interactive"
cp "$SRC_ROOT/.gitignore" "$TMP/w/.gitignore"
out="$(run "$TMP/w")"; rc=$?
assert_eq "W6c exit 0 with the template .gitignore" "$rc" "0"

echo "W7: a tracked shebang script without an eol=lf rule — exit 1, names it"
# A Windows checkout (core.autocrlf=true) gives such a script CRLF line
# endings and '#!/usr/bin/env bash\r' then fails to run under WSL.
fixture "$TMP/w"; git -C "$TMP/w" init -q
cp "$SRC_ROOT/.gitignore" "$TMP/w/.gitignore"
printf '#!/usr/bin/env bash\n:\n' > "$TMP/w/scripts/git-hooks-pre-commit"
printf '# not a script\n' > "$TMP/w/notes.txt"
git -C "$TMP/w" add -A
out="$(run "$TMP/w")"; rc=$?
assert_eq "W7a exit 1" "$rc" "1"
assert_contains "W7b names the script and the line to add" "$out" "add the line: scripts/git-hooks-pre-commit text eol=lf"
cp "$SRC_ROOT/.gitattributes" "$TMP/w/.gitattributes"
printf 'scripts/git-hooks-pre-commit text eol=lf\n' >> "$TMP/w/.gitattributes"
out="$(run "$TMP/w")"; rc=$?
assert_eq "W7c exit 0 once a rule covers it" "$rc" "0"
echo "W7d: the template's own .gitattributes covers every tracked shebang file"
out="$(bash "$SRC_ROOT/scripts/check-workspace-structure.sh" 2>&1)"
case "$out" in *"lacks an eol=lf"*) bad "W7d template scripts lack eol=lf: $(printf '%s\n' "$out" | grep 'eol=lf')" ;; *) ok "W7d" ;; esac
echo "W7e: scripts/lib/*.txt is eol=lf (a CRLF rules file breaks the parse)"
assert_eq "W7e" "$(git -C "$SRC_ROOT" check-attr eol scripts/lib/required-ignores.txt | sed 's/.*: eol: //')" "lf"
echo "W7f: context-budget.env is eol=lf at the root and per item (a CRLF value breaks the numeric compare)"
assert_eq "W7f root" "$(git -C "$SRC_ROOT" check-attr eol context-budget.env | sed 's/.*: eol: //')" "lf"
assert_eq "W7f item" "$(git -C "$SRC_ROOT" check-attr eol work/any-item/context-budget.env | sed 's/.*: eol: //')" "lf"

echo "W8: a required rule only in a machine-local exclude file does not count (PR #78 review #2)"
fixture "$TMP/w"; git -C "$TMP/w" init -q
grep -v '^\.env$' "$SRC_ROOT/.gitignore" > "$TMP/w/.gitignore"
printf '.env\n' >> "$TMP/w/.git/info/exclude"
out="$(run "$TMP/w")"; rc=$?
assert_eq "W8a exit 1 (.git/info/exclude)" "$rc" "1"
assert_contains "W8b names the rule" "$out" ".gitignore lacks .env"
fixture "$TMP/w"; git -C "$TMP/w" init -q
grep -v '^\.env$' "$SRC_ROOT/.gitignore" > "$TMP/w/.gitignore"
printf '.env\n' > "$TMP/excludes"; git -C "$TMP/w" config core.excludesFile "$TMP/excludes"
out="$(run "$TMP/w")"; rc=$?
assert_eq "W8c exit 1 (core.excludesFile)" "$rc" "1"

echo "W9: a file tracked despite a required rule — exit 1 with git rm --cached (review #3)"
fixture "$TMP/w"; git -C "$TMP/w" init -q
cp "$SRC_ROOT/.gitignore" "$TMP/w/.gitignore"
mkdir -p "$TMP/w/work/x"; printf 'SECRET=1\n' > "$TMP/w/.env"; printf '{}\n' > "$TMP/w/work/x/session-state.json"
git -C "$TMP/w" add -f .env work/x/session-state.json
out="$(run "$TMP/w")"; rc=$?
assert_eq "W9a exit 1" "$rc" "1"
assert_contains "W9b names .env" "$out" "git rm --cached '.env'"
assert_contains "W9c names the state file" "$out" "work/x/session-state.json"
git -C "$TMP/w" rm -q --cached .env work/x/session-state.json
out="$(run "$TMP/w")"; rc=$?
assert_eq "W9d exit 0 once untracked" "$rc" "0"

echo "W10: a CRLF copy of required-ignores.txt still passes (review #9)"
fixture "$TMP/w"; git -C "$TMP/w" init -q
cp "$SRC_ROOT/.gitignore" "$TMP/w/.gitignore"
sed 's/$/\r/' "$SRC_ROOT/scripts/lib/required-ignores.txt" > "$TMP/w/scripts/lib/required-ignores.txt"
out="$(run "$TMP/w")"; rc=$?
assert_eq "W10 exit 0" "$rc" "0"

echo
echo "check-workspace-structure: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
