# Catchup prompt — Git Bash support (paste into a new agent session)

We're resuming git-bash-support. Works in any runtime (Claude Code, Codex,
Gemini, OpenCode) — all read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** Forward-only, and REPLACED
> at each rollover: it holds what to do next, still-binding constraints, and
> pointers — never session history. Past-tense provenance lives in
> `handoff.md` (the append-only ledger). Convention:
> docs/work-directory-conventions.md.

## >>> START HERE <<<

Objective: make the workspace scripts a tested, supported platform under Git
Bash on Windows.

1. Wait for work/session-lib-lock-race to land (it changes the lock to use
   `ps` and bash noclobber) — check `scripts/board.sh`.
2. Add a `windows-latest` job (shell: Git Bash) to `.github/workflows/checks.yml`
   on a branch; push and collect the failing suites. Pushing is the user's call —
   ask first.
3. Triage each failure; start with owner liveness (`ps -o lstart= -p`).

## Constraints already decided (do not re-litigate)

- Until this item lands, Windows support is WSL only (runbooks say so).
- `ps` with `-o lstart= -p` is a required dependency on macOS/Linux; a Git Bash
  equivalent must give the same pid + start-time identity.

## Read these first, in order

1. `work/git-bash-support/README.md`
2. `work/session-lib-lock-race/decisions.md` (ps + Windows notes)
