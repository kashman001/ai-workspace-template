<!--
Effort-level spec for work/workspace-board/ — distinct from root SPEC.md
(product-level Z0). Convention: docs/agents/issue-tracker.md → "Spec conventions".
-->

# Spec — Workspace Board

Status: draft            <!-- draft | in-review | approved -->
Approved-by: —           <!-- who signed off; set when Status: approved -->
Date: 2026-11-26
Spec-of-record: —

Decisions behind this spec: `decisions.md` (2026-11-15 ×2, 2026-11-26 ×5).
Triage label: `ready-for-agent`.

## Problem Statement

The user runs several work items' session loops unattended, often overnight,
and has no single place to see them. To learn what is going on they open each
item's `session-state.json`, run `plan.sh plans`, run `fleet.sh dispatch-list`
once per item and check each `inbox/` folder by hand. The one overview,
`work/README.md`, is a hand-kept table that drifts. Nothing answers "which
items have a live session, which have a loop running, and what is waiting on
me?" (backlog card L97). Starting, stopping or pausing loops is one command per
item, and nothing limits how many run at once, even though they all share one
git checkout.

## Solution

One command, `scripts/board.sh`, gives one row per work item: its status, the
live owner session and whether a loop is running, its plan and position, and
what needs the user. It prints to the terminal, regenerates the
`work/README.md` table, and writes a static HTML page. Stage 1 only reads.
Stage 2, which ships after stage 1 is in use, adds verbs to start, stop and
pause loops across items with a cap (default 4) and a queue. Each loop it
starts runs in its own git worktree, `.worktrees/loop-<item>/`.

## Requirements

Stable IDs: never renumber; strike through retired items. Tickets cite them as
`Spec: S3`. **Stage 1 = S1–S16, stage 2 = S17–S26.**

### Stage 1 — the read-only board

- **S1** — As the user, I want `board.sh` to print one row per work item
  directory under `work/`, so that every item is listed without my keeping a
  list.
- **S2** — As the user, I want a **status** column showing the item's one-line
  status, so that I know where each item stands at a glance.
- **S3** — As the user, I want each item's status read from a `**Status:** …`
  line in `work/<item>/README.md`, with `—` shown when the line is missing, so
  that status has one source of truth that sessions already edit.
- **S4** — As the user, I want an **owner** column showing the live owner
  session (runtime and seq) or `none`, with liveness checked, not read, so
  that a crashed session never shows as live.
- **S5** — As the user, I want a **loop** column (`y`/`n`) based on whether
  the chain supervisor process is alive, so that a stale supervisor pid left
  in the record does not count as a running loop.
- **S6** — As the user, I want a **plan** column showing the bound or single
  open plan with its wave, done/total and blocked counts (`closed` or `—`
  otherwise), so that I can see progress without running `plan.sh`.
- **S7** — As the user, I want a **needs me** column counting exactly three
  sources: hitl frontier nodes, loops paused in interactive mode that nobody
  resumed (the record's last launch is `mode: interactive`, no live owner,
  no live supervisor, chain not closed), and BLOCKED / NEEDS_CONTEXT subagent
  returns, so that my morning check after overnight loops shows only what
  waits on me (L97). Open dispatches and inbox entries are not in it.
- **S7a** — As the user, I want a separate **inbox** column with the item's
  pending inbox count, so that I can see steers waiting for the owner without
  mistaking them for my own to-dos.
- **S8** — As the user, I want `board.sh --needs-me` to list each needs-me
  entry with a pointer (node path, dispatch record, inbox file), so that I
  can go straight to it.
- **S9** — As the user, I want rows that need me sorted first and items with a
  live loop next, so that the important rows are at the top.
- **S10** — As the user, I want items created but never started (no session
  record, or seq 0) marked `created, not started`, and the parent shown from
  the README's `Created by:` line, so that I can see where new items came from
  and which have yet to run.
- **S11** — As an agent or script, I want `board.sh --json` to give the same
  rows as JSON, so that tests and other tools can read the board without
  parsing a table.
- **S12** — As the user, I want `board.sh --write-readme` to regenerate the
  table in `work/README.md` from item READMEs (name, one-line purpose,
  status), leaving out live columns and keeping the hand-written preamble,
  so that the committed index stops drifting.
- **S13** — As the user, I want `board.sh --html <path>` (default a
  gitignored path) to write a static page on the docs/kit with all columns
  and the needs-me list, so that a 26-row board is easy to scan.
- **S14** — As the user, I want stage 1 never to write any file but its
  chosen outputs, so that running it while loops run is always safe.
- **S15** — As a maintainer, I want a one-time migration that copies each
  item's current status from the `work/README.md` table into a
  `**Status:**` line in that item's README, and the `create-work-item`
  README template to carry `**Status:**` and `Created by:` lines, so that the
  sources exist before the table is generated.
- **S16** — As a maintainer, I want `checkpoint` and `session-rollover` to
  update the item's `**Status:**` line instead of the `work/README.md` row,
  and L97 resolved in the backlog with a `Fixed:` note pointing here, so that
  the new source is maintained and the card closes.

### Stage 2 — loop control (after stage 1 is in use)

- **S17** — As the user, I want `board.sh start <item>` to start that item's
  session loop in `.worktrees/loop-<item>/` on its own branch, so that
  concurrent loops never share an index, branch or working tree.
- **S18** — As the user, I want the loop's coordination state
  (`session-state.json`, the context-budget registry, the inbox) to resolve
  to the main checkout from inside the loop worktree, so that the board and
  helpers see the loop no matter where it runs.
