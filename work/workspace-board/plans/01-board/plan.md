---
plan: 01-board
status: open
replan: local
default_tier: standard
---

# Plan 01 — Workspace board (stage 1 read-only view, stage 2 loop control)

## Goal

Ship `scripts/board.sh` per `work/workspace-board/spec.md`: stage 1 (S1–S16, tickets 01–08) is the read-only board with a needs-me view that resolves L97; stage 2 (S17–S26, tickets 10–14) adds start/stop/pause and cap-and-queue with a worktree per loop. Ticket 09 is a hitl gate: stage 2 starts only after the user has used stage 1 and settled its open questions.

## Not yet specified

- Stage 2 queue-drain trigger, terminal handling, and loop-worktree lifetime — settled by the ticket-09 hitl node.
- s3 · board.sh table: item names >24 chars misalign the fixed-width columns (4 real items); size the ITEM column when nodes 04/08 add columns.
- s3 · plan.sh bug: `plans --json` prints [] (exit 0, jq parse error) when any plan.md has an unknown status — plan_status's die exits only its $(…). Needs a backlog card (node 12).
- s3 · Before --write-readme cutover (node 12): give context-decay and template-maintenance READMEs an H1 subtitle; purposes will switch to H1 subtitles and rows to alphabetical order.
- s3 · board.sh parses fleet.sh dispatch-list text lines (no --json form); a format change would silently stop counting dispatch returns.
- s4 · s4 · test-board.sh runs ~50-86s yet is unmarked, so run-checks --fast (pre-commit) pays it; node 12 acceptance required it in --fast. Node 14 review: speed it up or mark it slow.
- s5 · Settled the test-board.sh note above: marked `# run-checks: slow` (decisions.md); node 14 Log lists the review's logged suggestions for node 26.

## Out of scope

The spec's Non-goals: the one-loop-per-item rule, external trackers, UIs beyond terminal/README/HTML, merging or pushing loop branches, legacy single-file plans, the "something died" check.

## Replans

<!-- plan:begin board -->
| Wave | Node | Kind | Tier | Status |
|---|---|---|---|---|
| 1 | 01-status-lines | work | standard | done |
| 1 | 02-board-tracer | work | standard | done |
| 1 | 03-reconcile-w1 | reconcile | frontier | done |
| 2 | 04-plan-column | work | standard | done |
| 2 | 05-provenance | work | standard | done |
| 2 | 06-write-readme | work | standard | done |
| 2 | 07-reconcile-w2 | reconcile | frontier | done |
| 3 | 08-needs-me | work | standard | done |
| 3 | 09-reconcile-w3 | reconcile | frontier | done |
| 4 | 10-html | work | standard | done |
| 4 | 11-reconcile-w4 | reconcile | frontier | done |
| 5 | 12-stage1-wrapup | work | standard | done |
| 5 | 13-reconcile-w5 | reconcile | frontier | done |
| 6 | 14-review-stage1 | work | standard | done |
| 6 | 15-stage2-decisions | hitl | frontier | todo |
| 6 | 16-reconcile-w6 | reconcile | frontier | todo |
| 7 | 17-start-worktree | work | standard | todo |
| 7 | 18-reconcile-w7 | reconcile | frontier | todo |
| 8 | 19-worktree-columns | work | standard | todo |
| 8 | 20-stop-pause | work | standard | todo |
| 8 | 21-reconcile-w8 | reconcile | frontier | todo |
| 9 | 22-cap-queue | work | standard | todo |
| 9 | 23-reconcile-w9 | reconcile | frontier | todo |
| 10 | 24-stage2-wrapup | work | standard | todo |
| 10 | 25-reconcile-w10 | reconcile | frontier | todo |
| 11 | 26-review | work | standard | todo |
| 11 | 27-reconcile-w11 | reconcile | frontier | todo |
Frontier: 15-stage2-decisions. Remaining: 13 of 27. Sessions used: 3.
<!-- plan:end board -->
