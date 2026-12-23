# Catchup prompt — Trust Pyramid Review (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover.
> What happened is in `handoff.md`. Convention: docs/work-directory-conventions.md.

## Mission

Build the backlog cards still open from this review, one PR per card, in this
order: **L152, L153, L154**. Position: 1 of 4 done (M58 is PR #136, M59 is PR
#137), L152 half built. The user asked for this on 2026-12-22 and is away.

## Read these, in order

1. The card: `grep -n -A7 'id="L152"' docs/template-workspace-backlog.html`
   (its **Fix** line is the spec).
2. Its section in `work/trust-pyramid-review/findings.md`: C = L152,
   D = L153, F = L154.
3. `git show fix/m59-secret-read-guard --stat`: the pattern for the suite, the
   docs lines and the backlog move. Do not print the whole diff.

## >>> START HERE <<<

1. `scripts/context-budget.sh register --project trust-pyramid-review`
2. `scripts/inbox.sh list --project trust-pyramid-review`. Handle every pending
   entry first. A pending `steer` overrides this block: change your work to
   match, and the next launcher you write.
3. **Finish L152 first**, in the existing worktree `.claude/worktrees/l152`
   (uncommitted draft; review it with `git diff`). None of its suites has run.
   - See the new cases fail: `git stash` is shared between worktrees, so instead
     run the edited suites in a scratch copy with the four `scripts/check-*`
     files taken from `HEAD`. Suites: `test-check-drift.sh`,
     `test-check-skill-descriptions.sh`, `test-check-workspace-structure.sh`,
     `test-run-checks.sh` (they are independent: run them in parallel), plus
     `test-check-ledger.py`. Then see them pass on the draft.
   - Still to do: the "dead doc paths" wording in `docs/workspace-structure.md`
     (tree and table) gains dead links, then `scripts/build-guide-html.sh`; the
     card move. Then verify, commit and PR as below; the PR sits on #137.
4. For each card, in order:
   - `git fetch`. If the previous card's PR is merged, cut the new worktree from
     `origin/main`; otherwise cut it from the previous card's branch
     (`fix/m59-secret-read-guard` for L152). Worktree
     `.claude/worktrees/<id>`, branch `fix/<id>-<slug>`.
   - Build it test-first. A new check counts only once seen to fail on a bad case.
   - Move the card to the archive with a `Fixed:` line, add the change-log row,
     update the scorecard and date; `scripts/check-backlog-counts.sh` must pass.
     `.tmp/backlog-build/ed.py` `resolve()` does this (now 19 open, 199 resolved;
     L152 makes it 18 and 200).
   - Verify with `scripts/run-checks.sh --all`, with `WORKSPACE_SESSION_*` and
     `WORKSPACE_ROOT` unset. From the worktree, in the background:
     `bash <main checkout>/.tmp/backlog-build/all.sh <log dir>` (6 at a time,
     about 8 minutes, prints every non-zero result). `test-secret-live.sh` rc 77
     is its opt-in skip.
   - Commit (`Fix <ID>: …`, with a `Decision:` line), push, open a PR with
     `--base main`. If it is stacked, name the PR it sits on in the body.
     Wait for CI and fix what is red.
   - `scripts/context-budget.sh record --label "<ID> shipped"`; roll over at WARN
     without asking, `--loop-mode handsoff`.
5. After L154: set the README status to closed, update this item's row in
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
  hooks. Work-item files are edited in the main checkout, on branch
  `work/trust-pyramid-review-closeout` (PR #135); if that is merged, start a new
  `work/` branch from `origin/main`.
- Never run `secret.sh get` or `security … -w`, in a test either.
- Never renumber backlog IDs (L19 and L20 are each used twice; leave them).

## Do NOT reload

- The talk and `source-notes.md`: every verdict is settled.
- `scripts/board.sh --write-readme`: it drops two rows PR #134 restored.

## State snapshot

- Open PRs: #135 (this bookkeeping), #136 (M58), #137 (M59, sits on #136). CI
  green on #136 and #137. None merged.
- Uncommitted: the L152 draft in `.claude/worktrees/l152`. Main checkout is on
  `work/trust-pyramid-review-closeout`, nothing uncommitted.
