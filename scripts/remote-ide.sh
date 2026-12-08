#!/usr/bin/env bash
# File: scripts/remote-ide.sh
# Purpose: Reach this host's VS Code from another device (the iPad's Safari)
#          over the tailnet. Runs one `code serve-web` per host on 127.0.0.1,
#          owned by the OS service manager (launchd user agent on macOS,
#          systemd --user on Linux), and publishes it with
#          `tailscale serve --https=<port>` (tailnet only). The server always
#          demands a connection token, kept in ~/.config/remote-ide/ (mode 600,
#          never in the workspace, never printed except by url --with-token).
#          Never runs `tailscale funnel`, `tailscale serve reset`, `code tunnel`
#          or sudo, and never passes --without-connection-token.
#          Exit: 0 done; 1 a check or step failed; 2 bad arguments; 3 a needed
#          tool is missing (code, tailscale, jq).
#          Front end: scripts/rcode (= open). Runbook: docs/runbooks/remote-ide.md.
#          Design: work/remote-ide-access/design.html + decisions.md.
#          Test: scripts/tests/test-remote-ide.sh.
set -u

LABEL="dev.remote-ide.serve-web"
UNIT_NAME="remote-ide.service"
LICENSE_URL="https://aka.ms/vscode-server-license"
CERT_URL="https://login.tailscale.com/admin/dns"
RUNBOOK="docs/runbooks/remote-ide.md"

usage() {
  cat <<'EOF'
remote-ide.sh - reach this host's VS Code from your other devices (iPad
                Safari) over Tailscale HTTPS

USAGE
  scripts/remote-ide.sh up [--accept-license] [--dry-run]
      Check, create the token, install and start the service, add the
      tailscale serve rule, print status. Safe to re-run. The first up needs
      --accept-license (the VS Code Server licence); later ones reuse it.
  scripts/remote-ide.sh down [--purge]
      Remove our serve rule, stop and remove the service. --purge also
      deletes the token, config, licence record and logs.
  scripts/remote-ide.sh status [--json]
  scripts/remote-ide.sh url [--with-token] [folder]
      The address; --with-token prints the one-time pairing link.
  scripts/remote-ide.sh open [--rex|--print] [--qr] [folder]
      What `rcode` runs. Builds the folder's address (default: current
      folder). In a Rex terminal it runs `rex open <url>` (tap "Open in
      Safari"); elsewhere it prints and copies it. --print only prints.
  scripts/remote-ide.sh doctor        read-only checks, exit 0 when all pass
  scripts/remote-ide.sh logs [-f]     server log, token hidden
  scripts/remote-ide.sh rotate-token  new token, restart; every client pairs again

Settings: ~/.config/remote-ide/config.env (REMOTE_IDE_PORT=18000,
REMOTE_IDE_HTTPS_PORT=443, REMOTE_IDE_DELIVER=auto|rex|copy,
REMOTE_IDE_KEEP_AWAKE=ac|always|off, REMOTE_IDE_DEFAULT_FOLDER= (empty: this workspace),
REMOTE_IDE_TELEMETRY=off). The environment overrides the file.
Runbook: docs/runbooks/remote-ide.md
EOF
}

die()  { echo "remote-ide: $1" >&2; exit "${2:-1}"; }
note() { echo "remote-ide: $1" >&2; }

CONF="$HOME/.config/remote-ide"
TOKEN_FILE="$CONF/connection-token"
CONFIG_FILE="$CONF/config.env"
LICENSE_FILE="$CONF/license-accepted"

load_config() {
  local saved line
  saved="$(env | grep '^REMOTE_IDE_' || true)"
  # shellcheck disable=SC1090
  [ -f "$CONFIG_FILE" ] && . "$CONFIG_FILE"
  while IFS= read -r line; do [ -n "$line" ] && export "${line?}"; done <<EOF
$saved
EOF
  PORT="${REMOTE_IDE_PORT:-18000}"
  HTTPS_PORT="${REMOTE_IDE_HTTPS_PORT:-443}"
  DELIVER="${REMOTE_IDE_DELIVER:-auto}"
  KEEP_AWAKE="${REMOTE_IDE_KEEP_AWAKE:-ac}"
  DEFAULT_FOLDER="${REMOTE_IDE_DEFAULT_FOLDER:-}"
  # Unset: the workspace this script belongs to (<workspace>/scripts/remote-ide.sh).
  if [ -z "$DEFAULT_FOLDER" ]; then DEFAULT_FOLDER="$(cd "$(dirname "$0")/.." && env pwd -P)"
  elif [ -d "$DEFAULT_FOLDER" ]; then DEFAULT_FOLDER="$(cd "$DEFAULT_FOLDER" && env pwd -P)"  # on-disk spelling (P16)
  fi
  TELEMETRY="${REMOTE_IDE_TELEMETRY:-off}"
  START_WAIT="${REMOTE_IDE_START_WAIT:-30}"
  case "$PORT$HTTPS_PORT" in *[!0-9]*) die "REMOTE_IDE_PORT and REMOTE_IDE_HTTPS_PORT must be numbers" 2 ;; esac
}

