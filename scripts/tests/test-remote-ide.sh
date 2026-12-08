#!/usr/bin/env bash
# File: scripts/tests/test-remote-ide.sh
# Purpose: Contract of scripts/remote-ide.sh and scripts/rcode with no network
#          and no real service. HOME points into a mktemp -d folder; stand-in
#          programs first on PATH (tailscale, code, code-tunnel, launchctl,
#          systemctl, journalctl, lsof, ss, ps, curl, rex, pbcopy, qrencode,
#          sudo) log their arguments to $ST/calls.log and read their answers
#          from files in $ST, so a test can assert what was and was not run.
#          The tailscale serve status text and JSON are copies of the real
#          output captured on the first host (2026-12-06).
#          Design: work/remote-ide-access/design.html ("Test plan");
#          decisions: work/remote-ide-access/decisions.md.
set -u
SRC_ROOT="$(cd "$(dirname "$0")/../.." && env pwd -P)"
RIDE="$SRC_ROOT/scripts/remote-ide.sh"
RCODE="$SRC_ROOT/scripts/rcode"
TMP="$(mktemp -d)"; TMP="$(cd "$TMP" && pwd -P)"
trap 'rm -rf "$TMP"' EXIT
HOSTNAME_TS="kashifs-m5max.tail433b66.ts.net"

PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1" >&2; }
assert_eq()       { [ "$2" = "$3" ] && ok "$1" || bad "$1 (want [$3] got [$2])"; }
assert_contains() { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (no [$3] in [$2])" ;; esac; }
assert_absent()   { case "$2" in *"$3"*) bad "$1 (found [$3])" ;; *) ok "$1" ;; esac; }
assert_file()     { [ -e "$2" ] && ok "$1" || bad "$1 (missing $2)"; }
assert_nofile()   { [ -e "$2" ] && bad "$1 (exists $2)" || ok "$1"; }

