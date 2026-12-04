<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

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
