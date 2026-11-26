# Catchup prompt — Workspace Board (paste into a new agent session)

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover. Convention: docs/work-directory-conventions.md.

## Mission

Execute plan `plans/01-board` against `spec.md`. Stage 1 (nodes 01–13) is
built; run node 14 (stage-1 review), then stop at the hitl node
`15-stage2-decisions`.

## >>> START HERE (First actions) <<<

1. `scripts/context-budget.sh register --project workspace-board`.
2. `scripts/inbox.sh list --project workspace-board` — handle every pending
   entry first. A pending `steer` overrides this START HERE; change your work
   to match it, and the next launcher you write. Close each with
   `inbox.sh done|decline` and name it in the ledger's `Inbox:` line.
3. `scripts/plan.sh frontier --project=workspace-board` (expect
   `14-review-stage1`, `15-stage2-decisions`). Run node 14 per its Goal:
   `skills/code-review/SKILL.md` on the diff since `de856fc` against
   standards and spec S1–S16; fix blockers, fix or log suggestions. Also
   settle the plan.md note: test-board.sh takes 50–86s inside
   `run-checks --fast` — speed it up, or mark it `# run-checks: slow` and
   record why. `start` → work → verify (`run-checks.sh --fast`,
   `test-board.sh`) → `done` → `sync`; commit on `work/workspace-board`;
   do not push or merge main.
4. **No human in the loop:** do NOT answer node 15. After node 14 is
   committed, write the launcher with these node-15 questions verbatim, to
   be asked one at a time:
   - What starts the next queued loop when one ends (a hook at loop exit vs a
     foreground `board.sh run` scheduler), and how does that loop get a
     terminal?
   - Is a stopped or paused loop's worktree kept or removed?
   - Anything stage-1 use taught (the user should try `board.sh`,
     `--needs-me`, `--html` first)?
   Then end the chain: roll over with `--loop-mode interactive`, or quit.

## Read these, in order

1. `work/workspace-board/plans/01-board/nodes/14-review-stage1.md`
2. `work/workspace-board/spec.md` (S1–S16)
3. `scripts/board.sh` and `scripts/tests/test-board.sh`

## Do NOT reload

- Design questions (columns, outputs, status source, worktree per loop,
  needs-me sources, `--html` default path) — settled in `decisions.md`.
- Nodes 10–13 — verified by reconciles w4/w5 (node Logs).

## State snapshot

- Branch `work/workspace-board` through 9b22789 + the s4 rollover commit; main untouched.
- test-board 96/0; `run-checks --fast` 37/0. `work/README.md` table is generated.
- Backlog: L97 archived; L106–L108 open. Spec `Status: draft`.

## Position

<!-- plan:begin position -->
Position: plan 01-board, open, wave 6 of 11, done 13/27, doing 0, todo 14, blocked 0, dropped 0, sessions 2.
Frontier: 14-review-stage1, 15-stage2-decisions. Remaining: 14 of 27 — wave 6: 14-review-stage1 todo, 15-stage2-decisions todo, 16-reconcile-w6 todo.
<!-- plan:end position -->