# ---- stand-ins -------------------------------------------------------------
BIN="$TMP/bin"; APP="$TMP/app/bin"; ST="$TMP/state"
mkdir -p "$BIN" "$APP"
cat > "$TMP/stub" <<'STUB'
#!/usr/bin/env bash
# One stand-in for every faked command; it acts on the name it was called by.
ST="$RIDE_STUB_STATE"; me="$(basename "$0")"
printf '%s' "$me" >> "$ST/calls.log"; for a in "$@"; do printf ' %s' "$a" >> "$ST/calls.log"; done; echo >> "$ST/calls.log"
port="$(cat "$ST/port" 2>/dev/null || echo 18000)"
up() { [ -f "$ST/loaded" ] && [ ! -f "$ST/server-down" ]; }
case "$me" in
  tailscale)
    case "$*" in
      "status --json") cat "$ST/ts-status.json" ;;
      "serve status --json") if [ -f "$ST/serve.json" ]; then cat "$ST/serve.json"; else echo '{}'; fi ;;
      "serve status") if [ -f "$ST/serve.txt" ]; then cat "$ST/serve.txt"; else echo 'No serve config'; fi ;;
      "serve --bg --https="*)
        [ -f "$ST/serve-denied" ] && { echo "Access denied: serve config denied" >&2; exit 1; }
        hp="${3#--https=}"; tp="$4"
        printf '{\n  "TCP": {\n    "%s": {\n      "HTTPS": true\n    }\n  },\n  "Web": {\n    "%s:%s": {\n      "Handlers": {\n        "/": {\n          "Proxy": "http://127.0.0.1:%s"\n        }\n      }\n    }\n  }\n}\n' \
          "$hp" "$(cat "$ST/host")" "$hp" "$tp" > "$ST/serve.json"
        printf 'https://%s (tailnet only)\n|-- / proxy http://127.0.0.1:%s\n\n' "$(cat "$ST/host")" "$tp" > "$ST/serve.txt" ;;
      "serve --https="*" off") rm -f "$ST/serve.json" "$ST/serve.txt" ;;
      *) echo "stub tailscale: unhandled: $*" >&2; exit 1 ;;
    esac ;;
  launchctl)
    case "$1" in
      bootstrap) cp "$3" "$ST/loaded"; rm -f "$ST/server-down" ;;
      bootout) [ -f "$ST/loaded" ] || exit 3; rm -f "$ST/loaded"; touch "$ST/server-down" ;;
      print) [ -f "$ST/loaded" ] || { echo "Could not find service" >&2; exit 113; }
             if up; then printf '%s = {\n\tstate = running\n\tpid = 4242\n}\n' "$2"; else printf '%s = {\n\tstate = not running\n}\n' "$2"; fi ;;
      kickstart) [ -f "$ST/loaded" ] && rm -f "$ST/server-down" ;;
    esac ;;
  systemctl)
    shift   # --user
    case "$1" in
      enable) touch "$ST/loaded"; rm -f "$ST/server-down" ;;
      disable) rm -f "$ST/loaded"; touch "$ST/server-down" ;;
      start|restart) [ -f "$ST/loaded" ] && rm -f "$ST/server-down" ;;
      is-active) if up; then echo active; else echo inactive; exit 3; fi ;;
      is-enabled) [ -f "$ST/loaded" ] && echo enabled || { echo disabled; exit 1; } ;;
    esac ;;
  journalctl) cat "$ST/journal" 2>/dev/null ;;
  lsof)
    if [ -f "$ST/listen-foreign" ]; then
      printf 'COMMAND   PID   USER   FD   TYPE DEVICE SIZE/OFF NODE NAME\npython3.1 999 kashif    3u  IPv4 0xabc      0t0  TCP %s (LISTEN)\n' "$(cat "$ST/listen-foreign")"
    elif up; then
      printf 'COMMAND   PID   USER   FD   TYPE DEVICE SIZE/OFF NODE NAME\ncode-tunn 4243 kashif    9u  IPv4 0xabc      0t0  TCP %s:%s (LISTEN)\n' "$(cat "$ST/listen-addr" 2>/dev/null || echo 127.0.0.1)" "$port"
    else exit 1; fi ;;
  ss)
    if [ -f "$ST/listen-foreign" ]; then
      printf 'LISTEN 0      5      %s      0.0.0.0:*    users:(("python3",pid=999,fd=3))\n' "$(cat "$ST/listen-foreign")"
    elif up; then
      printf 'LISTEN 0      511    %s:%s      0.0.0.0:*    users:(("code-tunnel",pid=4243,fd=9))\n' "$(cat "$ST/listen-addr" 2>/dev/null || echo 127.0.0.1)" "$port"
    fi ;;
  ps)
    case "$*" in
      *4243*) echo "code-tunnel serve-web --host 127.0.0.1 --port $port --connection-token-file $HOME/.config/remote-ide/connection-token" ;;
      *999*) echo "python3 -m http.server $port" ;;
    esac ;;
  curl)
    url=""; prev=""
    for a in "$@"; do case "$a" in http://*|https://*) url="$a" ;; esac; [ "$prev" = "-K" ] && [ "$a" = "-" ] && url="$(sed -n 's/^url = "\(.*\)"$/\1/p')"; prev="$a"; done
    case "$url" in
      https://*) if up && [ -f "$ST/serve.json" ]; then printf 403; else printf 000; exit 7; fi ;;
      *tkn=*) up || { printf 000; exit 7; }
              t="${url#*tkn=}"; t="${t%%&*}"
              [ "$t" = "$(cat "$HOME/.config/remote-ide/connection-token" 2>/dev/null)" ] && printf 302 || printf 403 ;;
      *) up || { printf 000; exit 7; }; cat "$ST/loopback-code" 2>/dev/null || printf 403 ;;
    esac ;;
  rex) [ -f "$ST/rex-fail" ] && { echo "rex: no client" >&2; exit 1; }; exit 0 ;;
  pbcopy|wl-copy|xclip) cat > "$ST/clipboard" ;;
  qrencode) echo "[QR]" ;;
  sudo) exit 1 ;;
  code|code-tunnel) exit 0 ;;
