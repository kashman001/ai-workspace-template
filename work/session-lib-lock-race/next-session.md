# Catchup prompt — Session-lib lock race (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED each rollover.
> History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

PR #74 (kashman001/ai-workspace-template), branch
`work/session-lib-lock-hardening`: the follow-up to merged #73. Position:
every Sourcery finding is fixed or answered, CI is green on `3373136`, and the
PR is waiting on the user to merge. Never merge it yourself.

## Read these, in order

1. `work/session-lib-lock-race/handoff.md` (top block only)
2. `gh pr view 74 --json state,mergedAt` and any PR #74 comments newer than `3373136`

## Do NOT reload

- `fix-proposal.md`, `decisions.md`, `prototype/`: the design is settled.
- The 8 Sourcery threads on #74 (all replied) and #73's threads.

## State snapshot

Branch `work/session-lib-lock-hardening`, clean and pushed. Suite 189/189 on
macOS and Linux; run-checks 48/48. Backlog M55 is already updated.

## First actions

1. `scripts/context-budget.sh register --project session-lib-lock-race`
2. `scripts/inbox.sh list --project session-lib-lock-race`. Handle every pending
   entry first; a pending `steer` overrides the steps below.
3. If #74 is merged: on local `main`, run `git pull`, delete the branch, and
   close out the work item (`checkpoint`). Pushing `main` is the user's call.
4. If new review comments arrived: triage each one (`tdd` for real ones),
   run the suite on macOS and 3x in `ubuntu:26.04`, then `scripts/run-checks.sh`.
   Push and reply on each thread.
5. Otherwise, tell the user #74 is ready to merge, then stop.
