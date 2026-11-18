# Catchup prompt — Concurrent Sessions (paste into a new agent session)

We're resuming concurrent-sessions. Works in any runtime (Claude Code, Codex,
Gemini, OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## Mission

Implement the approved spec (`spec.md`, S1–S12) through the five tickets in
`issues/`. Position: 0 of 5 done. Frontier: **01** (ownership gate, S7) and
**02** (inbox script, S1–S3, S10), both unblocked.

## First actions (START HERE)

1. `scripts/context-budget.sh register --project concurrent-sessions`.
2. Read `issues/01-ownership-gate.md` and `issues/02-inbox-script.md`.
3. Run 01 and 02 as two parallel subagents, test-first (`tdd`): each new check
   seen failing on current code before the fix. They touch different files
   (01: `scripts/context-budget.sh` + its tests + `docs/context-budget.md`;
   02: new `scripts/inbox.sh`, `scripts/tests/test-inbox.sh`, `docs/inbox.md`,
   `.gitignore`, index pointers). Keep shared-file edits (both touch nothing
   in common except possibly `scripts/run-checks.sh`) in the main session.
4. Verify on disk: run both suites plus `scripts/run-checks.sh`; tick the
   tickets' checkboxes; set each ticket `Status:` to note done (add a
   `## Comments` line with the commit). Commit per ticket.
5. `record` the budget; if headroom allows, continue with 03, then 04 + 05
   (parallel). Otherwise roll over with position updated.

**No human present:** proceed — the tickets are approved and agent-ready.
Stop only for a genuine spec ambiguity; record it in the ticket's
`## Comments` and in the ledger.

## Constraints already decided (do not re-litigate)

- Everything in `decisions.md` (one loop per item; helpers write only the
  inbox; inbox is a folder; S11 worktree at `.worktrees/`; S7 has no override
  flag; deny hook is a non-goal).
- Probes and tests that exercise the session scripts run in a `git init`
  copy, never a worktree (scripts resolve worktrees to the main checkout).
- The inbox script uses no lock (create-then-`mv`).
- Markdown is the source of truth; HTML twins are reading copies.
- Don't push; merging/pushing `main` is the user's call.

## Do NOT reload

- `research.md`, `external-reviews/` — settled; the spec carries the result.
- `input-external-tools-review.md` — absorbed into research.

## State snapshot

- Branch `work/concurrent-sessions-and-board`, clean after the rollover commit.
- Unverified carry-overs: Copilot CLI hook support and Claude `PreToolUse`
  deny are docs-only (both non-goals now).

## Read these first, in order

1. `work/concurrent-sessions/spec.md`
2. `work/concurrent-sessions/issues/01-ownership-gate.md`, `02-inbox-script.md`
3. `docs/context-budget.md` → "Who owns a work item", "Verbs and reason codes"
   (for 01)
