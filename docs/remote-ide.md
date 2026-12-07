<!--
File: docs/remote-ide.md
Purpose: One page on remote IDE access — what it is, how the pieces fit, and
         its security model. Setup and use: docs/runbooks/remote-ide.md.
-->

# Remote IDE access

Open this host's VS Code in a browser on another of your devices, mainly the
iPad's Safari: the host's files, editor, terminal and extensions. Built by
`scripts/remote-ide.sh` (set up, check, undo) and `scripts/rcode` (open a
folder). Setup, daily use and the hand checklist:
[`runbooks/remote-ide.md`](runbooks/remote-ide.md). Design and decisions:
`work/remote-ide-access/`.

## How it fits together

```
iPad Safari ──HTTPS over the tailnet──▶ tailscale serve :443 ──http──▶ code serve-web
                                        (host, tailnet only)          127.0.0.1:18000, token
iPad Rex app ──────────────────────────▶ Rex server on the host (terminals; delivers the link)
```

- **One server per host.** `code serve-web` listens on 127.0.0.1 only. The OS
  service manager owns it (launchd user agent on macOS, `systemd --user` on
  Linux): it starts at login and restarts after a crash. Rex never runs it.
- **One private door.** `tailscale serve --https=443` publishes it as
  `https://<host>.<tailnet>.ts.net` to your tailnet only. HTTPS is required:
  over plain HTTP the VS Code client cannot sign its connections and the
  terminal is refused.
- **Delivery.** `rcode [folder]` builds the folder's address. In a Rex terminal
  it runs `rex open`, and you tap "Open in Safari"; elsewhere it prints and
  copies the address. Plain `code` is untouched.
- **The web VS Code is separate** from desktop VS Code: its own extensions
  (`~/.vscode-server/`) and per-browser settings. Settings Sync joins them.

## Security model

Three layers, each stopping a different caller:

| Who | What stops them |
|---|---|
| The public internet | No listener: Serve is tailnet-only and Funnel is never enabled (`doctor` fails if it is). |
| Someone on the host's Wi-Fi | The server binds 127.0.0.1 only (`doctor` fails on any other address). |
| A device shared into the tailnet | Tailscale access rules, then the token. |
| Another account, or a web page, on the host | The connection token. |
| Someone holding your unlocked, paired iPad | Nothing here: lock it; `rotate-token` and remove the device if lost. |

- **The token** is 64 hex characters in `~/.config/remote-ide/connection-token`
  (mode 600, folder 700), outside every workspace. The server always runs with
  `--connection-token-file`; `--without-connection-token` is never passed.
  Each browser pairs once with `url --with-token`; a cookie then lasts 30 days,
  renewed on each visit. Every address `rcode` prints is token-free.
- **The log** holds the token once (the server prints its address at start), so
  it is mode 600 in a 700 folder, and `remote-ide.sh logs` hides it.
- **What leaves your devices:** editor traffic stays on your devices, encrypted
  by WireGuard. The host's name is public in the certificate transparency log
  (the cost of HTTPS certificates). VS Code downloads its server and extensions
  from Microsoft; telemetry is off by default (`--disable-telemetry`).
- **One person only:** the VS Code Server licence allows use by one person and
  forbids hosting it for others. The first `up` requires `--accept-license`.
