<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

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
