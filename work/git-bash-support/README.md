# Git Bash support — run the workspace scripts on Windows without WSL

**Status:** Scaffolded — not started

Created by: session-lib-lock-race session 2 — the user chose "WSL only" for Windows now (runbooks updated) and asked for this follow-up to make Git Bash a tested, supported platform.

Governing skill(s): `diagnosing-bugs` for each breakage found, `tdd` for fixes.

**Start here:** `next-session.md` (catch-up launcher) → `handoff.md`
(session ledger, top block).

## What this is

The runbook once said the `scripts/*.sh` run under Git Bash; nothing tested it
(CI is `ubuntu-latest` only) and it is now documented as unsupported. This item
adds Windows CI under Git Bash, fixes what breaks, and restores Git Bash to the
runbook once the suites pass.

## Known or suspected breakage (unverified)

- Git Bash's `ps` (MSYS) lacks `-o lstart= -p`. The workspace requires it
  (`session_owner_live` in `scripts/lib/session-lib.sh`, `launch-next-session.sh`,
  `context-budget.sh`, `session-loop.sh`, `plan.sh`, and the session-record lock
  after work/session-lib-lock-race). Needs a portable owner-liveness source
  (e.g. `/proc/<pid>` under MSYS, or `ps -W`/`tasklist`), decided in `decisions.md`.
- MSYS pids differ from Windows pids — liveness checks must use one namespace.
- Renaming over a file another program holds open can fail on Windows
  (editors, antivirus), which affects every temp+`mv` writer.
- Bash noclobber (`set -C`) exclusive create under MSYS: expected to map to an
  exclusive Windows create, unverified.
- CRLF checkouts (`core.autocrlf`) can break bash scripts.

## Success criteria

1. A `windows-latest` CI job runs `scripts/run-checks.sh` under Git Bash.
2. Every suite passes there, or a suite is explicitly skipped on Git Bash with
   a recorded reason.
3. `docs/runbooks/dependencies.md` documents Git Bash as supported again, with
   its install steps; `check-dependencies.sh` detects an unusable `ps`.

## Files

- `next-session.md` — forward launcher (what to do next). REPLACED each rollover.
- `handoff.md` — session ledger (what happened). APPEND newest-on-top; archive
  to `handoff-archive.md` when it exceeds the two most recent sessions.