esac
STUB
chmod +x "$TMP/stub"
for c in tailscale launchctl systemctl journalctl lsof ss ps curl rex pbcopy qrencode sudo; do ln -s "$TMP/stub" "$BIN/$c"; done
cp "$TMP/stub" "$APP/code"; cp "$TMP/stub" "$APP/code-tunnel"; ln -s "$APP/code" "$BIN/code"
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not installed"; exit 77; }
ln -s "$(command -v jq)" "$BIN/jq"
BASEPATH="$BIN:/usr/bin:/bin"

# fresh: new HOME and stub state; tailscale reports the captured host with certs on.
fresh() {
  rm -rf "$TMP/home" "$ST"; mkdir -p "$TMP/home/proj" "$ST"
  echo "$HOSTNAME_TS" > "$ST/host"; : > "$ST/calls.log"
  cat > "$ST/ts-status.json" <<JSON
{"BackendState":"Running","CertDomains":["$HOSTNAME_TS"],"Self":{"DNSName":"$HOSTNAME_TS.","KeyExpiry":"2027-06-02T13:25:31Z","Online":true},"MagicDNSSuffix":"tail433b66.ts.net"}
JSON
}
# ride [args]: run remote-ide.sh as the test user; sets OUT (stdout+stderr) and RC.
ride() {
  OUT="$(cd "${RUN_DIR:-$TMP/home}" && env -u REX_BLOCK -u REX_SERVER HOME="$TMP/home" PATH="${RUN_PATH:-$BASEPATH}" SHELL=/bin/bash \
    RIDE_STUB_STATE="$ST" REMOTE_IDE_OS="${OS:-Darwin}" REMOTE_IDE_START_WAIT=2 REMOTE_IDE_TTY="$ST/tty" \
    ${EXTRA_ENV:-} bash "${SCRIPT:-$RIDE}" "$@" 2>&1)"; RC=$?
}
token() { cat "$TMP/home/.config/remote-ide/connection-token"; }
mode_of() { ls -ld "$1" | cut -c1-10; }
PLIST="$TMP/home/Library/LaunchAgents/dev.remote-ide.serve-web.plist"
UNIT="$TMP/home/.config/systemd/user/remote-ide.service"
CONF="$TMP/home/.config/remote-ide"

echo "== help and arguments"
fresh; ride --help; assert_eq "--help exits 0" "$RC" 0; assert_contains "--help names up" "$OUT" "up"
ride frobnicate; assert_eq "unknown command exits 2" "$RC" 2
ride up --bogus; assert_eq "unknown flag exits 2" "$RC" 2

echo "== licence"
fresh; ride up
assert_eq "first up without --accept-license exits 1" "$RC" 1
assert_contains "points at the licence" "$OUT" "--accept-license"
assert_nofile "no service file without licence" "$PLIST"
assert_nofile "no token without licence" "$CONF/connection-token"

