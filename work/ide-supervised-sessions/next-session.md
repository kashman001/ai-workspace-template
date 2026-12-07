# Catchup prompt — ide-supervised-sessions (paste into a new agent session)

We're resuming ide-supervised-sessions. Works in any runtime (Claude Code, Codex, Gemini,
OpenCode); all of them read `CONTEXT.md` via their entrypoint.

> **This file is the LAUNCHER (catch-up prompt).** It looks forward only and is REPLACED
> at each rollover. It holds what to do next, the constraints that still bind, and
> pointers, never session history. Past-tense provenance lives in `handoff.md`, the
> append-only ledger. Convention: docs/work-directory-conventions.md.

## >>> START HERE <<<

Phase 0 probes are DONE (s1). Results and gate status are at the bottom of `feasibility.md`.
The user does not need to be present to dispatch the build.

1. `scripts/context-budget.sh register --project ide-supervised-sessions`; then
   `scripts/inbox.sh list --project ide-supervised-sessions`.
2. Read `feasibility.md` § "Live probe results" and `decisions.md`. These override
   design.html wherever they differ. Key deltas:
   - Chats run on the Copilot CLI agent host. The log is
     `~/.copilot/session-state/<sid>/events.jsonl` and hooks are camelCase (CLI format).
   - Identity is `COPILOT_AGENT_SESSION_ID`. `VSCODE_TARGET_SESSION_LOG` does not exist,
     so use the bound-file fallback.
   - The env-leak guard needs both layers: Dock-start in the docs, and the driver scrubs
     the env.
   - Stop blocks only with stdout `{"decision":"block",...}`. Exit 2 is broken, so
     slice 7 is in.
   - Hook `permissionDecision:"allow"` works (D2). A stall is a `permission.requested`
     with no `permission.completed`.
   - One agentStop per run. Overlapping chats are not cancelled.
   - Open for the build: which committed hook config runs in agent-host chats
     (context-budget.json vs context-budget-vscode.json).
3. Dispatch the Opus build subagent (model: opus). Brief it with design.html §7 (test
   spec) and §9 (slices), amended by the deltas above. It works TDD on a
   `deliver/main-sNN` branch and does not push. It runs only the suites that are
   warranted, e.g. test-session-loop.sh, test-launch-next-session.sh, and the new tests.
4. Verify its work on disk (sub-agent summaries are hints). Then live-run acceptance:
   two chained sessions with `--runtime copilot-vscode`, first in interactive (Enter)
   mode. The user must be present for that.
5. With the user present (user's request, s1), run the remaining probes and record
   them in feasibility.md. They can run alongside the build.
   - P5: wire the sessionEnd hook via a temporary `.github/hooks/zz-ide-probe.json`.
     Re-create it as in s1 (see feasibility.md P3/P7): CLI format, a script OUTSIDE the
     workspace, acting only on tagged chats. Then finish a chat, start one over it,
     delete one, and close the window. Record whether sessionEnd fires and its `reason`.
   - P11/P12 via a container (proxy): a real Linux desktop or WSL needs those machines.
     The closest proxy on this Mac is a VS Code **Dev Container**: the window stays on
     macOS, while the workspace, terminal and (probably) the agent host and hooks run in
     Linux. That is the same shape as Remote-WSL. Repeat P1(a) and P2 from the
     container's terminal. Check where hooks run (`uname` in the probe hook) and where
     events.jsonl lands. Copilot sign-in inside the container may need the user.
     Label the results "Linux via Dev Container (proxy)". Real WSL and a Linux desktop
     stay unverified unless the user has those machines.
     Fixture-test portability on Linux is already covered by
     scripts/tests/test-linux-suites.sh (Docker).

## Constraints already decided (do not re-litigate)

- Scope: Copilot Chat agent mode in VS Code only.
- D1 fully unattended by default; the Enter pause is kept as the fallback and is used
  for the first live runs.
- D2 approval is session-scoped by hook, opt-in via IDE_SESSION_APPROVE=all; never a
  global User setting.
- D3 hooks first; the extension is the pre-approved fallback, used only on recorded probe
  evidence.
- D4 a nonce tag is appended after the verbatim TADR-0003 prompt (this runtime only).
- D5 fix the committed VS Code Stop hook here if P3 shows exit 2 does not block.
- Cross-platform: macOS, Linux, and Windows = WSL. Portable BSD/GNU shell.
  Agent-agnostic.
- Never push `main`, merge, or delete branches. Deliver via a `deliver/main-sNN` branch
  and a PR.
- Locally, run only the suites a change warrants. CI runs the full set.

## Known repo facts the build must handle (from the design pass)

- The hook script is `scripts/hooks/context-budget-copilot-vscode-hook.sh`.
- The launcher refuses `--emit` for copilot-vscode. Tests R2 and E4d pin that refusal,
  and they must flip.
- `register` and the turn-end kill rely on env vars that VS Code never passes to hooks.

## Read these first, in order

1. `work/ide-supervised-sessions/decisions.md`
2. `work/ide-supervised-sessions/feasibility.md`
3. `work/ide-supervised-sessions/handoff.md` (top block)
