# Remote IDE access — reach this host's VS Code from the iPad (Safari) over Tailscale HTTPS

**Status:** Active — v1 built; hand checklist done (lines 11, 15, 16 not run by choice); PR #80 awaiting the user's merge

Created by: free session — the user wants to edit and run code on the host from the iPad.

Governing skill(s): `tdd`.

**Start here:** `next-session.md` (catch-up launcher) → `handoff.md`
(session ledger, top block).

## What this is

`scripts/remote-ide.sh` runs one `code serve-web` per host on 127.0.0.1, owned
by the OS service manager (launchd or systemd --user), and publishes it to the
tailnet with `tailscale serve --https=443`. `scripts/rcode [folder]` builds the
folder's address and delivers it (inside a Rex terminal: `rex open`, then
"Open in Safari"). The design is `design.html`; where it differs from
`decisions.md`, the decisions win.

## Success criteria

- `scripts/tests/test-remote-ide.sh` passes on macOS and in the Linux container.
- On the MacBook, `scripts/remote-ide.sh up --accept-license` leaves a running
  service and `scripts/remote-ide.sh doctor` exits 0.
- The hand checklist in `docs/runbooks/remote-ide.md` has every line marked
  pass, fail or not run, with what was seen.

## Files

- `next-session.md` — forward launcher (what to do next). REPLACED each rollover.
- `handoff.md` — session ledger (what happened). APPEND newest-on-top; archive
  to `handoff-archive.md` when it exceeds the two most recent sessions.
- `design.html` — the full design (stale where `decisions.md` says otherwise).
- `decisions.md` — user decisions; they override `design.html`.
- `findings.md` — live test results from the iPad, newest on top.
