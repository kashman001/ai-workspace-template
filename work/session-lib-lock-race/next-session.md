# Catchup prompt — Session-lib lock race (paste into a new agent session)

We're resuming session-lib-lock-race. Works in any runtime (Claude Code, Codex,
Gemini, OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

Objective: root-cause the S8 lost-increment failure in `session_record_update`
and fix the lock/write protocol, test-first. Follow `skills/diagnosing-bugs`.

1. Read `scripts/lib/session-lib.sh` (`_session_record_lock`,
   `_session_record_unlock`, `session_record_update`) and S8–S10 in
   `scripts/tests/test-session-lib.sh`. Note what the S8 workers are (`( … ) &`
   subshells → shared `$$`) and any `SESSION_RECORD_LOCK_STALE_SECS` they set.
2. Build a stress repro in the scratchpad: run S8's shape in a loop (and under
   CPU load / with a short stale window) until a lost increment appears; capture
   the now-unsuppressed `mv` error. Record the failure rate in `handoff.md`.
3. Test each hypothesis with a controlled interleaving (paused live owner past
   the stale window; two claimants reclaiming one stale lock; two writers on the
   same `.tmp.$$`). Write each as a failing test in `test-session-lib.sh` — see
   it red on current code before fixing.
4. Choose the mechanism (record why + rejected alternatives in `decisions.md`
   via `skills/decision-log`), then fix and go green; run the stress loop again.
5. Run the full check command and `scripts/tests/test-session-lib.sh`; update
   the template backlog (`docs/template-workspace-backlog.html`, grep IDs) with
   a new card or `Fixed:` note.

## Constraints already decided (do not re-litigate)

- Do not retry/loosen S8 to make it pass; exact-count + per-writer stay.
- Unique temp names are defense in depth, not a substitute for a correct lock.
- Keep the underlying-error diagnostics added in `e84a6ee`/`57939a9`.
- Portable: macOS bash 3.2 + BSD tools and Linux; no hard `flock` dependency
  unless a decision note justifies a fallback.
- Work on branch `work/session-lib-lock-race`; pushing `main` is the user's call.

## Read these first, in order

1. `work/session-lib-lock-race/README.md` (includes the external analysis)
2. `work/session-lib-lock-race/handoff.md` (top block)
3. `docs/operational-knowledge.md` — scan `## ` headings for shell/test traps
