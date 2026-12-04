<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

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

# Session Handoff — 2 (2026-12-03): root cause characterized, fix proposed

Root cause (high confidence): on Ubuntu 26.04 CI, `/usr/bin/mkdir` is uutils
coreutils 0.10.0, whose plain `mkdir` is not atomic: exists() check → mkdir(2)
→ on error, `is_dir()` ⇒ exit 0. Two racers both "win" the lock dir.
Upstream fix after 0.10.0: uutils commit bf423f38 (2026-08-17). BSD/GNU mkdir
are a bare mkdir(2), so macOS never reproduces.

Evidence (docker ubuntu:26.04, scratch harness s8.sh = S8 shape, 3x20):
- uutils mkdir: S8 lost increments 22/30 and 16/30 runs; captured error
  `mv: cannot stat '<rec>.tmp.<pid>': No such file or directory`, plus
  filter_empty / filter_invalid refusals (two writers in the critical section).
- Same image, PATH-shadowed `gnumkdir`: 30/30 OK.
- Two concurrent `mkdir` of one dir: uutils both succeed 298/300; raw
  os.mkdir 0/300. macOS: s8.sh 20/20 OK.
- `stat -f%m` on uutils errors with empty stdout; the `-c%Y` fallback is clean
  (ruled out). Stale reclaim ruled out for CI runs (whole suite 5s < 10s
  window), but it remains a latent bug (no owner check). The rmdir trace did
  not exist at the failing commits (added in e84a6ee).
Shared `.tmp.$$` shapes the symptom (loud ENOENT vs silent lost update), not
the cause. Unconditional unlock `rmdir` can cascade a breach.

Fix proposal (Fable subagent): `fix-proposal.md` — lock becomes a regular
file created by bash noclobber (`set -C`, O_CREAT|O_EXCL in the shell, no
coreutils) holding an owner line (real pid + ps start time + random); unlock
only if the line is ours; reclaim only when owner provably dead (ps), via an
exclusive per-dead-owner claim file; never by age; unique temp per owner;
pre-rename ownership re-check (`lock_lost`). Prototype in `prototype/`
(sources the real lib, absolute path in proto-lib.sh line 2).
Prototype verified: macOS (s8 20/20, mkdir-shadow 20/20, dead-owner 10/10,
crash+paused-owner ok); ubuntu:26.04 uutils (excl race 300/300 single winner,
s8 3x20 30/30, 6x30 5/5, dead-owner reclaim 10/10, crash recovery <1s,
paused live owner kept its lock). Current lib same container: 19/30 LOST.
Open decision: no usable `ps` → refuse vs take lock with start=unknown.
User decisions (see `decisions.md`): fix design accepted as proposed; `ps`
required, lock refuses when ps unusable; Windows = WSL only (runbooks edited);
follow-up item `work/git-bash-support/` scaffolded. Ops-knowledge bullet added
(uutils on Ubuntu 26.04). No lock code changed yet.
Learnings: inserting a ledger block by matching the first `# Session Handoff`
text hits the PURPOSE comment — anchor on `\n# Session Handoff`.
Suggested skills: tdd, decision-log.
Inbox: none closed

