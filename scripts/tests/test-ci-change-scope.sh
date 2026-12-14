#!/usr/bin/env bash
# File: scripts/tests/test-ci-change-scope.sh
# Purpose: ci-change-scope.sh answers `light` only for a non-empty, all-bookkeeping
#          change list, and `full` for everything else: code, docs, plan nodes,
#          other work/ files, look-alike paths, and an empty list.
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
expect "F4 code first"             'CONTEXT.md\nwork/foo/handoff.md\n'           full
expect "F5 work-item README"       'work/foo/README.md\n'                        full
expect "F6 plan node"              'work/foo/plans/01-x/plan.md\n'               full
expect "F7 nested handoff"         'work/foo/sub/handoff.md\n'                   full
expect "F8 work/ root file"        'work/handoff.md\n'                           full
expect "F9 look-alike name"        'work/foo/handoff.md.bak\n'                   full
expect "F10 prefix outside work/"  'xwork/foo/handoff.md\n'                      full
expect "F11 the workflow itself"   '.github/workflows/checks.yml\n'              full
expect "F12 decisions elsewhere"   'docs/decisions.md\n'                         full

echo; echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
