---
id: 14-review-stage1
title: Run code-review on the stage 1 work since de856fc; fix the findings
status: done
kind: work
wave: 6
blocked_by: [13-reconcile-w5]
sessions: [5]
---

## Goal

Review the stage 1 diff since `de856fc` against standards and `work/workspace-board/spec.md` (S1–S16) with `skills/code-review/SKILL.md`; fix the findings. Added beyond the skill's single end review because stage 2 waits on the user and stage 1 ships on its own.

## Acceptance

- [x] Review run
- [x] Every blocker fixed; each suggestion fixed or logged
- [x] The item's checks pass (`scripts/run-checks.sh --fast`, `scripts/tests/test-board.sh`)

## Log
- s5 · started, tier standard
- s5 · Review run: Standards + Spec sub-agents. Spec found 0 blockers.
  - Fixed (raised by both axes): create-work-item step 7, its verification line, and the work/README.md header still said to hand-edit a table row. They now say to run `board.sh --write-readme`.
  - Fixed: board.sh exit codes. New exit 3 when jq or python3 (--html) is missing or the page can't be written. mkdir no longer reuses exit 1, and the bare `exit` is gone.
  - Fixed: when plan.sh frontier or fleet.sh dispatch-list fails, board.sh now names it on stderr instead of quietly counting nothing. Frontier counts as failed only when it prints no JSON array, because an empty frontier exits 1. dispatch-list counts as failed only on exit 3, because exit 1 means a generation is open.
  - Fixed: the help line range, and the test header now covers S13.
  - Added tests B15a and B15b. Both fail against HEAD's board.sh.
  - test-board.sh is now marked slow (decisions.md).
  - Logged for node 26, not fixed:
    - no `--check` preflight and no board SKILL.md (the CLI contract asks for them; the spec doesn't);
    - no die() helper;
    - the Status / Created-by regex is repeated 3 times;
    - row_json builds every column (Divergent Change);
    - needs-me entries are carried as newline-joined JSON text;
    - the loop and pause JSON is built by string interpolation;
    - the kind list is spelled out 4 times;
    - the pause pointer is the item folder, not session-state.json or the launcher;
    - --write-readme drops git-ignored items (matches the README preamble, but isn't in the spec);
    - items created before session records existed, whose Status says done, show `created, not started`.
  - Verified: test-board 98/0, run-checks --fast 36/0.
- s5 · done
