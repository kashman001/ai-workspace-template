# Catchup prompt — Trust Pyramid Review (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover.
> What happened is in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Build the four backlog cards still open from this review, one PR per card, in
this order: **M59, L152, L153, L154**. Position: 0 of 4 done (M58 came before
them, PR #136). The user asked for this on 2026-12-22 and is away.

## Read these, in order

1. The card: `grep -n -A7 'id="M59"' docs/template-workspace-backlog.html`
   (its **Fix** line is the spec).
2. Its section in `work/trust-pyramid-review/findings.md`: B = M59, C = L152,
   D = L153, F = L154.
3. `git show fix/m58-mechanical-gotchas --stat`: the pattern for a check, the
   suite that makes it fail, the docs lines and the backlog move.

## >>> START HERE <<<

1. `scripts/context-budget.sh register --project trust-pyramid-review`
2. `scripts/inbox.sh list --project trust-pyramid-review`. Handle every pending
   entry first. A pending `steer` overrides this block: change your work to
   match, and the next launcher you write.
3. For each card, in order:
   - `git fetch`. If the previous card's PR is merged, cut the new worktree from
     `origin/main`; otherwise cut it from the previous card's branch
     (`fix/m58-mechanical-gotchas` for M59). Worktree
     `.claude/worktrees/<id>`, branch `fix/<id>-<slug>`.
   - Build it test-first. A new check counts only once seen to fail on a bad case.
   - Move the card to the archive with a `Fixed:` line, add the change-log row,
     update the scorecard and date; `scripts/check-backlog-counts.sh` must pass.
   - Verify with `scripts/run-checks.sh --all`, with `WORKSPACE_SESSION_*` and
     `WORKSPACE_ROOT` unset. It is slow one by one: feed `--all --list` to
     `xargs -P 4`, one log per check.
   - Commit (`Fix <ID>: …`, with a `Decision:` line), push, open a PR with
     `--base main`. If it is stacked, name the PR it sits on in the body.
     Wait for CI and fix what is red.
   - `scripts/context-budget.sh record --label "<ID> shipped"`; roll over at WARN
     without asking, `--loop-mode handsoff`.
4. After L154: set the README status to closed, update this item's row in
   `work/README.md` by hand, write the ledger block, and stop through
   `checkpoint`. The closing message lists the PRs in merge order.

## With nobody there

- **Do not merge any PR**, and do not delete branches or worktrees. Merging and
  cleanup are the user's.
- Follow the card's Fix as written. Where it leaves a choice, take the smaller
  option and record the rejected one in `work/trust-pyramid-review/decisions.md`.
- If a card needs a decision only the user can make, write the question in the
  ledger block, leave that card open, and go on to the next one.

## Constraints

- Never edit `scripts/` or hook settings in the main checkout: the live
  supervisor runs from it. This matters most for L154 (`session-loop.sh`) and
  M59 (hooks). Work-item files are edited in the main checkout, on branch
  `work/trust-pyramid-review-closeout` (PR #135); if that is merged, start a new
  `work/` branch from `origin/main`.
- M59: test the guard with command strings only. Never run `secret.sh get` or
  `security … -w`.
- Never renumber backlog IDs (L19 and L20 are each used twice; leave them).

## Do NOT reload

- The talk and `source-notes.md`: every verdict is settled.
- `scripts/board.sh --write-readme`: it drops two rows PR #134 restored.

## State snapshot

- Open PRs: #135 (this bookkeeping), #136 (M58, CI green). Neither merged.
- Main checkout on `work/trust-pyramid-review-closeout`; nothing uncommitted.
