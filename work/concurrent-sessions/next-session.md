# Catchup prompt — Concurrent Sessions (paste into a new agent session)

We're resuming concurrent-sessions. Works in any runtime (Claude Code, Codex,
Gemini, OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

Objective: get the user's review of the research, then write the spec
(README → "Success criteria" 3 and 5).

1. `scripts/context-budget.sh register --project concurrent-sessions` (skip if
   the SessionStart hook already bound this item).
2. `research.md` is drafted, spot-checked and rendered (`research.html`). The
   user has NOT reviewed it yet. Open with a short plain-language summary
   (its "Summary", the reproduced `register`-gap bug, and "Unverified") and
   point them at `work/concurrent-sessions/research.html`. Take their review
   one question at a time.
3. Fold their corrections into `research.md`, re-render the twin:
   `cd work/concurrent-sessions && pandoc research.md -s --metadata title="Concurrent Sessions — Research" -o research.html`.
4. Once they approve: write `spec.md` (+ HTML twin) per
   `docs/agents/issue-tracker.md` → "Spec conventions", built on
   `research.md` §F "Smallest buildable slice". The research designs the
   helper role and the inbox, so a spec applies even though "several owners
   per item" is a no-go. Confirm that reading with the user.

## Constraints already decided (do not re-litigate)

- The three 2026-11-15 notes in `decisions.md`: one loop per item; helpers
  read anything and write only `work/<item>/inbox.md`; plans stay optional.
- Independent of `/clear`: a clear chain is one process, one owner
  (`work/clear-session-loop/research.md` §6).
- Markdown is the source of truth; HTML twins are reading copies.
- Don't use a git worktree as a sandbox for the session scripts: they resolve
  back to the main checkout and act on the real `work/`. Use a copied sandbox
  (see `research.md` "Orchestrator spot-check").

## Open items carried forward

- Gemini helper vs Gemini owner can't be told apart (fixed id `workspace`).
  Flag it for the spec.
- Unverified: whether a Claude Code hook can refuse an edit (from vendor docs only).
- The inbox script should use the shared lock helper, not the lock directly
  (`fix/session-lock-noclobber` changes the lock and isn't merged).

## Read these first, in order

1. `work/concurrent-sessions/README.md`
2. `work/concurrent-sessions/handoff.md` (top block)
3. `work/concurrent-sessions/research.md` ("Summary", §F, "Unverified")
