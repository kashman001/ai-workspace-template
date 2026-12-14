#!/usr/bin/env bash
# File: scripts/tests/test-kube-to-secret-store.sh
# Purpose: Contract of scripts/kube-to-secret-store.py with no real secret store
#          and no cluster: a fake secret.sh beside a copy of the script keeps
#          items as files and logs every argv; the real kubectl edits a
#          throwaway kubeconfig (only `kubectl config` runs). Asserts: embedded
#          cert/key/token users become `exec` entries that run `secret.sh get
#          <prefix>/kube/<user>`, the stored ExecCredential holds the decoded
#          values, no value appears in argv or output, exec users are skipped,
#          --dry-run changes nothing, the name follows `secret.sh prefix`, and a
#          failed store or read-back leaves that user's entry unchanged.
#          Needs kubectl and python3; without kubectl it exits 77 (skip).
# See: scripts/kube-to-secret-store.py; docs/service-access.md → "Cluster logins".
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
command -v kubectl >/dev/null 2>&1 || { echo "kubectl not installed"; exit 77; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }
assert_absent()   { case "$2" in *"$3"*) bad "$1 ([$3] found)" ;; *) ok "$1" ;; esac; }

mkdir -p "$TMP/ws/scripts" "$TMP/store"
cp "$SRC_ROOT/scripts/kube-to-secret-store.py" "$TMP/ws/scripts/"
# Fake secret.sh: prefix from FAKE_PREFIX; FAKE_SET_RC fails `set`; FAKE_GET_BAD corrupts `get`.
cat > "$TMP/ws/scripts/secret.sh" <<FAKE
#!/usr/bin/env bash
echo "\$*" >> "$TMP/argv.log"
key() { printf '%s' "\$1" | tr '/' '_'; }
case "\$1" in
  prefix) echo "\${FAKE_PREFIX:-ws}" ;;
  set) [ "\${FAKE_SET_RC:-0}" = 0 ] || { echo "fake set failed" >&2; exit "\$FAKE_SET_RC"; }
       cat > "$TMP/store/\$(key "\$2")" ;;
  get) f="$TMP/store/\$(key "\$2")"; [ -f "\$f" ] || exit 3
       cat "\$f"; [ -z "\${FAKE_GET_BAD:-}" ] || printf 'x' ;;
  *) exit 2 ;;
esac
FAKE
chmod +x "$TMP/ws/scripts/secret.sh"

