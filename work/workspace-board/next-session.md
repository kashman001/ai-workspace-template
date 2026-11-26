# Catchup prompt — Workspace Board (paste into a new agent session)

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover. Convention: docs/work-directory-conventions.md.

## Mission

Execute plan `plans/01-board` against `spec.md`; stage 1 (nodes 01–13) is
L97. Run hands-off up to the hitl node `15-stage2-decisions`, then stop.

## >>> START HERE (First actions) <<<

1. `scripts/context-budget.sh register --project workspace-board`.
2. `scripts/inbox.sh list --project workspace-board` — handle every pending
   entry first. A pending `steer` overrides this START HERE; change your work
   to match it, and the next launcher you write. Close each with
   `inbox.sh done|decline` and name it in the ledger's `Inbox:` line.
3. `scripts/plan.sh frontier --project workspace-board`; work frontier nodes
   in order (`start` → build test-first with `tdd` → verify → `done` → `sync`);
   run reconcile nodes per `skills/plans/SKILL.md`. Commit per node on a
   branch `work/workspace-board`; do not push or merge main.
4. **No human in the loop:** at `15-stage2-decisions` (hitl), do not answer
   it. Finish node 14 (review) and the work before it, commit, write the
   launcher with the node-15 questions verbatim from its Goal, and end the
   chain (`--loop-mode interactive` rollover or quit).

## Read these, in order

1. `work/workspace-board/spec.md`
2. the node file `plan.sh frontier` names (its `Ticket:` line points to the ticket)

## Do NOT reload

- Design questions (columns, outputs, status source, worktree per loop,
  needs-me sources) — settled in `decisions.md` 2026-11-26.

## State snapshot

- Branch `work/workspace-board` holds session 2's commit; main untouched.
- Spec `Status: draft`.

## Position

<!-- plan:begin position -->
Position: plan 01-board, open, wave 2 of 11, done 3/27, doing 0, todo 24, blocked 0, dropped 0, sessions 1.
Frontier: 04-plan-column, 05-provenance, 06-write-readme. Remaining: 24 of 27 — wave 2: 04-plan-column todo, 05-provenance todo, 06-write-readme todo, 07-reconcile-w2 todo.
<!-- plan:end position -->
