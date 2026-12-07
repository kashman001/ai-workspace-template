# Catchup prompt — Remote IDE access (paste into a new agent session)

We're resuming remote-ide-access. Works in any runtime (Claude Code, Codex, Gemini,
OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

1. `scripts/context-budget.sh register --project remote-ide-access`
2. `scripts/inbox.sh list --project remote-ide-access`: handle every pending entry first. A pending
   `steer` overrides START HERE; change your work (and the next launcher) to match.
3. Work in the worktree `.claude/worktrees/agent-aeb7dd78cd479801f`, which tracks branch
   `remote-ide-access-v1`. The main checkout stays on `main`; another session works there. Push with
   `git push origin HEAD:remote-ide-access-v1`.
4. PR #80: `gh pr view 80 --comments` and `gh pr checks 80`. Fix review comments and CI.
   Never merge, and never push `main`.
5. With the user on the iPad, finish the runbook §9 checklist: 14 (Settings Sync), 8 (quit the Rex
   app on the host), 10 (5 min in another app), 13 (client Mac). Mark 11, 12 and 16 as not run unless
   the user wants them. Line 15 (`down --purge`) unpairs the iPad: re-run `up --accept-license`,
   then pair again. With nobody there: do step 4 only, then stop with step 5 open.
6. After merge: the user puts `rcode` on PATH from the main checkout (runbook §3).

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