CERT="-----BEGIN CERTIFICATE-----
CERTSENTINEL
-----END CERTIFICATE-----"
KEY="-----BEGIN PRIVATE KEY-----
KEYSENTINEL
-----END PRIVATE KEY-----"
b64() { printf '%s' "$1" | base64 | tr -d '\n'; }
make_kc() {
  cat > "$TMP/kc" <<KC
apiVersion: v1
kind: Config
clusters:
- name: c
  cluster: {server: "https://127.0.0.1:1"}
contexts:
- name: ctx
  context: {cluster: c, user: Admin-User}
current-context: ctx
users:
- name: Admin-User
  user:
    client-certificate-data: $(b64 "$CERT")
    client-key-data: $(b64 "$KEY")
- name: tok
  user:
    token: TOKSENTINEL
- name: already
  user:
    exec:
      apiVersion: client.authentication.k8s.io/v1
      command: /x/secret.sh
      args: [get, ws/kube/already]
      interactiveMode: Never
KC
}
run() { python3 "$TMP/ws/scripts/kube-to-secret-store.py" --kubeconfig "$TMP/kc" "$@" 2>&1; }
view() { kubectl --kubeconfig "$TMP/kc" config view --raw -o json; }
# names of users that still embed a credential field (values are never printed)
embedded() { view | python3 -c 'import json,sys
F=("client-certificate-data","client-key-data","token")
print(" ".join(u["name"] for u in json.load(sys.stdin)["users"] if any(f in (u.get("user") or {}) for f in F)))'; }

echo "K1: --dry-run — plan printed, file and store untouched"
make_kc; before="$(cat "$TMP/kc")"
assert_eq "K0 fixture embeds two logins" "$(embedded)" "Admin-User tok"
out="$(run --dry-run)"; rc=$?
assert_eq "K1 exit 0" "$rc" "0"
assert_contains "K1 plans the cert user" "$out" "would convert Admin-User -> ws/kube/admin-user"
assert_contains "K1 plans the token user" "$out" "would convert tok -> ws/kube/tok"
assert_contains "K1 skips the exec user" "$out" "skip   already: no embedded credentials (already exec)"
assert_eq "K1 file unchanged" "$(cat "$TMP/kc")" "$before"
assert_eq "K1 store empty" "$(ls "$TMP/store" | wc -l | tr -d ' ')" "0"

echo "K2: convert — exec entries, decoded values stored, nothing printed"
rm -f "$TMP/argv.log"
out="$(run)"; rc=$?
assert_eq "K2 exit 0" "$rc" "0"
assert_contains "K2 summary" "$out" "2 user(s) converted; no embedded credentials left"
assert_absent "K2 no value in output" "$out" "SENTINEL"
assert_absent "K2 no value in argv" "$(cat "$TMP/argv.log")" "SENTINEL"
j="$(view)"
assert_eq "K2 no embedded credential left" "$(embedded)" ""
args="$(printf '%s' "$j" | python3 -c 'import json,sys
for u in json.load(sys.stdin)["users"]:
    e=(u.get("user") or {}).get("exec") or {}
    print(u["name"], " ".join(e.get("args") or []), e.get("command","").endswith("/secret.sh"))')"
assert_contains "K2 cert user execs get" "$args" "Admin-User get ws/kube/admin-user True"
assert_contains "K2 token user execs get" "$args" "tok get ws/kube/tok True"
assert_contains "K2 exec user untouched" "$args" "already get ws/kube/already"
stored="$(python3 -c 'import json,sys; s=json.load(open(sys.argv[1]))["status"]; print(s["clientCertificateData"]==sys.argv[2], s["clientKeyData"]==sys.argv[3])' \
  "$TMP/store/ws_kube_admin-user" "$CERT" "$KEY")"
assert_eq "K2 stored cert and key decoded, exact" "$stored" "True True"
assert_eq "K2 stored token" "$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["status"]["token"])' "$TMP/store/ws_kube_tok")" "TOKSENTINEL"

echo "K3: re-run — nothing left to convert"
out="$(run)"; rc=$?
assert_eq "K3 exit 0" "$rc" "0"
assert_contains "K3 zero users" "$out" "0 user(s) converted"

echo "K4: the name follows secret.sh prefix"
make_kc; rm -f "$TMP/store/"*
out="$(FAKE_PREFIX=team run --dry-run)"
assert_contains "K4 prefix used" "$out" "would convert tok -> team/kube/tok"

echo "K5: store fails — exit non-zero, entry keeps its credentials"
make_kc
out="$(FAKE_SET_RC=4 run)"; rc=$?
[ "$rc" -ne 0 ] && ok "K5 exit non-zero" || bad "K5 exit non-zero (got 0)"
assert_contains "K5 names the failure" "$out" "secret.sh set failed (4)"
assert_eq "K5 file still has both logins" "$(embedded)" "Admin-User tok"

echo "K6: read-back mismatch — exit non-zero, entry keeps its credentials"
make_kc; rm -f "$TMP/store/"*
out="$(FAKE_GET_BAD=1 run)"; rc=$?
[ "$rc" -ne 0 ] && ok "K6 exit non-zero" || bad "K6 exit non-zero (got 0)"
assert_contains "K6 names the mismatch" "$out" "read-back of ws/kube/admin-user did not match"
assert_eq "K6 file still has both logins" "$(embedded)" "Admin-User tok"
assert_absent "K6 no value in output" "$out" "SENTINEL"

echo
echo "kube-to-secret-store: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
