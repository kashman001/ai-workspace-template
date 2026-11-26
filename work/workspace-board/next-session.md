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
3. `scripts/plan.sh frontier --project workspace-board` (expect `10-html`);
   work frontier nodes in order (`start` → build test-first with `tdd` →
   verify → `done` → `sync`); run reconcile nodes per `skills/plans/SKILL.md`.
   Commit per node on branch `work/workspace-board`; do not push or merge main.
   Delegating a work node to a subagent keeps context lean (s3 did this for
   02, 04–06, 08); the subagent must not commit or run plan state verbs.
4. Node 12 (stage-1 wrap-up) must also clear the three `plan.md` Notes from
   s3: backlog card for the plan.sh `plans --json` unknown-status bug; H1
   subtitles for `context-decay` and `template-maintenance` READMEs, then run
   `board.sh --write-readme` for the real cutover; the fleet.sh text-parsing
   note.
5. **No human in the loop:** at `15-stage2-decisions` (hitl), do not answer
   it. Finish node 14 (review) and the work before it, commit, write the
   launcher with the node-15 questions verbatim from its Goal, and end the
   chain (`--loop-mode interactive` rollover or quit).

## Read these, in order

1. `work/workspace-board/spec.md`
2. `scripts/board.sh` (current shape: one row model, table / `--json` /
   `--needs-me` / `--write-readme` renderers)
3. the node file `plan.sh frontier` names (its `Ticket:` line points to the ticket)

## Do NOT reload

- Design questions (columns, outputs, status source, worktree per loop,
  needs-me sources) — settled in `decisions.md` 2026-11-26.
- Liveness/plan-selection choices in board.sh — settled, `decisions.md`.

## State snapshot

- Branch `work/workspace-board`: s3 commits through 68a5495 plus the s3
  rollover commit; main untouched.
- `test-board.sh` 84/0. `work/README.md` has `board:begin/end items` markers,
  table still hand-kept until node 12.
- Spec `Status: draft`.

## Position

<!-- plan:begin position -->
Position: plan 01-board, open, wave 6 of 11, done 13/27, doing 0, todo 14, blocked 0, dropped 0, sessions 2.
Frontier: 14-review-stage1, 15-stage2-decisions. Remaining: 14 of 27 — wave 6: 14-review-stage1 todo, 15-stage2-decisions todo, 16-reconcile-w6 todo.
<!-- plan:end position -->
