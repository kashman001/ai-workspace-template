# Decisions — workspace-board

Tier-2 decision notes (skills/decision-log/SKILL.md). Append-only, newest last.

## 2026-11-15 — The board controls loops: start, stop, pause, and a cap-and-queue
**Chose:** Scope is (c): a status board with a "needs me" list (absorbs L97), plus commands to start, stop and pause loops across items. "Pause" means stop after the current session finishes, never mid-session. "Prioritise" means a cap and a queue: at most N loops run at once (default N = 4), and queued items start in the user's chosen order as running loops end.
**Because:** The user runs several items' loops unattended and wants one place to see and control them. A cap gives "prioritise" a concrete meaning and bounds machine and usage load.
**Rejected:** (a) read-only board — no control; (b) board plus "needs me" only — still one command per item to start or stop; per-item session budgets as the meaning of prioritise — `--max-sessions` already does that per loop; ordering the "needs me" list as the meaning — display only, kept as a display feature anyway.
**Blast radius:** New board command(s); `scripts/session-loop.sh` needs an on-demand pause-after-session; a queue store.
**Open requirement:** loops in different items share one git checkout (index, branch, working tree). With default N = 4, concurrent loops must not commit in the same checkout — the design session must settle a worktree per loop (or a per-checkout commit lock) before stage 2 ships.
**Promote?:** maybe — once the worktree/cap rule is settled.

## 2026-11-15 — A creating session only scaffolds; one owned by another item never owns the new one
**Chose:** Work items can be created by a free session (bound to no item) or by a session that owns another item. The creator scaffolds the backbone and records provenance (`Created by:` free session or `work/<parent>`, with why) — nothing more. A free session may register to the new item and become its owner, or hand off and exit. A session that owns another item never takes ownership of an item it creates; the new item's first owner is a fresh session or its loop. Starting the first loop stays a user action until the board's start command exists.
**Because:** Keeps one owner per session and one per item (`work/concurrent-sessions/decisions.md`, 2026-11-15), and stops the parent drifting into the child's work. Today nothing records where an item came from, the new item has no record until someone registers, and `launch-next-session.sh` from an agent shell only prints the command.
**Rejected:** Allow it after the creator rolls over or checkpoints its own item — a switch the provenance line can't show and the board can't track cleanly; allow owning both — breaks the one-owner assumption in `session-state.json`.
**Blast radius:** `skills/create-work-item/SKILL.md` README template (add `Created by:`); board rows show parent/child links and "created, not started"; first-ledger-block wording.
**Promote?:** maybe — with the cap-and-queue note.
