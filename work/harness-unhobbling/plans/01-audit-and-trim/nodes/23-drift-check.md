---
id: 23-drift-check
title: Recurring drift check (incl. the Q5 wrapper check), wired so it runs without being remembered
status: todo
kind: work
wave: 5
blocked_by: [20-reconcile-w4]
sessions: []
---

## Goal

Make drift detection recurring, so it runs without anyone remembering it. Extend `scripts/check-drift.sh` (already in CI and weekly) with check classes for the kinds of drift `findings.md` found most: the Q5 wrapper-restates-steps check from G2 (fold it in if G2 placed it elsewhere), a figure copied across files that should point at one canonical home (thresholds, the session floor), skill names and `/commands` that don't resolve, and counts in docs that don't match disk — keep only the ones that can be checked mechanically with few false positives. Each new class has a test under `scripts/tests/` seen to fail on a planted bad case. Update the script's header and `docs/workspace-structure.md` → scripts entry. Land it as one small PR to `main`: work in an isolated worktree on a branch `fix/hu-<group>` cut from `origin/main` (not from `work/harness-unhobbling`), commit with a `Decision:` trailer naming the rule applied (vendor-neutral, Q-answer), push, open the PR, and put its URL in the Log. Never merge it; the user merges.

## Acceptance

- [ ] New check classes in `scripts/check-drift.sh`, each with a test seen to fail on a bad case
- [ ] Clean run on today's tree, or the remaining hits logged as follow-ups
- [ ] Docs describing the check updated
- [ ] One PR open against `main` from `origin/main`, `Decision:` trailer, URL in the Log

## Log
