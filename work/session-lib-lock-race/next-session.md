# Catchup prompt — Session-lib lock race (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED each rollover.
> History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

The lock fix is implemented and verified on branch
`work/session-lib-lock-race` (commit `df78d4c`). What is left is closing the item:
confirm the full check suite is green, then bring the branch to `main` (push and
PR are the user's call).

## Read these, in order

1. `work/session-lib-lock-race/handoff.md` (top block only)

## Do NOT reload

- `fix-proposal.md`, `decisions.md`, `prototype/`: the design is implemented.

## First actions

1. `scripts/context-budget.sh register --project session-lib-lock-race`
2. `scripts/inbox.sh list --project session-lib-lock-race`; handle pending entries first.
3. Full run-checks was green at the end of session 3 (48/48); re-run only if main moved.
4. Ask the user: merge locally into `main`, or open a PR. Do not push without being asked.
5. Optional: `/decision promote` the lock-primitive note to an ADR (decisions.md
   marks it "maybe").
6. Follow-up item `git-bash-support` (backlog L109) is not scaffolded yet.