detect_os() {
  HOST_OS="${REMOTE_IDE_OS:-$(uname -s)}"
  if [ "$HOST_OS" = Linux ] && [ -z "${REMOTE_IDE_OS:-}" ] && grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; then HOST_OS=WSL; fi
  case "$HOST_OS" in
    Darwin) SERVICE_FILE="$HOME/Library/LaunchAgents/$LABEL.plist"; LOG_DIR="$HOME/Library/Logs/remote-ide" ;;
    Linux)  SERVICE_FILE="$HOME/.config/systemd/user/$UNIT_NAME"; LOG_DIR="" ;;
    WSL) die "a WSL host is not supported yet (systemd and Tailscale placement are untested); see $RUNBOOK" 1 ;;
    *) die "unsupported OS: $HOST_OS (macOS and Linux only; see $RUNBOOK)" 1 ;;
  esac
}

need() { command -v "$1" >/dev/null 2>&1 || die "$1 is not installed or not on PATH; see $RUNBOOK" 3; }

# ---- dry-run aware actions -------------------------------------------------
DRY=0
run() { if [ "$DRY" -eq 1 ]; then echo "would run: $*"; else "$@"; fi; }
write_file() {  # write_file <path> <mode> <content>
  if [ "$DRY" -eq 1 ]; then printf 'would write %s (mode %s):\n%s\n' "$1" "$2" "$3"; return 0; fi
  mkdir -p "$(dirname "$1")"
  (umask 077; printf '%s\n' "$3" > "$1.tmp.$$") && chmod "$2" "$1.tmp.$$" && mv "$1.tmp.$$" "$1"
}

