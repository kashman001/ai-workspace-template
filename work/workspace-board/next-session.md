# Catchup prompt — Workspace Board (paste into a new agent session)

> **This file is the LAUNCHER (catch-up prompt).** It only looks forward, and
> each rollover REPLACES it. Convention: docs/work-directory-conventions.md.

## Mission

Run plan `plans/01-board` against `spec.md`. Stage 1 is built and has been
reviewed (nodes 01–14). The next node, `15-stage2-decisions`, is a hitl node:
a person must answer its questions before stage 2 (nodes 17+) can start.

## >>> START HERE (First actions) <<<

1. `scripts/context-budget.sh register --project workspace-board`.
2. `scripts/inbox.sh list --project workspace-board`. Handle every pending
   entry first. A pending `steer` overrides this START HERE: change your work
   to match it, and the next launcher you write. Close each entry with
   `inbox.sh done|decline` and name it in the ledger's `Inbox:` line.
3. Before you ask anything, have the user try stage 1: `scripts/board.sh`,
   `scripts/board.sh --needs-me`, `scripts/board.sh --html`.
4. Answer node 15 with the user. Ask these questions **one at a time**, in
   plain terms, with the options spelled out, and record each answer before
   asking the next:
   - What starts the next queued loop when one ends (a hook at loop exit vs a
     foreground `board.sh run` scheduler), and how does that loop get a
     terminal?
   - Is a stopped or paused loop's worktree kept or removed?
   - Anything stage-1 use taught (the user should try `board.sh`,
     `--needs-me`, `--html` first)?
5. Record each answer in `decisions.md`, then mark node 15 done
   (`scripts/plan.sh done 15-stage2-decisions --project=workspace-board`).
   Run node 16 (reconcile wave 6), which feeds the answers into nodes 17–24.
   Commit on `work/workspace-board`. Do not push, and do not merge into main.
6. **If no human is in the loop:** do NOT answer node 15 yourself. Leave the
   questions open, and either quit or roll over with `--loop-mode interactive`.

## Read these, in order

1. `work/workspace-board/plans/01-board/nodes/15-stage2-decisions.md`
2. `work/workspace-board/spec.md` (stage 2 sections)
3. `work/workspace-board/decisions.md` (tail)

## Do NOT reload

- Node 14's review is finished. Its suggestions that weren't fixed are listed in that node's Log, for node 26 to pick up.
- Stage-1 design questions (columns, outputs, status source, needs-me sources,
  the `--html` path, test-board marked slow) are settled in `decisions.md`.

## State snapshot

- Branch `work/workspace-board` is at e10cb0c plus the s5 rollover commit. main is untouched.
- test-board 98/0 (marked slow, so `--fast` skips it); `run-checks --fast` 36/0.
- Backlog: L106–L108 open. Spec `Status: draft`.

## Position

<!-- plan:begin position -->
Position: plan 01-board, open, wave 6 of 11, done 14/27, doing 0, todo 13, blocked 0, dropped 0, sessions 3.
Frontier: 15-stage2-decisions. Remaining: 13 of 27 — wave 6: 15-stage2-decisions todo, 16-reconcile-w6 todo.
<!-- plan:end position -->
