<!--
File: docs/runbooks/remote-ide.md
Purpose: Agent-followable runbook to set up, use, troubleshoot and undo remote
         IDE access: this host's VS Code in another device's browser (iPad
         Safari) over Tailscale HTTPS. Ends with the hand checklist.
Paired check: scripts/remote-ide.sh doctor
-->

# Runbook — Remote IDE access

**Goal:** from the iPad (or any device on your tailnet) you open this host's
VS Code in Safari: files, editor, terminal, extensions. One `code serve-web`
per host listens on 127.0.0.1 only, the OS service manager owns it, and
`tailscale serve` publishes it as `https://<host>.<tailnet>.ts.net`, tailnet
only. What it is and the security model: [`../remote-ide.md`](../remote-ide.md).

> `scripts/remote-ide.sh` only acts on what is missing and is safe to re-run.
> It never runs `tailscale funnel`, `tailscale serve reset`, `code tunnel` or
> `sudo`, and never edits shell startup files. Steps that need the person
> (admin console, licence, `sudo`, typing on the iPad) are marked **(person)**.

## 0. Assess

```bash
scripts/remote-ide.sh doctor    # one PASS/FAIL line per check, with the fix; exit 0 = all pass
scripts/remote-ide.sh status
```

Exit 3 means a tool is missing (step 1). Act only on FAIL lines.

## 1. Prerequisites (once per host)

