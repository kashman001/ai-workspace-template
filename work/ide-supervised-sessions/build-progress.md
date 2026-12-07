# Build progress — ide-supervised-sessions (branch deliver/main-s02)

Build subagent's running log; one entry per slice. Order: 5, 1, 2, 3, 4, 6, 7, 8 (repo-side).
Branch base: local main 744ccf7 (the worktree HEAD 0c9f55a lacked the design files; fast-forwarded).

## Slice 5 — prompt-sent wiring for the copilot row
- Commit: see `git log --grep 'slice 5'`
- Change: `.github/hooks/context-budget.json` gains `userPromptSubmitted` → copilot shim (the
  dispatcher already treats an unknown event of a register=hook row as register-only).
- Tests added (scripts/tests/test-session-loop-vscode.sh): W1 (wiring), W2/W3 (an agent-host
  chat fired through both configs registers once, as copilot-cli; the copilot-vscode row
  stands down — P14 ownership pin). A23's marker half lands with slice 1.
- Suites: test-session-loop-vscode.sh 3/0 (W1 red first); test-vendor-budget-hooks.sh 180/0.
