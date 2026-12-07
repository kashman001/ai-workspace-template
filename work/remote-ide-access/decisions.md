# remote-ide-access — decisions

## 2026-12-06 — Safari reaches VS Code through Tailscale HTTPS, not Rex forwarding
**Decision:** clients open VS Code at `https://<host>.<tailnet>.ts.net` (`tailscale serve`, HTTPS
certificates on). Rex delivers the link (`rex open`); it does not carry the connection.
**Why:** live iPad tests (findings.md): Rex's localhost forwarding dies in real Safari once iOS puts
Rex in the background (~40s), and Rex's in-app browser breaks sign-in pop-ups (Copilot/GitHub).
**Rejected:** (B) plain HTTP over tailscale serve, because Safari treats it as an insecure context and may
break webviews and Copilot Chat; (C) staying in Rex's in-app browser, because every sign-in pop-up breaks.
**Accepted cost:** the host name `kashifs-m5max.tail433b66.ts.net` goes into the public certificate
transparency log (the user approved this).

## 2026-12-06 — `rcode` delivers with `rex open` by default (when run in a Rex terminal)
**Decision:** inside a Rex terminal, `rcode` runs `rex open <url>`; the user taps "Open in Safari" in
Rex's in-app browser (one tap). Outside Rex it prints and copies the URL.
**Why:** the in-app browser has a working "Open in Safari" button (user-verified). It has no tabs, so VS Code
itself must run in Safari; one tap is fewer steps than copy, switch and paste.
**Rejected:** copy and paste as the default (more steps); staying in the in-app browser (sign-in pop-ups replace VS Code).

## 2026-12-06 — v1 host is the MacBook, with laptop behaviour
**Decision:** v1 targets the MacBook (kashifs-m5max) as the only host. Assume that when it is used remotely it
is on power with the lid open. No keep-awake work beyond that; sleeping on a closed lid is accepted.
**Why:** user's call, which keeps v1 simple. The script stays host-agnostic, so the Mac mini can run `up` later.
**Rejected:** making the Mac mini the always-on host in v1 (untested; not needed yet).

## 2026-12-06 — the command is `rcode`; plain `code` is untouched
**Decision:** remote use goes through a new command, `rcode [dir]`. No `code` wrapper or shim is installed
or offered in v1.
**Why:** `code` has many other uses and cannot reliably tell whether the user is on the iPad; a wrong guess opens
VS Code on the wrong device. User's choice.
**Rejected:** a smart `code` wrapper (fragile detection); an optional opt-in shim (not needed; drop it from v1 scope).

## 2026-12-06 — licence accepted explicitly; `rcode` lives in `scripts/`
**Decision:** the first `remote-ide.sh up` requires `--accept-license` (the user's deliberate acceptance of the
VS Code Server licence); later starts reuse it. `rcode` is a script in the workspace's `scripts/` directory
(`scripts/rcode`), a thin front end for `remote-ide.sh open`.
**Why:** a background service cannot answer the licence prompt, and silent acceptance would accept on the
user's behalf. Putting `rcode` in `scripts/` keeps it with the template and versioned.
**Rejected:** accepting automatically; installing `rcode` into `~/bin`.

## 2026-12-06 — design choices carried into the v1 build (from design.html)
- **Token kept, stored as a file.** The server always runs with `--connection-token-file`
  (`~/.config/remote-ide/connection-token`, mode 600, folder 700). Rejected: `--without-connection-token`
  (any local program or web page on the host would get a shell); the keychain (the server reads a file
  path anyway, and the keychain adds nothing against programs running as the user).
- **Service manager is the sole owner** of the server (launchd user agent / systemd --user). Rejected:
  running it in a Rex terminal (no start at login, no restart, ties the server to Rex).
- **No `tailscale serve reset`.** `down` removes only its own rule (`tailscale serve --https=443 off`, and
  only when the rule points at our port). Rejected: reset, which wipes every Serve rule on the device.
- **`rcode` over a `code` wrapper** (see the decision above; no shim at all in v1).
- **Delivery:** `rex open` inside a Rex terminal; print and copy elsewhere (supersedes design.html's
  "copy and paste by default").
- **WSL deferred.** `up` on WSL exits with a pointer to the runbook. Rejected: guessing at systemd-in-WSL
  and where Tailscale runs, with no Windows machine to test on.

## 2026-12-06 — the plain address opens a fixed default folder: the workspace root
**Decision:** the bare address opens `--default-folder`. When `REMOTE_IDE_DEFAULT_FOLDER` is empty, that is
the workspace the script lives in (was `$HOME`). `rcode <folder>` picks any other folder; File → Open Recent switches.
**Why:** found on the iPad (checklist line 6): users landed in `~`. The user chose the workspace as the default
for everyone.
**Rejected:** keeping `$HOME`; following the last `rcode` folder (each change needs a server restart, which
drops every open terminal, or else an extra redirect service).

## 2026-12-06 — agents may run `rcode` unasked, never `remote-ide.sh`
**Decision:** `scripts/rcode` gets the usual Copilot auto-approve rule; `scripts/remote-ide.sh` joins
`copilot_no_rule` (no VS Code rule, no CLI `--allow-tool`, no hook approval).
**Why:** `up --accept-license` would accept the VS Code Server licence for the user (decision above), and
`down --purge` unpairs every device. `rcode` only builds and delivers the address. Found by CI (PR #80).
**Rejected:** a rule for both (an agent could accept the licence or purge unasked).