| Need | macOS | Linux |
|---|---|---|
| VS Code CLI `code` on PATH | VS Code app → Command Palette → "Shell Command: Install 'code' command in PATH" | The standalone "VS Code CLI" download, named `code`, on PATH |
| Tailscale, logged in | The Tailscale app | `tailscale` package; then **(person)** `sudo tailscale set --operator=$USER` once, so your user may manage Serve |
| `jq`, `curl` | `brew install jq` | `apt install jq curl` |
| HTTPS certificates on the tailnet | **(person)** [admin console → DNS → HTTPS Certificates](https://login.tailscale.com/admin/dns) → Enable | same |

HTTPS certificates publish the host's name in the public certificate
transparency log. Tailscale's own warning: do not enable it if a machine name
holds anything sensitive. That is the owner's decision; `up` stops and
explains rather than enabling it.

**Windows (WSL):** not supported yet; `up` exits with a pointer here.

## 2. Start it (`up`)

The first `up` needs the person's acceptance of the
[VS Code Server licence](https://aka.ms/vscode-server-license) (one person,
not hosted for others). **(person)** confirm, then:

```bash
scripts/remote-ide.sh up --dry-run --accept-license   # optional: print every file and command, change nothing
scripts/remote-ide.sh up --accept-license             # later runs: scripts/remote-ide.sh up
scripts/remote-ide.sh doctor                          # expect: all checks passed
```

`up` records the acceptance in `~/.config/remote-ide/license-accepted`,
creates the token, installs and starts the service (launchd agent
`dev.remote-ide.serve-web`, or `systemd --user` unit `remote-ide.service`),
waits for the server, adds the Serve rule and prints status. It refuses, and
changes nothing, when port 18000 is held by another program or port 443
already has a Serve rule that is not ours.

**Linux only (person, optional):** `loginctl enable-linger $USER` lets the
service start at boot without a login. Linux is tested with stand-in
programs and in a container only; it is **untested on a real Linux host**.

## 3. Put `rcode` on your PATH

`rcode` is `scripts/rcode` in the workspace. Nothing is installed for you.
Add **one** of these to `~/.zshrc` (or `~/.bashrc`), with your checkout's path:

```bash
alias rcode="$HOME/Developer/<workspace>/scripts/rcode"
# or: export PATH="$PATH:$HOME/Developer/<workspace>/scripts"
```

## 4. Pair each client device (once per browser)

```bash
scripts/remote-ide.sh url --with-token     # prints https://<host>/?tkn=<token>
```

The pairing link holds the secret. Move it to the device by AirDrop or
Universal Clipboard, never through chat or mail, and open it **in Safari**.
The server then sets a cookie (30 days, renewed on each visit). Bookmark the
plain address, without the token. Safari, Rex's in-app browser and a Home
Screen icon each pair separately.

## 5. Daily use: `rcode`

In a terminal on the host (usually the iPad's Rex app), in the folder you want:

```bash
rcode            # current folder; or: rcode <folder>
```

| Where you typed it | What happens |
|---|---|
| A Rex terminal (`$REX_BLOCK` or `$REX_SERVER` set) | `rex open <address>` opens Rex's in-app browser on the device you typed on. Tap **Open in Safari**. Work in Safari, not in the in-app browser: it has no tabs, so sign-in pop-ups replace VS Code. |
| Anywhere else | Prints the address and copies it (host clipboard, plus the terminal's OSC 52 copy). Paste it in Safari. |

Options: `--print` (only print), `--rex` (force `rex open`), `--qr` (QR code;
needs `qrencode`). `REMOTE_IDE_DELIVER=copy|rex|auto` in
`~/.config/remote-ide/config.env` sets the default. A stopped server is
started once. Every address `rcode` prints is token-free.

**The plain address and its default folder.** The bare address
(`https://<host>.<tailnet>.ts.net/`, no `?folder=`) opens the server's default
folder, not the folder you last used. By default that is the workspace whose
`scripts/remote-ide.sh` ran `up`, so a Safari bookmark of the plain address
lands in your workspace. To choose another folder, set
`REMOTE_IDE_DEFAULT_FOLDER` in `~/.config/remote-ide/config.env` (full path),
then re-run `scripts/remote-ide.sh up`; the token and pairings are kept.

`rcode <folder>` always opens the folder you name, whatever the default.

**First use on the iPad:**
- Terminal: Command Palette → **View: Toggle Terminal** (or ≡ → Terminal →
  New Terminal). There is no terminal button, and Ctrl+` needs a hardware keyboard.
- Do every sign-in (GitHub, Copilot, Settings Sync) in Safari. Tapping the
  profile icon leaves one extra sign-in tab open; close it.
- The web VS Code starts bare: turn on Settings Sync once in Safari to bring
  settings and extensions over.
- VS Code's own terminals end after about an hour with no browser connected.
  Run long work in a Rex session, or in `tmux new -A -s main`.

## 6. Limits

- **Sleep.** The server runs under `caffeinate -s`: the host stays awake on
  power while it runs. A closed MacBook lid still sleeps; that is accepted.
  `REMOTE_IDE_KEEP_AWAKE=always` also holds on battery; `off` drops it.
- **Reboot** needs someone to log in at the host (FileVault; Tailscale and the
  agent start after login).
- **Tailscale key expiry** (180 days by default) drops the host off the
  tailnet: turn on "Disable key expiry" for it in the admin console.
- **Rex** delivers the link only. Its localhost forwarding dies in Safari after
  about 40 seconds in the background, and plain HTTP on the tailnet breaks the
  terminal (the server refuses its connections). HTTPS through `tailscale
  serve` is the only supported route.

## 7. Troubleshooting

| Symptom | Do |
|---|---|
| `doctor` FAIL line | Run the `fix:` it prints, then `doctor` again. |
| Page loads but "Forbidden" | The cookie is missing: open the pairing link again (step 4). |
| Lost or shared device | `scripts/remote-ide.sh rotate-token` (every device pairs again), and remove the device from the tailnet. |
| Server not starting | `scripts/remote-ide.sh logs` (token hidden); `-f` follows. |
| Port 18000 held by another program | `up` names it. Stop it, or set `REMOTE_IDE_PORT` in `~/.config/remote-ide/config.env` and re-run `up`. |
| Stray `server-main.js` processes from a hand-started `code serve-web` | `pgrep -fl server-main.js`; stop the ones not under the service (killing a `serve-web` by hand leaves its children running). |
| macOS asks for permission on the host's screen | Opening Documents, Desktop or Downloads from the iPad triggers a privacy prompt where nobody is looking. Keep projects elsewhere, or grant it once at the host. |
| Linux: `access denied` from tailscale | **(person)** `sudo tailscale set --operator=$USER` once. |

## 8. Undo

```bash
scripts/remote-ide.sh down           # remove our Serve rule and the service; keep token and settings
scripts/remote-ide.sh down --purge   # also delete ~/.config/remote-ide and the logs
```

`down` removes only a Serve rule that points at our port
(`tailscale serve --https=443 off`). Never use `tailscale serve reset`: it
wipes every Serve rule on the device. VS Code's own downloads stay in
`~/.vscode/cli/serve-web/` and `~/.vscode-server/`; delete them by hand if wanted.

## 9. Hand checklist (on the real devices)

Mark each line pass, fail or not run, with what was seen.

| # | Check | Result |
|---|---|---|
| 1 | Host: `up`, then `doctor` prints "all checks passed". |pass (2026-12-06): `doctor` all 10 checks passed on kashifs-m5max. |
| 2 | From another device on the same Wi-Fi, `curl http://<host LAN address>:18000/` is refused. |pass (2026-12-06): from kashifs-m4promini, `curl http://192.168.50.192:18000/` → connection refused (curl exit 7); the tailnet HTTPS address → 403 (token required). |
| 3 | iPad, Tailscale on: open the pairing link in Safari. VS Code loads and shows the host's files. |pass (2026-12-06): pairing link via `rex open` → Open in Safari; VS Code loaded the host's files. |
| 4 | iPad: View: Toggle Terminal; `hostname` prints the host; typing and paste work. |pass (2026-12-06): `hostname` printed KashifsMBPM5Max. |
| 5 | iPad: install an extension; it appears under `~/.vscode-server/extensions` on the host. |pass (2026-12-06): Rainbow CSV installed from the iPad → `~/.vscode-server/extensions/mechatroner.rainbow-csv-3.24.1`. |
| 6 | iPad: close the tab, open the plain address again: signed in without the token. |pass (2026-12-06): plain address in a new Safari tab opened VS Code signed in, without the token. It opened the server's default folder, then `~`, not the last-used folder. Fixed: the default is now the workspace root (section 5). |
| 7 | iPad, Rex terminal on the host: `rcode .` opens Rex's in-app browser on that folder; **Open in Safari** shows VS Code in Safari in the same folder. `rcode --print .` only prints. |pass (2026-12-06): no `tkn=` in the address; Safari opened the folder `rcode` ran in, already signed in. `--print` not run by hand. |
| 8 | Host: quit the Rex app completely. The iPad's VS Code tab still works. Reopen Rex: sessions intact. |pass (2026-12-06): with the Rex app quit on the host, the iPad's VS Code tab kept working; after reopening Rex its sessions were intact, and the agent session running in Rex stayed up through the quit and restart (the supervisor survived, no restart). |
| 9 | Host: quit desktop VS Code. The iPad's VS Code tab still works. |pass (2026-12-06): desktop VS Code quit from the Dock; the iPad's VS Code terminal still ran `pwd`. |
| 10 | iPad: another app for five minutes, then back. Editor and terminal reconnect; the keyboard types. |pass (2026-12-06): after 5+ min in another app, VS Code reconnected; the same terminal still showed `before`; typing worked in editor and terminal. |
| 11 | iPad disconnected for 70 minutes: VS Code terminals are gone; a Rex or tmux session is not. |not run (user's choice, 2026-12-06). |
| 12 | Host: sleep and wake; the iPad reconnects. |not run (2026-12-06): Apple menu Sleep did not truly sleep the host. `pmset -g log` shows DarkWake 20:51:16 to 20:52:38, because the server's `caffeinate -s` keeps the host awake on power (section 5, by design). The iPad reconnected after that, but a real sleep (closed lid) was not tested. |
| 13 | Client Mac: the same address in a browser works; Rex for Mac attaches to the host's sessions. |pass (2026-12-06): on kashifs-m4promini, the pairing link (sent across in Notes; Universal Clipboard first delivered a stale item) opened VS Code, `hostname` printed KashifsMBPM5Max; the plain address then opened without the token. Rex for Mac attached to the host's session running this agent. |
| 14 | iPad Safari: Settings Sync signs in; Copilot Chat answers (or record that it does not). |pass (2026-12-06): Copilot Chat answers. Settings Sync signed in from iPad Safari and is on; on first sync it asked Accept Local / Accept Remote (existing desktop data) — Accept Remote pulled the desktop settings. |
| 15 | Host: `down --purge`. Port closed, `tailscale serve status` shows no rule of ours, `~/.config/remote-ide` gone, no `server-main.js` of ours left. Then `up --accept-license` again. |not run (user's choice, 2026-12-06). |
| 16 | After the next reboot: log in, change nothing, and the address works. |not run (user's choice, 2026-12-06). |