# ---- small helpers ---------------------------------------------------------
shq() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }
xml_esc() { printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'; }
mode_of() { ls -ld "$1" 2>/dev/null | cut -c1-10; }

urlenc() {  # percent-encode every byte except unreserved characters and '/'
  local LC_ALL=C s="$1" out="" c i
  for ((i = 0; i < ${#s}; i++)); do
    c="${s:i:1}"
    case "$c" in [A-Za-z0-9/._~-]) out="$out$c" ;; *) out="$out$(printf '%%%02X' "$(( $(printf '%d' "'$c") & 255 ))")" ;; esac
  done
  printf '%s' "$out"
}

abs_dir() {  # abs_dir <folder>: absolute path of an existing folder, else exit 2
  [ -d "$1" ] || die "no such folder: $1" 2
  (cd "$1" && env pwd -P)  # external pwd: physical path in on-disk case (bash's builtin keeps typed case); the agent host needs it to run hooks (P16)
}

resolve_link() {  # follow symlinks to the real file (portable readlink -f)
  local p="$1" l
  while [ -L "$p" ]; do
    l="$(readlink "$p")"
    case "$l" in /*) p="$l" ;; *) p="$(dirname "$p")/$l" ;; esac
  done
  printf '%s/%s' "$(cd "$(dirname "$p")" && pwd -P)" "$(basename "$p")"
}

server_bin() {  # the program that stays in the foreground: code-tunnel beside code on macOS
  local code dir
  code="$(command -v code 2>/dev/null)" || die "VS Code's 'code' command is not on PATH; see $RUNBOOK" 3
  code="$(resolve_link "$code")"; dir="$(dirname "$code")"
  if [ -x "$dir/code-tunnel" ]; then printf '%s' "$dir/code-tunnel"; else printf '%s' "$code"; fi
}

# ---- tailscale -------------------------------------------------------------
TS_JSON=""
ts_load() {
  need tailscale; need jq
  TS_JSON="$(tailscale status --json 2>/dev/null)" || die "tailscale is not running or not logged in; start the Tailscale app and log in" 1
  [ "$(printf '%s' "$TS_JSON" | jq -r '.BackendState // ""')" = Running ] \
    || die "tailscale is not connected (BackendState is not Running); connect it and re-run" 1
  HOST="$(printf '%s' "$TS_JSON" | jq -r '.Self.DNSName // ""' | sed 's/\.$//')"
  [ -n "$HOST" ] || die "tailscale reports no DNS name for this host; turn on MagicDNS" 1
}
certs_on() { printf '%s' "$TS_JSON" | jq -e '(.CertDomains // []) | length > 0' >/dev/null; }
base_url() { if [ "$HTTPS_PORT" = 443 ]; then printf 'https://%s/' "$HOST"; else printf 'https://%s:%s/' "$HOST" "$HTTPS_PORT"; fi; }

# serve_rule: sets RULE to ours | none | other, and RULE_PROXY to what "/" points at.
serve_rule() {
  local j
  j="$(tailscale serve status --json 2>&1)" || {
    case "$j" in *[Aa]ccess\ denied*) die "tailscale refused (access denied). Run once: sudo tailscale set --operator=\$USER" 1 ;; esac
    die "tailscale serve status failed: $j" 1; }
  SERVE_JSON="$j"
  RULE_PROXY="$(printf '%s' "$j" | jq -r --arg k "$HOST:$HTTPS_PORT" '.Web[$k].Handlers["/"].Proxy // ""')"
  if [ -n "$RULE_PROXY" ]; then
    case "$RULE_PROXY" in "http://127.0.0.1:$PORT"|"http://127.0.0.1:$PORT/"|"http://localhost:$PORT") RULE=ours ;; *) RULE=other ;; esac
  elif printf '%s' "$j" | jq -e --arg p "$HTTPS_PORT" '.TCP[$p] != null' >/dev/null; then
    RULE=other; RULE_PROXY="(a TCP rule on port $HTTPS_PORT)"
  else RULE=none; fi
}
funnel_on() { printf '%s' "$SERVE_JSON" | jq -e --arg k "$HOST:$HTTPS_PORT" '.AllowFunnel[$k] == true' >/dev/null; }

# ---- the listener on our port ----------------------------------------------
# listener: sets LISTEN_ADDR (e.g. 127.0.0.1:18000) and LISTEN_PID, empty when free.
listener() {
  local line
  LISTEN_ADDR=""; LISTEN_PID=""
  if [ "$HOST_OS" = Darwin ]; then
    line="$(lsof -nP -iTCP:"$PORT" -sTCP:LISTEN 2>/dev/null | awk 'NR > 1 { print $2, $9; exit }')"
    LISTEN_PID="${line%% *}"; LISTEN_ADDR="${line#* }"
  else
    line="$(ss -ltnpH "sport = :$PORT" 2>/dev/null | head -1)"
    [ -n "$line" ] || return 0
    LISTEN_ADDR="$(printf '%s' "$line" | awk '{ print $4 }')"
    LISTEN_PID="$(printf '%s' "$line" | sed -n 's/.*pid=\([0-9]*\).*/\1/p')"
  fi
  [ -n "$line" ] || { LISTEN_ADDR=""; LISTEN_PID=""; }
}
listener_is_ours() { [ -n "$LISTEN_PID" ] && ps -p "$LISTEN_PID" -o args= 2>/dev/null | grep -qF -- "--connection-token-file $TOKEN_FILE"; }

# http_code <url>: HTTP status from loopback/https, 000 when nothing answers.
# The URL goes on stdin (curl -K -) so a token in it never shows in ps.
http_code() {
  local c
  c="$(printf 'url = "%s"\n' "$1" | curl -s -o /dev/null -w '%{http_code}' --max-time 5 -K - 2>/dev/null)"
  printf '%s' "${c:-000}"
}
server_answers() { [ "$(http_code "http://127.0.0.1:$PORT/")" != 000 ]; }
wait_for_server() {
  local i=0
  while [ "$i" -lt "$START_WAIT" ]; do server_answers && return 0; sleep 1; i=$((i + 1)); done
  server_answers
}

# ---- service files ---------------------------------------------------------
server_cmd() {  # the shell command the service runs (token value never in it)
  local bin wrap="" tel=""
  bin="$(server_bin)" || exit $?
  if [ "$HOST_OS" = Darwin ]; then
    case "$KEEP_AWAKE" in ac) wrap="/usr/bin/caffeinate -s " ;; always) wrap="/usr/bin/caffeinate -i " ;; esac
  else
    case "$KEEP_AWAKE" in ac|always) wrap="systemd-inhibit --what=idle:sleep --who=remote-ide --why='VS Code server' " ;; esac
  fi
  [ "$TELEMETRY" = off ] && tel=" --disable-telemetry"
  printf 'exec %s%s serve-web --host 127.0.0.1 --port %s --connection-token-file %s --accept-server-license-terms%s --default-folder %s' \
    "$wrap" "$(shq "$bin")" "$PORT" "$(shq "$TOKEN_FILE")" "$tel" "$(shq "$DEFAULT_FOLDER")"
}
login_shell() { printf '%s' "${SHELL:-/bin/sh}"; }

plist_content() {
  local cmd; cmd="$(server_cmd)" || exit $?
  cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<!-- Written by scripts/remote-ide.sh up; removed by down. Holds no secret. -->
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>$(xml_esc "$(login_shell)")</string>
    <string>-lc</string>
    <string>$(xml_esc "$cmd")</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ThrottleInterval</key><integer>10</integer>
  <key>Umask</key><integer>63</integer>
  <key>StandardOutPath</key><string>$(xml_esc "$LOG_DIR/serve-web.log")</string>
  <key>StandardErrorPath</key><string>$(xml_esc "$LOG_DIR/serve-web.log")</string>
</dict>
</plist>
EOF
}

unit_content() {
  local cmd; cmd="$(server_cmd)" || exit $?
  cmd="$(printf '%s' "$cmd" | sed -e 's/%/%%/g' -e 's/\$/$$/g' -e 's/"/\\"/g')"
  cat <<EOF
# Written by scripts/remote-ide.sh up; removed by down. Holds no secret.
[Unit]
Description=VS Code serve-web for remote IDE access (scripts/remote-ide.sh)

[Service]
ExecStart=$(login_shell) -lc "$cmd"
Restart=on-failure
RestartSec=10
UMask=0077

[Install]
WantedBy=default.target
EOF
}

GUI="gui/$(id -u)"
svc_loaded() {
  if [ "$HOST_OS" = Darwin ]; then launchctl print "$GUI/$LABEL" >/dev/null 2>&1
  else systemctl --user is-enabled "$UNIT_NAME" >/dev/null 2>&1; fi
}
svc_state() {  # running | stopped | not-installed
  [ -f "$SERVICE_FILE" ] || { echo not-installed; return; }
  if [ "$HOST_OS" = Darwin ]; then
    launchctl print "$GUI/$LABEL" 2>/dev/null | grep -q 'state = running' && echo running || echo stopped
  else
    systemctl --user is-active "$UNIT_NAME" >/dev/null 2>&1 && echo running || echo stopped
  fi
}
svc_install() {  # write the service file; (re)load it when new or changed
  local content changed=1
  if [ "$HOST_OS" = Darwin ]; then content="$(plist_content)" || exit $?; else content="$(unit_content)" || exit $?; fi
  [ -f "$SERVICE_FILE" ] && [ "$(cat "$SERVICE_FILE")" = "$content" ] && changed=0
  if [ "$HOST_OS" = Darwin ]; then
    # launchd creates the log with mode 644 and the server prints the token in it once:
    # create it ourselves, 600 in a 700 folder (launchd keeps an existing file's mode).
    [ "$DRY" -eq 1 ] || { mkdir -p "$LOG_DIR" && chmod 700 "$LOG_DIR" && touch "$LOG_DIR/serve-web.log" && chmod 600 "$LOG_DIR/serve-web.log"; }
    if [ "$changed" -eq 1 ]; then
      write_file "$SERVICE_FILE" 644 "$content" || die "could not write $SERVICE_FILE" 1
      svc_loaded && run launchctl bootout "$GUI/$LABEL" >/dev/null 2>&1
      run launchctl bootstrap "$GUI" "$SERVICE_FILE" || die "launchctl bootstrap failed; see: scripts/remote-ide.sh logs" 1
    elif ! svc_loaded; then
      run launchctl bootstrap "$GUI" "$SERVICE_FILE" || die "launchctl bootstrap failed; see: scripts/remote-ide.sh logs" 1
    fi
  else
    if [ "$changed" -eq 1 ]; then
      write_file "$SERVICE_FILE" 644 "$content" || die "could not write $SERVICE_FILE" 1
      run systemctl --user daemon-reload
      if svc_loaded; then run systemctl --user restart "$UNIT_NAME"; else run systemctl --user enable --now "$UNIT_NAME"; fi
    elif ! svc_loaded; then run systemctl --user enable --now "$UNIT_NAME"
    fi
  fi
}
svc_start() {
  if [ "$HOST_OS" = Darwin ]; then
    if svc_loaded; then launchctl kickstart "$GUI/$LABEL"; else launchctl bootstrap "$GUI" "$SERVICE_FILE"; fi
  else systemctl --user start "$UNIT_NAME"; fi
}
svc_restart() {
  if [ "$HOST_OS" = Darwin ]; then launchctl kickstart -k "$GUI/$LABEL"; else systemctl --user restart "$UNIT_NAME"; fi
}
svc_remove() {
  if [ "$HOST_OS" = Darwin ]; then
    svc_loaded && run launchctl bootout "$GUI/$LABEL"
  else
    [ -f "$SERVICE_FILE" ] && run systemctl --user disable --now "$UNIT_NAME"
  fi
  if [ -f "$SERVICE_FILE" ]; then run rm -f "$SERVICE_FILE"; fi
  if [ "$HOST_OS" = Linux ]; then run systemctl --user daemon-reload; fi
  return 0
}

new_token() { od -An -tx1 -N32 /dev/urandom | tr -d ' \n'; }
write_token() {
  local t; t="$(new_token)"
  [ "${#t}" -eq 64 ] || die "could not read 32 random bytes from /dev/urandom" 1
  (umask 077; mkdir -p "$CONF") && chmod 700 "$CONF" \
    && (umask 077; printf '%s\n' "$t" > "$TOKEN_FILE.tmp.$$") && chmod 600 "$TOKEN_FILE.tmp.$$" \
    && mv "$TOKEN_FILE.tmp.$$" "$TOKEN_FILE" || die "could not write $TOKEN_FILE" 1
}
read_token() { tr -d ' \n' < "$TOKEN_FILE"; }

# ---- commands --------------------------------------------------------------
cmd_up() {
  local accept=0 a
  for a in "$@"; do case "$a" in --accept-license) accept=1 ;; --dry-run) DRY=1 ;; *) die "up: unknown option $a" 2 ;; esac; done
  detect_os; need jq; need tailscale; server_bin >/dev/null || exit $?
  if [ ! -f "$LICENSE_FILE" ] && [ "$accept" -eq 0 ]; then
    die "the VS Code Server licence must be accepted once: read $LICENSE_URL, then run: scripts/remote-ide.sh up --accept-license" 1
  fi
  ts_load
  certs_on || die "HTTPS certificates are not enabled for this tailnet. Enable them in the admin console ($CERT_URL, \"HTTPS Certificates\"), then re-run. Note: the host name is then published in the public certificate log." 1
  serve_rule
  [ "$RULE" = other ] && die "port $HTTPS_PORT already has a serve rule that is not ours: $RULE_PROXY. Remove it yourself, or set REMOTE_IDE_HTTPS_PORT in $CONFIG_FILE" 1
  listener
  if [ -n "$LISTEN_ADDR" ] && ! listener_is_ours; then
    die "port $PORT is held by another process (pid ${LISTEN_PID:-?}: $(ps -p "${LISTEN_PID:-0}" -o args= 2>/dev/null | cut -c1-120)). Stop it, or set REMOTE_IDE_PORT; nothing was changed" 1
  fi
  # writes start here
  if [ ! -f "$LICENSE_FILE" ]; then
    if [ "$DRY" -eq 1 ]; then echo "would record licence acceptance in $LICENSE_FILE"
    else (umask 077; mkdir -p "$CONF" && echo "accepted $LICENSE_URL on $(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$LICENSE_FILE") && chmod 700 "$CONF"; fi
  fi
  if [ ! -f "$TOKEN_FILE" ]; then
    if [ "$DRY" -eq 1 ]; then echo "would create the token file $TOKEN_FILE (mode 600)"; else write_token; fi
  fi
  [ -f "$CONFIG_FILE" ] || write_file "$CONFIG_FILE" 600 "# remote-ide settings (scripts/remote-ide.sh). The environment overrides these.
