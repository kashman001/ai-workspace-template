#!/usr/bin/env bash
# File: scripts/tests/test-secret.sh
# Purpose: Contract of scripts/secret.sh with no real secret store, run once
#          per backend (SECRET_BACKEND=macos|linux|windows). Fakes on PATH —
#          `security`, `secret-tool`, `powershell.exe` — keep items as files
#          in a throwaway dir and log every argv they receive. Asserts
#          exact-byte round-trip (multi-line included), names-only list,
#          exit codes, size caps, and that the value never appears in any
#          argv or on stderr. Also: the name prefix (SECRET_PREFIX, the
#          optional secret.env, the `ws` default, a bad prefix) and reads of
#          items secret.sh did not store — no b64: marker, or a name outside
#          the prefix stored under another account (macOS) or without the
#          marker attribute (Linux); such names are read-only.
#          The fake `secret-tool search` prints secret lines like the real
#          one (libsecret-tools on ubuntu:24.04), so the list assertion proves
#          they are dropped. The Windows fake covers the bash side only, not
#          the inline C#; it also requires WSLENV to list SECRET_OP,
#          SECRET_NAME and SECRET_FILTER (WSL interop).
#          Self-contained: throwaway workspace in mktemp -d; no real store is
#          touched, and every fake item lives under a unique test prefix.
# See: scripts/secret.sh; docs/service-access.md → "Local secrets".
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
S="$SRC_ROOT/scripts/secret.sh"
VAL="test-secret-7c1e-never-in-argv"
P="sstest$$"            # unique test prefix
export SECRET_PREFIX="$P"
unset WSLENV

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()     { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_absent() { case "$2" in *"$3"*) bad "$1 (found [$3])" ;; *) ok "$1" ;; esac; }

