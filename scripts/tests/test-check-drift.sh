#!/usr/bin/env bash
# File: scripts/tests/test-check-drift.sh
# Purpose: check-drift.sh contract — over a fixture workspace (DRIFT_ROOT) it
#          reports exactly: dead backticked docs/skills/scripts paths in tracked
#          .md files (allow-listed and placeholder paths skipped, ADR hits only
#          warned), gotchas past review age, an oversize CONTEXT.md, and docs/
#          entries missing from docs/README.md, and (as a warning, DRIFT_TODAY
#          fixing the date) vendored skills or references/ files pinned over
#          60 days ago, from any upstream, naming the oldest, and
#          .claude/commands/ wrappers that restate their skill (a list, a
#          step sequence, an arrowed flow, or a body over 4 lines), a
#          WARN/STOP NNNK figure or session-floor figure that disagrees with
#          its canonical home, and backticked /commands that resolve to no
#          wrapper or skill (vendored files, ADRs and SLASH_ALLOW names
#          skipped; template-only paths an instance prunes are not dead).
#          One line per finding, exit 1 if any failure; warnings
#          alone exit 0.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
CD="$SRC_ROOT/scripts/check-drift.sh"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }
assert_absent()   { case "$2" in *"$3"*) bad "$1 (found [$3])" ;; *) ok "$1" ;; esac; }

# clean <dir>: a tracked workspace with no drift.
clean() {
  mkdir -p "$1/docs/adr" "$1/docs/runbooks" "$1/scripts" "$1/skills/foo" "$1/work/x" "$1/docs/archive"
  printf '# ctx\nSee `docs/zoom-model.md` and `scripts/run.sh --fast`.\n' > "$1/CONTEXT.md"
  printf '# zoom\n' > "$1/docs/zoom-model.md"
  : > "$1/docs/.nojekyll"
  printf '# idx\n[z](zoom-model.md) [ok](operational-knowledge.md) [adr](adr/README.md) [rb](runbooks/)\n[ar](archive/)\n' > "$1/docs/README.md"
  printf '# adr\n' > "$1/docs/adr/README.md"
  printf '# rb\n' > "$1/docs/runbooks/x.md"
  printf '# old\n`docs/gone.md`\n' > "$1/docs/archive/old.md"
  printf '# ok\n\n## Fresh gotcha\n\n**Last confirmed:** %s\n' "$(date +%F)" > "$1/docs/operational-knowledge.md"
  printf '#!/usr/bin/env bash\n' > "$1/scripts/run.sh"
  printf '# foo\nUse `skills/foo/SKILL.md`, `docs/<name>.md`, `work/NN-x.md`, `skills/*/SKILL.md`.\nVendored from `skills/engineering/tdd/`.\n' > "$1/skills/foo/SKILL.md"
  printf '`docs/nowhere.md`\n' > "$1/work/x/notes.md"
  mkdir -p "$1/.claude/commands"
  printf -- '---\ndescription: x\n---\n\nFoo: **$ARGUMENTS**\n\nRun the **foo** skill: `skills/foo/SKILL.md`.\nSee `docs/zoom-model.md` → "Z0".\n' > "$1/.claude/commands/foo.md"
  git -C "$1" init -q && git -C "$1" add -A
}

echo "D1: clean workspace — no findings, exit 0"
clean "$TMP/a"
out="$(DRIFT_ROOT="$TMP/a" bash "$CD" 2>&1)"; rc=$?
assert_eq "D1 exit" "$rc" "0"
assert_absent "D1 work/ and docs/archive/ not swept" "$out" "nowhere.md"
assert_absent "D1 archive not swept" "$out" "gone.md"
assert_absent "D1 allow-listed upstream path" "$out" "skills/engineering"
assert_absent "D1 placeholder/glob skipped" "$out" "<name>"
assert_absent "D1 dotfiles in docs/ need no index entry" "$out" ".nojekyll"