REMOTE_IDE_PORT=$PORT
REMOTE_IDE_HTTPS_PORT=$HTTPS_PORT
REMOTE_IDE_DELIVER=$DELIVER
REMOTE_IDE_KEEP_AWAKE=$KEEP_AWAKE
REMOTE_IDE_DEFAULT_FOLDER=
REMOTE_IDE_TELEMETRY=$TELEMETRY"
  svc_install
  if [ "$DRY" -eq 0 ]; then
    wait_for_server || die "the server did not answer on 127.0.0.1:$PORT within ${START_WAIT}s; see: scripts/remote-ide.sh logs" 1
  fi
  if [ "$RULE" = none ]; then
    local out
    if [ "$DRY" -eq 1 ]; then echo "would run: tailscale serve --bg --https=$HTTPS_PORT $PORT"
    elif ! out="$(tailscale serve --bg --https="$HTTPS_PORT" "$PORT" 2>&1)"; then
      case "$out" in *[Aa]ccess\ denied*) die "tailscale refused (access denied). Run once: sudo tailscale set --operator=\$USER, then re-run up" 1 ;; esac
      die "tailscale serve failed: $out" 1
    fi
  fi
  [ "$DRY" -eq 1 ] && { echo "dry run: nothing was changed"; return 0; }
  cmd_status
  echo
  echo "Pair a device once: scripts/remote-ide.sh url --with-token  (open it in Safari on that device)"
}

