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

## 2026-11-26 — Board rows show status, owner + loop, plan + position, needs me
**Chose:** Four columns: status; live owner session and loop running (y/n), from `session-state.json` checked with `session_owner_live`; bound/open plan with wave and done/blocked counts, from `plan.sh`; needs me — hitl frontier nodes, BLOCKED returns, open dispatches (`fleet.sh dispatch-list` per item) and pending inbox entries. L97 resolves through this item. Decided with the user in session 2.
**Rejected:** a narrower row without needs me — that is L97's whole point.
**Promote?:** no

## 2026-11-26 — Three outputs: terminal, regenerated work/README.md, static HTML
**Chose:** The board prints to the terminal, regenerates the `work/README.md` table (ending hand edits; live columns stay out of the committed file), and writes a gitignored static HTML page on the docs/kit. Decided with the user in session 2.
**Rejected:** terminal only (README keeps drifting); terminal + one of the two (user wanted both).
**Promote?:** no

## 2026-11-26 — Each item's status lives in a `**Status:**` line in its own README
**Chose:** `work/<item>/README.md` carries a `**Status:** …` line; checkpoint and session-rollover update it there instead of the table row. A one-time migration copies today's table statuses in; a missing line shows `—`. Decided with the user in session 2.
**Because:** Once `work/README.md` is generated it cannot also be the status source.
**Rejected:** a field in `session-state.json` (6 items have none; runtime state, not prose); keeping the table hand-kept and rewriting only other columns (two sources of truth).
**Promote?:** no

## 2026-11-26 — Stage 2 runs each loop in its own worktree, `.worktrees/loop-<item>/`
**Chose:** A board-started loop runs in `.worktrees/loop-<item>/` (`<item>` = the work item's directory name) on its own branch; coordination state already resolves to the main checkout via git's common dir. The user merges each branch back (push/merge of main stays theirs). Settles the open requirement in the 2026-11-15 cap-and-queue note. Decided with the user in session 2.
**Rejected:** a commit lock on the shared checkout — loops still see each other's uncommitted edits and a stray `git add -A` sweeps another loop's files; deferring the choice to stage 2.
**Promote?:** maybe — TADR together with the cap-and-queue note once stage 2 ships.

## 2026-11-26 — Needs me = hitl nodes, unresumed interactive pauses, BLOCKED/NEEDS_CONTEXT returns
**Chose:** The needs-me column (L97) counts only three sources: hitl frontier nodes, loops paused in interactive mode that nobody resumed, and BLOCKED / NEEDS_CONTEXT subagent returns. Pending inbox entries get their own column. Revises the "Board rows" note above. Decided with the user in session 2, from their answers in the template-maintenance s29 L97 grill (inbox steer 20261126T153129Z-c8ccc5eb-9c96).
**Because:** The view is for the morning check after overnight loops. Open dispatches are mostly crash noise and belong in a separate "something died" check; inbox entries are addressed to the item's owner, not to the person.
**Rejected:** the five-source list in the "Board rows" note (adds open dispatches and inbox); dropping the inbox count from the board entirely.
**Promote?:** no

## 2026-11-26 — board.sh checks loop liveness through `session_owner_live`
**Chose:** The chain supervisor block (`{pid, pid_start}`) goes through session-lib's `session_owner_live` — the same `kill -0` + start-time check `session-loop.sh`'s `supervisor_live` does. In `--json`, `owner`/`loop` are `null` when the record has no such block and `{live:false, …}` when a dead block exists. Session 3, node 02.
**Because:** `supervisor_live` lives in `session-loop.sh`, which can't be sourced; the spec forbids re-implementing liveness.
**Rejected:** copying `supervisor_live` into board.sh (a second liveness rule); moving it into session-lib now (out of node scope — worth doing if a third caller appears).
**Promote?:** no

## 2026-11-26 — Plan column picks one plan per item; regeneration waits for the stage 1 wrap-up
**Chose:** The plan column shows `error` if any of an item's plans fails to load, else the bound open plan (`chain.plan`), else the latest open, else the latest closed (`closed`). `created_by` is the `work/<parent>` token from `Created by:`, else the text before ` — `. `--write-readme` ships with its markers in `work/README.md` but the table is not regenerated until node 12, after the two subtitle-less READMEs get H1 subtitles. Session 3, nodes 04–06.
**Because:** Regeneration rewrites every purpose cell (to H1 subtitles) and sorts rows; doing it before the READMEs are tidied would commit two paragraph-long cells.
**Rejected:** showing every open plan in one cell (unreadable); regenerating the table now.
**Promote?:** no

## 2026-11-26 — `board.sh --html` defaults to `tmp/board.html`
**Chose:** The default page path is `tmp/board.html` under the workspace root (`tmp/` is already git-ignored as scratch); an explicit `<path>` may be anywhere, and every link on the page (kit, item READMEs, needs-me pointers) is computed relative to the page's folder. `--html` with another output flag exits 2. Session 4, node 10.
**Because:** Reuses an existing ignore rule, so the template's `.gitignore` doesn't grow for one generated file; relative links keep `check-links.sh` meaningful wherever the page is written.
**Rejected:** a new `.board/` directory with its own `.gitignore` line; absolute `file://` links (pass anywhere, break when the workspace moves).
**Promote?:** no

## 2026-11-26 — test-board.sh is marked `# run-checks: slow`
**Chose:** Mark the suite slow, so `run-checks --fast` (pre-commit) skips it; the full `run-checks.sh`, reconcile nodes and every node that touches board.sh run it directly. Session 5, node 14.
**Because:** It takes ~50–65s — ~30 board.sh runs over a 26-item sandbox, each forking plan.sh per open plan and jq per row. Cutting that means batching the per-item plan.sh/jq forks in board.sh itself, a rewrite of the row builder that the review didn't otherwise call for. Eight sibling suites already carry the marker for the same reason.
**Rejected:** speeding it up now (a row-builder rewrite during a review node); splitting it into fast/slow halves (two files that share one sandbox).
**Promote?:** no