# --- fakes: items in $FAKE_KC/<name with / as %>; argv appended to $FAKE_KC/../argv.log.
#     macOS: an item's account is kept in <file>.acct; -a must match when given.
#     Linux: an item's attributes are kept in <file>.attr; lookup/search match on them.
mkdir -p "$TMP/bin"
cat > "$TMP/bin/security" <<'FAKE'
#!/usr/bin/env bash
KC="$FAKE_KC"; echo "$*" >> "$FAKE_KC/../argv.log"
key() { printf '%s' "$1" | tr '/' '%'; }
op="$1"; shift; svce=""; acct=""
case "$op" in
  -i) IFS= read -r line; [ "${#line}" -lt 4096 ] || exit 1   # real `security -i` fails on a line this long
      set -- $line; acct="$4"; svce="$6"; hex="$8"
      python3 -c 'import sys; sys.stdout.buffer.write(bytes.fromhex(sys.argv[1]))' "$hex" > "$KC/$(key "$svce")"
      printf '%s' "$acct" > "$KC/$(key "$svce").acct" ;;
  delete-generic-password|find-generic-password)
    while [ $# -gt 0 ]; do case "$1" in -s) svce="$2" ;; -a) acct="$2" ;; esac; shift; done
    [ -z "${FAKE_FAIL_SVC:-}" ] || [ "$svce" != "$FAKE_FAIL_SVC" ] || exit 51   # store error, not "not found"
    f="$KC/$(key "$svce")"; [ -f "$f" ] || exit 44
    [ -z "$acct" ] || [ "$(cat "$f.acct")" = "$acct" ] || exit 44
    if [ "$op" = delete-generic-password ]; then rm -f "$f" "$f.acct"; else cat "$f"; echo; fi ;;
  dump-keychain)
    [ -z "${FAKE_LIST_FAIL:-}" ] || exit 1
    for f in "$KC"/*; do [ -f "$f" ] || continue; case "$f" in *.acct) continue ;; esac
      echo 'keychain: "/fake.keychain-db"'
      echo '    "mdat"<timedate>=0x00  "20261211000000Z\000"'
      echo "    \"svce\"<blob>=\"$(basename "$f" | tr '%' '/')\""; done ;;
  *) exit 1 ;;
esac
FAKE
cat > "$TMP/bin/secret-tool" <<'FAKE'
#!/usr/bin/env bash
KC="$FAKE_KC"; echo "$*" >> "$FAKE_KC/../argv.log"
key() { printf '%s' "$1" | tr '/' '%'; }
op="$1"; shift; [ "$op" = search ] && [ "$1" = --all ] && shift
case "$1" in --label=*) shift ;; esac
want="$*"; svce=""; set -- $want
while [ $# -gt 1 ]; do [ "$1" = service ] && svce="$2"; shift 2; done
# match <file>: every requested attribute pair is among the item's attributes
match() { local f="$1" a b; set -- $want
  while [ $# -gt 1 ]; do grep -qxF "$1 $2" "$f.attr" || return 1; shift 2; done; }
case "$op" in
  store) f="$KC/$(key "$svce")"; cat > "$f"; set -- $want
         : > "$f.attr"; while [ $# -gt 1 ]; do echo "$1 $2" >> "$f.attr"; shift 2; done ;;
  lookup) for f in "$KC"/*; do case "$f" in *.attr) continue ;; esac
            [ -f "$f" ] && match "$f" && { cat "$f"; exit 0; }; done; exit 1 ;;
  search) i=0; for f in "$KC"/*; do case "$f" in *.attr) continue ;; esac
      [ -f "$f" ] && match "$f" || continue; i=$((i+1)); n="$(basename "$f" | tr '%' '/')"
      printf '[/%s]\nlabel = %s\nsecret = %s\ncreated = 2026-12-11 00:00:00\nmodified = 2026-12-11 00:00:00\n' \
        "$i" "$n" "$(cat "$f")"
      sed 's/^\([^ ]*\) /attribute.\1 = /' "$f.attr"; done ;;
  *) exit 2 ;;
esac
FAKE
cat > "$TMP/bin/powershell.exe" <<'FAKE'
#!/usr/bin/env bash
# Stands in for the inline C#: op/name/filter from the environment, value on stdin, CRLF out.
KC="$FAKE_KC"; echo "$*" >> "$FAKE_KC/../argv.log"
key() { printf '%s' "$1" | tr '/' '%'; }
for v in SECRET_OP SECRET_NAME SECRET_FILTER; do   # WSL interop needs the names listed
  case ":$WSLENV:" in *:$v:*) ;; *) exit 9 ;; esac; done
case "$SECRET_OP" in
  read) f="$KC/$(key "$SECRET_NAME")"; [ -f "$f" ] || exit 44; cat "$f" ;;
  write) cat > "$KC/$(key "$SECRET_NAME")" ;;
  list) for f in "$KC"/*; do [ -f "$f" ] || continue; n="$(basename "$f" | tr '%' '/')"
          case "$n" in ${SECRET_FILTER%\*}*) printf '%s\t20261211000000Z\r\n' "$n" ;; esac; done ;;
esac
FAKE
chmod +x "$TMP/bin/"*
export PATH="$TMP/bin:$PATH"

# plant <backend> <name> <value> — an item written by another tool, not secret.sh
plant() {
  local f; f="$FAKE_KC/$(printf '%s' "$2" | tr '/' '%')"
  printf '%s' "$3" > "$f"
  case "$1" in
    macos) # Under the prefix: this user's account (the docs' store cmd). Outside it:
           # another account (a github token's is the GitHub login), so read must not filter.
           case "$2" in "$P"/*) printf '%s' "${USER:-$(id -un)}" ;; *) printf 'someone-else' ;; esac > "$f.acct" ;;
    linux) printf 'service %s\n' "$2" > "$f.attr" ;;       # no marker attribute, as the docs' store cmd
  esac
}

contract() {  # $1 = backend
  export SECRET_BACKEND="$1" FAKE_KC="$TMP/$1/kc"
  mkdir -p "$FAKE_KC"; : > "$TMP/$1/argv.log"
  echo "== backend $1"
  err="$(printf '%s' "$VAL" | "$S" set "$P/test/a" 2>&1 >/dev/null)"; assert_eq "$1 set rc" "$?" 0
  assert_eq "$1 get value" "$("$S" get "$P/test/a")" "$VAL"
  assert_absent "$1 set stderr has no value" "$err" "$VAL"

  printf -- '-----BEGIN K-----\nAAA\n-----END K-----\n' > "$TMP/k.pem"
  "$S" set "$P/test/pem" < "$TMP/k.pem" 2>/dev/null
  "$S" get "$P/test/pem" | cmp -s - "$TMP/k.pem" && ok "$1 pem exact" || bad "$1 pem exact"

  log="$(cat "$TMP/$1/argv.log")"
  assert_absent "$1 argv has no plain value" "$log" "$VAL"
  assert_absent "$1 argv has no base64 value" "$log" "$(printf '%s' "$VAL" | base64 | tr -d '\n')"

  plant "$1" "other/x/y" "not-ours"        # outside the prefix: never listed
  out="$("$S" list)"
  assert_eq "$1 list" "$out" "$(printf '%s/test/a\t20261211000000Z\n%s/test/pem\t20261211000000Z' "$P" "$P")"
  assert_absent "$1 list has no value" "$out" "$(printf '%s' "$VAL" | base64 | tr -d '\n')"

  "$S" get "$P/test/missing" >/dev/null 2>&1; assert_eq "$1 missing → 3" "$?" 3
  "$S" get 'bad name' >/dev/null 2>&1;        assert_eq "$1 bad name → 2" "$?" 2
  "$S" get 'part#2' >/dev/null 2>&1;          assert_eq "$1 name with # → 2" "$?" 2
  "$S" get "$P/onlyarea" >/dev/null 2>&1;     assert_eq "$1 short name → 2" "$?" 2
  "$S" get "$P/Test/a" >/dev/null 2>&1;       assert_eq "$1 uppercase in prefixed name → 2" "$?" 2
  printf '' | "$S" set "$P/test/e" >/dev/null 2>&1; assert_eq "$1 empty → 4" "$?" 4
  "$S" frob >/dev/null 2>&1;                  assert_eq "$1 unknown cmd → 2" "$?" 2

  # Raw items: stored by another tool, no b64: marker — returned as stored.
  plant "$1" "$P/test/raw" "plaintoken-raw"
  assert_eq "$1 raw item under the prefix" "$("$S" get "$P/test/raw" 2>/dev/null)" "plaintoken-raw"
  plant "$1" "example-api-key" "plaintoken-foreign"
  assert_eq "$1 name outside the prefix read verbatim" "$("$S" get example-api-key 2>/dev/null)" "plaintoken-foreign"
  plant "$1" "github-Owner-repo.x-token" "plaintoken-gh"
  assert_eq "$1 mixed-case name outside the prefix" "$("$S" get github-Owner-repo.x-token 2>/dev/null)" "plaintoken-gh"
  printf 'x' | "$S" set example-api-key >/dev/null 2>&1; assert_eq "$1 set outside the prefix → 2" "$?" 2
  assert_eq "$1 refused set left the item alone" "$("$S" get example-api-key 2>/dev/null)" "plaintoken-foreign"
  "$S" get example-missing >/dev/null 2>&1;   assert_eq "$1 missing name outside the prefix → 3" "$?" 3
}

contract macos
contract linux
contract windows

echo "== size caps"
export SECRET_BACKEND=macos FAKE_KC="$TMP/macos/kc"
big="$(head -c 6000 /dev/urandom | base64 | tr -d '\n' | head -c 6000)"
printf '%s' "$big" | "$S" set "$P/test/big" >/dev/null 2>&1; assert_eq "macos 6000 bytes → 0" "$?" 0
[ "$("$S" get "$P/test/big" 2>/dev/null)" = "$big" ] && ok "macos 6000 bytes read back" || bad "macos 6000 bytes read back"
assert_eq "macos list shows the big item once" "$("$S" list | grep -c "$P/test/big")" 1
printf 'small' | "$S" set "$P/test/big" >/dev/null 2>&1
assert_eq "macos shrink: value" "$("$S" get "$P/test/big" 2>/dev/null)" small
assert_eq "macos shrink: old parts removed" "$(ls "$FAKE_KC" | grep -v '\.acct$' | grep -c "^$P%test%big")" 1
printf '%s' "$big" | "$S" set "$P/test/big" >/dev/null 2>&1
FAKE_FAIL_SVC="$P/test/big#3" "$S" get "$P/test/big" >/dev/null 2>&1
assert_eq "macos part lookup error (not 'not found') → 3, no partial value" "$?" 3
out="$(FAKE_FAIL_SVC="$P/test/big#3" "$S" get "$P/test/big" 2>/dev/null)"
assert_eq "macos part lookup error prints nothing" "$out" ""

echo "== fixes from review"
printf '%s' "$VAL" | USER=$'me\nadd-generic-password -s x' "$S" set "$P/test/inj" >/dev/null 2>&1
assert_eq "macos USER with a newline → 2" "$?" 2
printf '%s' "$VAL" | USER='me you' "$S" set "$P/test/inj" >/dev/null 2>&1
assert_eq "macos USER with a space → 2" "$?" 2
FAKE_LIST_FAIL=1 "$S" list >/dev/null 2>&1; assert_eq "list: store unreadable → 3" "$?" 3
err="$( { printf '%s' "$VAL" | bash -x "$S" set "$P/test/tr"; } 2>&1 >/dev/null)"
assert_absent "bash -x set: no base64 value on stderr" "$err" "$(printf '%s' "$VAL" | base64)"
err="$(bash -x "$S" get "$P/test/tr" 2>&1 >/dev/null)"
assert_absent "bash -x get: no base64 value on stderr" "$err" "$(printf '%s' "$VAL" | base64)"
export SECRET_BACKEND=linux FAKE_KC="$TMP/linux/kc"
head -c 7000 /dev/zero | tr '\0' a | "$S" set "$P/test/big" >/dev/null 2>&1; assert_eq "linux 7000 bytes → 4" "$?" 4
export SECRET_BACKEND=windows FAKE_KC="$TMP/windows/kc"
head -c 1900 /dev/zero | tr '\0' a | "$S" set "$P/test/ok" >/dev/null 2>&1; assert_eq "windows 1900 bytes → 0" "$?" 0
head -c 2000 /dev/zero | tr '\0' a | "$S" set "$P/test/big" >/dev/null 2>&1; assert_eq "windows 2000 bytes → 4" "$?" 4

echo "== prefix setting"
# A copy of the script in a throwaway workspace, so its secret.env is ours to write.
WS="$TMP/ws"; mkdir -p "$WS/scripts"; cp "$S" "$WS/scripts/secret.sh"; S2="$WS/scripts/secret.sh"
export SECRET_BACKEND=macos FAKE_KC="$TMP/prefix/kc"; mkdir -p "$FAKE_KC"
(
  unset SECRET_PREFIX
  printf 'v' | "$S2" set ws/test/a >/dev/null 2>&1;     assert_eq "default prefix ws accepts ws/…" "$?" 0
  printf 'v' | "$S2" set "$P/test/a" >/dev/null 2>&1;   assert_eq "default prefix refuses other prefixes → 2" "$?" 2
  assert_eq "default prefix list" "$("$S2" list | cut -f1)" "ws/test/a"
  printf '# workspace secret prefix\nSECRET_PREFIX="cfgp"\n' > "$WS/secret.env"
  printf 'v' | "$S2" set cfgp/test/a >/dev/null 2>&1;   assert_eq "secret.env prefix accepted" "$?" 0
  printf 'v' | "$S2" set ws/test/b >/dev/null 2>&1;     assert_eq "secret.env replaces the default → 2" "$?" 2
  assert_eq "secret.env prefix list" "$("$S2" list | cut -f1)" "cfgp/test/a"
  assert_eq "list follows the env prefix over secret.env" "$(SECRET_PREFIX=ws "$S2" list | cut -f1)" "ws/test/a"
  printf 'v' | SECRET_PREFIX=envp "$S2" set envp/test/a >/dev/null 2>&1; assert_eq "SECRET_PREFIX overrides secret.env" "$?" 0
  assert_eq "prefix prints the secret.env prefix" "$("$S2" prefix)" "cfgp"
  assert_eq "prefix prints SECRET_PREFIX over secret.env" "$(SECRET_PREFIX=envp "$S2" prefix)" "envp"
  assert_eq "prefix needs no store" "$(SECRET_BACKEND=nosuch "$S2" prefix)" "cfgp"
  "$S2" prefix extra >/dev/null 2>&1;                    assert_eq "prefix with an argument → 2" "$?" 2
  printf 'SECRET_PREFIX=cf gp\n' > "$WS/secret.env"
  "$S2" list >/dev/null 2>&1;                            assert_eq "secret.env prefix with a space → 2" "$?" 2
  printf 'SECRET_PREFIX="cfgp\n' > "$WS/secret.env"
  "$S2" list >/dev/null 2>&1;                            assert_eq "secret.env prefix with a stray quote → 2" "$?" 2
  printf "SECRET_PREFIX='cfgp'\r\n" > "$WS/secret.env"
  assert_eq "secret.env single-quoted, CRLF prefix" "$("$S2" list | cut -f1)" "cfgp/test/a"
  printf 'SECRET_PREFIX=Bad/Prefix\n' > "$WS/secret.env"
  err="$("$S2" list 2>&1 >/dev/null)"; rc=$?
  assert_eq "bad prefix in secret.env → 2" "$rc" 2
  case "$err" in *secret.env*) ok "bad prefix error names its source" ;; *) bad "bad prefix error names its source ([$err])" ;; esac
  SECRET_PREFIX='a/b' "$S2" list >/dev/null 2>&1;      assert_eq "bad SECRET_PREFIX → 2" "$?" 2
  SECRET_PREFIX='a/b' "$S2" prefix >/dev/null 2>&1;    assert_eq "prefix with a bad SECRET_PREFIX → 2" "$?" 2
  echo "$PASS $FAIL" > "$TMP/sub.counts"   # the subshell's counts
)
read -r PASS FAIL < "$TMP/sub.counts"

echo "== linux marker attribute follows the prefix"
export SECRET_BACKEND=linux FAKE_KC="$TMP/linux/kc"
assert_eq "linux store uses <prefix>-secret" "$(grep -c "^$P-secret yes$" "$FAKE_KC/$P%test%a.attr")" 1

SECRET_BACKEND=plan9 "$S" list >/dev/null 2>&1; assert_eq "bad backend → 2" "$?" 2
"$S" --help >/dev/null; assert_eq "--help → 0" "$?" 0

echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