cmd_down() {
  local purge=0 a
  for a in "$@"; do case "$a" in --purge) purge=1 ;; *) die "down: unknown option $a" 2 ;; esac; done
  detect_os
  if command -v tailscale >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 && TS_JSON="$(tailscale status --json 2>/dev/null)"; then
    HOST="$(printf '%s' "$TS_JSON" | jq -r '.Self.DNSName // ""' | sed 's/\.$//')"
    serve_rule
    case "$RULE" in
      ours) tailscale serve --https="$HTTPS_PORT" off >/dev/null || note "could not remove the serve rule; run: tailscale serve --https=$HTTPS_PORT off" ;;
      other) note "left the serve rule on port $HTTPS_PORT alone: it is not ours ($RULE_PROXY)" ;;
    esac
  else
    note "tailscale not reachable; if a serve rule of ours remains, run: tailscale serve --https=$HTTPS_PORT off"
  fi
  svc_remove
  if [ "$purge" -eq 1 ]; then
    rm -rf "$CONF"
    [ -n "$LOG_DIR" ] && rm -rf "$LOG_DIR"
    echo "removed the service, the serve rule, and $CONF${LOG_DIR:+ and $LOG_DIR}"
    echo "VS Code's own data stays: ~/.vscode/cli/serve-web/ and ~/.vscode-server/ (remove by hand if wanted)"
  else
    echo "removed the service and the serve rule; token and settings kept in $CONF (down --purge removes them)"
  fi
}

