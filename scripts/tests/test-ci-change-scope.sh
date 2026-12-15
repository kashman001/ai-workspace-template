#!/usr/bin/env bash
# File: scripts/tests/test-ci-change-scope.sh
# Purpose: ci-change-scope.sh answers `light` only for a non-empty, all-bookkeeping
#          change list; `docs` for a non-empty list of Markdown outside code
#          (skills/, scripts/, .claude/, .github/); and `full` for everything
#          else: code, non-Markdown files, look-alike paths, and an empty list.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
scope() { printf '%b' "$1" | bash "$SRC_ROOT/scripts/ci-change-scope.sh"; }
expect() { local got; got="$(scope "$2")"; [ "$got" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$got])"; }

echo "L: bookkeeping only → light"
expect "L1 one handoff"            'work/foo/handoff.md\n'                       light
expect "L2 all four kinds"         'work/a/handoff.md\nwork/a/handoff-archive.md\nwork/b/next-session.md\nwork/c/decisions.md\n' light
expect "L3 no trailing newline"    'work/foo/decisions.md'                       light
expect "L4 blank lines ignored"    '\nwork/foo/handoff.md\n\n'                   light

echo "F: anything else → full"
expect "F1 empty list"             ''                                            full
expect "F2 a script"               'scripts/run-checks.sh\n'                     full
expect "F3 bookkeeping + code"     'work/foo/handoff.md\nscripts/plan.sh\n'      full
expect "F4 code first"             'scripts/plan.sh\nwork/foo/handoff.md\n'      full
expect "F9 look-alike name"        'work/foo/handoff.md.bak\n'                   full
expect "F11 the workflow itself"   '.github/workflows/checks.yml\n'              full
expect "F13 a skill file"          'skills/plans/SKILL.md\n'                     full
expect "F14 Markdown under scripts/" 'scripts/README.md\n'                       full
expect "F15 Claude command"        '.claude/commands/plan.md\n'                  full
expect "F16 docs HTML page"        'docs/workspace-structure.html\n'             full
expect "F17 docs + a script"       'docs/README.md\nscripts/plan.sh\n'           full
expect "F18 look-alike extension"  'docs/README.mdx\n'                           full

echo "D: Markdown outside code → docs"
expect "D1 a doc"                  'docs/operational-knowledge.md\n'             docs
expect "D2 CONTEXT.md"             'CONTEXT.md\n'                                docs
expect "D3 root docs together"     'README.md\nGLOSSARY.md\nnotes/part1.md\n'    docs
expect "D4 bookkeeping + doc"      'CONTEXT.md\nwork/foo/handoff.md\n'           docs
expect "D5 work-item README"       'work/foo/README.md\n'                        docs
expect "D6 plan node"              'work/foo/plans/01-x/plan.md\n'               docs
expect "D7 nested handoff"         'work/foo/sub/handoff.md\n'                   docs
expect "D8 work/ root file"        'work/handoff.md\n'                           docs
expect "D10 prefix outside work/"  'xwork/foo/handoff.md\n'                      docs
expect "D12 decisions elsewhere"   'docs/decisions.md\n'                         docs
expect "D13 skills look-alike dir" 'docs/skills/x.md\n'                          docs

echo "E: --explain prints the tier, then the path that set it"
ex() { printf '%b' "$1" | bash "$SRC_ROOT/scripts/ci-change-scope.sh" --explain; }
expect_ex() { local got; got="$(ex "$2")"; [ "$got" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$got])"; }
expect_ex "E1 light"  'work/a/handoff.md\n'                    "$(printf 'light\nlight: every path is work-item bookkeeping')"
expect_ex "E2 docs names the first doc" 'work/a/handoff.md\ndocs/a.md\nCONTEXT.md\n' "$(printf 'docs\ndocs: docs/a.md is Markdown outside code')"
expect_ex "E3 full names the path"  'docs/a.md\nscripts/x.sh\n'     "$(printf 'full\nfull: scripts/x.sh is not Markdown outside code')"
expect_ex "E4 full on empty"  ''                                  "$(printf 'full\nfull: no changed paths')"

echo "C: --checkout scopes this checkout's changes against its upstream"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
W="$TMP/w"; mkdir -p "$W/scripts/lib" "$W/work/a"
cp "$SRC_ROOT/scripts/ci-change-scope.sh" "$W/scripts/"; cp "$SRC_ROOT/scripts/lib/change-base.sh" "$W/scripts/lib/"
printf 'x\n' > "$W/work/a/handoff.md"
g() { git -C "$W" -c user.name=t -c user.email=t@t -c core.hooksPath=/dev/null "$@"; }
git init -q --bare -b main "$TMP/o.git"; git init -q -b main "$W"; g add -A; g commit -qm i
g remote add origin "$TMP/o.git"; g push -q origin main 2>/dev/null; g fetch -q origin
cs() { bash "$W/scripts/ci-change-scope.sh" --checkout; }
[ "$(cs)" = full ] && ok "C1 nothing changed: full" || bad "C1 nothing changed: full"
printf 'y\n' >> "$W/work/a/handoff.md"; g commit -qam ledger
[ "$(cs)" = light ] && ok "C2 committed ledger edit: light" || bad "C2 committed ledger edit: light"
printf 'z\n' > "$W/work/a/README.md"; g add work/a/README.md
[ "$(cs)" = docs ] && ok "C4 plus staged work-item README: docs" || bad "C4 plus staged work-item README: docs"
printf '#\n' >> "$W/scripts/ci-change-scope.sh"
[ "$(cs)" = full ] && ok "C3 plus uncommitted script edit: full" || bad "C3 plus uncommitted script edit: full"

echo; echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