- **S19** — As the user, I want the plan column to read the plan from the
  loop's worktree while a loop runs there, so that position is current and
  not the main checkout's stale copy.
- **S20** — As the user, I want `board.sh stop <item>` to end the loop now
  (supervisor and current child), so that I can halt a runaway loop.
- **S21** — As the user, I want `board.sh pause <item>` to end the loop after
  its current session finishes, never mid-session, so that no session's work
  is cut off.
- **S22** — As the user, I want at most N loops running at once (default 4,
  changed with `board.sh cap <N>`), so that machine and usage load stay
  bounded.
- **S23** — As the user, I want `board.sh start` beyond the cap to queue the
  item, and `board.sh queue` to show and reorder the queue, so that items
  start in my chosen order.
- **S24** — As the user, I want the next queued item to start when a running
  loop ends, so that the queue drains without me.
- **S25** — As the user, I want the board to show a loop worktree's branch
  and how many commits it is ahead of `main`, so that I know what is waiting
  to be merged back. Merging and pushing stay my call.
- **S26** — As the user, I want `start` refused for an item whose loop is
  already running (anywhere) or whose worktree has uncommitted changes, so
  that the one-loop-per-item rule holds.

## Implementation Decisions

- **One new module, `board.sh`,** holding every verb; the outputs are
  renderers over one row model. It reuses `session_owner_live` and the
  supervisor liveness check from session-lib, `plan.sh` for plan status and
  frontier (JSON forms), the dispatch records via `fleet.sh dispatch-list
  --project` once per item (only BLOCKED / NEEDS_CONTEXT returns count), and
  inbox counts by listing `work/<item>/inbox/` (the folder format,
  concurrent-sessions decisions 2026-11-17). It does not re-implement any of
  them.
- **Row model** (the `--json` contract):
  `{item, status, purpose, created_by, started, owner:{live, runtime, seq}|null,
  loop:{live, worktree, branch, ahead}|null, plan:{slug, state, wave, total_waves,
  done, total, blocked}|null, needs_me:{hitl, unresumed_pause, blocked_returns,
  entries:[{kind, pointer}]}, inbox}`.
  The stage 2 fields (`worktree`, `branch`, `ahead`) are null in stage 1.
- **Status source** is the `**Status:**` line in each item README
  (decisions 2026-11-26). Purpose comes from the README's H1 subtitle, the
  text after `—` (or the first paragraph when there is none).
- **Legacy single-file plans** (`plans/*.md` in older items) are not read; the
  plan column shows `—` for those items.
- **`work/README.md` regeneration** rewrites only a marked block around the
  table (begin/end markers, same pattern as the launcher's position block);
  the preamble stays hand-written.
- **HTML output** uses the docs/kit (`kit.css`/`kit.js`, per
  `docs/kit/AUTHORING.md`) and goes to a gitignored default path.
- **Stage 2 pause** needs a new on-demand pause-after-session in
  `session-loop.sh`: a flag the supervisor reads between children, ending
  the chain with a new verdict. Stop sends TERM, which the loop already
  handles as a signal death, not a verdict.
- **Stage 2 worktrees** follow the S11 helper pattern
  (`.worktrees/` is already gitignored); the branch is `loop/<item>`.
- **Cap and queue state** is machine-local coordination state under the main
  checkout, gitignored like `.context-budget/`.

## Testing Decisions

- **One seam:** the `board.sh` command (agreed with the user, s2). Tests
  assert on external behaviour only: `--json` rows, the `--needs-me` list,
  the regenerated README block and the presence of the HTML page's sections,
  never on internals.
- **Stage 1:** a new `scripts/tests/test-board.sh` builds a throwaway fixture
  workspace with items in every state: live owner, dead owner, stale
  supervisor pid, open plan with a hitl frontier, closed plan, an
  unresumed interactive pause, BLOCKED and NEEDS_CONTEXT dispatch returns,
  an open dispatch (must NOT count as needs-me), pending inbox files (inbox
  column only), no session record, missing `**Status:**`. It is seen to fail before the code exists, and is seen to
  change when a fixture loop starts or stops or a hitl node appears (README
  success criterion).
- **Stage 2:** `test-board.sh` drives `start/stop/pause/cap/queue` with a stub
  runtime and real temp git worktrees.
- **Prior art:** `test-plan.sh` and `test-inbox.sh` (fixture workspaces),
  `test-session-loop.sh` (stub runtime, supervisor), `test-session-lib.sh`
  (liveness).
- `run-checks.sh` picks up the new test.

## Non-goals

- Changing the one-owner / one-loop-per-item rule
  (concurrent-sessions decisions 2026-11-15).
- An external tracker, or any UI beyond terminal, README table and static HTML.
- Merging or pushing loop branches; that stays the user's call.
- Reading legacy single-file plans.
- A "something died" check for open (crashed) dispatches; the user wants
  that as a separate check, not in needs-me (L97 grill, template-maintenance
  s29). Noted for a backlog card.
- Stage 1 writing any other item's files, beyond the S15 one-time migration
  and the S16 skill edits.

## Further Notes

- **Open for stage 2, to settle before its tickets:** what starts the next
  queued loop when one ends (S24), whether that is a hook at loop exit or a
  foreground `board.sh run` scheduler, and how it gets a terminal (relates to
  `launch-next-session.sh`'s terminal handling). Also whether a paused or
  stopped loop's worktree is kept or removed.
- `.worktrees/loop-<item>/` sits beside the S11 `.worktrees/helper-<item>/`;
  one loop per item means the name cannot collide.
- When stage 1 lands, promote the cap-and-queue and worktree notes to a TADR
  once stage 2 ships (decisions.md `Promote?: maybe`).
