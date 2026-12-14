# Handoff archive — machine-switch-sync

Older ledger blocks moved out of handoff.md, newest on top.

# Session Handoff — 2026-12-13 (session 1: design, plan, Tasks 1–4 built and tested)

Brainstormed multi-machine use: user works one item at a time across laptop + desktop;
`work/<user>/<computer>/<item>` was rejected (forks the item). Picked a session-start
sync warning plus a leave check in the stop doors; Windows handled as WSL. Spec + plan
committed on `feat/machine-switch-sync` (worktree `.claude/worktrees/machine-switch-sync`),
rebased onto origin/main (local main was 38 behind). Built sync-check.sh (S1–S9),
register wiring (R1–R3), skill/CONTEXT/docs edits, backlog L138, VS Code auto-approve
rule. macOS + Linux (C.UTF-8, POSIX) suites green; run-checks 55/2 → copilot fixed,
check-dependencies pre-existing. Session hit context WARN before the final review; this
work item was created afterwards so `session-loop.sh` can continue it. Next: final review.
