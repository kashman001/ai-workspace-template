# Catchup prompt — Session-lib lock race (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED each rollover.
> History lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Land PR #74 (kashman001/ai-workspace-template), branch
`work/session-lib-lock-hardening`: the follow-up to the merged #73. Position:
code pushed and CI green; Sourcery's 8 findings on #74 are untriaged. Merging
is the user's call. Never merge yourself.

## Read these, in order

1. `work/session-lib-lock-race/handoff.md` (top block only)
2. `gh api repos/kashman001/ai-workspace-template/pulls/74/comments` (the 8 Sourcery findings)
3. `scripts/lib/session-lib.sh` lines 40–175 (header + lock code)

## Do NOT reload

- `fix-proposal.md`, `decisions.md`, `prototype/`: the base design is settled and merged.
- #73's threads: every finding there is answered.

## State snapshot

Branch `work/session-lib-lock-hardening`, clean and pushed (`d6847e8`).
Previous session's first read of the 8 findings (verify each, don't trust it):
- **High, L145, empty-lock reclaim race:** the creator can write and accept its owner line between the reclaimer's empty re-read and its `rm`. This is real. One fix idea: `mv` the empty lock aside to a unique name (rename is atomic), then check that the moved file is empty. If it isn't, the lock was live, so put it back with a noclobber-style relink, or refuse.
- **Med, L136, unreadable lock treated as empty:** real. Count a lock as empty only when `[ ! -s "$lock" ]`, not when the read fails.
- **Med, L92, `-` namespace on both sides:** if `readlink` fails, `-` matches `-`. Possible fix: treat `-` as unknown on Linux, where `/proc` exists.
- **Med, L92, remote host with a matching hostname and namespace:** this was already possible under v1. Likely reply-only.
- **Med, L102, crashed v1 writer stranded during the upgrade:** a deliberate fail-safe trade-off. Likely reply-only.
- **Med, L358, N13c `< 5 s` can flake:** loosen it to `<= 5`, or give N13 a longer wait.
- **Med, L358, 2 s threshold untested:** add a check that the empty lock is still present after about 1.5 s.
- **Med, L416, N11/N12 don't assert the lock's path:** add `assert_contains "$REC.lock"`.

## First actions

1. `scripts/context-budget.sh register --project session-lib-lock-race`
2. `scripts/inbox.sh list --project session-lib-lock-race`. Handle every pending
   entry first; a pending `steer` overrides the steps below.
3. Triage the 8 findings. For each real one, write a failing test first, then fix it,
   using the `tdd` skill. Run `bash scripts/tests/test-session-lib.sh` on macOS and 3x in
   `ubuntu:26.04` (`apt-get install jq procps`), then `scripts/run-checks.sh`.
4. Commit and push to `work/session-lib-lock-hardening`. Reply on every #74 thread:
   say where it was fixed, or why it wasn't. Update the backlog card M55 in
   `docs/template-workspace-backlog-archive.html` if the fix changes it.
5. With nobody there: do steps 3–4, wait for CI and Sourcery's re-review, handle
   anything new once, then stop and tell the user #74 is ready to merge.
