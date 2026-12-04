<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 5 (2026-12-04): #74 review fixed and merged; work item closed

The user merged #74 at 2026-12-04T12:54Z (`4c06751`). Local `main` pulled;
branch `work/session-lib-lock-hardening` deleted. Work item done; stop door.

Triaged Sourcery's 8 findings on PR #74; fixed 6 in commit `3373136`, replied
on all 8 threads:
- High (empty-lock reclaim race): reclaim renames the empty lock aside and
  renames it back if an owner line arrived; a lock naming this writer counts
  as held. (Before, the pre-rename `lock_lost` check already fenced the
  creator, so the old harm was a spurious refusal, not a lost update.)
- Unreadable lock read as empty: empty is now by size (`! -s`).
- `-` namespace: on Linux a failed readlink is `?`, never judged.
- Tests: N13 budget 10 s / check <= 4 s; N17 (lock kept at 1.8 s); N11f and
  N12g assert the lock path; N15, N16, N18 and N19 are new.
Reply-only: same-host-name remote machines (one machine per checkout) and
a stranded v1 lock (deliberate fail-safe). Sourcery saved both as repo
rules; no new findings. Backlog M55 updated.

Verified: N15, N16 and N18(-) red on the old lib. N19, N17 (threshold 25
polls), N11f/N12g (path dropped) and N18(?) each turned red under a
mutation run. Suite 189/189 on macOS and 3x in ubuntu:26.04; run-checks
48/48; CI green on `3373136`.

Gotcha: an empty-lock reclaim takes about 2.4 s on macOS, not 2 s, because
each poll costs about 0.06 s. Timing tests must allow for that.
Suggested skills: none — item closed.
Learnings: before rating a race, look for a downstream fence such as
`lock_lost`. It can turn a "lost update" into a refused write.
Inbox: none closed

# Session Handoff — 4 (2026-12-04): #73 merged; review hardening in PR #74

The user merged PR #73 at 2026-12-04T05:54Z, together with Copilot's fix commit
`8aad26a` (ps normalized with `LC_ALL=C TZ=UTC0`, `.gitignore` covering lock,
claims and temps, reclaim budget enforced, work index refreshed).

The user approved fixing the open Sourcery findings A–D on a new branch,
`work/session-lib-lock-hardening` (commit `993a561`), PR #74:
- A: owner line `v2 <host> <pidns> <pid> <rnd> <start>`; dead only when host
  and PID namespace match; a line of another version (v1) is never judged.
- B: a legacy `.lock` directory is kept and named in the timeout.
- C: `docs/context-budget.md` lock paragraph corrected.
- D: an empty lock seen empty for 2 s straight is reclaimed through the claim
  `<record>.lock.reap.empty`.
E–H (orphaned mv, PID reuse within one lstart second, stranded claim, symlink
swap) not fixed; reasons replied on each #73 thread. Backlog M55 (resolved,
archived).

Verified: N11–N14 added. N11-v1, N12 and N13 fail on the old lib. N11-v2
fails with the namespace check removed (mutation run, restored after). Suite
160/160 on macOS and 3x in ubuntu:26.04; s8.sh OK; run-checks 48/48.

Gotcha: the new suite against the old lib runs for minutes. The old code
can't parse `v2` fixtures, so every dead-owner case waits out its 15 s
timeout; that's slow, not hung.
PR #74: CI green (run-checks, secret-scan); Sourcery raised 8 new findings,
not yet triaged — the successor's job (see next-session.md). Rolled over at
WARN, hands-off (user away).

Suggested skills: superpowers:receiving-code-review, tdd.
Learnings: a check-then-rm on a shared path (empty-lock reclaim) reopens the
race the claim was meant to close — Sourcery's High on #74.
Inbox: none closed

# Session Handoff — 3 (2026-12-03): fix implemented, green on macOS and Linux

Implemented the accepted protocol in `scripts/lib/session-lib.sh` (commit
`df78d4c`): noclobber lock file with owner line, owner-checked unlock,
dead-owner-only reclaim via claim file, per-owner temps, pre-rename
`lock_lost`, `lock_unavailable` when ps cannot identify the writer.
`SESSION_RECORD_LOCK_STALE_SECS` retired from the header.

Tests: N1–N9 added and each seen red on the old code (N8/N9 partly, as
predicted); N10 (ps unusable) added and seen red by disabling the guard.
S10 rewritten: live-owner lock files instead of directories; age reclaim
(S10c/d) and file-at-lock-path (S10o–q) removed; S10i/r shadow
`_session_excl_create`. S11 PATH gains ps, sed, sh, dirname.

Verified: suite 124/124, 5× on macOS bash 3.2 and 5× in ubuntu:26.04
(uutils mkdir 0.10.0, bash 5.3.9); S8 shape (`prototype/s8.sh LIB 20 3`)
200/200 macOS, 100/100 Linux; shadow/dead variants 40/40 each.
`scripts/run-checks.sh` 47/48 before the doc fix; test-doc-consistency then
green (codes added to docs/context-budget.md; a local named `verdict` was
renamed because the checker scrapes `verdict <word>`). Re-run after the
rename and the backlog edit: `scripts/run-checks.sh` 48/48 green.

Also: `ps -o lstart= -p` check in `scripts/check-dependencies.sh` (seen to
fail with a fake ps) + runbook row and `procps` in the apt line. Backlog:
M54 (resolved, archived) and L109 (Git Bash, open).

Gotchas: `read -r x < f 2>/dev/null` still prints when f vanishes (the
redirection fails before 2>/dev/null applies) — write `2>/dev/null < f`.
`prototype/s8.sh` takes `LIB N W` (not a mode). One early suite run hung
once and was not reproduced in 15+ later runs.

PR: #73 opened (branch pushed by the user's request); at rollover CI
`run-checks` and Sourcery were pending, `secret-scan` passed.

Learnings: `prototype/s8.sh` signature is `LIB N W` — passing a mode word
gave zero increments and a false "OK" (caught, rerun).
Inbox: none closed
