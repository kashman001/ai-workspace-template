# Catchup prompt — Remote IDE access (paste into a new agent session)

We're resuming remote-ide-access. Works in any runtime (Claude Code, Codex, Gemini,
OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

1. The service is already running on the MacBook (`scripts/remote-ide.sh
   doctor` passes). The user puts `rcode` on PATH from the main checkout
   (runbook §3) and pairs the iPad (§4: `scripts/remote-ide.sh url --with-token`).
2. Run the hand checklist in `docs/runbooks/remote-ide.md` §9 with the user on
   the iPad (design.html implementation plan step 10). Record each line as
   pass, fail or not run, with what was seen, in `findings.md`. Line 15 runs
   `down --purge`: re-run `up --accept-license` after it.
3. Close out (step 11): resolve or update backlog card L127; commit with a
   `Decision:` trailer; do not push.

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
