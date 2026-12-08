# Decisions — ide-supervised-sessions

Tier-2 decision notes (append-only). Promote lasting ones to docs/adr/ via /decision promote.

## 2026-12-06 (s1) — Scope: Copilot Chat agent mode in VS Code only

Decision: this item covers Copilot Chat agent mode in VS Code only.
Why: each IDE agent starts and ends sessions differently. Proving one end to end is the
real test, and the others can become their own items.
Rejected: Copilot first, then other IDE agents that work the same way; all IDE agents as
a requirement.

## 2026-12-06 (s1) — Process: design by a Fable subagent, build by an Opus subagent

Decision: a Fable subagent writes an HTML design doc with diagrams and a test
specification. An Opus subagent then implements it, test-first.
Why: the user's call. The grill questions on what "supervised" means and on the success
criteria are folded into the design doc as flagged open decisions, not asked one by one
first.

## 2026-12-06 (s1) — D1: supervised means fully hands-off

Decision: the copilot-vscode runtime runs chains fully unattended by default. The
existing interactive pause (press Enter between sessions) stays available and is used
for the first live runs.
Why: it matches the CLI runtimes and allows overnight chains.
Rejected: always pausing for Enter (semi-attended only).

## 2026-12-06 (s1) — D2: approval is session-scoped by hook, opt-in per work item

Decision: off by default. A work item opts in with IDE_SESSION_APPROVE=all. The
workspace tool-call hook then answers "allow" only for the chat the supervisor started.
No VS Code User setting is touched. This depends on live probe P7. If P7 fails, an
unattended run is limited to what the user's own settings already approve, and that
limit is documented.
Why: global auto-approve applies to every workspace and every chat.
Rejected: no approval help (most sessions stall); the global User setting
chat.tools.global.autoApprove or Autopilot.

## 2026-12-06 (s1) — D3: hooks first; the extension is the approved fallback

Decision: build the hooks-only route. If the Phase 0 probes show hooks cannot do the job
(the prompt is not auto-submitted, or no stop/end event fires), switch to the small local
extension (workbench.action.chat.open with blockOnResponse). The user pre-approved that
fallback. The switch happens only on probe evidence recorded in feasibility.md.
Why: the extension relies on an internal API and needs a per-machine install, so use it
only if needed.
Rejected: extension-first; hooks-only with no fallback.

## 2026-12-06 (s1) — D4: a nonce tag is appended to the canonical prompt (copilot-vscode only)

Decision: the driver appends [ide-session:<item>:<nonce>] after the launcher's verbatim
prompt, for this runtime only. The launcher's string (TADR-0003) is unchanged.
Why: it lets the supervisor tell its own chat's marker from a stale or foreign one.
Rejected: matching by timing alone.

## 2026-12-06 (s1) — D5: fix the committed VS Code Stop hook here if probe P3 shows it does not block

Decision: if P3 shows exit 2 does not block at Stop, fix the hook in this item as its
own slice, with its own test and a template backlog card.
Why: the supervised path's "keep waiting while blocked" rule depends on it, and an
attended session would be affected too.
Rejected: deferring it to a separate backlog item.

## 2026-12-06 (s1) — Q6: the Phase 0 live probes run interactively, with the user, before any build

Decision: the main session runs the probes in design.html §6 with the user watching VS
Code. Results go into feasibility.md. The Opus build subagent starts only from confirmed
results.
Why: the probes open real chats and trigger approval prompts, so an unattended agent
can't observe them. D2 and D5 depend on the outcomes.
Rejected: the builder runs the probes and pauses for the user; skipping the probes.

## 2026-12-07 (s1) — Env-leak guard: both layers

Decision: (1) the docs tell the user to open VS Code from the Dock (or the OS launcher)
before starting a chain; (2) the driver scrubs leaked identity and chain variables
(CLAUDE_CODE_*, CODEX_*, COPILOT_AGENT_SESSION_ID, TF_SESSION_*, …) whenever its
`code chat` call might cold-start VS Code.
Why: probe P8 showed a VS Code cold-started from an agent shell passes that shell's
session identity to every chat, and `me_identity` checks CLAUDE_CODE_SESSION_ID first.
Rejected: refusing to start when VS Code is closed (stricter, more friction); docs only;
scrub only.

## 2026-12-07 (build) — An agent-host VS Code chat keeps the copilot-cli identity

Decision: a supervised VS Code chat registers and owns its session as
copilot-cli-<sid> (the key me_identity already derives from COPILOT_AGENT_SESSION_ID,
and the one resolve_session coerces any session-state transcript to). The launcher
tells it is a VS Code chat only for the successor's runtime: an owner whose session
id is named by work/<item>/.ide-session/bound.json gets the copilot-vscode command.
So the record's `.session.runtime` reads copilot-cli, not copilot-vscode (design.html A4).
Why: no me_identity rule and no exception to the "one registry name per Copilot
session" rule (node 03); bound.json is the only signal either way.
Rejected: a me_identity rule COPILOT_AGENT_SESSION_ID + bound.json → copilot-vscode-<sid>
plus a register exception (two more special cases for the same outcome).