cmd_status() {
  local json=0 a state rule="unknown" url="" addr
  for a in "$@"; do case "$a" in --json) json=1 ;; *) die "status: unknown option $a" 2 ;; esac; done
  detect_os
  need jq
  state="$(svc_state)"
  listener; addr="$LISTEN_ADDR"
  if command -v tailscale >/dev/null 2>&1 && TS_JSON="$(tailscale status --json 2>/dev/null)"; then
    HOST="$(printf '%s' "$TS_JSON" | jq -r '.Self.DNSName // ""' | sed 's/\.$//')"
    if [ -n "$HOST" ]; then url="$(base_url)"; serve_rule; rule="$RULE"; fi
  fi
  if [ "$json" -eq 1 ]; then
    jq -n --arg s "$state" --arg l "$addr" --arg r "$rule" --arg u "$url" --argjson p "$PORT" \
      '{service: $s, port: $p, listen: (if $l == "" then null else $l end), serve_rule: $r, url: (if $u == "" then null else $u end)}'
  else
    echo "service:    $state ($([ "$HOST_OS" = Darwin ] && echo "launchd $LABEL" || echo "systemd --user $UNIT_NAME"))"
    echo "listening:  ${addr:-nothing on port $PORT}"
    echo "serve rule: $rule"
    echo "address:    ${url:-unknown (tailscale not reachable)}"
  fi
}

cmd_url() {
  local with=0 folder="" a q=""
  for a in "$@"; do case "$a" in --with-token) with=1 ;; -*) die "url: unknown option $a" 2 ;; *) [ -z "$folder" ] || die "url: one folder at most" 2; folder="$a" ;; esac; done
  detect_os
  [ -n "$folder" ] && { folder="$(abs_dir "$folder")" || exit 2; }
  ts_load
  if [ "$with" -eq 1 ]; then
    [ -f "$TOKEN_FILE" ] || die "no token yet; run: scripts/remote-ide.sh up --accept-license" 1
    q="tkn=$(read_token)"
  fi
  [ -n "$folder" ] && q="${q:+$q&}folder=$(urlenc "$folder")"
  printf '%s%s\n' "$(base_url)" "${q:+?$q}"
}

