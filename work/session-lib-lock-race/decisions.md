# Decisions — session-lib-lock-race

## 2026-12-03 — Lock primitive for session_record_update
**Chose:** a regular lock file created with bash noclobber (`set -C`, O_CREAT|O_EXCL inside the shell) holding an owner line (real pid, ps start time, random); acquire = read back own line; unlock only if the line is ours; reclaim only when the owner is provably dead (ps), through an exclusive per-dead-owner claim file; never by age; unique per-owner temp; ownership re-check before the rename (`lock_lost`). Design and diagrams: `fix-proposal.md`.
**Because:** uutils mkdir 0.10.0 (Ubuntu 26.04) reports success when it loses the create race, granting the lock twice (S8 lost writes 16-22/30 in ubuntu:26.04; 0/30 with GNU mkdir). Bash's own O_EXCL create needs no external tool. The prototype passed every check on macOS and ubuntu:26.04.
**Rejected:** pin GNU mkdir on PATH — fixes one image, keeps age reclaim and unowned unlock; hard `flock` — absent on stock macOS; `ln` hard-link lock — trusts an external tool again, runner-up; python/perl helper — new runtime dependency; retry in S8 — hides the bug.
**Blast radius:** scripts/lib/session-lib.sh (`_session_record_lock/unlock`, `session_record_update`), scripts/tests/test-session-lib.sh (S8 kept; S10c/d/g2/i/o/p/r rewritten; N1-N9 added), retire SESSION_RECORD_LOCK_STALE_SECS.
**Promote?:** maybe — if the fix lands as proposed, it is a hard-to-reverse cross-platform locking choice.

## 2026-12-03 — ps is required; no ps means the write is refused
**Chose:** `ps` supporting `-o lstart= -p` is a declared dependency (check-dependencies.sh + runbook). If ps is unusable, the lock refuses (fails closed) rather than taking the lock without crash recovery.
**Because:** user decision. The workspace already relies on `ps -o lstart=` (session_owner_live, launch-next-session, context-budget, session-loop, plan). Human environments (macOS, desktop Linux, WSL) have it; making it explicit surfaces gaps (slim dev-container images lack procps) at setup instead of mid-write.
**Rejected:** take the lock with start=unknown and no auto-recovery — keeps slim containers writing but leaves a silent degraded mode.
**Blast radius:** session-lib.sh lock path, scripts/check-dependencies.sh, docs/runbooks/dependencies.md.
**Promote?:** no

## 2026-12-03 — Windows: WSL only for now
**Chose:** document WSL as the supported Windows path; mark Git Bash unsupported. Git Bash support is follow-up work item `git-bash-support`.
**Because:** nothing tests Windows (CI is ubuntu-latest only). Git Bash's ps lacks `-o lstart= -p`, so session-ownership checks are likely already broken there. WSL behaves like Linux.
**Rejected:** add a windows-latest CI job and fix Git Bash now — real scope, separate item; leave the docs as they are — they promise untested support.
**Blast radius:** docs/runbooks/dependencies.md (Windows section, OS detection line), docs/runbooks/README.md.
**Promote?:** no
