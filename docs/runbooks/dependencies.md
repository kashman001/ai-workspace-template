<!--
File: docs/runbooks/dependencies.md
Purpose: Agent-followable runbook to install the tools this workspace expects, per OS.
Paired check: scripts/check-dependencies.sh
-->

# Runbook — Install Dependencies

**Goal:** every tool the workspace's workflow uses is on `PATH`. Required tools
block setup; recommended tools are per-feature.

## 0. Assess

```bash
./scripts/check-dependencies.sh
```

Act only on items the check reports as missing. Re-run after each install.

## 1. Tools and what needs them

| Tool | Required? | Needed for |
|---|---|---|
| `git` | **required** | clone, symlinks, registry |
| `gh` | **required** | GitHub CLI — the workspace's GitHub path (auth, PRs, API) |
| `jq` | **required** | context-budget accounting (`scripts/context-budget.sh`) |
| `ps` with `-o lstart= -p` | **required** | session-record lock and session ownership (`scripts/lib/session-lib.sh`); preinstalled on macOS and desktop Linux, `procps` on slim Linux images |
| context-budget hooks | **required** | wiring, not a binary — all six runtimes' wiring ships committed (Claude Code's in `.claude/settings.json`); `scripts/setup.sh` seeds only the personal `.claude/settings.local.json` from the example |
| `gitleaks` | **required** | secret scan of staged changes — `scripts/git-hooks/pre-commit`; enable per clone: `git config core.hooksPath scripts/git-hooks` (`scripts/setup.sh` does it) |
| `node` / `npm` | recommended | Claude Code status line (`npm install -g ccstatusline`) |
| `uv` | recommended | graphify install (`uv tool install "graphifyy[mcp]"`) |
| `python3` | recommended | graphify runtime / general tooling |
| `yt-dlp` | recommended | workspace-local YouTube transcript MCP server |
| `rsync` | recommended | vendored-skill refresh (`scripts/sync-vendored-skills.sh`); preinstalled on macOS, missing on slim Linux images |
| `graphify` | optional | per-repo knowledge graph |

## 2. Install commands per OS

Detect OS via `uname -s` (`Darwin`=macOS, `Linux`=Linux, including WSL). `MINGW*/MSYS*` is
Windows Git Bash, which is **not supported**: stop and point the user at WSL.

### macOS (Homebrew)
```bash
brew install git gh jq gitleaks node uv yt-dlp
# graphify: uv tool install "graphifyy[mcp]"
```

### Linux (Debian/Ubuntu — adapt for dnf/pacman)
```bash
sudo apt-get update && sudo apt-get install -y git jq procps
# gitleaks: https://github.com/gitleaks/gitleaks#installing
# gh:    https://github.com/cli/cli#installation
# node:  https://nodejs.org  (or nvm)
# uv:    curl -LsSf https://astral.sh/uv/install.sh | sh
# yt-dlp: sudo apt-get install -y yt-dlp  (or: python3 -m pip install --user yt-dlp)
# rsync: sudo apt-get install -y rsync
# graphify: uv tool install "graphifyy[mcp]"
```

### Windows (use WSL)
On Windows, install WSL (`wsl --install` in PowerShell, which gives Ubuntu), then
follow the **Linux** steps above inside the WSL shell and keep the workspace in
the WSL filesystem. Git Bash is not supported: the session scripts need a `ps`
that supports `-o lstart= -p`, which Git Bash's `ps` lacks, and nothing tests
Windows outside WSL.

## 3. Wiring checks (fixes are not installs)

Three check results have no install command:

- **`hooks` MISSING with claude installed** — the Claude Code context-budget
  wiring is *committed* in `.claude/settings.json`; a missing wiring means the
  checkout predates it or the file was deleted. Fix: `git pull`, or restore the
  file (`git checkout -- .claude/settings.json`). Details:
  `../context-budget.md` → "Vendor hook deployments".
- **`copilot` does NOT trust this workspace (advisory)** — the committed
  Copilot hooks silently no-op unless this workspace's path is in
  `~/.copilot/config.json` `trustedFolders`. Fix: run `./scripts/setup.sh`
  (it seeds the entry), or add the path there by hand.

- **`hooksPath` MISSING** — the secret-scan hook is committed in `scripts/git-hooks/`,
  but git runs it only after `git config core.hooksPath scripts/git-hooks` in this
  clone (and in each new clone). Fix: run `./scripts/setup.sh`.

## 4. Verify

```bash
./scripts/check-dependencies.sh   # expect: "Required dependencies present."
```

Install graphify's agent skill if you use it (see `../recommended-tooling.md`):
```bash
graphify install --platform claude
```
