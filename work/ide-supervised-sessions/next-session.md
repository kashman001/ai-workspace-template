# Catchup prompt — ide-supervised-sessions (paste into a new agent session)

> LAUNCHER: forward-only, replaced each rollover. History is in handoff.md.

## Mission
Supervised chains of VS Code Copilot chats work in local macOS windows (shipped, PR #86).
The remote-window investigation is finished (s4); nothing is blocked. Remaining work is the
user's choice.

## First actions
1. `scripts/context-budget.sh register --project ide-supervised-sessions`
2. `scripts/inbox.sh list --project ide-supervised-sessions` — handle every pending entry
   first; a pending `steer` overrides this launcher.
3. First reply: list these optional items to the user as a numbered list, in plain terms,
   then wait for their pick (do not start any of them unasked):
   - Add a template-backlog card for test-session-loop-vscode.sh A28a/b failing in local Linux
     Docker (pre-existing on origin/main, passes in GitHub CI); see handoff.md top block.
   - File the Dev Container workspace-trust bug upstream with VS Code (evidence: feasibility.md P16, "Dev Container live result").
   - Try explicit trust of the container folder (Manage Workspace Trust) as a narrower workaround.
   - Run the untested live checks: L3–L9, a Linux desktop local window, WSL, SSH.
   - Close the work item (checkpoint) if none of these is wanted.

## Read these, in order
1. work/ide-supervised-sessions/decisions.md — s4 notes (last four)
2. work/ide-supervised-sessions/feasibility.md — P16, P17 (only if a choice needs them)

## Do NOT reload
- Why remote hooks failed: settled in s4 (serve-web: the folder path's letter case, fixed in
  `rcode`; Dev Container: the agent host doesn't trust `/workspaces`). Remote stays
  unsupported, because `code chat` is not available from a remote terminal.
- IDE_SESSION_APPROVE location: stays in context-budget.env (P17: the agent host's
  "protected files" don't prompt); documented as not a security boundary.

## State snapshot
- PR #86 and PR #87 merged; main in sync with origin at the end of s4.
- Probe container, .devcontainer, and shim instrumentation all removed.