## 2026-12-07 (s2) — Remote VS Code windows are documented as unsupported

Decision: supervised copilot-vscode chains are supported in a local VS Code window
(verified on macOS; a local Linux desktop window is untested). Remote windows (WSL,
Dev Container, SSH) are documented as unsupported, citing feasibility.md P11/P12. No
workaround is built.
Why: probes showed the remote `code` CLI has no `chat` subcommand, and workspace hooks
do not run in remote-window chats. The driver can neither start a chat nor observe one.
Rejected: building a workaround (e.g. driving from the host side into a remote window);
it is speculative and depends on behaviour not yet probed.

## 2026-12-07 (s3) — The chat driver is never auto-approved

Decision: `scripts/vscode-chat-session.sh` joins `copilot_no_rule`; its
.vscode/settings.json rule (added in 53de20e to satisfy test V1) is removed.
Why: a chat that may start a driver can start another chat that runs unprompted
(IDE_SESSION_APPROVE=all), and the driver's start-up clears a running driver's markers.
Rejected: keeping the rule so V1 passes unchanged.

## 2026-12-07 (s3) — The supervisor runs the driver in the background

Decision: session-loop.sh runs the copilot-vscode driver as `eval "$CMD" & wait`, beyond
design §4.1's single foreground guard.
Why: a foreground child defers the supervisor's TERM/HUP trap until it exits. In the
background, bash ignores INT for the driver, so Ctrl-C ends the supervisor and the driver
sees it gone at its next poll (probed s3).
Rejected: a foreground driver (TERM to the supervisor waits for the driver's own timeout).

## 2026-12-07 (s3) — The approval opt-in is read as text, not sourced

Decision: ide-session-pretool-hook.sh parses IDE_SESSION_APPROVE from
work/<item>/context-budget.env with sed (last assignment wins) and approves only while
expect.json names the bound nonce and its driver_pid is alive. Driver exit cleanup removes
only markers carrying its own nonce.
Why: sourcing ran chat-editable code on every tool call before any approval; a killed
driver left approval in force.
Rejected: moving the opt-in elsewhere in the workspace. Every workspace file is
agent-editable, so moving it does not stop a bound chat from opting itself in. That
residual is open for the user.

## 2026-12-07 (s3) — No VS Code extension for now; probe why remote hooks don't run

Decision: no extension. Next, probe why workspace hooks don't run in remote-window chats
(Dev Container first), to learn whether remote support needs an extension at all.
Why: local chains work without one; an extension is a new component built on untested
behaviour.
Rejected: building the extension now (user, s3).

## 2026-12-07 (s4) — serve-web hooks: the cause is the folder path's case, not the remote architecture

Finding (P16): serve-web runs workspace hooks when the folder is opened by its exact-case
path. A wrong-case path (`developer`) makes the agent host's discovery drop them without an error.
This refutes the P15 conclusion that remote/server architecture blocks hooks; Dev Container
(P11/P12) is still unexplained. The fix or extension question is with the user.
Rejected: running the trust-disabled control — the case result already settled it.

## 2026-12-07 (s4) — The approval opt-in stays in context-budget.env

Decision: do not move IDE_SESSION_APPROVE to `.github/hooks/`; the self-approval residual
(review-findings item 3) stays open and is documented. The opt-in is a convenience switch,
not a security boundary.
Why: P17 — agent-host chats edit `.github/hooks/**` without any approval prompt in VS Code
1.149, so the move would add churn and close nothing.
Rejected: moving the opt-in to a "protected" path (refuted live).

## 2026-12-07 (s4) — Dev Container hooks: the cause is a workspace-trust mismatch

Finding (P16C/D): in a Dev Container the agent host never trusts `/workspaces/<repo>`, so
workspace hooks are skipped; with workspace trust off they run. Not ours to fix (VS Code
agent host); the remote-windows-unsupported decision stands (no `code chat` remotely
either). Next choice is the user's: document the trust-off workaround, try explicit trust,
or file upstream.

## 2026-12-08 (s5) — Dev Container trust bug filed upstream with a script repro

Decision: file microsoft/vscode#352656 with `upstream-devcontainer-trust/repro.sh` (an
isolated VS Code instance) plus written steps; chat sending and sign-in stay manual.
Why: the user wanted a reproducing script, or a runbook that also verifies a fix. Reproduced on
1.149.1 with a local-window control and a trust-off control.
Rejected: changing the user's own trust setting for the repro (`security.workspace.trust.enabled`
is application-scoped, so a profile can't carry it); a fully scripted run (no way to
send a chat into a remote window from a script).

## 2026-12-08 (s5) — Work item closed

Decision: close ide-supervised-sessions. A28a/b local-Docker failure is filed as L133 (cause
found: `su` as PID 1 in `linux-suites.sh`; fix not applied). Not done, by the user's choice:
explicit-trust workaround, live checks L3–L9, Linux desktop, WSL, SSH.
