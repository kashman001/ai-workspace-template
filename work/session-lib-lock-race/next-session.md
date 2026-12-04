# Catchup prompt — Session-lib lock race (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED each rollover.
> History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Land PR #74 (kashman001/ai-workspace-template), branch
`work/session-lib-lock-hardening`: the follow-up to the merged #73 that fixes
review findings A–D (PID-namespace check, empty-lock reclaim, legacy-dir
message, docs). See CI through to green and handle review comments. Merging is
the user's call. Never merge yourself.

## Read these, in order

1. `work/session-lib-lock-race/handoff.md` (top block only)
2. `gh pr view 74 --comments` and `gh pr checks 74`

## Do NOT reload

- `fix-proposal.md`, `decisions.md`, `prototype/`: the base design is settled and merged.

## First actions

1. `scripts/context-budget.sh register --project session-lib-lock-race`
2. `scripts/inbox.sh list --project session-lib-lock-race`; handle pending entries first.
3. `gh pr checks 74`. If `run-checks` failed: `gh run view --log-failed`, reproduce
   (macOS, or `ubuntu:26.04` with `apt-get install jq procps`), fix, push.
4. Triage new Sourcery/Copilot comments on #74: fix the real ones, reply to the rest.
5. Then stop and tell the user #74 is ready to merge.
6. Optional, user-approved only: `/decision promote` the lock-primitive note to
   an ADR; start follow-up item `git-bash-support` (backlog L109).
