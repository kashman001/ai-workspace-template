# Catchup prompt — Remote IDE access (paste into a new agent session)

We're resuming remote-ide-access. Works in any runtime (Claude Code, Codex, Gemini,
OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## Mission

Finish the hand checklist in `docs/runbooks/remote-ide.md` §9 and get PR #80 merged (by the user).
Position: lines 1–7, 9, 10, 13, 14 pass; **line 8 is in progress**; 11, 12, 15, 16 not run.

## >>> START HERE <<<

1. `scripts/context-budget.sh register --project remote-ide-access`
2. `scripts/inbox.sh list --project remote-ide-access`: handle every pending entry first. A pending
   `steer` overrides START HERE; change your work (and the next launcher) to match.
3. Work in the worktree `.claude/worktrees/agent-aeb7dd78cd479801f` (branch `remote-ide-access-v1`).
   The main checkout stays on `main`. Push with `git push origin HEAD:remote-ide-access-v1`.
   Never merge, never push `main`.
4. **Line 8.** The previous session rolled over just before the user quit the Rex app on the MacBook
   (host). Ask the user, verbatim: *"Did the iPad's VS Code tab keep working (terminal `pwd`, typing)
   while Rex was quit on the MacBook? After reopening Rex on the MacBook, were its sessions intact?"*
   This session starting at all is itself evidence the supervisor survived (or was restarted — ask
   which). Record pass/fail with what was seen in runbook §9 line 8, commit, push.
5. Ask the user about lines 11 (70 min offline), 12 (sleep/wake), 16 (after reboot): run now or mark
   "not run". Line 15 (`down --purge`) unpairs every device — only if the user asks; then re-run
   `up --accept-license` and pair again.
6. `gh pr checks 80` — fix anything red. Then update README `**Status:**` and tell the user PR #80 is
   ready to merge; after merge they put `rcode` on PATH from the main checkout (runbook §3).

With nobody there: do step 6's check only, then stop with steps 4–5 open.

## Constraints already decided (do not re-litigate)

- HTTPS through `tailscale serve --https=443` is the only route (findings.md).
- `rcode` uses `rex open` inside a Rex terminal; elsewhere prints and copies. No `code` shim.
- First `up` needs `--accept-license`. Never `tailscale serve reset`, funnel, or `code tunnel`.
  The token stays outside the workspace and out of chat (copy with `| pbcopy`).
- Agents may run `rcode` unasked, never `remote-ide.sh` (decisions.md).

## Do NOT reload

- The CI fix (`fce05fc`) — done, green.
- Getting the pairing link to another device: `scripts/remote-ide.sh url --with-token | pbcopy`
  (worktree path until merge); Universal Clipboard can deliver a stale item — send a note instead.

## Read these first, in order

1. `work/remote-ide-access/README.md`
2. `work/remote-ide-access/decisions.md`
3. `work/remote-ide-access/handoff.md` (top block)
