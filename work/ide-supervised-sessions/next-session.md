# Catchup prompt — ide-supervised-sessions (paste into a new agent session)

> LAUNCHER: forward-only, replaced each rollover. History is in handoff.md.

## >>> START HERE <<<

PR #86 (branch `deliver/main-s02`, worktree `.claude/worktrees/agent-a1c6c755d1763b2ea`) is open,
CI green, live L2 passed. Two reviews found real problems. Fix them before asking for merge.

1. `scripts/context-budget.sh register --project ide-supervised-sessions`; `scripts/inbox.sh list --project ide-supervised-sessions`.
2. Read `work/ide-supervised-sessions/review-findings.md`. Fix items 1–4 test-first in the worktree
   (each: failing test, then fix), then the nits worth doing (5–7). Merge `main` into the branch first.
3. Run the warranted suites locally (test-session-loop-vscode, test-copilot-wrapper,
   test-copilot-allow-hook, test-session-loop, test-launch-next-session, test-emit-mode,
   test-vendor-budget-hooks, test-doc-consistency, check-workspace-structure). Push the branch
   (the user approved pushing deliver/main-s02 and the PR); watch CI.
4. Post a short PR comment summarising the review findings and fixes. Ask the user first: it is
   outward-facing.
5. Then ask the user about: the extension question (s2 recommendation: no extension now; if
   remote support matters, first find why hooks don't run remotely); cleanup of
   ~/Developer/experiments/ide-chain-live (scratch clone), the stopped Dev Container, and the worktree.

## Constraints (do not re-litigate)
- Scope: VS Code Copilot Chat agent mode, local window. Remote windows (WSL, Dev Container,
  SSH, serve-web) documented unsupported (decisions.md s2).
- D1–D5 and the env-leak guard as in decisions.md. Never push `main`, merge PRs, or delete branches.
- Run only warranted suites locally; CI runs the full set.

## Read first
1. work/ide-supervised-sessions/review-findings.md
2. work/ide-supervised-sessions/decisions.md
3. work/ide-supervised-sessions/handoff.md (top block)
