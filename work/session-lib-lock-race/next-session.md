# Catchup prompt — Session-lib lock race (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED each rollover.
> History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Land PR #73 (kashman001/ai-workspace-template): the owner-named noclobber lock
fix for `session_record_update`, already verified on macOS and ubuntu:26.04.
See CI through to green and address review comments. Merging is the user's call.
Never merge yourself.

## Read these, in order

1. `work/session-lib-lock-race/handoff.md` (top block only)
2. `gh pr view 73 --comments` and `gh pr checks 73`

## Do NOT reload

- `fix-proposal.md`, `decisions.md`, `prototype/`: the design is implemented and settled.

## State snapshot

Branch `work/session-lib-lock-race`, pushed, clean; PR #73 open against `main`.
At rollover: `secret-scan` passed; `run-checks` (ubuntu CI) and Sourcery pending.

## First actions

1. `scripts/context-budget.sh register --project session-lib-lock-race`
2. `scripts/inbox.sh list --project session-lib-lock-race` — handle every pending
   entry first; a pending `steer` overrides the steps below.
3. `gh pr checks 73`. If `run-checks` failed, read the log (`gh run view --log-failed`),
   reproduce locally or in `ubuntu:26.04` (`apt-get install jq procps`), fix, then push to the branch.
4. Triage review comments (Sourcery, human); fix the real ones, reply to the rest.
5. With nobody there: do steps 3–4, commit and push fixes to the PR branch, then
   stop. Tell the user the PR is ready for them to merge.
6. Optional, user-approved only: `/decision promote` the lock-primitive note to an
   ADR; scaffold follow-up item `git-bash-support` (backlog L109).
