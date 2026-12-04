# Catchup prompt — Session-lib lock race (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED each rollover.
> History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Implement the accepted lock fix in `scripts/lib/session-lib.sh` test-first:
noclobber lock file with owner line, owner-checked unlock, dead-owner-only
reclaim via claim file, unique temps, pre-rename `lock_lost` check; `ps`
required (refuse when unusable). Design: `fix-proposal.md`.

## Read these, in order

1. `work/session-lib-lock-race/decisions.md`
2. `work/session-lib-lock-race/fix-proposal.md` (§2 protocol, §4 tests)
3. `work/session-lib-lock-race/prototype/proto-lib.sh` (working sketch; line 2
   sources the lib by absolute path)

## Do NOT reload

- Root cause — settled (handoff top block): uutils mkdir non-atomic; stat,
  stale reclaim, and shared `$$` ruled out as cause.
- Windows / ps questions — decided in `decisions.md`.

## State snapshot

Branch `work/session-lib-lock-race`; session work committed. No lock code
changed. Docker Desktop was started; Linux repro: `docker run ubuntu:26.04`
with `apt-get install jq procps`, harnesses in `prototype/` (`s8.sh` etc.).

## First actions

1. `scripts/context-budget.sh register --project session-lib-lock-race`
2. `scripts/inbox.sh list --project session-lib-lock-race` — handle every
   pending entry first; a pending `steer` overrides the steps below.
3. Add tests N1 (mkdir-shadow S8), N3, N4, then N2, N5–N9 to
   `scripts/tests/test-session-lib.sh`; see each red on current code.
4. Implement the protocol; rewrite S10c/d/g2/i/o/p/r per `fix-proposal.md` §4;
   add `ps`,`sed`,`sh` to S11's PATH list; `no_leftovers` rejects `.lock.reap.*`.
   Remove `SESSION_RECORD_LOCK_STALE_SECS` from the header.
5. Add `ps -o lstart= -p` check to `scripts/check-dependencies.sh` + runbook.
6. Green on macOS (S8 loop 200×) and in ubuntu:26.04; full `scripts/run-checks.sh`
   (test-doc-consistency may react to the runbook Windows edit).
7. Update `docs/template-workspace-backlog.html` (new card or `Fixed:`); add a
   card for git-bash-support.
