<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 4 (2026-11-26)

**Summary:** Executed plan 01-board waves 4–5 (nodes 10–13). Stage 1 is functionally complete: `board.sh --html`, skills/docs wiring, L97 archived, `work/README.md` table now generated. Rolled over at WARN (124K) before node 14, a heavy review unit.

**Shipped (branch `work/workspace-board`, not pushed):** 57d8924 node 10 (`--html [<path>]`, default `tmp/board.html`, kit page; test-board 96/0), 90e67b0 reconcile w4, 7c9ef27 node 12 (subagent-built, verified: checkpoint/session-rollover point at the item `**Status:**` line + `--write-readme`; CONTEXT.md/docs index; L97 → archive, new cards L106–L108; H1 subtitles + README cutover), 9b22789 reconcile w5 (`run-checks --fast` 37/0).

**Decisions:** `decisions.md` 2026-11-26 — `--html` default path `tmp/board.html`. Node-12 commit trailer: test-board.sh left unmarked (runs in `--fast`).

**Current state:** frontier `14-review-stage1`, then `15-stage2-decisions` (hitl). plan.md note: test-board.sh takes 50–86s inside `--fast` — node 14 decides speed-up vs `# run-checks: slow`.

**Open questions:** none new; node 15 holds the stage-2 questions.

**Suggested skills:** `code-review` (node 14), `plans` (reconcile).

**Key files:** `scripts/board.sh`, `scripts/tests/test-board.sh`, `plans/01-board/nodes/14-review-stage1.md`, `15-stage2-decisions.md`.

Learnings:
- zsh does not word-split `$P` — `P="--project x"; plan.sh … $P` fails; use `P=--project=x`.
- Headless Chrome `--screenshot` on `file://…/tmp/board.html` is a cheap eyeball check for a figure-less kit page.

Inbox: none closed

# Session Handoff — 3 (2026-11-26)

**Summary:** Executed plan 01-board waves 1–3 (nodes 01–09). `scripts/board.sh` now prints item, needs-me, inbox, loop, owner, plan, created-by and status columns, with `--json`, `--needs-me` and `--write-readme`; test-board 84/0. Rolled over proactively at 117K at the wave-3 boundary.

**Shipped (branch `work/workspace-board`, not pushed):** 56b56b5 node 01 (`**Status:**` lines in 25 READMEs + create-work-item template), 7d9fc39 node 02 (tracer), 3391686 reconcile w1, 9c77206 nodes 04–06, b17f46c reconcile w2, 68a5495 nodes 08–09. Work nodes were built by subagents test-first; each verified on disk (tests under bash and /bin/bash; run-checks 48/0 in wave 1).

**Decisions:** `decisions.md` 2026-11-26 — liveness reuse via `session_owner_live`; plan selection rule + deferred README cutover.

**Current state:** frontier `10-html`. `work/README.md` has `board:begin/end items` markers but the table is still hand-kept (cutover in node 12). Plan notes (`plan.md` → Notes) queue three items for node 12: plan.sh `plans --json` unknown-status bug (needs a backlog card), H1 subtitles for context-decay and template-maintenance before cutover, fleet.sh text parsing fragility.

**Open questions:** none for the user yet; node 15 (hitl) holds the stage-2 questions.

**Suggested skills:** `tdd`, `plans` (reconcile), `writing-for-agents` (node 12 skill edits).

**Key files:** `scripts/board.sh`, `scripts/tests/test-board.sh`, `work/workspace-board/spec.md`, `plans/01-board/`.

Learnings:
- `git add a b ignored-path` errors on the ignored path but still stages the others — a following `&&` step (e.g. `git reset`) then never runs.

Inbox: none closed
