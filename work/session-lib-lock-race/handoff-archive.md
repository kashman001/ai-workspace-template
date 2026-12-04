<!--
PURPOSE: ARCHIVE of older handoff.md blocks, newest on top. Read only when
history is needed. Convention: docs/work-directory-conventions.md.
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
