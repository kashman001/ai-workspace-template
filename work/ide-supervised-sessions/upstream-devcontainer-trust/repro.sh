#!/usr/bin/env bash
# File: work/ide-supervised-sessions/upstream-devcontainer-trust/repro.sh
# Purpose: Reproduce, for an upstream VS Code report, that repository hooks
#          (.github/hooks/*.json) never run in Copilot (Agent Host) chats in a
#          Dev Container window, although the window is trusted. A local window
#          on the same folder is the control. Also verifies a fix.
# Usage:   repro.sh setup | open-local | open-container | check | clean
#          Steps in between (sign in, trust, send a chat) are in issue.md.
# Notes:   - Runs VS Code in an isolated instance (its own --user-data-dir and
#            --extensions-dir under $REPRO_HOME): default settings, so
#            security.workspace.trust.enabled is true, and your own VS Code
#            settings, extensions and trust list are not touched.
#          - Needs: VS Code's `code` CLI, Docker running, network for the
#            image and the Dev Containers extension.
#          - Keep REPRO_HOME off a symlinked path (macOS /tmp -> /private/tmp):
#            that is a different, already fixed bug (microsoft/vscode#347733).
set -euo pipefail

REPRO_HOME="${REPRO_HOME:-$HOME/vscode-hooks-devcontainer-repro}"
REPO="$REPRO_HOME/repo"
LOG="$REPO/.hook-canary.log"
MARKER=".hooks-devcontainer-repro"
CODE=(code --user-data-dir "$REPRO_HOME/user-data" --extensions-dir "$REPRO_HOME/extensions")

die() { echo "repro: $*" >&2; exit 1; }

container_id() {
  docker ps -q --filter "label=devcontainer.local_folder=$REPO" | head -1
}

cmd_setup() {
  command -v code >/dev/null || die "the code CLI is not on PATH"
  docker info >/dev/null 2>&1 || die "Docker is not running"
  [ -e "$REPRO_HOME" ] && die "$REPRO_HOME exists; run 'repro.sh clean' first, or set REPRO_HOME to a new path"
  mkdir -p "$REPO/.devcontainer" "$REPO/.github/hooks"
  : > "$REPRO_HOME/$MARKER"   # clean deletes REPRO_HOME only when this marker is there
  cat > "$REPO/.devcontainer/devcontainer.json" <<'EOF'
{ "name": "hooks-trust-repro", "image": "mcr.microsoft.com/devcontainers/base:ubuntu" }
EOF
  # Every hook appends one line: event, OS, working folder. The repo is
  # bind-mounted, so container lines land in the same file on the host.
  cat > "$REPO/.github/hooks/canary.json" <<'EOF'
{
  "version": 1,
  "hooks": {
    "sessionStart":        [{ "type": "command", "bash": "echo \"sessionStart $(uname -s) $PWD\" >> .hook-canary.log", "timeoutSec": 10 }],
    "userPromptSubmitted": [{ "type": "command", "bash": "echo \"userPromptSubmitted $(uname -s) $PWD\" >> .hook-canary.log", "timeoutSec": 10 }],
    "agentStop":           [{ "type": "command", "bash": "echo \"agentStop $(uname -s) $PWD\" >> .hook-canary.log", "timeoutSec": 10 }]
  }
}
EOF
  printf '.hook-canary.log\n' > "$REPO/.gitignore"
  git -C "$REPO" init -q
  git -C "$REPO" add -A
  git -C "$REPO" -c user.name=repro -c user.email=repro@example.invalid commit -qm "hooks repro"
  "${CODE[@]}" --install-extension ms-vscode-remote.remote-containers >/dev/null
  echo "setup: repo at $REPO; isolated VS Code at $REPRO_HOME"
  "${CODE[@]}" --version | head -1 | sed 's/^/setup: VS Code /'
}

cmd_open_local() {
  [ -d "$REPO" ] || die "run 'repro.sh setup' first"
  "${CODE[@]}" -n "$REPO"
}

cmd_open_container() {
  [ -d "$REPO" ] || die "run 'repro.sh setup' first"
  local hex
  hex="$(printf '%s' "$REPO" | od -An -tx1 | tr -d ' \n')"
  "${CODE[@]}" -n --folder-uri "vscode-remote://dev-container+$hex/workspaces/$(basename "$REPO")"
}

cmd_check() {
  [ -d "$REPO" ] || die "run 'repro.sh setup' first"
  local mac=0 linux=0
  if [ -f "$LOG" ]; then
    echo "--- $LOG"; cat "$LOG"
    mac=$(grep -c ' Darwin ' "$LOG" || true)
    linux=$(grep -c ' Linux ' "$LOG" || true)
  else
    echo "--- $LOG: absent (no hook has run)"
  fi
  local cid; cid="$(container_id)"
  if [ -n "$cid" ]; then
    echo "--- agent host log in container ${cid}: trust grants"
    # The server runs as the image's remote user (vscode), not as root.
    docker exec "$cid" sh -c 'd=$(ls -td /home/*/.vscode-server/data/logs/*/ /root/.vscode-server/data/logs/*/ 2>/dev/null | head -1)
      grep -h "Granting the runtime" "${d}agenthost.log" 2>/dev/null' \
      || echo "(none)"
  else
    echo "--- no running container for $REPO"
  fi
  echo "--- hook lines: local window (Darwin)=$mac  Dev Container (Linux)=$linux"
  if [ -n "$cid" ]; then
    if grep -q '"security.workspace.trust.enabled": *false' "$REPRO_HOME/user-data/User/settings.json" 2>/dev/null; then
      echo "RESULT: workspace trust is OFF in the isolated instance — this is the control, not a test of a fix"
    elif [ "$(grep ' Linux ' "$LOG" 2>/dev/null | awk '{print $1}' | sort -u | tr '\n' ' ')" = "agentStop sessionStart userPromptSubmitted " ]; then
      echo "RESULT: all three hooks ran in the Dev Container — not reproduced (fixed?)"
    elif [ "$linux" -gt 0 ]; then
      echo "RESULT: only some hooks ran in the Dev Container — inconclusive; clean, set up again, and send one chat"
    else
      echo "RESULT: no hook ran in the Dev Container — bug reproduced (if a chat was sent there)"
    fi
  fi
}

cmd_clean() {
  if [ -e "$REPRO_HOME" ] && [ ! -f "$REPRO_HOME/$MARKER" ]; then
    die "$REPRO_HOME was not made by 'repro.sh setup' (no $MARKER); not deleting it"
  fi
  local running ids cid
  running="$(docker ps -q --filter "label=devcontainer.local_folder=$REPO")" || die "cannot list containers (is Docker running?)"
  [ -z "$running" ] || die "the repro container is still running; close its VS Code window first"
  # -a: closing the VS Code window stops the container but does not remove it.
  ids="$(docker ps -aq --filter "label=devcontainer.local_folder=$REPO")" || die "cannot list containers (is Docker running?)"
  for cid in $ids; do
    docker rm "$cid" >/dev/null && echo "clean: removed container $cid"
  done
  rm -rf "$REPRO_HOME" && echo "clean: removed $REPRO_HOME"
}

case "${1:-}" in
  setup) cmd_setup ;;
  open-local) cmd_open_local ;;
  open-container) cmd_open_container ;;
  check) cmd_check ;;
  clean) cmd_clean ;;
  *) echo "usage: repro.sh setup | open-local | open-container | check | clean" >&2; exit 2 ;;
esac