echo "D2: one of each finding — exactly those, exit 1"
clean "$TMP/b"
printf 'Run `scripts/missing.sh` now.\n' >> "$TMP/b/skills/foo/SKILL.md"
printf 'Hook was `scripts/hooks/old-hook.sh`.\n' > "$TMP/b/docs/adr/0001-x.md"
printf '\n## Stale gotcha\n\n**Last confirmed:** 2000-01-01\n' >> "$TMP/b/docs/operational-knowledge.md"
head -c 17000 /dev/zero | tr '\0' 'x' >> "$TMP/b/CONTEXT.md"
printf '# new\n' > "$TMP/b/docs/unindexed.md"
printf '[adr](adr/0001-x.md)\n' >> "$TMP/b/docs/README.md"
git -C "$TMP/b" add -A
out="$(DRIFT_ROOT="$TMP/b" bash "$CD" 2>&1)"; rc=$?
assert_eq "D2 exit" "$rc" "1"
assert_contains "D2 dead path, with its file" "$out" "skills/foo/SKILL.md: scripts/missing.sh"
assert_contains "D2 ADR dead path is a warning" "$out" "WARN"
assert_contains "D2 ADR path named" "$out" "scripts/hooks/old-hook.sh"
assert_contains "D2 stale gotcha" "$out" "2000-01-01 ## Stale gotcha"
assert_contains "D2 stale gotcha names the remedy" "$out" "a person re-confirms it"
assert_contains "D2 unindexed doc names the remedy" "$out" "add a row for it there"
assert_absent "D2 fresh gotcha not reported" "$out" "Fresh gotcha"
assert_contains "D2 CONTEXT.md over budget" "$out" "CONTEXT.md is"
assert_contains "D2 over budget names the repair order" "$out" "move content to its proper home first, then condense"
assert_contains "D2 unindexed doc" "$out" "docs/unindexed.md"
assert_absent "D2 indexed folder not reported" "$out" "docs/runbooks"
assert_eq "D2 one line per finding (4 failures + 1 warning)" \
  "$(printf '%s\n' "$out" | grep -c -E '^(DRIFT|WARN) ')" "5"

echo "D2L: dead relative Markdown links"
clean "$TMP/l"
printf '[x](nope.md) [y](zoom-model.md#z0) [u](https://example.com/a.md) [a](#here) `[c](code.md)` [n](NNNN-slug.md) [up](../scripts/run.sh)\n```\n[f](fenced.md)\n```\n' >> "$TMP/l/docs/zoom-model.md"
printf '[old](gone-adr.md)\n' >> "$TMP/l/docs/adr/README.md"
git -C "$TMP/l" add -A
out="$(DRIFT_ROOT="$TMP/l" bash "$CD" 2>&1)"; rc=$?
assert_eq "D2L exit" "$rc" "1"
assert_contains "D2L dead link, with its file" "$out" "DRIFT docs/zoom-model.md: link to nope.md, which does not exist"
assert_contains "D2L ADR dead link is a warning" "$out" "WARN docs/adr/README.md: link gone-adr.md"
assert_eq "D2L nothing else (live, URL, anchor, code, placeholder, fenced)" "$(printf '%s\n' "$out" | grep -c -E '^(DRIFT|WARN) ')" "2"

echo "D3: ADR warnings alone — exit 0"
clean "$TMP/c"
printf 'Hook was `scripts/hooks/old-hook.sh`.\n' > "$TMP/c/docs/adr/0001-x.md"
printf '[adr](adr/0001-x.md)\n' >> "$TMP/c/docs/README.md"
git -C "$TMP/c" add -A
out="$(DRIFT_ROOT="$TMP/c" bash "$CD" 2>&1)"; rc=$?
assert_eq "D3 exit" "$rc" "0"
assert_contains "D3 warning shown" "$out" "WARN"

echo "D4: untracked .md files are not swept"
clean "$TMP/d"
printf '`scripts/untracked-ref.sh`\n' > "$TMP/d/skills/foo/draft.md"
out="$(DRIFT_ROOT="$TMP/d" bash "$CD" 2>&1)"; rc=$?
assert_absent "D4 untracked file ignored" "$out" "untracked-ref"

echo "D5: vendored skills pinned more than 60 days ago — warning, exit 0"
clean "$TMP/e"
mkdir -p "$TMP/e/skills/tdd" "$TMP/e/skills/grill-me"
prov() { printf -- '---\nname: x\n---\n\n<!--\nVendored from github.com/mattpocock/skills — skills/engineering/x/\nat commit abc1234 (%s). Upstream content.\n-->\n' "$1"; }
prov 2026-01-01 > "$TMP/e/skills/tdd/SKILL.md"
prov 2026-02-20 > "$TMP/e/skills/grill-me/SKILL.md"
git -C "$TMP/e" add -A
out="$(DRIFT_ROOT="$TMP/e" DRIFT_TODAY=2026-03-15 bash "$CD" 2>&1)"; rc=$?
assert_eq "D5 exit" "$rc" "0"
assert_contains "D5 warning" "$out" "WARN vendored"
assert_contains "D5 names the oldest pin" "$out" "2026-01-01"
assert_contains "D5 names the oldest file" "$out" "skills/tdd/SKILL.md"
assert_contains "D5 says how to refresh" "$out" "scripts/sync-vendored-skills.sh"
assert_eq "D5 one line" "$(printf '%s\n' "$out" | grep -c 'scripts/sync-vendored-skills.sh')" "1"

