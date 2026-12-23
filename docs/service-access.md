<!--
File: docs/service-access.md
Purpose: Vault-backed credential framework — one section per external service.
Fill in: confirm vault key names, retrieve/verify commands, and rotation policy.
See: docs/workspace-structure.md → "Service Access Pattern"
-->

# Service Access

Credentials live in the OS keychain and are retrieved on demand. Never
commit tokens. `scripts/check-service-access.sh` performs the preflight
check (required services unreachable → exit 1) and regenerates
`.service-access.local.json` (gitignored).

Every service entry carries a **Scope**:

- `personal` — each person holds their own credential in their OS keychain
  (the default; e.g. your GitHub login).
- `shared` — one team-owned credential (a service account, an API key)
  distributed through a team vault, not copied person-to-person. See
  "Shared credentials" below.

**OS keychain commands** (store/retrieve a personal secret by name):

| OS | Store | Retrieve |
|---|---|---|
| macOS | `security add-generic-password -a "$USER" -s <name> -w` | `security find-generic-password -s <name> -w` |
| Linux | `secret-tool store --label=<name> service <name>` | `secret-tool lookup service <name>` |
| Windows | `cmdkey /generic:<name> /user:$env:USERNAME /pass` | PowerShell `Get-StoredCredential -Target <name>` (third-party module: `Install-Module CredentialManager`) |

### GitHub

- **Scope**: personal
- **Primary credential**: the `gh` CLI login (`gh auth login`; token managed in the OS keychain by `gh` — nothing to store or export)
- **Username**: `<your-github-username>`
- **Verify cmd**: `gh auth status`
- **Used by**: the `gh` CLI — the workspace's GitHub path for all runtimes
- **Rotation**: managed via `gh auth`

### GitHub — repo-scoped access (one repository)

Optional. Reach for it when **one machine holds two GitHub identities** (work
and personal, say) and the generic `github.com` helper — Git Credential Manager,
`osxkeychain` — therefore prompts for *which* identity, or silently picks the
wrong one, on every push to one particular repo.

- **Scope**: personal (machine-level: set up once, every workspace on that
  machine inherits it)
- **Applies to**: `<owner>/<repo>` **only**. Nothing else on github.com is
  affected; all other repos keep the `gh` login above.
- **Auth type**: fine-grained personal access token, scoped to that one repository
- **Vault entry**: generic-password `github-<owner>-<repo>-token`, account = the
  GitHub **username** (not an email). Override with `--key-service` if the
  machine already holds the key under another name.
- **Retrieve cmd**: `security find-generic-password -s github-<owner>-<repo>-token -a <user> -w`
- **Verify cmd**: `scripts/setup-github-repo-access.sh --owner <owner> --repo <repo> --verify-only`
  (or `scripts/check-service-access.sh`, which asserts the same push right)
- **Rotation**: `scripts/setup-github-repo-access.sh --owner <owner> --repo <repo> --rotate`
  (fine-grained PATs expire — 90 days is the convention here)
- **Platform**: **macOS only.** The script stores the key in the login Keychain
  and refuses to run elsewhere. On Linux/WSL the same design works with
  `secret-tool` or `pass` in place of `security`, in both the script and the
  generated helper — that port has not been written.

**Why a dedicated key rather than the `gh` login.** When `gh` is authenticated
with more than one account, and with account-wide `repo` scope, the credential
manager has no way to know which identity a given push wants. A fine-grained
token wired path-scoped to one repo removes the prompt and caps the blast
radius: the key cannot touch any other repository even if it leaks.

**How git uses it — path-scoped, one repo.** There is exactly **one** copy of
the key (the vault entry above). Git does not get its own; it reads that same
entry through `~/.local/bin/git-credential-<owner>-<repo>`, a helper that
answers only `get` (`store`/`erase` are deliberate no-ops, so git can never
overwrite the canonical entry behind your back). The helper is registered in
`~/.gitconfig` against the repo URL, not against `github.com`:

```gitconfig
[credential "https://github.com/<owner>/<repo>.git"]
	useHttpPath = true
	helper =                     # reset the inherited list (drops the generic helper for this URL)
	helper = /Users/<you>/.local/bin/git-credential-<owner>-<repo>
```

Git matches `credential.<url>` sections by **exact path**, so the script
registers both the bare and the `.git` URL forms — a clone whose remote omits
`.git` would otherwise silently fall back to the generic helper. Confirm the
isolation still holds:

```bash
git config --get-urlmatch credential https://github.com/<owner>/<repo>.git
# → the repo-scoped helper only
git config --get-urlmatch credential https://github.com/<owner>/any-other-repo.git
# → whatever you used before (unchanged)
```

