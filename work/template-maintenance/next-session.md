# Catchup prompt — template-maintenance (paste into a new agent session)

> **This file is the LAUNCHER.** Forward-only, REPLACED at each rollover.
> Provenance lives in `handoff.md`. Convention: docs/work-directory-conventions.md.

## >>> START HERE <<<

**Mission.** None queued. Ask the user what to pick up. Open cards: **M56** (design
the consolidate-into-a-home-repo skill), **L129** (`onboard-repo.sh` falls back to the
workspace root for a missing repo), **L130** (`plan.sh sync` can report success with
stale state), **L105** (`test-jev.sh` stub start; act only if it goes red, starting
from its `did not start: …` line). **L97** belongs to `work/workspace-board/`, so
don't work on it here.

**No human in the loop:** do not pick new work; run `checkpoint` and stop.

## Read these, in order

1. `work/template-maintenance/handoff.md` — top block only.

## Do NOT reload

- Vendored skills (`to-spec`, `to-tickets`, `triage`, `wayfinder`, `writing-for-agents`):
  not edited here; `sync-vendored-skills.sh` overwrites edits.
- Ledger numbering: the ledger has two blocks headed 30 (2026-11-27 and 2026-12-06).
  `check-ledger.py` accepts it. Don't renumber old blocks; the next block is 31.
- The Home Repo review (PRs #81, #82, #83) is merged; its Sourcery comments are
  triaged. Cards M56, L129 and L130 hold what is left.

## State snapshot

- Delivery is by PR only. `main` is clean and equals `origin/main`; only `main`
  exists locally.
- This Mac: `yt-dlp` and global `ccstatusline` installed; remove
  `~/.claude/settings.json.bak-statusline` when happy. MacBook to Mac mini Rex setup
  works (key login that bypasses a stuck SSH agent; `docs/operational-knowledge.md`).

## First actions

1. `scripts/context-budget.sh register --project template-maintenance`
2. `scripts/inbox.sh list --project template-maintenance`; handle pending entries first (a pending `steer` overrides START HERE). Close each one you act on as `done` or `declined` with a note, and name it on the ledger's `Inbox:` line.
3. Ask the user for the next card or task.