echo "D6: pinned within 60 days — no warning"
out="$(DRIFT_ROOT="$TMP/e" DRIFT_TODAY=2026-03-01 bash "$CD" 2>&1)"; rc=$?
assert_eq "D6 exit" "$rc" "0"
assert_absent "D6 no warning" "$out" "vendored"

echo "D7: a non-mattpocock pin (a references/ file) is the oldest — it is the one named"
mkdir -p "$TMP/e/references" "$TMP/e/skills/unslop"
printf -- '<!--\nVendored from github.com/addyosmani/agent-skills — references/security-checklist.md\nat commit def5678 (2025-12-01). Upstream content.\n-->\n\n# Sec\n' \
  > "$TMP/e/references/security-checklist.md"
printf -- '---\nname: unslop\n---\n\n<!--\nVendored from github.com/cursor/plugins — pstack/skills/unslop/\nat commit 0a1b2c3 (2025-12-15). Adapted.\n-->\n' \
  > "$TMP/e/skills/unslop/SKILL.md"
git -C "$TMP/e" add -A
out="$(DRIFT_ROOT="$TMP/e" DRIFT_TODAY=2026-03-01 bash "$CD" 2>&1)"; rc=$?
assert_eq "D7 exit" "$rc" "0"
assert_contains "D7 names the oldest pin" "$out" "2025-12-01"
assert_contains "D7 names the oldest file" "$out" "references/security-checklist.md"
assert_eq "D7 one line" "$(printf '%s\n' "$out" | grep -c 'scripts/sync-vendored-skills.sh')" "1"

echo "D8: wrappers restating their skill — one DRIFT per wrapper, naming why"
clean "$TMP/f"
W="$TMP/f/.claude/commands"
wrap() { printf -- '---\ndescription: x\n- not: a list\n---\n\nX: **$ARGUMENTS**\n\nRun the **foo** skill: `skills/foo/SKILL.md`.\n%s\n' "$2" > "$W/$1.md"; }
wrap list '- step one'
wrap numbered '1. step one'
wrap phases 'Follow Phase 0 then Phase 1.'
wrap order 'Follow its steps in order.'
wrap hard 'Hard rules from the skill: never X.'
wrap arrows 'Do (a → b → c).'
wrap long "$(printf 'line %s\n' 1 2 3 4 5 6 7)"
git -C "$TMP/f" add -A
out="$(DRIFT_ROOT="$TMP/f" bash "$CD" 2>&1)"; rc=$?
assert_eq "D8 exit" "$rc" "1"
assert_contains "D8 list" "$out" "commands/list.md restates its skill (a list)"
assert_contains "D8 numbered list" "$out" "commands/numbered.md restates its skill (a list)"
assert_contains "D8 Phase sequence" "$out" "commands/phases.md restates its skill (a step sequence)"
assert_contains "D8 steps in order" "$out" "commands/order.md restates its skill (a step sequence)"
assert_contains "D8 Hard rules copy" "$out" "commands/hard.md restates its skill (a step sequence)"
assert_contains "D8 arrowed flow" "$out" "commands/arrows.md restates its skill (an arrowed flow)"
assert_contains "D8 long body" "$out" "commands/long.md restates its skill (9 lines (max 4))"
assert_absent "D8 thin wrapper with one reference arrow passes" "$out" "commands/foo.md"
assert_eq "D8 one line per wrapper" "$(printf '%s\n' "$out" | grep -c 'restates its skill')" "7"

echo "D8b: a 4-line wrapper passes, a 5-line one fails"
clean "$TMP/f2"
W="$TMP/f2/.claude/commands"
wrap four "$(printf 'line %s\n' 1 2)"
wrap five "$(printf 'line %s\n' 1 2 3)"
git -C "$TMP/f2" add -A
out="$(DRIFT_ROOT="$TMP/f2" bash "$CD" 2>&1)"; rc=$?
assert_eq "D8b exit" "$rc" "1"
assert_absent "D8b 4-line body passes" "$out" "commands/four.md"
assert_contains "D8b 5-line body fails" "$out" "commands/five.md restates its skill (5 lines (max 4))"

# figs <dir>: the canonical homes class 7 compares against.
figs() {
  printf 'CONTEXT_DUMB_ZONE_TOKENS=200000\nCONTEXT_DUMB_ZONE_WARN_TOKENS=160000\n' > "$1/context-budget.env"
  printf '# cb\n\n**Session floor — about 55K tokens.** Canonical.\nThe session floor was 40K once.\n' > "$1/docs/context-budget.md"
  printf '[cb](context-budget.md)\n' >> "$1/docs/README.md"
}

