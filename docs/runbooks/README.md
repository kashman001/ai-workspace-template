<!--
File: docs/runbooks/README.md
Purpose: Index of setup runbooks an AI agent (or human) follows to bring this
         workspace up on a machine. Runbooks describe WHAT to do per OS; the
         scripts/ checks tell you WHAT'S MISSING.
See: docs/workspace-structure.md → "scripts/ — Bootstrap and Utility Scripts"
-->

# Setup Runbooks

These runbooks are written for an **AI agent** to execute (and are equally
readable by a human). The pattern: a `scripts/check-*.sh` reports what's
missing, then the agent follows the matching runbook to fix it on this OS.

| Runbook | Drives | Paired check |
|---|---|---|
| [`dependencies.md`](dependencies.md) | Install required/recommended tools (git, gh, jq, hook wiring, node, uv, python3, yt-dlp, graphify) | `scripts/check-dependencies.sh` |
| [`authentication.md`](authentication.md) | Authenticate to services (GitHub via `gh`) | `scripts/check-service-access.sh` |
| [`adr-namespace-migration.md`](adr-namespace-migration.md) | Split an older instance's `docs/adr/` into the project's ADRs and the template's TADRs | — (by hand, during a template sync) |
| [`remote-ide.md`](remote-ide.md) | Reach this host's VS Code from the iPad's Safari over Tailscale HTTPS (`rcode`); set up, use, undo, hand checklist | `scripts/remote-ide.sh doctor` |
| [`glossary-migration.md`](glossary-migration.md) | Move an older project's `## Language` glossary from `CONTEXT.md` to `GLOSSARY.md` | — (runs `scripts/migrate-glossary.sh`) |
| [`copilot-cli.md`](copilot-cli.md) | Copilot CLI footer status line, assisted approvals, push-guard hook | `scripts/setup-copilot-cli.sh --check` |

## How an agent should use these

1. Run the paired check script to see current state.
2. For each ✗ / missing item, follow the runbook step for the detected OS
   (macOS / Linux; on Windows, Linux inside WSL).
3. Re-run the check script to confirm the item is now green.
4. **Idempotent:** only act on what's missing; never re-install or re-auth what
   already passes.
5. Persist nothing secret to the repo — credentials go to the OS keychain / the
   shell environment, never into tracked files (see `../service-access.md`).

> Agents: these runbooks are the sanctioned way to set up this workspace. Prefer
> them over improvising install/login commands.
