#!/usr/bin/env bash
# File: scripts/tests/test-gh-shim.sh
# Purpose: Regression tests for the gh account-routing shim (scripts/gh-shim/gh):
#          routes-file lookup by the origin remote (owner, owner/repo beats
#          owner, case-insensitive, HTTPS and SSH forms), token from secret.sh
#          when the route names a secret else from `gh auth token --user`,
#          passthrough with no routes file / no route / outside a repo / for
#          `gh auth` / for a caller-set GH_TOKEN, and a loud fall-through when
#          the account has no token. All names and tokens are placeholders.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Shim under test at <tmp>/ws/scripts/gh-shim/gh, so its sibling secret.sh is
# the stub below, and its dir shadows the stub gh on PATH.
SHIM_DIR="$TMP/ws/scripts/gh-shim"
mkdir -p "$SHIM_DIR"
cp "$ROOT/scripts/gh-shim/gh" "$SHIM_DIR/gh"
chmod 755 "$SHIM_DIR/gh"

# Stub secret.sh: knows one secret name.
cat > "$TMP/ws/scripts/secret.sh" <<'EOS'
#!/bin/sh
[ "$1" = "get" ] && [ "$2" = "ws/github/work-pat" ] && { echo "pat-work"; exit 0; }
exit 3
EOS
chmod 755 "$TMP/ws/scripts/secret.sh"

# Stub "real" gh: answers `auth token --user <acct>` for two logins, and
# echoes GH_TOKEN plus its argv for everything else.
STUB_DIR="$TMP/stub-bin"
mkdir -p "$STUB_DIR"
cat > "$STUB_DIR/gh" <<'EOS'
#!/bin/sh
if [ "$1" = "auth" ] && [ "$2" = "token" ] && [ "$3" = "--user" ]; then
  case "$4" in
    work-login)     echo "ghtok-work" ;;
    personal-login) echo "ghtok-personal" ;;
    *) exit 1 ;;
  esac
  exit 0
fi
echo "GH_TOKEN=${GH_TOKEN:-<unset>} ARGS=$*"
EOS
chmod 755 "$STUB_DIR/gh"

export PATH="$SHIM_DIR:$STUB_DIR:/usr/bin:/bin"
# A GH_TOKEN inherited from the caller (CI sets one) reads as caller-set.
unset GH_TOKEN
export GH_SHIM_ROUTES="$TMP/routes"
cat > "$GH_SHIM_ROUTES" <<'EOS'
# owner[/repo]           gh-login        [secret-name]
example-org              work-login
example-org/pat-repo     work-login      ws/github/work-pat   # PAT-covered
example-org/bad-secret   work-login      ws/github/missing
jdoe                     personal-login
example-org/ghost        ghost-login
EOS

repo_with_remote() { # $1=dir $2=remote-url
  git init -q "$1"
  git -C "$1" remote add origin "$2"
}
run_in() { (cd "$1" && shift && gh "$@") ; }

repo_with_remote "$TMP/org"      "https://work-login@github.com/example-org/some-repo.git"
repo_with_remote "$TMP/pat"      "https://github.com/example-org/pat-repo"
repo_with_remote "$TMP/pers"     "git@github.com:jdoe/notes.git"
repo_with_remote "$TMP/upper"    "https://github.com/Example-Org/Pat-Repo.git"
repo_with_remote "$TMP/other"    "https://github.com/someone-else/x.git"
repo_with_remote "$TMP/badsec"   "https://github.com/example-org/bad-secret.git"
repo_with_remote "$TMP/ghost"    "https://github.com/example-org/ghost.git"
repo_with_remote "$TMP/nongh"    "https://gitlab.com/example-org/some-repo.git"

check() { # $1=label $2=expected $3=got
  [ "$3" = "$2" ] && ok "$1" || bad "$1: got '$3'"
}

echo "T1: owner route uses that login's gh token"
check T1 "GH_TOKEN=ghtok-work ARGS=pr list" "$(run_in "$TMP/org" pr list)"

echo "T2: owner/repo route with a secret reads it through secret.sh (beats the owner line)"
check T2 "GH_TOKEN=pat-work ARGS=pr create --title x" "$(run_in "$TMP/pat" pr create --title x)"

echo "T3: SSH-form remote routes by owner"
check T3 "GH_TOKEN=ghtok-personal ARGS=issue list" "$(run_in "$TMP/pers" issue list)"

echo "T4: matching ignores case"
check T4 "GH_TOKEN=pat-work ARGS=pr list" "$(run_in "$TMP/upper" pr list)"

echo "T5: unrouted owner passes through with no token"
check T5 "GH_TOKEN=<unset> ARGS=repo view" "$(run_in "$TMP/other" repo view)"

echo "T6: non-github.com remote passes through"
check T6 "GH_TOKEN=<unset> ARGS=repo view" "$(run_in "$TMP/nongh" repo view)"

echo "T7: outside a git repo passes through"
check T7 "GH_TOKEN=<unset> ARGS=api user" "$(run_in "$TMP" api user)"

echo "T8: 'gh auth' passes through in a routed repo"
check T8 "GH_TOKEN=<unset> ARGS=auth status" "$(run_in "$TMP/org" auth status)"

echo "T9: caller-set GH_TOKEN is respected"
check T9 "GH_TOKEN=caller-tok ARGS=pr list" "$(cd "$TMP/org" && GH_TOKEN=caller-tok gh pr list)"

echo "T10: no routes file passes through"
check T10 "GH_TOKEN=<unset> ARGS=pr list" "$(cd "$TMP/org" && GH_SHIM_ROUTES="$TMP/none" gh pr list)"

echo "T11: unreadable secret warns and falls back to gh's token"
err="$TMP/t11-err"
check T11a "GH_TOKEN=ghtok-work ARGS=pr list" "$(run_in "$TMP/badsec" pr list 2>"$err")"
grep -q "secret 'ws/github/missing' unreadable" "$err" && ok "T11b: warned" || bad "T11b: no warning ($(cat "$err"))"

echo "T12: routed login with no token warns and falls through"
err="$TMP/t12-err"
check T12a "GH_TOKEN=<unset> ARGS=pr list" "$(run_in "$TMP/ghost" pr list 2>"$err")"
grep -q "no token for ghost-login" "$err" && ok "T12b: warned" || bad "T12b: no warning ($(cat "$err"))"

echo "T13: default routes path is \$XDG_CONFIG_HOME/gh-shim/routes"
mkdir -p "$TMP/xdg/gh-shim"; cp "$GH_SHIM_ROUTES" "$TMP/xdg/gh-shim/routes"
check T13 "GH_TOKEN=ghtok-work ARGS=pr list" \
  "$(cd "$TMP/org" && env -u GH_SHIM_ROUTES XDG_CONFIG_HOME="$TMP/xdg" gh pr list)"

echo
echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