echo "D9: copied figures — matching copies pass, disagreeing ones fail with file:line"
clean "$TMP/g"; figs "$TMP/g"
printf 'WARN (≥160K) and STOP at 200K. The session floor is ~55K.\n' >> "$TMP/g/docs/zoom-model.md"
git -C "$TMP/g" add -A
out="$(DRIFT_ROOT="$TMP/g" bash "$CD" 2>&1)"; rc=$?
assert_eq "D9 matching copies pass" "$rc" "0"
assert_absent "D9 the canonical file's own history line is not checked" "$out" "40K"
printf 'Roll over at WARN 150K; STOP (190K).\nThe session floor is about 60K.\nSTOP sit ~10K apart.\n' >> "$TMP/g/CONTEXT.md"
mkdir -p "$TMP/g/docs/adr"; printf 'Was WARN 120K.\n' > "$TMP/g/docs/adr/0002-x.md"
mkdir -p "$TMP/g/skills/up"
printf -- '<!--\nVendored from github.com/x/y — skills/up/\nat commit abc1234 (2099-01-01).\n-->\nWARN at 100K.\n' > "$TMP/g/skills/up/SKILL.md"
printf '[adr2](adr/0002-x.md)\n' >> "$TMP/g/docs/README.md"
git -C "$TMP/g" add -A
out="$(DRIFT_ROOT="$TMP/g" DRIFT_TODAY=2099-01-02 bash "$CD" 2>&1)"; rc=$?
assert_eq "D9 exit" "$rc" "1"
assert_contains "D9 WARN copy" "$out" "CONTEXT.md:3: WARN 150K, but context-budget.env sets 160K"
assert_contains "D9 STOP copy" "$out" "CONTEXT.md:3: STOP 190K, but context-budget.env sets 200K"
assert_contains "D9 session floor copy" "$out" "CONTEXT.md:4: session floor 60K"
assert_absent "D9 a gap figure is not a threshold" "$out" "10K"
assert_absent "D9 ADRs are history" "$out" "120K"
assert_absent "D9 vendored files are upstream text" "$out" "100K"
assert_eq "D9 one line per copy" "$(printf '%s\n' "$out" | grep -c -E 'context-budget')" "3"

echo "D10: /commands that resolve to no wrapper and no skill"
clean "$TMP/h"
mkdir -p "$TMP/h/skills/tdd"; printf '# tdd\n' > "$TMP/h/skills/tdd/SKILL.md"
printf 'Run `/foo`, `/tdd`, `/foo bar`, `/compact`, then `/to-issues 3` and `/gone`. Path `/tmp/x`.\n' >> "$TMP/h/docs/zoom-model.md"
mkdir -p "$TMP/h/skills/up"
printf -- '<!--\nVendored from github.com/x/y — skills/up/\nat commit abc1234 (2099-01-01).\n-->\nSee `/upstream-only`.\n' > "$TMP/h/skills/up/SKILL.md"
printf 'Also `/upstream-ref`.\n' > "$TMP/h/skills/up/REF.md"
git -C "$TMP/h" add -A
out="$(DRIFT_ROOT="$TMP/h" DRIFT_TODAY=2099-01-02 bash "$CD" 2>&1)"; rc=$?
assert_eq "D10 exit" "$rc" "1"
assert_contains "D10 unresolved command, with its file" "$out" "docs/zoom-model.md: /to-issues resolves to no"
assert_contains "D10 second unresolved command" "$out" "docs/zoom-model.md: /gone resolves to no"
assert_absent "D10 wrapper resolves" "$out" "/foo "
assert_absent "D10 skill directory resolves" "$out" "/tdd"
assert_absent "D10 runtime built-in allowed" "$out" "/compact"
assert_absent "D10 a path is not a command" "$out" "/tmp"
assert_absent "D10 vendored SKILL.md skipped" "$out" "upstream-only"
assert_absent "D10 vendored skill's other files skipped" "$out" "upstream-ref"
assert_eq "D10 one line per command per file" "$(printf '%s\n' "$out" | grep -c 'resolves to no')" "2"

echo "D11: template-only paths an instance prunes (template-usage.md §5) are not drift"
clean "$TMP/i"
printf 'See `docs/template-usage.md` §5, `docs/template-workspace-backlog.html`, `docs/template-workspace-backlog-archive.html`, and `docs/template-gone.md`.\n' >> "$TMP/i/docs/zoom-model.md"
git -C "$TMP/i" add -A
out="$(DRIFT_ROOT="$TMP/i" bash "$CD" 2>&1)"; rc=$?
assert_eq "D11 exit (the near-miss still fails)" "$rc" "1"
assert_absent "D11 pruned template-usage.md skipped" "$out" "docs/template-usage.md"
assert_absent "D11 pruned backlog skipped" "$out" "docs/template-workspace-backlog"
assert_contains "D11 a near-miss path is still drift" "$out" "docs/zoom-model.md: docs/template-gone.md"

echo
echo "check-drift: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
