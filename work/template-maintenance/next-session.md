# Catchup prompt — template-maintenance (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover.
> Provenance lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## >>> START HERE <<<

**Mission.** Watch PR #81 (`work/template-maintenance-home-repo`): Home Repo review,
registry rules, Done-when lines, cards M56 and L128. Report its CI; do not merge it.
After it merges, delete `backup/main-pre-reset-ceaadf6` and the worktree
`../ai-workspace-template-pr`. Then ask the user what to pick up. Open cards: **M56**
(design the consolidate-into-a-home-repo skill), **L105** (only if `test-jev.sh` goes
red). **L97** belongs to `work/workspace-board/`.

**No human in the loop:** report PR #81's state, run `checkpoint` and stop.

## Read these, in order

1. `work/template-maintenance/handoff.md` — top block only.

## Do NOT reload

- Vendored skills (`to-spec`, `to-tickets`, `triage`, `wayfinder`, `writing-for-agents`):
  not edited here; `sync-vendored-skills.sh` overwrites edits.
- Ledger numbering: the ledger has two blocks headed 30 (2026-11-27 and 2026-12-06).
  `check-ledger.py` accepts it. Don't renumber old blocks; the next block is 31.

## State snapshot

- Delivery is by PR only. Local `main` equals `origin/main`; the PR branch for the
  ledger/launcher is `work/template-maintenance-s30-rollover`.
- This Mac: `yt-dlp` and global `ccstatusline` installed; remove
  `~/.claude/settings.json.bak-statusline` when happy. MacBook to Mac mini Rex setup was
  unresolved (the MacBook's SSH agent hangs on `ssh-add -l`).

## First actions

1. `scripts/context-budget.sh register --project template-maintenance`
2. `scripts/inbox.sh list --project template-maintenance`; handle pending entries first (a pending `steer` overrides START HERE). Close each one you act on as `done` or `declined` with a note, and name it on the ledger's `Inbox:` line.
3. `gh pr view 81 --json state,statusCheckRollup`; report it. If it has merged: delete `backup/main-pre-reset-ceaadf6`, remove the worktree `../ai-workspace-template-pr`, and switch the checkout back to `main`.
