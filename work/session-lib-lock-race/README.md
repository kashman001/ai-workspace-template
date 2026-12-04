# Session-lib lock race — intermittent lost write in `session_record_update` under concurrent writers

**Status:** #73 merged; PR #74 (M55 hardening) CI green, 8 Sourcery findings to triage — next: fix, reply, user merges

Created by: free session — an external review of two failed CI/test runs (S8a/S8c in `scripts/tests/test-session-lib.sh`) concluded it is a real synchronization bug, not a flaky test, and that the later pass (`4f30b9a`, diagnostics only) does not prove it fixed.

Governing skill(s): `diagnosing-bugs` (reproduce → minimise → hypothesise → instrument → fix → regression-test), then `tdd` for the fix.

**Start here:** `next-session.md` (catch-up launcher) → `handoff.md`
(session ledger, top block).

## What this is

`session_record_update` (`scripts/lib/session-lib.sh`) serialises writers of a
work item's `session-state.json` with an `mkdir` lock, writes `<record>.tmp.$$`,
then `mv`s it over the record. Two runs saw a writer fail the rename, leaving 59
of 60 increments (S8a: every write succeeds; S8c: 60 increments → 60). This
effort finds the actual cause, fixes the lock/write protocol, and adds tests that
pin the interleavings down — without retrying the failure away.

## Source analysis (external review, verbatim claims to verify — not facts)

- Temp name `"$record.tmp.$$"` is shared by Bash subshell workers (`( … ) &`
  keeps the parent's `$$`) — safe only if locking is perfect.
- Stale-lock reclaim is by age alone (`SESSION_RECORD_LOCK_STALE_SECS`, default
  10s, lock-dir mtime): it can delete a live, paused writer's lock, and two
  claimants can race on the reclaim (`rmdir` + `mkdir`).
- Neither is *proven* to cause the failures: the old logs swallowed `mv`'s error
  (`2>/dev/null`), and the failed runs showed no stale-reclaim attempts.
- Recommended direction: an established cross-platform locking approach that
  holds exclusive ownership across read–modify–rename and never deletes a lock
  merely for being old; a uniquely, exclusively created temp file in the
  record's directory (defense in depth, not a lock substitute); keep the new
  underlying-error diagnostics. References: git `lockfile.h` (exclusive create +
  atomic rename), CPython `tempfile.mkstemp` docs.
- Tests: keep S8's exact-count and per-writer assertions; add controlled
  interleaving tests — paused live owner, competing stale-lock reclamation,
  concurrent subshells sharing `$$` — and Linux + macOS coverage.

Related tests: S8 (concurrent increments), S9 (competing writers), S10 (lock
handling) in `scripts/tests/test-session-lib.sh` (S9/S10 passed in the failed
run). Prior lock fixes: `fae4746`, `a030733` (L74), diagnostics `e84a6ee`/`57939a9`.

## Success criteria

1. A root cause for the lost rename is named with evidence (a deterministic or
   high-rate repro, or instrumented failure output) — or, if none is found, the
   evidence that rules each hypothesis out is recorded in `handoff.md`.
2. The lock/write protocol never removes a lock a live writer holds, and two
   writers never share a temp path (unique, exclusive temp in the record's dir).
3. New tests fail on the current code (seen red) and pass after the fix:
   paused-live-owner, competing stale reclaim, shared-`$$` subshells.
4. S8 keeps its exact-count + per-writer assertions with no retry, and passes a
   stress loop (e.g. 200 consecutive runs) on macOS; Linux coverage via CI.
5. `scripts/tests/test-session-lib.sh` and the full check command pass; crash
   recovery (a writer killed holding the lock) is tested and documented.
6. Supported platforms (macOS bash 3.2 / Linux; `flock` absent on stock macOS)
   are respected — the chosen mechanism is recorded in `decisions.md`.

## Files

- `next-session.md` — forward launcher (what to do next). REPLACED each rollover.
- `handoff.md` — session ledger (what happened). APPEND newest-on-top; archive
  to `handoff-archive.md` when it exceeds the two most recent sessions.
