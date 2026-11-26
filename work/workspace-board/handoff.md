<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 5 (2026-11-26)

**Summary:** Ran node 14: a stage-1 code review (Standards + Spec sub-agents) of the diff since `de856fc`. The Spec reviewer found 0 blockers. Fixed the findings both reviewers raised, logged the rest for node 26, and committed (e10cb0c). Stopped at the hitl node 15. No human is in the loop, so the node-15 questions are in the launcher, unanswered.

**Repos worked on:** this template, branch `work/workspace-board`. main is untouched and nothing was pushed.

**What shipped:**
- `skills/create-work-item/SKILL.md` step 7 + verification and the `work/README.md` header now say to run `board.sh --write-readme`. They used to say to hand-edit a row, which the next regeneration would overwrite.
- `scripts/board.sh` has a new exit 3: jq or python3 is missing, or the page can't be written. A failing `plan.sh frontier` (no JSON array printed) or `fleet.sh dispatch-list` (exit 3) is now named on stderr instead of quietly counting nothing.
- `scripts/tests/test-board.sh`: new tests B15a and B15b, both seen to fail on the old board.sh. The suite is now marked `# run-checks: slow`.
- Node 14 Log lists the suggestions that were logged, not fixed.

**Decisions:** test-board.sh is marked slow instead of having its row builder rewritten (decisions.md, 2026-11-26).

**Current state:** test-board 98/0; `run-checks --fast` 36/0. Plan 01-board: 14/27 done. The frontier is `15-stage2-decisions` (hitl).

**Open questions:** the three node-15 questions, written out word for word in next-session.md.

**Next steps:** a person answers node 15, one question at a time. Then reconcile wave 6 (node 16) and start stage 2 (node 17).

**Suggested skills:** `grilling` (one question at a time), `plan` (reconcile node 16).

**Key files:** `work/workspace-board/plans/01-board/nodes/14-review-stage1.md`, `.../15-stage2-decisions.md`, `scripts/board.sh`.

Learnings:
- `plan.sh frontier` exits 1 on an empty frontier, and `fleet.sh dispatch-list` exits 1 while a generation is open. Neither is a failure, so a caller must not treat non-zero as an error. (Recorded in board.sh comments.)
- `plan.sh note` appends to plan.md "Not yet specified" and takes the whole argument list as the note. It never writes a node's Log. Write a node's Log by hand.

Inbox: none closed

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
