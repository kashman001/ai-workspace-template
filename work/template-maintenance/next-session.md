# Catchup prompt — template-maintenance (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover.
> Provenance lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## >>> START HERE <<< — First actions

**Mission.** None in flight: L147 (PR #123) and L148 (PR #125) are merged. Ask the user
which template backlog card to take next (`docs/template-workspace-backlog.html`, Open cards).

1. `scripts/context-budget.sh register --project template-maintenance`
2. `scripts/inbox.sh list --project template-maintenance`; handle pending entries first.
3. If session 33's checkpoint PR (branch `checkpoint/session-33`) is still open: check that
   `gh pr checks` shows the three secret-store jobs skipped and that the PR is mergeable
   (this confirms the ruleset accepts the light path), then confirm with the user before merging.

## Read these, in order

1. `work/template-maintenance/handoff.md` — top block only (TOP block = session 33).

## Do NOT reload

- `work/harness-unhobbling/`: closed (TADR-0017).
- Vendored skills: never edit in place; `sync-vendored-skills.sh` overwrites edits.

## State snapshot

- `main` = `46d6dc8` (PR #125). Bookkeeping-only changes now run a light path locally and in
  CI (`scripts/ci-change-scope.sh`). Untracked, not this item's:
  `work/harness-audit-scripts/`, `work/vendored-prompt-audit/`.
