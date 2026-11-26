<!--
PURPOSE: Archive of older Session Handoff blocks moved out of handoff.md.
Newest-on-top. Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 3 (2026-11-26)

**Summary:** Executed plan 01-board waves 1–3 (nodes 01–09). `scripts/board.sh` now prints item, needs-me, inbox, loop, owner, plan, created-by and status columns, with `--json`, `--needs-me` and `--write-readme`; test-board 84/0. Rolled over proactively at 117K at the wave-3 boundary.

**Shipped (branch `work/workspace-board`, not pushed):** 56b56b5 node 01 (`**Status:**` lines in 25 READMEs + create-work-item template), 7d9fc39 node 02 (tracer), 3391686 reconcile w1, 9c77206 nodes 04–06, b17f46c reconcile w2, 68a5495 nodes 08–09. Work nodes were built by subagents test-first; each verified on disk (tests under bash and /bin/bash; run-checks 48/0 in wave 1).

**Decisions:** `decisions.md` 2026-11-26 — liveness reuse via `session_owner_live`; plan selection rule + deferred README cutover.

**Current state:** frontier `10-html`. `work/README.md` has `board:begin/end items` markers but the table is still hand-kept (cutover in node 12). Plan notes (`plan.md` → Notes) queue three items for node 12: plan.sh `plans --json` unknown-status bug (needs a backlog card), H1 subtitles for context-decay and template-maintenance before cutover, fleet.sh text parsing fragility.

**Open questions:** none for the user yet; node 15 (hitl) holds the stage-2 questions.

**Suggested skills:** `tdd`, `plans` (reconcile), `writing-for-agents` (node 12 skill edits).

**Key files:** `scripts/board.sh`, `scripts/tests/test-board.sh`, `work/workspace-board/spec.md`, `plans/01-board/`.

Learnings:
- `git add a b ignored-path` errors on the ignored path but still stages the others — a following `&&` step (e.g. `git reset`) then never runs.

Inbox: none closed

# Session Handoff — 2 (2026-11-26)

**Summary.** Design session done. Settled the board's columns, outputs, status
source and stage-2 checkout rule with the user; reconciled the needs-me list
with the template-maintenance s29 L97 steer (user chose the s29 list). Wrote
`spec.md` (S1–S26 + S7a, draft), 14 tickets in `issues/`, and plan
`plans/01-board` (27 nodes, 11 waves). Nothing built yet.

**Decisions.** `decisions.md` — five 2026-11-26 notes (rows, three outputs,
`**Status:**` line, worktree per loop, needs-me sources).

**Current state.** Plan 01-board open, wave 1, 0/27; frontier
01-status-lines, 02-board-tracer. Spec Status still `draft` (user approved
the ticket breakdown, not the spec text). Stage 2 gated by hitl node
15-stage2-decisions. Added beyond the skill: a stage-1 review node
(14-review-stage1) because stage 2 waits on the user.

**Open questions.** Stage 2 queue-drain trigger / terminal / worktree
lifetime — node 15 (hitl).

**Suggested skills.** `tdd` for each ticket; `plans` (reconcile) at joins;
`code-review` at node 14.

Inbox: done 20261126T153129Z-c8ccc5eb-9c96 — user chose the s29 needs-me list; spec S7/S7a revised.

Learnings:
- concurrent-sessions' record still says `launch.mode: interactive` with a dead owner although the item is closed — the board's "unresumed pause" source (S7) will flag it; its chain may want closing.
- The user asked why "PostToolUse:AskUserQuestion hook reported a problem" appears: that is the context-budget WARN injection (exit 2 is the only way to reach the model). The label reads like a failure; worth a backlog card if it confuses again.

# Session Handoff — 2026-11-15 (session 1: scaffolded from the concurrent-sessions proposal)

Created the item from a proposal that split the user's two areas: concurrency
inside one item stays in `work/concurrent-sessions/`; tracking and
orchestration across items is new and lives here. Recorded the one-loop rule
in `work/concurrent-sessions/decisions.md`. No design work yet. Next: the
interactive design session in `next-session.md`, after concurrent-sessions
settles the helper role.
