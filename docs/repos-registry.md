<!--
File: docs/repos-registry.md
Purpose: Canonical registry of product repositories for this workspace.
Fill in: add a section per repo using the fields below; delete the example.
See: docs/workspace-structure.md → "repos/ — Product Repositories"
-->

# Repos Registry

Canonical list of product repos this workspace coordinates. For a
**single-repo workspace**, the workspace root *is* the product repo and this
registry has one entry pointing at the root. For a **multi-repo workspace**,
each repo is cloned under `repos/` and listed here.

`scripts/setup.sh` symlinks `repos/README.md` → this file so the registry is
discoverable from inside `repos/`.

## <repo-name> (primary)

- **Host**: <GitHub / GitLab / Bitbucket / local>
- **Clone URL**: `<ssh-or-https-clone-url>` (n/a for local)
- **Default branch**: `main`
- **Visibility**: <public / private>
- **Purpose**: <one line>
- **Auth method**: <gh CLI / SSH key X / PAT in keychain> — see `docs/runbooks/authentication.md`
- **Language / stack**: <languages + frameworks>
- **Build / test / run**: `<build>` / `<test>` / `<run>`
- **Network**: <none special / VPN required / SSH key X>
- **Location**: `repos/<repo-name>/` (or "workspace root" for single-repo; a local path for a non-hosted repo)
- **Covered by context docs**: not yet — once onboarded, `docs/repo-context/<repo-name>/` holds `code-structure.md`, `design.md`, `api.md`
- **Read first**: <optional hint, e.g. "its AGENTS.md before changing it"; omit if none>
- **Tier**: <primary | optional>

## Working with these repos

- **Missing clone.** If a repo is not at its **Location**, clone it from its
  **Clone URL** before working; do not guess another path.
- **Parallel agents.** Keep one clone per repo and give each parallel task its
  own `git worktree` inside that clone, so agents never share a working tree.
- **Scale.** A flat registry works to roughly 20–40 repos. Past that, group
  entries into one file per area (e.g. `docs/repos/billing.md`) and have this
  file link to those, so an agent reads only the area it needs.
