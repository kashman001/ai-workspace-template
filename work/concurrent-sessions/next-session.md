# Catchup prompt — Concurrent Sessions (paste into a new agent session)

We're resuming concurrent-sessions. Works in any runtime (Claude Code, Codex,
Gemini, OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## Mission

The spec (S1–S12) is implemented: tickets 01–05 are done. What remains is
proving it end to end and closing the item.

## First actions (START HERE)

1. `scripts/context-budget.sh register --project concurrent-sessions`.
2. Run `scripts/inbox.sh list --project concurrent-sessions`; handle every
   pending entry before the rest of START HERE (a pending `steer` overrides
   it). Close each with `inbox.sh done|decline` and name it in the ledger's
   `Inbox:` line.
3. **Code review** — `/code-review` the branch since `1a4ae51` against
   `spec.md` (Standards + Spec). Fix confirmed findings test-first, one commit
   each; note skipped ones with the reason in the ledger.
4. **Live helper trial** — in a `git init` copy, on a throwaway item: start
   `scripts/session-loop.sh`, then from `scripts/inbox.sh helper <item>`'s
   worktree check the S7 refusal on `register`, an `inbox.sh add` landing in
   the main checkout, the supervisor's `inbox pending=` line, and the next
   child handling the entry. Record results in the ledger; file any defect
   as a ticket under `issues/`.
5. Later, only if the user asks: L105 (`test-jev.sh` stub timeout,
   `diagnosing-bugs`), L97 (revisit now that R1 is settled).
6. When review and trial are clean: README success criteria, close the item, and
   offer to merge `work/concurrent-sessions-and-board` into `main` locally.

## Constraints already decided (do not re-litigate)

- Everything in `decisions.md`, and the deviations recorded in each ticket's
  `## Comments`.
- Probes and tests that exercise the session scripts run in a `git init`
  copy, never a worktree.
- Markdown is the source of truth; HTML twins are reading copies.
- Don't push; merging/pushing `main` is the user's call.

## Do NOT reload

- `research.md`, `external-reviews/`, `input-external-tools-review.md`.
- `issues/` — all done; read a ticket's Comments only if a question needs it.

## State snapshot

- Branch `work/concurrent-sessions-and-board`, clean after the s6 rollover commit.
- Full `run-checks.sh`: 46/47; the one failure is pre-existing L105.

## Read these first, in order

1. `work/concurrent-sessions/handoff.md` (top block only)
2. `docs/inbox.md`
3. `work/concurrent-sessions/spec.md`
