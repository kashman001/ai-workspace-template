<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 2026-11-15 (session 1: scaffolded from the concurrent-sessions proposal)

Created the item from a proposal that split the user's two areas: concurrency
inside one item stays in `work/concurrent-sessions/`; tracking and
orchestration across items is new and lives here. Recorded the one-loop rule
in `work/concurrent-sessions/decisions.md`. No design work yet. Next: the
interactive design session in `next-session.md`, after concurrent-sessions
settles the helper role.
