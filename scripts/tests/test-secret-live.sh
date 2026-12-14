#!/usr/bin/env bash
# File: scripts/tests/test-secret-live.sh
# Purpose: scripts/secret.sh against this machine's REAL secret store (macOS
#          Keychain, Linux Secret Service, Windows Credential Manager) — the
#          code test-secret.sh's fakes cannot reach, chiefly the Windows
#          inline C#. Opt-in: runs only with SECRET_LIVE=1, else exit 77
#          (skip). CI jobs `windows-secret-store`, `linux-secret-store` and
#          `macos-secret-store` run it (checks.yml).
#          Asserts exact-byte round-trip (multi-line, trailing newline,
#          non-ASCII), replace, names-only list with a timestamp, a missing
#          name → 3, the value never on stderr, a read of an item written by
#          the OS's own tool (Windows: cmdkey, which stores UTF-16LE), and on
#          Windows the 2560-byte cap at its edge (the largest value that fits
#          is accepted by the real API; one byte more is refused).
#          Every item lives under a unique test prefix and is deleted at exit
#          with the OS tool (secret.sh has no delete). Test values only.
# See: scripts/secret.sh; docs/template-adr/0017-local-os-secret-store.md.
# run-checks: may-skip-in-ci
set -u
[ "${SECRET_LIVE:-}" = 1 ] || { echo "SKIP: set SECRET_LIVE=1 to test against the real secret store"; exit 77; }
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
S="$SRC_ROOT/scripts/secret.sh"
P="sslive$$"
export SECRET_PREFIX="$P"
RAW="sslive-raw-$$"          # a name outside the prefix, written by the OS tool
TMP="$(mktemp -d)"

case "$(uname -s)" in
  Darwin) OS=macos ;;
  MINGW*|MSYS*|CYGWIN*) OS=windows ;;
  Linux) OS=linux ;;
  *) echo "no secret store for $(uname -s)"; exit 77 ;;
esac
[ -z "${SECRET_BACKEND:-}" ] || OS="$SECRET_BACKEND"

# OS-tool helpers: write a raw item, delete any item. MSYS_NO_PATHCONV keeps Git
# Bash from rewriting cmdkey's /switch: arguments into paths.
raw_set() {
  case "$OS" in
    macos)   security add-generic-password -U -s "$1" -a "${USER:-x}" -w "$2" >/dev/null ;;
    linux)   printf '%s' "$2" | secret-tool store --label="$1" service "$1" ;;
    windows) MSYS_NO_PATHCONV=1 cmdkey /generic:"$1" /user:sslive /pass:"$2" >/dev/null ;;
  esac
}
raw_del() {
  case "$OS" in
    macos)   security delete-generic-password -s "$1" >/dev/null 2>&1 ;;
    linux)   secret-tool clear service "$1" >/dev/null 2>&1 ;;
    windows) MSYS_NO_PATHCONV=1 cmdkey /delete:"$1" >/dev/null 2>&1 ;;
  esac
}
NAMES="$RAW"
cleanup() { for n in $NAMES; do raw_del "$n"; done; rm -rf "$TMP"; }
trap cleanup EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()     { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_absent() { case "$2" in *"$3"*) bad "$1 (found [$3])" ;; *) ok "$1" ;; esac; }

echo "backend: $OS (prefix $P)"

# Compare bytes through a hex dump: $(...) would drop a trailing newline.
hex() { od -An -tx1 | tr -d ' \n'; }

echo "L1: round-trip, exact bytes"
N1="$P/live/multi"; NAMES="$NAMES $N1"
printf 'line one\nline two é ✓\n' > "$TMP/v1"
"$S" set "$N1" < "$TMP/v1" 2> "$TMP/err"; assert_eq "L1a set → 0" "$?" 0
"$S" get "$N1" > "$TMP/out" 2>>"$TMP/err"; assert_eq "L1b get → 0" "$?" 0
assert_eq "L1c same bytes (multi-line, trailing newline, non-ASCII)" "$(hex < "$TMP/out")" "$(hex < "$TMP/v1")"
assert_absent "L1d value not on stderr" "$(cat "$TMP/err")" "line two"

echo "L2: set replaces"
printf 'second-value' | "$S" set "$N1" 2>/dev/null; assert_eq "L2a replace → 0" "$?" 0
assert_eq "L2b new value read" "$("$S" get "$N1")" "second-value"

echo "L3: list — names and times, no values"
out="$("$S" list)"; assert_eq "L3a list → 0" "$?" 0
line="$(printf '%s\n' "$out" | grep -F "$N1	")"
[[ "$line" =~ ^"$N1"$'\t'[0-9]{14}Z$ ]] && ok "L3b '$N1<TAB>YYYYMMDDhhmmssZ'" || bad "L3b list line [$line]"
assert_absent "L3c no value in list" "$out" "second-value"

echo "L4: a missing name"
"$S" get "$P/live/nosuch" >/dev/null 2>&1; assert_eq "L4 get missing → 3" "$?" 3

echo "L5: an item written by the OS's own tool is read as stored"
if raw_set "$RAW" "raw-value-123"; then
  assert_eq "L5 get raw item" "$("$S" get "$RAW")" "raw-value-123"
else bad "L5 could not write a raw item with the OS tool"; fi

if [ "$OS" = windows ]; then
  echo "L6: Windows 2560-byte cap at its edge"
  # stored form = 'b64:' + base64: 1917 bytes → 4 + 2556 = 2560 (fits); 1918 → 2564.
  N6="$P/live/edge"; NAMES="$NAMES $N6"
  head -c 1917 /dev/zero | tr '\0' a > "$TMP/v6"
  "$S" set "$N6" < "$TMP/v6" 2>/dev/null; assert_eq "L6a 1917 bytes → 0 (real API takes 2560)" "$?" 0
  assert_eq "L6b reads back" "$("$S" get "$N6" | hex)" "$(hex < "$TMP/v6")"
  head -c 1918 /dev/zero | tr '\0' a | "$S" set "$P/live/over" >/dev/null 2>&1
  assert_eq "L6c 1918 bytes → 4" "$?" 4
fi

echo "PASS=$PASS FAIL=$FAIL"
[ "$FAIL" -eq 0 ]
