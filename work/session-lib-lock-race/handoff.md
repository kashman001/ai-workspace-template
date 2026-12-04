<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 2026-12-03 (session 1: scaffold from external review)

Scaffolded the work item on branch `work/session-lib-lock-race` (off
`origin/main` at `4f30b9a`, which includes the diagnostics-only change the
review says did not fix the race). README carries the external analysis and
success criteria. No code changed, nothing reproduced yet.

Quick read of current code (unverified as cause): `_session_record_lock`
reclaims a lock dir whose mtime is ≥ `SESSION_RECORD_LOCK_STALE_SECS` (default
10s) old via `rmdir`, with no owner check; `session_record_update` writes
`$record.tmp.$$`, which S8's `( … ) &` workers share.

Next: stress-reproduce S8 and capture the `mv` error — see `next-session.md`.
