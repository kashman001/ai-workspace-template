# Upstream report draft — microsoft/vscode

Status: FILED 2026-12-08 (s5, with the user's go-ahead) as
https://github.com/microsoft/vscode/issues/352656. Results are from a run on 1.149.1.
Everything below the line is the issue body as filed. Its inline script is the filed copy;
the current one is `repro.sh` next to this file (later fixes: `clean` removes stopped
containers and refuses foreign folders; `check` wants all three hooks).

Title: **Agent host: repository hooks never run in a trusted Dev Container window (trust from the remote resolver is not forwarded)**

---

**Does this issue occur when all extensions are disabled?:** No: it needs the Dev Containers extension to open the window. It reproduces in an isolated instance (fresh `--user-data-dir` and `--extensions-dir`) with only Dev Containers installed.

- VS Code version: 1.149.1 (commit b26542a094470aaf60ce086474e7ff20588b3d0f)
- OS: macOS 27.2.1 arm64, Docker Desktop (engine 29.9.3)
- Dev Containers extension: 0.486.0
- Container image: `mcr.microsoft.com/devcontainers/base:ubuntu`
- Harness: Copilot (Agent Host)

### Summary

In a Dev Container window, repository hooks (`.github/hooks/*.json`) never run in Copilot chats, although the window is trusted. The Copilot runtime runs inside the container, and the hook events fire, but none of the hook commands execute, and no warning is shown. The same folder in a local window runs the hooks. Turning off `security.workspace.trust.enabled` makes them run in the container too, so the container folder is being treated as untrusted.

Same symptom as #347733 / #349808 (symlinked folders, fixed by #349333), with a different cause: here the trust check has no trusted folder to match at all.

### Steps to reproduce

1. Create a folder with two files and open it in a local window. Trust it when asked, and sign in to GitHub for Copilot.

   `.devcontainer/devcontainer.json`
   ```json
   { "name": "hooks-trust-repro", "image": "mcr.microsoft.com/devcontainers/base:ubuntu" }
   ```
   `.github/hooks/canary.json`
   ```json
   {
     "version": 1,
     "hooks": {
       "sessionStart":        [{ "type": "command", "bash": "echo \"sessionStart $(uname -s) $PWD\" >> .hook-canary.log", "timeoutSec": 10 }],
       "userPromptSubmitted": [{ "type": "command", "bash": "echo \"userPromptSubmitted $(uname -s) $PWD\" >> .hook-canary.log", "timeoutSec": 10 }],
       "agentStop":           [{ "type": "command", "bash": "echo \"agentStop $(uname -s) $PWD\" >> .hook-canary.log", "timeoutSec": 10 }]
     }
   }
   ```
2. **Control (local window):** open a new Copilot chat and send `Reply with the single word hi. Use no tools.` → `.hook-canary.log` gets three `… Darwin /…/repo` lines.
3. Run **Dev Containers: Reopen in Container**. Open a new Copilot chat and send the same message.
4. **Expected:** three more lines, `… Linux /workspaces/repo`. The folder is bind-mounted, so they show up in the same file.
   **Actual:** no new line. The session's `events.jsonl` in the container has `hook.start`/`hook.end` for sessionStart, userPromptSubmitted and agentStop, with cwd `/workspaces/repo`, but no hook command ran:
   ```
   sessionStart Darwin /Users/me/vscode-hooks-devcontainer-repro/repo
   userPromptSubmitted Darwin /Users/me/vscode-hooks-devcontainer-repro/repo
   agentStop Darwin /Users/me/vscode-hooks-devcontainer-repro/repo
   ```
5. Inside the container, `~/.vscode-server/data/logs/<latest>/agenthost.log` has no `Granting the runtime 'session' trust for trusted working directory /workspaces/repo` line. Every local session logs that line.
   The local window's agenthost.log has `Granting the runtime 'session' trust for trusted working directory /Users/me/vscode-hooks-devcontainer-repro/repo`.
6. **Proof that trust is the gate:** set `"security.workspace.trust.enabled": false`, reload, and send another chat in the container. The hooks run:
   ```
   sessionStart Linux /workspaces/repo
   userPromptSubmitted Linux /workspaces/repo
   agentStop Linux /workspaces/repo
   ```
   and the container's agenthost.log now has `Granting the runtime 'session' trust for trusted working directory /workspaces/repo`.

A script that does steps 1–5 in an isolated VS Code instance (`setup`, `open-local`, `open-container`, `check`, `clean`) is attached below.

### Likely cause (from reading 1.149.1)

- `AgentHostProtocolClient._updateWorkspaceTrust` (`src/vs/platform/agentHost/browser/agentHostProtocolClient.ts`) sends the agent host `{ enabled, trustedUris }`, where `trustedUris` comes from `IWorkspaceTrustManagementService.getTrustedUris()`. That method returns only the stored trust entries (`_trustStateInfo.uriTrustInfo`).
- A Dev Container window is trusted another way: the remote authority resolver sets `options.isTrusted` (`calculateWorkspaceTrust`, `src/vs/workbench/services/workspaces/common/workspaceTrust.ts`). That trust never becomes a stored `vscode-remote://dev-container+…/workspaces/…` entry.
- So the snapshot has `enabled: true` and no URI that covers `/workspaces/repo`. `isAgentHostWorkspaceTrusted` (`src/vs/platform/agentHost/common/agentHostWorkspaceTrust.ts`) returns false, the session is not given `trustWorkingDirectory: 'session'`, and since #349330 the runtime skips repository hooks.

A possible fix: when the window's trust comes from the resolver (`options.isTrusted`), forward the workspace folders, or that remote authority, as trusted.

### Verifying a fix

On a fixed build, `repro.sh setup && repro.sh open-container`, send one chat, then `repro.sh check` prints `Dev Container (Linux)=3` and a `Granting the runtime 'session' trust … /workspaces/repo` line. Workspace trust stays enabled (default settings).

<details><summary>repro.sh</summary>

```bash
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
CODE=(code --user-data-dir "$REPRO_HOME/user-data" --extensions-dir "$REPRO_HOME/extensions")

die() { echo "repro: $*" >&2; exit 1; }

container_id() {
  docker ps -q --filter "label=devcontainer.local_folder=$REPO" | head -1
}

cmd_setup() {
  command -v code >/dev/null || die "the code CLI is not on PATH"
  docker info >/dev/null 2>&1 || die "Docker is not running"
  [ -e "$REPO" ] && die "$REPO exists; run 'repro.sh clean' first"
  mkdir -p "$REPO/.devcontainer" "$REPO/.github/hooks"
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
    elif [ "$linux" -gt 0 ]; then
      echo "RESULT: hooks ran in the Dev Container — not reproduced (fixed?)"
    else
      echo "RESULT: no hook ran in the Dev Container — bug reproduced (if a chat was sent there)"
    fi
  fi
}

cmd_clean() {
  local cid; cid="$(container_id)"
  [ -n "$cid" ] && docker rm -f "$cid" >/dev/null && echo "clean: removed container $cid"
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
```
</details>
