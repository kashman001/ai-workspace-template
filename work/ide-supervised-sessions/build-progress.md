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

## Slice 2 — a chain: the launcher stages the driver
- launch-next-session.sh: the `--emit` refusal for copilot-vscode is gone; under --emit the
  command is `scripts/vscode-chat-session.sh <item> <n> <prompt>`, attended stays `code chat
  -r -m agent`. Runtime from the owner: a copilot/copilot-cli owner whose session id is the
  one in work/<item>/.ide-session/bound.json is a VS Code chat → copilot-vscode.
- Tests added: A1, A2 (a–d), A3, A4, A16. Flipped: test-launch-next-session R2 (now R2a/b,
  stages the driver), test-emit-mode E4d/E4e.
- Suites: test-session-loop-vscode 62/0 (10 red first); test-launch-next-session 197/0;
  test-emit-mode 50/0.
- A4b deviates from design.html: `.session.runtime` is copilot-cli, not copilot-vscode
  (Tier-2 note in decisions.md).

## Slice 3 — robust endings
- No product change needed: slice 1's driver already implements rules b–g. Tests added:
  A10 (+A10f: a pending permission.requested is named `approval=pending` in the idle line),
  A11, A12, A13, A15, A17, A22 (on the copilot shim — the row that acts on the agent host).
- They passed on first run; a mutation (rule c disabled) turned A11 red, so the suite
  does discriminate.
- Suites: test-session-loop-vscode 87/0.

## Slice 4 — modes and lifetime
- session-loop.sh: when the staged command is the driver, no watchdog alarm, and the driver
  runs in the background under `wait` so a TERM/HUP to the supervisor is handled at once
  (a foreground child defers bash's trap until it exits); the driver sees the supervisor
  gone at its next poll, exits 143 and removes its markers.
- Tests added: A6, A18, A19 (+A19f: exits within 3 s — red on the old supervisor, it waited
  the driver's 60 s idle), A20 (red on the old supervisor: page=unidentified).
- Suites: test-session-loop-vscode 99/0; test-session-loop 176/0; test-session-loop-notify 11/0.
- Ctrl-C: a background job ignores SIGINT, so INT ends the supervisor (130, EXIT trap clears
  chain.supervisor) and the driver follows within one poll — consistent with L9; live-unverified.

## Slice 6 — session-scoped approval and heartbeat (D2)
- Commit c977780. New `.github/hooks/ide-session.json` (preToolUse, all tools) →
  `scripts/hooks/ide-session-pretool-hook.sh`: for the chat named by a bound.json only, touch
  bound.json (heartbeat, read by the driver's idle rule) and, when work/<item>/context-budget.env
  sets IDE_SESSION_APPROVE=all, print `{"permissionDecision":"allow",…}` (P7's form). Inherited
  env does not count; User settings untouched.
- Tests added: A26 (a–f), A27. Red with the hook absent (7 fails), green with it.
- Suites: test-session-loop-vscode 106/0.
- Open: how Copilot combines two preToolUse answers (workspace-scripts.json allow + ours
  silent, or both allow) is not probed; both only ever say allow or nothing.

## Slice 7 — the VS Code row's turn-end action (D5, P3)
- Adapter action `block` (stdout `{decision:"block",reason}`, exit 0, no signal) replaces
  `block-stderr` on the copilot-vscode row; `ide_blocked` now set only where a block prints.
- Tests: test-vendor-budget-hooks T11e–f4 (A28; 5 red first), fixture vscode-stop-stop regenerated
  (the only fixture that changed). Docs: context-budget.md adapter row, explainer step 6.
  Backlog: M57 added as Resolved in the archive; scorecard 10/178/5/0/6; change-log row.
- Suites: test-vendor-budget-hooks 183/0; test-session-loop-vscode 106/0; test-doc-consistency 17/0.

## Slice 8 (repo side) — docs, support matrix, backlog
- docs/context-budget.md: gate-table row (`runtime_path_unsupported` no longer covers
  copilot-vscode --emit); new "VS Code chats in a chain" section (driver, codes, knobs,
  approval opt-in, setup incl. Dock start); support matrix per coordinator (macOS local
  window supported; Linux desktop untested; WSL/Dev Container/SSH unsupported per P11/P12;
  `code serve-web` unsupported/unverified, P15 pending). session-loop.sh header line.
- Backlog: Open L131 (live acceptance pending), change-log row, scorecard 11/178/5/0/6.
- Test portability: A19 uses `ps -eo args=` (POSIX), not `ps -axo`.
- Final local run (all parallel): session-loop-vscode 106/0 (78 s), session-loop 176/0,
  session-loop-notify 11/0, launch-next-session 197/0, emit-mode 50/0, vendor-budget-hooks
  183/0, context-budget-registry 337/0, turn-end-exit 5/0, doc-consistency 17/0,
  check-workspace-structure 30/0, copilot-allow-hook 25/0.
- Not run (not mine): Docker Linux suites, live L1–L10, WSL/Linux probes.