copy_url() {  # host clipboard (quietly skipped when absent) + OSC 52 to the terminal
  if command -v pbcopy >/dev/null 2>&1; then printf '%s' "$1" | pbcopy
  elif command -v wl-copy >/dev/null 2>&1; then printf '%s' "$1" | wl-copy 2>/dev/null
  elif command -v xclip >/dev/null 2>&1; then printf '%s' "$1" | xclip -selection clipboard 2>/dev/null
  fi
  local tty="${REMOTE_IDE_TTY:-/dev/tty}" b64
  b64="$(printf '%s' "$1" | base64 | tr -d '\n')"
  { printf '\033]52;c;%s\a' "$b64" > "$tty"; } 2>/dev/null || true
  echo "(copied)" >&2
}

cmd_open() {
  local mode="" qr=0 folder="" a url
  for a in "$@"; do
    case "$a" in --rex) mode=rex ;; --print) mode=print ;; --qr) qr=1 ;; -*) die "open: unknown option $a" 2 ;;
      *) [ -z "$folder" ] || die "open: one folder at most" 2; folder="$a" ;; esac
  done
  detect_os
  folder="$(abs_dir "${folder:-.}")" || exit 2
  { [ -f "$TOKEN_FILE" ] && [ -f "$SERVICE_FILE" ]; } || die "not set up on this host; run: scripts/remote-ide.sh up --accept-license" 1
  ts_load
  if ! server_answers; then
    note "server not answering on 127.0.0.1:$PORT; starting it"
    svc_start >/dev/null 2>&1
    wait_for_server || die "the server did not start; see: scripts/remote-ide.sh logs" 1
  fi
  url="$(base_url)?folder=$(urlenc "$folder")"
  echo "$url"
  if [ -z "$mode" ]; then
    case "$DELIVER" in
      rex) mode=rex ;; copy) mode=copy ;; print) mode=print ;;
      *) if [ -n "${REX_BLOCK:-}${REX_SERVER:-}" ] && command -v rex >/dev/null 2>&1; then mode=rex; else mode=copy; fi ;;
    esac
  fi
  case "$mode" in
    rex)
      if command -v rex >/dev/null 2>&1 && rex open "$url"; then
        echo "(opened in Rex: tap \"Open in Safari\")" >&2
      else
        note "rex open failed; copying the address instead"; copy_url "$url"
      fi ;;
    copy) copy_url "$url" ;;
  esac
  if [ "$qr" -eq 1 ]; then
    if command -v qrencode >/dev/null 2>&1; then qrencode -t ANSIUTF8 "$url"; else note "--qr needs qrencode (brew install qrencode / apt install qrencode)"; fi
  fi
}

