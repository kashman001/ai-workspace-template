# Catchup prompt — Remote IDE access (paste into a new agent session)

We're resuming remote-ide-access. Works in any runtime (Claude Code, Codex, Gemini,
OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

v1 is built, live on the MacBook and in review as PR #80 (branch `remote-ide-access-v1`).
The iPad is paired. Checklist lines 1–7 and 9 pass, and 14 is partial; the results are in
`docs/runbooks/remote-ide.md` §9.

1. `gh pr view 80` / checks: address review comments and CI. Never merge or push `main`.
2. With the user on the iPad, finish the checklist: 14 (Settings Sync), 8 (quit the Rex app on
   the host), 10 (5 min in another app), 13 (client Mac). Mark 11, 12 and 16 as not run unless the
   user wants them. Line 15 runs `down --purge`: re-run `up --accept-license` and pair again after it.
3. After merge, the user puts `rcode` on PATH from the main checkout (runbook §3).

## Constraints already decided (do not re-litigate)

- HTTPS through `tailscale serve --https=443` is the only route; plain HTTP and
  Rex forwarding fail (findings.md).
- `rcode` uses `rex open` inside a Rex terminal; elsewhere it prints and copies.
  No `code` shim. `rcode` lives in `scripts/` (decisions.md).
- First `up` needs `--accept-license`. Never `tailscale serve reset`, never
  funnel, never `code tunnel`. The token stays outside the workspace.

## Read these first, in order

1. `work/remote-ide-access/README.md`
2. `work/remote-ide-access/decisions.md`
3. `work/remote-ide-access/handoff.md` (top block)