**A plain `git fetch` proves nothing here: against a public repo it succeeds
with no key at all, and it never exercises push rights.** The verify command
instead checks the vault entry exists, the token is live (HTTP 200), it carries
**push** rights (`permissions.push == true`), and git resolves the credential
under `GIT_TERMINAL_PROMPT=0` — no prompt.

**Setup / rotate (macOS):**

1. Create a fine-grained token at
   <https://github.com/settings/personal-access-tokens/new> — resource owner
   `<owner>`, **Only select repositories** → `<repo>`, permissions
   **Contents: Read and write** + **Pull requests: Read and write**
   (Metadata: Read-only is added automatically), expiration **90 days**.
   Minting the token is a human step — an agent must ask, never mint.
2. Run `scripts/setup-github-repo-access.sh --owner <owner> --repo <repo>`
   (add `--user <username>` if it differs from the owner). It prompts for the
   token silently — never as a command-line argument, which keeps it out of
   shell history and off disk — stores it, installs the helper, **proves the
   token against the API**, and only then wires git. If the wiring then fails
   its own probe, both `credential.<url>` sections are removed again: a failed
   run never leaves git pointing at a credential that does not work. The vault
   entry is kept either way, since the token may be fine and the wiring at fault.
3. Rotating later (expired, revoked, mistyped): add `--rotate`. Without it the
   script sees the entry as present and skips the prompt, so a bad key cannot be
   replaced. Nothing else needs touching — helper and git config are unchanged.
4. Optionally pin a clone (commit identity is separate from auth):
   `--repo-path <path>` normalizes that clone's `origin` URL, and `--email <addr>`
   pins its commit address. Omit `--email` to leave the clone's identity alone.

`scripts/check-service-access.sh` picks these up with no configuration: it
discovers every repo wired this way from `~/.gitconfig` and asserts each token
is live with push rights. A workspace that never ran the script reports nothing.

### GitHub — several gh logins (account routing)

Optional. Reach for it when `gh` is logged in as **more than one account** and
no single account reaches every repo you work in — a work login for an
organisation, a personal login for your own repos. `gh auth switch` then only
moves the breakage: whichever account is active, some repo returns 404.

- **Scope**: personal (machine-level; the routes file names your accounts, so it
  stays outside git)
- **Mechanism**: `scripts/gh-shim/gh`, a PATH shim ahead of the real `gh`. It
  reads the github.com `<owner>/<repo>` of the current directory's `origin`
  remote, looks it up in the routes file, and execs the real `gh` with that
  account's token in `GH_TOKEN` — stateless, no `gh auth switch`.
- **Routes file**: `${XDG_CONFIG_HOME:-~/.config}/gh-shim/routes` (override with
  `GH_SHIM_ROUTES`). One route per line; an `<owner>/<repo>` line beats an
  `<owner>` line, matching ignores case, `#` starts a comment:

  ```text
  # owner[/repo]          gh-login         [secret-name]
  <work-org>              <work-login>
  <work-org>/<repo>       <work-login>     ws/github/<repo>-pat
  <your-username>         <personal-login>
  ```

- **Token source**: with a secret name, the token is read through
  `scripts/secret.sh get <name>` — for example a fine-grained PAT stored with
  `scripts/secret.sh set`, which also avoids the Keychain prompt macOS raises
  when a newly upgraded `gh` binary reads its own item. Without one, or if that
  read fails (a warning on stderr), it uses `gh auth token --user <gh-login>`.
- **Passes through untouched**: no routes file, no matching route, a
  non-github.com remote, outside a git repo, `gh auth …`, and a caller-set
  `GH_TOKEN`. A routed account with no token warns and falls through to gh's
  active account.
- **Wiring**: put the shim's directory first on `PATH` in your shell profile,
  e.g. `export PATH="<workspace>/scripts/gh-shim:$PATH"`.
- **Verify cmd**: `gh api user --jq .login` from inside a clone of each routed
  owner prints that owner's login. To prove a PAT (not the gh login) is in use:
  `gh api -i repos/<owner>/<repo> | grep -i github-authentication-token-expiration`
  — only a fine-grained PAT returns that header.
- **Limit**: routing follows the *current directory's* origin, not `-R`/`--repo`.
  `gh -R <other-owner>/<repo> …` run from a routed clone gets this clone's
  token; run it from inside a clone of that repo, or set `GH_TOKEN` yourself.
- **Note**: this routes the **gh CLI only**. `git push`/fetch use git's
  credential helpers — for one repo, the repo-scoped access above.
- **Tests**: `scripts/tests/test-gh-shim.sh`.

### YouTube transcript MCP