echo "== up (macOS)"
fresh; ride up --accept-license
assert_eq "up exits 0" "$RC" 0
assert_file "licence acceptance recorded" "$CONF/license-accepted"
assert_eq "licence record mode 600" "$(mode_of "$CONF/license-accepted")" "-rw-------"
assert_eq "log file pre-created mode 600 (it holds the token once)" "$(mode_of "$TMP/home/Library/Logs/remote-ide/serve-web.log")" "-rw-------"
assert_eq "log folder mode 700" "$(mode_of "$TMP/home/Library/Logs/remote-ide")" "drwx------"
T="$(token)"
case "$T" in *[!0-9a-f]*) bad "token is lowercase hex" ;; *) [ "${#T}" -eq 64 ] && ok "token is 64 hex chars" || bad "token length ${#T}" ;; esac
assert_eq "token file mode 600" "$(mode_of "$CONF/connection-token")" "-rw-------"
assert_eq "config folder mode 700" "$(mode_of "$CONF")" "drwx------"
assert_file "config.env written" "$CONF/config.env"
assert_file "plist written" "$PLIST"
P="$(cat "$PLIST")"
assert_contains "plist binds 127.0.0.1" "$P" "--host 127.0.0.1"
assert_contains "plist uses the token file" "$P" "--connection-token-file"
assert_contains "plist runs code-tunnel, not code" "$P" "$APP/code-tunnel"
assert_contains "plist has the licence flag after acceptance" "$P" "--accept-server-license-terms"
assert_contains "plist disables telemetry" "$P" "--disable-telemetry"
assert_contains "plist keeps awake on power" "$P" "/usr/bin/caffeinate -s"
assert_contains "plist port 18000" "$P" "--port 18000"
assert_absent "plist never --without-connection-token" "$P" "--without-connection-token"
assert_absent "plist never holds the token value" "$P" "$T"
assert_contains "plist Umask 077" "$P" "<integer>63</integer>"
assert_contains "plist default folder is the workspace root when unset" "$P" "--default-folder '$SRC_ROOT'"
ln -s "$TMP/home/proj" "$TMP/home/proj-dlink"
EXTRA_ENV="REMOTE_IDE_DEFAULT_FOLDER=$TMP/home/proj-dlink" ride up
assert_contains "configured default folder resolves to the real path (P16)" "$(cat "$PLIST")" "--default-folder '$TMP/home/proj'"
ride up  # back to the default plist, so the idempotence checks below hold
assert_contains "launchctl bootstrap ran" "$(cat "$ST/calls.log")" "launchctl bootstrap gui/"
assert_contains "serve rule added on our port" "$(cat "$ST/calls.log")" "tailscale serve --bg --https=443 18000"
assert_contains "up prints the address" "$OUT" "https://$HOSTNAME_TS/"
assert_absent "up never prints the token" "$OUT" "$T"
assert_absent "up never prints tkn=" "$OUT" "tkn="

echo "== up again (idempotent)"
: > "$ST/calls.log"; ride up
assert_eq "second up exits 0 (licence reused)" "$RC" 0
assert_eq "second up keeps the token" "$(token)" "$T"
assert_absent "second up does not re-bootstrap" "$(cat "$ST/calls.log")" "launchctl bootstrap"
assert_absent "second up does not re-add the rule" "$(cat "$ST/calls.log")" "serve --bg"

echo "== rotate-token"
: > "$ST/calls.log"; ride rotate-token
assert_eq "rotate-token exits 0" "$RC" 0
T2="$(token)"
[ "$T2" != "$T" ] && ok "rotate-token changes the token" || bad "rotate-token kept the token"
assert_eq "rotated token mode 600" "$(mode_of "$CONF/connection-token")" "-rw-------"
assert_contains "rotate-token restarts the service" "$(cat "$ST/calls.log")" "launchctl kickstart -k gui/"
assert_absent "rotate-token prints no token" "$OUT" "$T2"

echo "== url"
ride url; assert_eq "url" "$OUT" "https://$HOSTNAME_TS/"
ride url "$TMP/home/proj"; assert_eq "url with folder" "$OUT" "https://$HOSTNAME_TS/?folder=$TMP/home/proj"
ride url --with-token "$TMP/home/proj"
assert_eq "url --with-token is the pairing link" "$OUT" "https://$HOSTNAME_TS/?tkn=$T2&folder=$TMP/home/proj"
mkdir -p "$TMP/home/a b&c#d?e/ünï"
ride url "$TMP/home/a b&c#d?e/ünï"
assert_eq "folder percent-encoded" "$OUT" "https://$HOSTNAME_TS/?folder=$TMP/home/a%20b%26c%23d%3Fe/%C3%BCn%C3%AF"
ride url "$TMP/home/nope"; assert_eq "url on a missing folder exits 2" "$RC" 2
# The agent host drops workspace hooks when the folder path differs from the
# on-disk one (P16), so the address carries the physical path.
ln -s "$TMP/home/proj" "$TMP/home/proj-link"
ride url "$TMP/home/proj-link"; assert_eq "symlinked folder resolves to the real path" "$OUT" "https://$HOSTNAME_TS/?folder=$TMP/home/proj"
if [ -d "$TMP/home/PROJ" ]; then  # case-insensitive filesystem (macOS default)
  ride url "$TMP/home/PROJ"; assert_eq "wrong-case folder resolves to the on-disk case" "$OUT" "https://$HOSTNAME_TS/?folder=$TMP/home/proj"
