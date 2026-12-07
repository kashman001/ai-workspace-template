# Catchup prompt — Remote IDE access (paste into a new agent session)

We're resuming remote-ide-access. Works in any runtime (Claude Code, Codex, Gemini,
OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## Mission

Close the leftover hand checklist lines in `docs/runbooks/remote-ide.md` §9, then close the work
item. v1 is merged (PR #80). Position: lines 1–10, 13, 14 pass; 11, 12, 15, 16 not run.

## >>> START HERE <<<

1. `scripts/context-budget.sh register --project remote-ide-access`
2. `scripts/inbox.sh list --project remote-ide-access`: handle every pending entry first. A pending
   `steer` overrides START HERE.
3. Work on a branch from `main` (the worktree and `remote-ide-access-v1` are merged; remove the
   worktree if it is still there). Never push `main`.
4. Ask the user which of lines 11, 12, 15, 16 to run now. **Line 12 needs a closed lid** (no
   external display attached): Apple menu Sleep only reaches DarkWake on power because the server
   runs under `caffeinate -s`. Confirm with `pmset -g log | grep -E ' (Sleep|Wake) '`. Closing the
   lid also pauses this session. Line 15 unpairs every device; afterwards re-run
   `up --accept-license` and pair again. Line 16 needs a host reboot (ends the session; roll over first).
5. Record each line with what was seen, update backlog card L127, open a PR. When the user says
   the rest can stay "not run", close the work item (README status, board).

With nobody there: stop; every remaining step needs the user and the devices.

## Constraints already decided (do not re-litigate)

- HTTPS through `tailscale serve --https=443` is the only route (findings.md).
- `rcode` uses `rex open` inside a Rex terminal; elsewhere prints and copies. No `code` shim.
- Never `tailscale serve reset`, funnel, or `code tunnel`. The token stays outside the workspace
  and out of chat (copy with `scripts/remote-ide.sh url --with-token | pbcopy`).
- Agents may run `rcode` unasked, never `remote-ide.sh` (decisions.md).
- A real Linux host is unverified (L127); not in scope unless the user brings one.

## Read these first, in order

1. `work/remote-ide-access/README.md`
2. `work/remote-ide-access/handoff.md` (top block)
3. `docs/runbooks/remote-ide.md` §9