- **Credentials**: none
- **Verify cmd**: `yt-dlp --version`
- **Used by**: workspace-local `youtube-transcript` MCP server (see `docs/mcp-setup.md`)
- **Notes**: retrieves only public metadata/captions that YouTube exposes; availability depends on the video and YouTube access rules.

### Jev (TypeSafe)

- **Scope**: personal
- **Credentials**: `jev-api-key` in the OS keychain; `JEV_API_KEY` environment variable for keychain-less hosts and tests only (never a `.env` file)
- **Retrieve cmd**: none to run by hand — `scripts/jev.sh` reads the item through `scripts/secret.sh get jev-api-key` (macOS, Linux, Windows; an item `secret.sh` did not store is read verbatim). Never print it at an agent's prompt ("Secrets and agents")
- **Verify cmd**: `scripts/jev.sh --check`
- **Used by**: the `rlm` skill (classification), the `jev` skill (direct request)
- **Cost and limits**: $42 per billion input tokens, output free; 250k tokens/s and 1,200 requests/min, 429 beyond; no SLA
- **Notes**: optional; absence does not degrade the status. A key grants faster, confidence-bearing classification in `rlm` runs; without one, the current sub-model path is used unchanged. Get a key from [TypeSafe.ai](https://typesafe.ai). With a key, the records an agent classifies are sent to TypeSafe's servers (compliance posture unverified) — do not route personal or confidential data. `JEV_DISABLED=1` in the environment makes `scripts/jev.sh` behave as if no key were present, keeping that run local.

<!-- Add one section per additional service (cloud CLI, database, Atlassian, …).
See docs/workspace-structure.md → "Service Access Pattern" for the entry shape. -->

## Local secrets — `scripts/secret.sh`

One wrapper over the OS keychain commands above, so scripts and people store
and read a personal secret the same way on every OS (TADR-0017). It holds
**this user's own copies** only: any process running as the user can read the
store, so shared secrets stay in the team vault (below).

- **Stores:** macOS Keychain (`security`); Linux Secret Service (`secret-tool`,
  package `libsecret-tools`, needs a running keyring such as gnome-keyring);
  Windows Credential Manager from Git Bash or WSL (through `powershell.exe`,
  nothing to install; WSL uses the Windows store, `SECRET_BACKEND=linux` forces
  the Linux one). Size caps on the stored form: Linux 8192 bytes, Windows 2560
  (about 1.9 KB raw). macOS has no cap: a long value is split across items
  `<name>`, `<name>#2`, … (`get` joins them, `list` shows only `<name>`).
- **Names:** `<prefix>/<area>/<name>`, lowercase, e.g. `ws/github/token`. The
  prefix is `SECRET_PREFIX` if set, else a `SECRET_PREFIX=<prefix>` line in an
  optional, checked-in `secret.env` at the workspace root (the template ships
  none, so a template sync never overwrites it), else `ws`. Give each workspace
  on a machine its own prefix if their items must not mix.
- **Store:** `pbpaste | scripts/secret.sh set ws/<area>/<name>` (or `< file`,
  then delete the file); typed at a terminal it is not echoed. The value never
  goes into argv or a temp file, and is read back after the write. Values are
  stored as `b64:<base64>`, so multi-line keys come back byte-exact — read
  them through the wrapper; reading the store directly returns the encoded form.
- **Use:** pipe `scripts/secret.sh get <name>` into the command that needs it
  (`{ printf 'Authorization: Bearer '; scripts/secret.sh get <name>; } | curl -H @- …`),
  at the moment of use — never printed to a terminal or an agent transcript.
  `$(...)` puts the value in the receiving command's argv, where other
  processes can see it, and drops trailing newlines. A failed read exits 3;
  nothing falls back to a file. A background run may not reach the store:
  read in the foreground.
- **Items it did not store:** `get` returns a value without the `b64:` marker
  as stored. A name outside the prefix — an existing item such as
  `jev-api-key` or `github-<owner>-<repo>-token` — is looked up verbatim
  (macOS: under any account), read-only: `set` and `list` cover only the
  prefix. macOS prints non-printable raw data as hex (`security -w`).
- **List:** `scripts/secret.sh list` (prefix names and last-change times, no values);
  `scripts/secret.sh prefix` prints the prefix in force.
- **Agents:** never run `get` at the prompt — see "Secrets and agents" below.

Record each name your workspace uses here, never who holds it:

| Name | What it is for | How to get your own value | Read by |
|---|---|---|---|
| `<prefix>/<area>/<name>` | | | |

### Cluster logins — `scripts/kube-to-secret-store.py`

Cloud CLIs and cluster tools write a kubeconfig login (client certificate and
key, or a token) into the file in plain text, where any backup, sync or stray
`cat` copies it. `python3 scripts/kube-to-secret-store.py [--kubeconfig FILE]
[--dry-run]` moves each such login into the store as a ready-made
`ExecCredential` under `<prefix>/kube/<user, lowercased>`, reads it back, and
replaces the entry with an `exec` entry that runs `secret.sh get <name>` — so
kubectl still works and the file holds no secret. It uses only kubectl's local
`config` commands (no cluster contact) and never prints a value.

- Re-run it after anything that writes a plain login back (a "get
  credentials" command, a tool regenerating its kubeconfig); users already on
  `exec` are skipped. Local cluster tools (Rancher Desktop, Docker Desktop,
  minikube, k3d, kind) write a fresh plain login each time they create or
  rebuild the cluster — first start, a Kubernetes version change, a reset — so
  expect to re-run it after each; the check below flags the file.
- Back up owner-only and outside the workspace, never under it (not even
  `.tmp/`): `(umask 077; cp ~/.kube/config ~/.kube/config.pre-keychain.bak)`.
  The backup holds the plain login: delete it once the converted file works.
- Prove the change against a running cluster: `kubectl get nodes`. The
  script's read-back proves only the store; the live call proves kubectl can
  run `secret.sh` and log in. With the cluster down, "connection refused"
  means nothing is listening — it says nothing about the login.
- The `exec` entry names the script's absolute path: if the workspace moves,
  re-point it (`kubectl config set-credentials <user> --exec-command=…`).
- `scripts/check-service-access.sh` warns about any file still holding a
  plain login (warning only; values never printed). It scans `.kube/config`
  under `$HOME`; to scan more, set `KUBECONFIG_SCAN` (space-separated paths
  under `$HOME`, globs allowed), or put a `KUBECONFIG_SCAN=` line in
  `secret.env`.
- Not on Windows: its store holds about 1.9 KB, too small for a certificate
  login; the check skips the scan there.

## Secrets and agents

An agent never reads a secret value into its own context. Once a value is in
the conversation it is in the session transcript on disk; from there it can be
copied into a handoff, a log, a commit or PR text, which secret scans only
partly cover, and a prompt injection (text in a fetched page, issue or
document) can ask for it.

- **Never at the agent's prompt:** `scripts/secret.sh get <name>`,
  `security find-generic-password … -w`, `secret-tool lookup`, or anything
  else that prints a value.
- **The safe pattern:** a task that needs a secret runs a script that reads
  it internally, uses it, and prints nothing but names, exit codes and
  lengths — as a kubeconfig `exec` credential entry or a git credential
  helper does. Auto-approve that script, never the raw read.
- **Enforced by:** `scripts/hooks/secret-read-guard.sh`, a pre-tool-use hook
  wired in every runtime's config, refuses the commands above (and
  `security dump-keychain -d`). It stops a slip, not a determined bypass: a
  script written to print a value still can. Codex and Copilot run it only
  once the hooks or the folder are trusted. Refusals were tested against each
  runtime's documented contract, not in a live session; OpenCode does not
  document its block-by-throwing. Also, `secret.sh` is in `copilot_no_rule`
  (`scripts/lib/copilot-rules.sh`), so no workspace auto-approve mechanism
  runs it unprompted. Do not add a standing allow rule for the raw OS read
  commands in any runtime's settings either.
- **A one-off human step** (storing a new token, say) is handed to the person
  as a command to run themselves, not run by the agent.

## Shared credentials — the team-vault interface

No vault product is prescribed; the template has no `shared` service yet.
When your team adds one, whatever vault you pick (1Password, HashiCorp
Vault, SOPS, a cloud secret manager) must provide three things — that
interface, not the product, is the contract:

1. **Fetch by name** — a non-interactive command that resolves a secret
   name to a value an agent can put in the OS keychain or an env var,
   recorded as the entry's **Retrieve cmd**.
2. **Bootstrap** — a step in `docs/runbooks/authentication.md` that gets a
   new team member from zero to fetch-works (vault login, team invite).
3. **Rotation** — a note per entry saying who rotates it and how consumers
   pick up the new value (re-run the retrieve command).

Worked example (1Password CLI) for a hypothetical shared entry:

```markdown
### Payments API (staging)
- **Scope**: shared
- **Retrieve cmd**: `op read "op://team-vault/payments-api-staging/credential"`
- **Verify cmd**: `curl -fsS -H "Authorization: Bearer $TOKEN" https://staging.example.com/health`
- **Bootstrap**: `op signin` after accepting the 1Password team invite
- **Rotation**: platform team rotates quarterly; re-run the retrieve cmd
```

Mark the service required in `scripts/check-service-access.sh` (its
required block) if the workflow can't run without it.