fi

echo "== status"
ride status; assert_eq "status exits 0" "$RC" 0
assert_contains "status shows running" "$OUT" "running"
assert_contains "status shows the address" "$OUT" "https://$HOSTNAME_TS/"
assert_absent "status prints no token" "$OUT" "$T2"
ride status --json
assert_eq "status --json is JSON with service" "$(printf '%s' "$OUT" | jq -r .service)" "running"
assert_eq "status --json serve rule ours" "$(printf '%s' "$OUT" | jq -r .serve_rule)" "ours"
assert_absent "status --json prints no token" "$OUT" "$T2"

echo "== doctor"
ride doctor; assert_eq "doctor passes on the good case" "$RC" 0
assert_absent "doctor prints no token" "$OUT" "$T2"
assert_absent "doctor has no FAIL line" "$OUT" "FAIL"
echo "0.0.0.0" > "$ST/listen-addr"; ride doctor
assert_eq "doctor fails on a non-loopback listener" "$RC" 1; assert_contains "names the listener" "$OUT" "0.0.0.0:18000"; rm "$ST/listen-addr"
cp "$ST/serve.json" "$ST/serve.good"; jq ". + {AllowFunnel: {\"$HOSTNAME_TS:443\": true}}" "$ST/serve.good" > "$ST/serve.json"
ride doctor; assert_eq "doctor fails when Funnel is on" "$RC" 1; assert_contains "names Funnel" "$OUT" "Funnel"; cp "$ST/serve.good" "$ST/serve.json"
cp "$ST/ts-status.json" "$ST/ts.good"; jq '.CertDomains = null' "$ST/ts.good" > "$ST/ts-status.json"
ride doctor; assert_eq "doctor fails on CertDomains null" "$RC" 1; cp "$ST/ts.good" "$ST/ts-status.json"
chmod 644 "$CONF/connection-token"; ride doctor
assert_eq "doctor fails on token mode 644" "$RC" 1; chmod 600 "$CONF/connection-token"
printf 200 > "$ST/loopback-code"; ride doctor
assert_eq "doctor fails when loopback serves without a token" "$RC" 1; rm "$ST/loopback-code"
RUN_PATH="$TMP/nots:/usr/bin:/bin"; mkdir -p "$TMP/nots"
for c in "$BIN"/*; do [ "$(basename "$c")" = tailscale ] || ln -sf "$c" "$TMP/nots/"; done
ride doctor; assert_eq "doctor exits 3 without tailscale" "$RC" 3
ride up; assert_eq "up exits 3 without tailscale" "$RC" 3
unset RUN_PATH

echo "== logs"
mkdir -p "$TMP/home/Library/Logs/remote-ide"
printf 'Web UI available at http://127.0.0.1:18000/?tkn=%s\nother line\n' "$T2" > "$TMP/home/Library/Logs/remote-ide/serve-web.log"
ride logs; assert_eq "logs exits 0" "$RC" 0
assert_absent "logs hides the token" "$OUT" "$T2"; assert_contains "logs shows the rest" "$OUT" "other line"

echo "== open (rcode)"
: > "$ST/calls.log"; RUN_DIR="$TMP/home/proj" SCRIPT="$RCODE" ride
assert_eq "rcode outside Rex exits 0" "$RC" 0
assert_contains "rcode prints the folder address" "$OUT" "https://$HOSTNAME_TS/?folder=$TMP/home/proj"
assert_eq "rcode copies to the host clipboard" "$(cat "$ST/clipboard")" "https://$HOSTNAME_TS/?folder=$TMP/home/proj"
assert_contains "rcode sends OSC 52" "$(cat "$ST/tty")" "]52;c;"
assert_absent "outside Rex: no rex open" "$(cat "$ST/calls.log")" "rex open"
assert_absent "rcode prints no tkn=" "$OUT" "tkn="
rm -f "$ST/clipboard"; : > "$ST/calls.log"
EXTRA_ENV="REX_BLOCK=block:test" SCRIPT="$RCODE" ride "$TMP/home/proj"
assert_eq "rcode inside Rex exits 0" "$RC" 0
assert_contains "inside Rex: rex open the address" "$(cat "$ST/calls.log")" "rex open https://$HOSTNAME_TS/?folder=$TMP/home/proj"
assert_contains "inside Rex: still prints" "$OUT" "https://$HOSTNAME_TS/?folder="
assert_nofile "inside Rex: no copy" "$ST/clipboard"
touch "$ST/rex-fail"; EXTRA_ENV="REX_SERVER=unix:///x" ride open "$TMP/home/proj"
assert_eq "rex open failing still exits 0" "$RC" 0
assert_contains "falls back to copy" "$(cat "$ST/clipboard" 2>/dev/null)" "https://$HOSTNAME_TS/"
rm -f "$ST/rex-fail" "$ST/clipboard"; : > "$ST/calls.log"
EXTRA_ENV="REX_BLOCK=block:test" ride open --print "$TMP/home/proj"
assert_absent "--print: no rex open" "$(cat "$ST/calls.log")" "rex open"; assert_nofile "--print: no copy" "$ST/clipboard"
ride open --rex "$TMP/home/proj"; assert_contains "--rex forces rex open" "$(cat "$ST/calls.log")" "rex open"
: > "$ST/calls.log"; EXTRA_ENV="REMOTE_IDE_DELIVER=copy REX_BLOCK=block:test" ride open "$TMP/home/proj"
assert_absent "REMOTE_IDE_DELIVER=copy wins over Rex" "$(cat "$ST/calls.log")" "rex open"
ride open --qr "$TMP/home/proj"; assert_contains "--qr shows a QR code" "$OUT" "[QR]"
ride open "$TMP/home/missing"; assert_eq "open on a missing folder exits 2" "$RC" 2
touch "$ST/server-down"; : > "$ST/calls.log"; ride open "$TMP/home/proj"
assert_eq "open on a down server starts it and exits 0" "$RC" 0
assert_eq "one start" "$(grep -c 'launchctl kickstart' "$ST/calls.log")" 1

echo "== single owner"
fresh; echo "127.0.0.1:18000" > "$ST/listen-foreign"
ride up --accept-license
assert_eq "up with a foreign port holder exits 1" "$RC" 1
assert_contains "names the holder" "$OUT" "999"
assert_nofile "foreign holder: no plist" "$PLIST"
assert_nofile "foreign holder: no token" "$CONF/connection-token"

echo "== serve rule conflicts"
fresh; printf '{"TCP":{"443":{"HTTPS":true}},"Web":{"%s:443":{"Handlers":{"/":{"Proxy":"http://127.0.0.1:3000"}}}}}\n' "$HOSTNAME_TS" > "$ST/serve.json"
ride up --accept-license
assert_eq "up refuses when 443 points elsewhere" "$RC" 1
assert_contains "shows the other rule" "$OUT" "127.0.0.1:3000"
assert_nofile "conflict: no plist" "$PLIST"
fresh; ride up --accept-license
printf '{"TCP":{"443":{"HTTPS":true}},"Web":{"%s:443":{"Handlers":{"/":{"Proxy":"http://127.0.0.1:3000"}}}}}\n' "$HOSTNAME_TS" > "$ST/serve.json"
: > "$ST/calls.log"; ride down
assert_absent "down leaves a rule that is not ours" "$(cat "$ST/calls.log")" "serve --https=443 off"
fresh; jq '.CertDomains = null' "$ST/ts-status.json" > "$ST/x" && mv "$ST/x" "$ST/ts-status.json"
ride up --accept-license; assert_eq "up stops when HTTPS certificates are off" "$RC" 1
assert_contains "prints the admin-console link" "$OUT" "login.tailscale.com/admin/dns"

echo "== dry run"
fresh; ride up --accept-license --dry-run
assert_eq "dry run exits 0" "$RC" 0
assert_nofile "dry run writes no config folder" "$CONF"
assert_nofile "dry run writes no plist" "$PLIST"
assert_absent "dry run runs no bootstrap" "$(cat "$ST/calls.log")" "launchctl bootstrap"
assert_absent "dry run adds no rule" "$(cat "$ST/calls.log")" "serve --bg"
assert_contains "dry run shows the plist" "$OUT" "dev.remote-ide.serve-web"

echo "== down and down --purge"
fresh; ride up --accept-license; : > "$ST/calls.log"; ride down
assert_eq "down exits 0" "$RC" 0
assert_contains "down removes our rule" "$(cat "$ST/calls.log")" "tailscale serve --https=443 off"
assert_contains "down boots out the agent" "$(cat "$ST/calls.log")" "launchctl bootout gui/"
assert_nofile "down removes the plist" "$PLIST"
assert_file "down keeps the token" "$CONF/connection-token"
ride up; assert_eq "up after down reuses the licence" "$RC" 0
ride down --purge
assert_nofile "purge removes the config folder" "$CONF"
assert_nofile "purge removes the logs" "$TMP/home/Library/Logs/remote-ide"
assert_nofile "purge removes the plist" "$PLIST"

echo "== Linux"
fresh; OS=Linux ride up --accept-license
assert_eq "Linux up exits 0" "$RC" 0
assert_file "unit written" "$UNIT"
U="$(cat "$UNIT")"; T="$(token)"
assert_contains "unit binds 127.0.0.1" "$U" "--host 127.0.0.1"
assert_contains "unit uses the token file" "$U" "--connection-token-file"
assert_contains "unit UMask" "$U" "UMask=0077"
assert_contains "unit restarts on failure" "$U" "Restart=on-failure"
assert_absent "unit never --without-connection-token" "$U" "--without-connection-token"
assert_absent "unit never holds the token" "$U" "$T"
assert_absent "unit has no caffeinate" "$U" "caffeinate"
assert_contains "systemctl enable --now ran" "$(cat "$ST/calls.log")" "systemctl --user enable --now remote-ide.service"
OS=Linux ride doctor; assert_eq "Linux doctor passes" "$RC" 0
OS=Linux ride status --json; assert_eq "Linux status running" "$(printf '%s' "$OUT" | jq -r .service)" "running"
printf 'x tkn=%s y\n' "$T" > "$ST/journal"; OS=Linux ride logs; assert_absent "Linux logs hide the token" "$OUT" "$T"
: > "$ST/calls.log"; OS=Linux ride rotate-token; assert_contains "Linux rotate restarts" "$(cat "$ST/calls.log")" "systemctl --user restart remote-ide.service"
OS=Linux ride down --purge; assert_nofile "Linux purge removes the unit" "$UNIT"; assert_nofile "Linux purge removes config" "$CONF"
fresh; touch "$ST/serve-denied"; OS=Linux ride up --accept-license
assert_eq "Linux serve access denied exits 1" "$RC" 1
assert_contains "prints the operator line" "$OUT" "sudo tailscale set --operator="
assert_absent "access denied: runs no sudo" "$(cat "$ST/calls.log")" "sudo"
fresh; OS=WSL ride up --accept-license
assert_eq "WSL up exits 1" "$RC" 1; assert_contains "WSL points at the runbook" "$OUT" "docs/runbooks/remote-ide.md"

echo "== never-run commands (one full cycle)"
fresh; ride up --accept-license; ride status; ride doctor; ride url; ride open --rex "$TMP/home/proj"; ride rotate-token; ride logs; ride down --purge
ALL="$(cat "$ST/calls.log")"
assert_absent "no funnel call" "$ALL" "funnel"
assert_absent "no serve reset" "$ALL" "serve reset"
assert_absent "no sudo" "$ALL" "sudo"
assert_absent "no code tunnel" "$ALL" "code tunnel"

echo
echo "passed=$PASS failed=$FAIL"
[ "$FAIL" -eq 0 ]
