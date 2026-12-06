#!/usr/bin/env bash
# File: scripts/tests/test-linux-suites.sh
# Purpose: linux-suites.sh refuses bad input before touching Docker: no locale
#          is a usage error (exit 2), a named test file that does not exist is
#          a usage error, and an unreachable Docker daemon exits 1 with a plain
#          message. The container run itself is not tested here (slow, needs Docker).
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }

# A docker stub whose daemon is down; a test that reaches `docker run` fails loudly.
mkdir -p "$TMP/bin"
cat > "$TMP/bin/docker" <<'SH'
#!/bin/sh
[ "$1" = info ] && exit 1
echo "STUB: docker $* must not be reached" >&2; exit 99
SH
chmod +x "$TMP/bin/docker"
run() { (cd "$SRC_ROOT" && PATH="$TMP/bin:$PATH" bash scripts/linux-suites.sh "$@" 2>&1); }

echo "X1: no locale — usage error"
out="$(run)"; rc=$?
assert_eq       "X1a exit 2" "$rc" "2"
assert_contains "X1b usage line" "$out" "usage:"

echo "X2: a named test file that does not exist — usage error"
out="$(run C.UTF-8 scripts/tests/test-nope.sh)"; rc=$?
assert_eq       "X2a exit 2" "$rc" "2"
assert_contains "X2b names the file" "$out" "scripts/tests/test-nope.sh"

echo "X3: Docker daemon unreachable — exit 1, plain message, no docker run"
out="$(run C.UTF-8)"; rc=$?
assert_eq       "X3a exit 1" "$rc" "1"
assert_contains "X3b says Docker" "$out" "Docker is not running"
case "$out" in *STUB*) bad "X3c docker run was reached" ;; *) ok "X3c docker run not reached" ;; esac

echo; echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
