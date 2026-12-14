<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 2 (2026-12-13): final review, fixes, merged; item closed

**Summary.** Rebased onto origin/main (backlog card L138→**L142**; origin took L138–L141). Fresh
Opus whole-branch review: 3 Important + 4 Minor; all fixed test-first (user asked for the minors too):
fetch bounded at 10s by a portable watchdog, register writes its record before the fetch, hook
runtimes relay the `sync:` line via their envelopes, never-pushed named branches report AHEAD,
`core.sshCommand` kept, work/ warning on every exit, real remote name read. Merged locally into
`main` (91569ae) after merging origin/main 5defb38. Also fixed **L133** (linux-suites `--init`; A28
116/116) and **L143** (check-dependencies false MISSING on an absolute `core.hooksPath`, `-ef` compare).

**State.** Branch + worktree removed. Suites: macOS run-checks green on merged main except
check-dependencies (fixed after, L143); Linux C.UTF-8/POSIX green on the branch except A28 (fixed, L133).
Delivered as a PR from a deliver branch (user's request).

**Open.** Codex SessionStart honouring `additionalContext` is unverified live.

**Key files.** `scripts/sync-check.sh`, `scripts/hooks/context-budget-hook.sh`,
`scripts/tests/test-sync-check.sh`, spec/plan under `docs/superpowers/`.

**Suggested skills.** None — item complete.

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
