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

## Slice 1 — one session: driver, bind/stop markers, prompt-sent wiring, ignores
- Files: scripts/vscode-chat-session.sh (new), scripts/hooks/ide-session-hook-lib.sh (new),
  dispatcher calls (bind after the register block; EXIT trap in end mode; `ide_blocked` set
  where it blocks; lib sourced fail-open), `.github/hooks/context-budget-vscode.json`
  UserPromptSubmit, `.gitignore` + `scripts/lib/required-ignores.txt` work/*/.ide-session/.
- Tests added: A5, A7, A8, A9, A14, A21, A23 (markers), A24, P5 (chat deleted → `ended
  reason=chat_deleted`, exit 0 → quit_plain), env-leak scrub pin (A5m), plus the fake `code`.
- Suites: test-session-loop-vscode.sh 46/0 (20 red first); test-vendor-budget-hooks 180/0;
  test-context-budget-registry 337/0; test-turn-end-exit 5/0; test-precompact-hook 11/0;
  test-check-workspace-structure 30/0.
- Note: the bind registers `--runtime <row's measure-as>`; on the agent host that is
  copilot-cli (resolve_session coerces a session-state transcript anyway), so the owner
  key is copilot-cli-<sid> — the same key me_identity derives from COPILOT_AGENT_SESSION_ID.
