#!/usr/bin/env bash
# File: scripts/tests/test-check-service-access.sh
# Purpose: check-service-access.sh fails when its required service is missing:
#          a stub `gh` whose `auth status` fails → exit 1 with the reason and the
#          fix line; an authenticated stub → exit 0. Runs a copy in a throwaway
#          workspace with a fake HOME, so no real credential is consulted.
#          Also the plain-kubeconfig warning: flagged files, values never
#          printed, exit unchanged, and the scan list (KUBECONFIG_SCAN, then
#          secret.env, then the .kube/config default).
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }

mkdir -p "$TMP/ws/scripts" "$TMP/bin" "$TMP/home"
cp "$SRC_ROOT/scripts/check-service-access.sh" "$TMP/ws/scripts/"
printf '#!/usr/bin/env bash\nexit 3\n' > "$TMP/ws/scripts/jev.sh"   # no key: optional
chmod +x "$TMP/ws/scripts/jev.sh"
# stub gh: `auth status` exits $GH_AUTH_RC
printf '#!/usr/bin/env bash\n[ "$1 $2" = "auth status" ] && exit "${GH_AUTH_RC:-0}"\nexit 0\n' > "$TMP/bin/gh"
chmod +x "$TMP/bin/gh"
run() { env -u KUBECONFIG_SCAN HOME="$TMP/home" PATH="$TMP/bin:/usr/bin:/bin" GH_AUTH_RC="$1" bash "$TMP/ws/scripts/check-service-access.sh" 2>&1; }

echo "S1: gh present but not authenticated — required service missing, exit 1"
out="$(run 1)"; rc=$?
assert_eq "S1 exit 1" "$rc" "1"
assert_contains "S1 reason" "$out" "gh not authenticated"
assert_contains "S1 fix line" "$out" "fix: gh auth login"
assert_contains "S1 status" "$out" "Status: degraded"

echo "S2: gh authenticated — exit 0"
out="$(run 0)"; rc=$?
assert_eq "S2 exit 0" "$rc" "0"
assert_contains "S2 ok line" "$out" "gh authenticated"

echo "S3: no kubeconfig at all — no warning, clean line"
out="$(run 0)"
assert_contains "S3 clean line" "$out" "no plain cluster login"

echo "S4: plain login in ~/.kube/config — warned, value never printed, exit 0"
mkdir -p "$TMP/home/.kube" "$TMP/home/.config/tool/a"
printf 'users:\n- name: u\n  user:\n    client-certificate-data: CERTSENTINEL\n    client-key-data: KEYSENTINEL\n    token: TOKSENTINEL\n' \
  > "$TMP/home/.kube/config"
printf 'users:\n- name: u\n  user:\n    token: TOKSENTINEL\n' > "$TMP/home/.config/tool/a/kubeconfig-x"
out="$(run 0)"; rc=$?
assert_eq "S4 exit 0 (warning only)" "$rc" "0"
assert_contains "S4 kube/config flagged" "$out" "plain cluster login in ~/.kube/config (3 credential lines)"
assert_contains "S4 fix line" "$out" 'fix: python3 scripts/kube-to-secret-store.py --kubeconfig "$HOME/.kube/config"'
case "$out" in *SENTINEL*) bad "S4 a credential value was printed" ;; *) ok "S4 no value printed" ;; esac
case "$out" in *kubeconfig-x*) bad "S4 default scan reached a file outside .kube/config" ;; *) ok "S4 default scans .kube/config only" ;; esac
assert_contains "S4 status unchanged" "$out" "Status: ok"

echo "S5: KUBECONFIG_SCAN glob — both files flagged"
out="$(KUBECONFIG_SCAN='.kube/config .config/tool/*/kubeconfig*' HOME="$TMP/home" PATH="$TMP/bin:/usr/bin:/bin" GH_AUTH_RC=0 \
  bash "$TMP/ws/scripts/check-service-access.sh" 2>&1)"
assert_contains "S5 kube/config flagged" "$out" "~/.kube/config (3 credential lines)"
assert_contains "S5 glob match flagged" "$out" "~/.config/tool/a/kubeconfig-x (1 credential lines)"

echo "S6: KUBECONFIG_SCAN line in secret.env — replaces the default"
printf 'SECRET_PREFIX=x\nKUBECONFIG_SCAN=".config/tool/*/kubeconfig*"\n' > "$TMP/ws/secret.env"
out="$(run 0)"
assert_contains "S6 secret.env path flagged" "$out" "~/.config/tool/a/kubeconfig-x (1 credential lines)"
case "$out" in *"~/.kube/config ("*) bad "S6 default still scanned" ;; *) ok "S6 default replaced" ;; esac
rm "$TMP/ws/secret.env"

echo "S7: exec-only kubeconfig (what the converter leaves) — not flagged"
printf 'users:\n- name: u\n  user:\n    exec:\n      command: /x/secret.sh\n      args: [get, ws/kube/u]\n' > "$TMP/home/.kube/config"
out="$(run 0)"
assert_contains "S7 clean line" "$out" "no plain cluster login"

echo
echo "check-service-access: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
