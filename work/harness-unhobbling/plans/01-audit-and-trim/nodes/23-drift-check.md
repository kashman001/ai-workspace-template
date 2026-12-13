---
id: 23-drift-check
title: Recurring drift check (incl. the Q5 wrapper check), wired so it runs without being remembered
status: done
kind: work
wave: 5
blocked_by: [20-reconcile-w4]
sessions: [5]
---

## Goal

Make drift detection recurring, so it runs without anyone remembering it. Extend `scripts/check-drift.sh` (already in CI and weekly) with check classes for the kinds of drift `findings.md` found most: the Q5 wrapper-restates-steps check from G2 (fold it in if G2 placed it elsewhere), a figure copied across files that should point at one canonical home (thresholds, the session floor), skill names and `/commands` that don't resolve, and counts in docs that don't match disk — keep only the ones that can be checked mechanically with few false positives. Each new class has a test under `scripts/tests/` seen to fail on a planted bad case. Update the script's header and `docs/workspace-structure.md` → scripts entry. Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.

From G2 (PR #101): the wrapper check is already class 6 in `check-drift.sh` (test D8). `WRAPPER_MAX_LINES=8` only because `to-spec`, `wayfinder`, `create-work-item` wrappers have 7-line bodies: thin those (move to-spec/wayfinder's Claude-only tracker notes into their skills, vendor-neutral), then lower the cap toward Q5's 2–3 lines. Also: A19c in `scripts/tests/test-session-loop-vscode.sh:407` counts drivers host-wide (`ps -eo args= | grep -c`), so concurrent agents' check runs fail it — don't misread it as your regression.

## Acceptance

- [ ] New check classes in `scripts/check-drift.sh`, each with a test seen to fail on a bad case
- [ ] Clean run on today's tree, or the remaining hits logged as follow-ups
- [ ] Docs describing the check updated
- [ ] One PR open against `main` from `origin/main`, `Decision:` trailer, URL in the Log

## Log
- s5 · started, tier standard
- s5-h · PR #104 (14 files, +215 −81): check-drift class 7 (copied WARN/STOP NNNK vs context-budget.env; "session floor … NNK" vs context-budget.md), class 8 (backticked /name with no command or skill; SLASH_ALLOW for runtime built-ins, with reasons). Rejected: prose counts (per-claim rules would drift), bare skill names (only vendored misses), dead md links (no real hits). WRAPPER_MAX_LINES 8 → 4; to-spec, to-tickets, wayfinder, create-work-item wrappers → 2-line pointers (notes already in the adapted skills' provenance comments; no workspace.patch). workspace-structure.md/.html check-drift entries updated (classes 5–8).
- s5-h · fail-then-pass: D8b/D9/D10 vs origin/main script 53/12, vs new 65/0; two mutation tests fail as expected; planted real-tree drift → 3 DRIFT lines, reverted → rc 0. run-checks 54/2 → check-drift caught the agent's own doc wording (fixed), check-dependencies host; vscode suite passed.
- s5-h · proposed low cards: SLASH_ALLOW is hand-kept (new built-ins raise DRIFT by design); classes 7/8 are single-line (a figure wrapped across lines is missed); no shellcheck on this host
- s5 · verified: PR #104 base main at 96ff4c1, 14 files in scope, Decision: line present; re-ran on the branch: check-drift rc 0, planted "WARN at 150K" in zoom-model → DRIFT line, test-check-drift 65/0.
- s5 · done
