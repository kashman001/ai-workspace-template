# Catchup prompt — Concurrent Sessions (paste into a new agent session)

We're resuming concurrent-sessions. Works in any runtime (Claude Code, Codex,
Gemini, OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## First actions (START HERE)

Objective: get the user's review of `spec.md`, then break it into tickets
(README success criterion 5).

1. `scripts/context-budget.sh register --project concurrent-sessions` (skip if
   the SessionStart hook already bound this item).
2. `spec.md` is drafted (Status: draft, S1–S10) with `spec.html` as its reading
   copy. The user has not reviewed it. Give a short plain-language summary, point
   them at `work/concurrent-sessions/spec.html`, and take their review one
   question at a time. Name the one scope call made without them: the pre-tool
   deny hook was moved to non-goals (two outside reviewers advised it).
3. Fold corrections into `spec.md`; re-render:
   `cd work/concurrent-sessions && pandoc spec.md -s --metadata title="Concurrent Sessions — Spec" -o spec.html`.
4. On approval: set `Status: approved` and `Approved-by:`, then `/to-tickets`
   (tickets under `work/concurrent-sessions/issues/`). S7 (ownership gate) first:
   it is the one way a helper can stop a loop today.

**No human present:** the review needs the user. Unattended, do nothing but
re-read the spec for errors, commit any fix, and stop with the review question open.

## Constraints already decided (do not re-litigate)

- The four notes in `decisions.md`: one loop per item at a time (sequential
  loops are fine); helpers read anything, write only the inbox; plans stay
  optional; the inbox is a folder, one file per entry.
- Independent of `/clear`: a clear chain is one process, one owner.
- Markdown is the source of truth; HTML twins are reading copies.
- Don't use a git worktree as a sandbox for the session scripts; use a
  `git init` copy (`research.md` "Orchestrator spot-check").
- The inbox script uses no lock (create-then-`mv`), so the unmerged
  `fix/session-lock-noclobber` branch no longer matters to it.

## Open items carried forward

- Copilot CLI hooks (`preToolUse` deny, `postToolUse`, `userPromptSubmitted`)
  are reported from its docs by the reviewers; not probed here.
- Claude `PreToolUse` deny: still vendor-docs only.

## Read these first, in order

1. `work/concurrent-sessions/README.md`
2. `work/concurrent-sessions/handoff.md` (top block)
3. `work/concurrent-sessions/spec.md`
4. `work/concurrent-sessions/external-reviews/synthesis.md` (if a review point comes up)