DOC_FAIL=0
pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; echo "      fix: $2"; DOC_FAIL=1; }
cmd_doctor() {
  [ $# -eq 0 ] || die "doctor takes no options" 2
  detect_os; need jq; need tailscale
  local c t exp
  if [ -f "$TOKEN_FILE" ]; then
    [ "$(mode_of "$TOKEN_FILE")" = "-rw-------" ] && pass "token file is mode 600" || fail "token file is not mode 600 ($(mode_of "$TOKEN_FILE"))" "chmod 600 $TOKEN_FILE"
    [ "$(mode_of "$CONF")" = "drwx------" ] && pass "config folder is mode 700" || fail "config folder is not mode 700" "chmod 700 $CONF"
  else fail "no token file" "scripts/remote-ide.sh up --accept-license"; fi
  [ "$(svc_state)" = running ] && pass "service is running" || fail "service is $(svc_state)" "scripts/remote-ide.sh up (then: scripts/remote-ide.sh logs)"
  c="$(http_code "http://127.0.0.1:$PORT/")"
  [ "$c" = 403 ] && pass "loopback refuses a request without the token (403)" || fail "loopback without token answered $c, want 403" "check that the server runs with --connection-token-file (scripts/remote-ide.sh up)"
  if [ -f "$TOKEN_FILE" ]; then
    t="$(read_token)"; c="$(http_code "http://127.0.0.1:$PORT/?tkn=$t")"; t=""
    case "$c" in 200|302) pass "loopback accepts the token ($c)" ;; *) fail "loopback with token answered $c, want 200 or 302" "scripts/remote-ide.sh rotate-token, or see logs" ;; esac
  fi
  listener
  case "$LISTEN_ADDR" in
    "127.0.0.1:$PORT") pass "listening on 127.0.0.1:$PORT only" ;;
    "") fail "nothing listens on port $PORT" "scripts/remote-ide.sh up" ;;
    *) fail "listening on $LISTEN_ADDR, not 127.0.0.1:$PORT" "stop that process; the service must bind 127.0.0.1 (scripts/remote-ide.sh down && up)" ;;
  esac
  ts_load
  certs_on && pass "HTTPS certificates enabled ($HOST)" || fail "HTTPS certificates are not enabled (CertDomains is empty)" "$CERT_URL → HTTPS Certificates → Enable"
  serve_rule
  case "$RULE" in
    ours) pass "serve rule: $(base_url) -> $RULE_PROXY (tailnet only)" ;;
    none) fail "no serve rule on port $HTTPS_PORT" "scripts/remote-ide.sh up" ;;
    other) fail "serve rule on port $HTTPS_PORT is not ours: $RULE_PROXY" "remove it or set REMOTE_IDE_HTTPS_PORT" ;;
  esac
  funnel_on && fail "Funnel is ON for $HOST:$HTTPS_PORT (public internet)" "tailscale funnel --https=$HTTPS_PORT off" || pass "Funnel is off for this port"
  c="$(http_code "$(base_url)")"
  [ "$c" = 403 ] && pass "HTTPS from this host reaches the server and wants the token (403)" || fail "HTTPS $(base_url) answered $c, want 403" "check tailscale serve status and the server log"
  exp="$(printf '%s' "$TS_JSON" | jq -r '.Self.KeyExpiry // "none"')"
  echo "info  tailscale key expiry: $exp (turn on \"Disable key expiry\" for a host you rely on)"
  [ "$DOC_FAIL" -eq 0 ] && echo "all checks passed" || { echo "some checks failed"; return 1; }
}

cmd_logs() {
  local follow=0 a
  for a in "$@"; do case "$a" in -f) follow=1 ;; *) die "logs: unknown option $a" 2 ;; esac; done
  detect_os
  local t=""; [ -f "$TOKEN_FILE" ] && t="$(read_token)"
  # The token goes to awk through the environment, not argv (visible in ps).
  hide() { RIDE_T="$t" awk '{ if (ENVIRON["RIDE_T"] != "") gsub(ENVIRON["RIDE_T"], "<token>"); gsub(/tkn=[A-Za-z0-9_-]+/, "tkn=<hidden>"); print; fflush() }'; }
  if [ "$HOST_OS" = Darwin ]; then
    local f="$LOG_DIR/serve-web.log"
    [ -f "$f" ] || die "no log yet at $f" 1
    if [ "$follow" -eq 1 ]; then tail -n 50 -f "$f" | hide; else tail -n 200 "$f" | hide; fi
  else
    if [ "$follow" -eq 1 ]; then journalctl --user -u "$UNIT_NAME" -n 50 -f | hide; else journalctl --user -u "$UNIT_NAME" -n 200 --no-pager | hide; fi
  fi
}

cmd_rotate() {
  [ $# -eq 0 ] || die "rotate-token takes no options" 2
  detect_os
  [ -f "$SERVICE_FILE" ] || die "not set up on this host; run: scripts/remote-ide.sh up --accept-license" 1
  write_token
  svc_restart >/dev/null || die "the restart failed; see: scripts/remote-ide.sh logs" 1
  wait_for_server || die "the server did not come back; see: scripts/remote-ide.sh logs" 1
  echo "new token written and the server restarted; every client must pair again: scripts/remote-ide.sh url --with-token"
}

[ $# -ge 1 ] || { usage; exit 2; }
sub="$1"; shift
load_config
case "$sub" in
  up) cmd_up "$@" ;;
  down) cmd_down "$@" ;;
  status) cmd_status "$@" ;;
  url) cmd_url "$@" ;;
  open) cmd_open "$@" ;;
  doctor) cmd_doctor "$@" ;;
  logs) cmd_logs "$@" ;;
  rotate-token) cmd_rotate "$@" ;;
  -h|--help|help) usage ;;
  *) usage >&2; exit 2 ;;
esac
