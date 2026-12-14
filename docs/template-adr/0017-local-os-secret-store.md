# TADR-0017: Keep personal secrets in the OS secret store, behind one wrapper (`scripts/secret.sh`)

- Status: accepted
- Date: 2026-12-12
- Deciders: template maintainer (human) with an agent

## Context

The workspace rule is "credentials live in the OS keychain", but the template
gave only raw per-OS commands (`docs/service-access.md`). Each consumer then
re-implements the lookup — `scripts/jev.sh` tries `security` then
`secret-tool` — and the commands differ in ways that bite: macOS `security -w`
prints hex for non-printable data, `security -i` fails on a 4096-character
line, `secret-tool` wants UTF-8, and Windows has no built-in read command at
all. Where reading is awkward, people fall back to plain files: a `.env`, a
token pasted into a script, a kubeconfig with an embedded client key. Those
files get copied, backed up, and read by every tool and agent that walks the
tree, and a secret scan catches them only once they are staged.

The workspace serves one developer per machine. Most secrets are that
person's own copies (a personal token, a cluster login); team-owned
credentials already have the team-vault interface in `docs/service-access.md`.

## Decision

We keep personal secrets in the OS secret store — macOS Keychain, Linux Secret
Service, Windows Credential Manager — and reach it through one wrapper,
`scripts/secret.sh` (`get`/`set`/`list`). It stores values as `b64:<base64>`
under `<prefix>/<area>/<name>` names, passes the value only on stdin, reads it
back after each write, and never falls back to a file. The prefix is a setting
(`SECRET_PREFIX`, else an optional `secret.env`, else `ws`) so a workspace
names its items without editing the script. `get` also reads items the wrapper
did not write, so existing keychain entries need no migration.

## Alternatives considered

- **`.env` files** (gitignored) — rejected: a plain file on disk is readable by
  every tool and agent in the tree, gets copied into backups and containers,
  and is one `git add -f` or ignore-rule slip away from a commit.
- **Plain credentials in kubeconfig and similar tool files** — rejected: same
  exposure as `.env`, outside the workspace's ignore rules entirely; tools
  that support it can call `secret.sh get` instead (an `exec` credential).
- **A hosted vault (1Password, HashiCorp Vault, a cloud secret manager) for
  personal secrets** — rejected for a single-developer workspace: an account,
  a login session and a network round-trip for secrets only one person uses,
  where the OS store is already present and unlocked with the login. Team
  secrets still go through the team-vault interface.
- **Prefix fixed in the script, or derived from the workspace folder name** —
  rejected: a fixed value forces every adopter to edit the script; a folder
  name changes on rename or re-clone and orphans every stored item.
- **Strict reads (refuse items without the `b64:` marker)** — rejected:
  existing raw items (`jev-api-key`, `github-<owner>-<repo>-token`) would need
  a migration before anything could read them through the wrapper.

## Consequences

- One code path per OS, tested with fakes in CI on every run
  (`scripts/tests/test-secret.sh`); the Windows inline C# is covered by a live
  run against the real Credential Manager on `windows-latest` in CI
  (`scripts/tests/test-secret-live.sh`, job `windows-secret-store`).
- Any process running as the user can read the store, so it holds only that
  user's own copies — not a boundary against local malware.
- A background or headless run may not reach the store (a locked keychain, no
  Secret Service), and `get` then fails rather than reading a file.
- Values stored by the wrapper read back encoded through the raw OS commands;
  consumers must use `secret.sh get`.
- Windows caps the stored form at 2560 bytes, too small for some keys.
- `secret.sh` gets no agent auto-approve rule: `get` prints the value.

## Provenance

- Refs: `scripts/secret.sh`, `scripts/tests/test-secret.sh`,
  `docs/service-access.md` → "Local secrets — `scripts/secret.sh`"
