# Feasibility — scripted Copilot Chat agent sessions in VS Code

Status: **desk research only (s1). Nothing here has been probed live yet.**
Source: s1 research subagent, primary docs + shipped VS Code 1.149.0 JS. Each claim is
VERIFIED (quoted from the source) or UNCERTAIN. Sub-agent findings are hints until probed.

## Start a session

- `code chat [-m agent] [-r|-n] [-a file] "<prompt>"` (or `-` to read stdin). This is VERIFIED:
  https://code.visualstudio.com/docs/configure/command-line
- From the shipped code: the call is fire-and-forget (`vscode:handleChatRequest`). The window
  runs `workbench.action.chat.newChat` and then `workbench.action.chat.open {query, mode}`.
  It sets neither `isPartialQuery` nor `blockOnResponse`, so the prompt is **submitted
  automatically** in a fresh session. The CLI **returns immediately** and sends no
  completion signal. UNCERTAIN: what the exit code means.
- `vscode://agents/new?prompt=…` does **not** submit the prompt, so it is unusable
  unattended. This is VERIFIED.

## Detect that a session ended

- Hooks live in `.github/hooks/*.json`. Events: sessionStart, userPromptSubmitted,
  preToolUse, postToolUse, preCompact, subagentStart, subagentStop, agentStop, sessionEnd.
  The feature is in preview. https://code.visualstudio.com/docs/copilot/customization/hooks
- The Stop payload carries `session_id`, `transcript_path`, `stop_reason`, and
  `stop_hook_active`. `sessionEnd` carries a `reason` of complete|error|abort|timeout|user_exit.
  https://docs.github.com/en/copilot/reference/hooks-configuration
- **Contradiction to probe:** those docs call exit 2 a *warning* and document blocking as
  stdout `{"decision":"block"}` with exit 0. The repo's VS Code Stop hook relies on
  "stderr + exit 2 blocks at STOP" (docs/context-budget.md, Copilot VS Code row).
- Inference, not tested: a Stop or sessionEnd hook writes a marker file, and the
  supervisor polls for it.
- Cross-check: `workspaceStorage/<hash>/chatSessions/<uuid>.jsonl` is an append log. A
  patch `["requests",N,"modelState"] {"value":1,"completedAt":…}` was observed when a
  request completed. The format is undocumented and reportedly changed in 1.109.
- A more robust route: a small local extension calls
  `executeCommand("workbench.action.chat.open", {query, mode, blockOnResponse:true})`.
  The command resolves on complete, error, or *pending confirmation*. It is an internal
  API that could change.

## Unattended blockers

- Any approval or question prompt stalls the run silently. To get past them, use
  `chat.tools.global.autoApprove` or Autopilot (`chat.autopilot.advanced.enabled`, which
  is experimental). Both are **User settings only** and apply to every workspace.
  https://code.visualstudio.com/docs/agents/run/approvals
- Background sessions in the Agents window start only through a UI gesture (Alt+Enter).

## Live probes still to run

1. `code chat -r -m agent "<trivial prompt>"`: does it auto-submit, does it open a fresh
   session, and what exit code does it return?
2. A Stop or sessionEnd hook writes a marker file. Is `stop_reason`/`reason` populated?
3. Does exit 2 versus `{"decision":"block"}` block at Stop? This affects the existing hook.
4. The tool approval prompt with no auto-approve: is there any observable signal?

## Live probe results (s1, 2026-12-07)

Environment: macOS arm64, VS Code 1.149.0 (fd90a6d). Model claude-sonnet-5.5.

### P1(a): PASS (seen)
`code chat -m agent "Reply with the single word PONG. Use no tools."` returned rc=0 in about
1.1 s. A new chat titled "PONG response" was created for this workspace, the prompt was
auto-submitted, and the assistant replied `PONG`.

**Key finding:** VS Code 1.149 runs chat through the **Copilot CLI harness ("agent host")**.
- VS Code side: `~/Library/Application Support/Code/agentSessionData/<vscode-id>/session.db`
  (SQLite). The `session_metadata` key `defaultChatProviderData.sdkSessionId` points to the
  harness session. The legacy `workspaceStorage/*/chatSessions/*.jsonl` was NOT written.
- Harness side: `~/.copilot/session-state/<sdkSessionId>/events.jsonl`, the same format as
  Copilot CLI: `user.message`, `assistant.turn_start`, `assistant.message`,
  `assistant.turn_end`, plus `hook.start`/`hook.end` records naming the hook type and its
  input.
- This answers P9: CLI harness, so slice 5 (wire the prompt-sent event for the copilot row,
  camelCase fields) comes before slice 2's live test.

### P2 (partial, from the harness log, no probe hook yet): hooks fire
For that one chat, the committed workspace hooks fired in this order: `sessionStart` (input
has `source:"new"`, `initialPrompt`, `sessionId`), `userPromptSubmitted` (`sessionId`,
`prompt`), `userPromptTransformed`, then `agentStop` (`sessionId`, `transcriptPath` =
`~/.copilot/session-state/<id>/events.jsonl`). All the fields are camelCase. Still to
confirm: the nonce tag survives in `prompt`; exactly one agentStop per run (P4).

### P1(b): PASS (seen)
`code chat -r -m agent "… PONG2 … [ide-session:probe:123]"` returned rc=0. It opened a new
harness session (a83196be…) and the reply was `PONG2`.

### P2: PASS (seen)
The nonce tag survives verbatim in `sessionStart.initialPrompt`,
`userPromptSubmitted.prompt` and `userPromptTransformed.prompt`. Exactly one `agentStop`
fired, with the same `sessionId`. Full agentStop input:
`{"sessionId","transcriptPath":"~/.copilot/session-state/<id>/events.jsonl",
"stopReason":"end_turn","stop_hook_active":false,"timestamp","cwd":"<workspace root>"}`.
So the stop reason is reported (`stopReason`), and cwd is the workspace root (part of P10).

### P1(c): PASS (seen by the user)
A second VS Code window was open on another folder and had focus. Both `code chat -m agent …`
(PONG3) and `code chat -r -m agent …` (PONG4), run from this workspace root, created the
chat in **this workspace's window**, not in the focused one. In both, the hook cwd was the
workspace root. Routing follows the caller's cwd, not focus, so the driver needs no "keep
this window focused" rule. Either form works; the driver should use `-r`.

### P1(d): PASS (seen)
VS Code was fully quit (`pgrep` found no process). `code chat -m agent "… PONG5 …"` returned
rc=0 after about 2 s. VS Code started by itself, the prompt was auto-submitted (all hooks
fired, with the tag intact), and the reply was `PONG5`. So "VS Code not running" is NOT a
failure mode on macOS: `code chat` cold-starts it.

### P8: identity. Design premise FALSE; the fallback is required, and there is a new hazard
The probe chat (harness sid 0ac70c5c…) ran `env | grep -E '^(COPILOT|VSCODE|TF_|CLAUDE|CODEX)'`.
Its tool shell sees:
- `COPILOT_AGENT_SESSION_ID=<harness sid>`, which equals the hook payload `sessionId`. It does
  NOT see `VSCODE_TARGET_SESSION_LOG`. So `me_identity` resolves a VS Code chat as
  `copilot-cli-<sid>`, not `copilot-vscode-<sid>`. The `VSCODE_TARGET_SESSION_LOG` branch is
  dead for chats on the agent host.
- **Environment leak (new hazard):** VS Code had been cold-started by P1(d)'s `code chat`
  from this Claude Code shell, so every chat inherited that shell's env:
  `CLAUDE_CODE_SESSION_ID=<the supervising Claude session>`, `TF_SESSION_LOOP=1`,
  `TF_SESSION_PROJECT`, `TF_SESSION_SEQ=1`, and others. `me_identity` checks
  `CLAUDE_CODE_SESSION_ID` first, so a chat would impersonate the Claude session.
  Per-session env can't be passed in: a running VS Code keeps the env it started with,
  so TF_SESSION_SEQ is frozen at the cold-start value.
  Consequences for the build:
  1. The driver must NOT rely on env to tell a chat its identity, seq or project. Use
     files (the design's `.ide-session/bound.json` fallback).
  2. When the driver has to cold-start VS Code, it scrubs the env first
     (`env -u CLAUDE_CODE_SESSION_ID -u TF_SESSION_… code chat …`), OR it refuses to
     cold-start and requires VS Code to be running. Decide in the build; scrubbing is
     simpler.
  3. `me_identity` may need a copilot-vscode-on-agent-host rule: COPILOT_AGENT_SESSION_ID
     plus a bound.json naming that sid → the copilot-vscode identity.
- The launcher `--check` part of P8 was NOT run. It is moot given the above: run in the
  leaked env it would have resolved to the Claude identity.

### Side finding (bears on P6/P7): approvals are visible in the harness log
The harness logged `permission.requested` (kind shell, full command text, per-command
readOnly flags) and then `permission.completed` with `result.kind:"approved"` and
`decisionSource:"host_policy"`. VS Code's default policy auto-approved read-only `env|grep|sort`,
so the user saw no prompt. **A `permission.requested` with no matching `permission.completed`
is a direct stall signal.** The preToolUse/postToolUse hooks also fired around the call.

### P8 re-check after a Dock start: PASS (seen)
With VS Code quit and reopened from the Dock, a probe chat's shell saw only
`COPILOT_AGENT_SESSION_ID=<its own chat id>`, plus `CLAUDE_CODE_DISABLE_PRECOMPACT_SKIP=1`
from the login profile, which carries no identity. No CLAUDE_CODE_SESSION_ID and no TF_*.
This confirms the leak came from the cold start, and that a Dock start is clean.

### P3: which Stop replies block (seen). Exit 2 does NOT block, so D5 applies
Temporary CLI-format probe hook (`.github/hooks/zz-ide-probe.json`, `version:1`,
`agentStop`). Prompt "Say ONE …":
- (a) stderr "now say TWO" + exit 2: **no block**. The agent stopped after ONE; hook.end success:true.
- (b) stdout `{"decision":"block","reason":"now say TWO"}` exit 0: **blocks**. The agent took
  another turn and said TWO; the second agentStop had `stop_hook_active:true`.
- (c) stdout `{"hookSpecificOutput":{…"decision":"block"…}}` exit 0: **no block**.
Consequences:
- The `copilot-vscode` adapter row (`Stop:block-stderr`, exit 2) does not block in
  VS Code 1.149 chats. The `copilot` row's `agentStop:sigterm+block` emits
  `{decision:"block",reason}`, which is the format that works. docs/context-budget.md's
  claim ("a JSON block is ignored by VS Code"; "exit 2 blocks") is wrong for 1.149 / the
  agent host. **D5 → slice 7 is in.**
- Open for the build: in agent-host chats, which committed config actually runs, the
  CLI-format `context-budget.json` (agentStop) or the VS Code-format
  `context-budget-vscode.json` (Stop), or both? hook.start shows camelCase types only.
  Determine this before changing either row.

### P6: a stuck approval is detectable (seen)
Chat "mkdir -p /tmp/ide-probe-p6" with no hook help. preToolUse fired at 19:44:25Z, just
BEFORE the prompt; at the same moment the harness log wrote
`permission.requested {fullCommandText:"mkdir -p …"}`. Then **nothing**: no events, no
transcript writes, no agentStop, for about 1 h 52 m while the prompt sat unanswered (the
test ran longer than the planned 3 min because the user was away). The user approved at
21:36:40Z: `permission.completed {result:approved, decisionSource:"human_response"}`,
then tool.execution_complete, then the reply.
Consequences: (1) stall = a `permission.requested` with no `permission.completed` in the
chat's events.jsonl, a direct signal that needs no timeout guess; (2) transcript age
also works as an idle signal, since the log is silent while waiting.
Side effect: the user chose "always allow mkdir", which added `"mkdir": true` to
`chat.tools.terminal.autoApprove` in User settings (line 58). Remove it if unwanted.

### P7: hook "allow" works and is session-scoped (seen, with a failing control). D2 is viable
- With the probe preToolUse hook printing `{"permissionDecision":"allow",…}` (CLI format)
  for the tagged chat only: `touch /tmp/ide-probe-p7.txt` ran with **no prompt**. The
  harness log has NO permission.requested/completed pair, because the hook decision
  bypasses the permission flow. File created; reply DONE.
- Control, hook not answering, same kind of command (`touch …-control.txt`): a prompt
  appeared and the user declined. Log: `permission.requested`, then
  `permission.completed {result:"denied-interactively-by-user", decisionSource:"human_response"}`.
  File not created.
So D2 option B (allow only in the supervised chat, by hook, opt-in) works in VS Code 1.149.

### P4: one stop per run (seen)
"echo one", then "echo two", then DONE: 2 tool.execution_complete, **exactly 1 agentStop**, after
DONE. No per-tool stops, so the driver can treat agentStop as final, with no settle window
needed for this reason.

### P13: overlapping chats (seen)
Chat A (`sleep 45`, then reply A) was started; 8 s later chat B ("reply B"). A was NOT
cancelled: it finished the sleep, replied A, and fired its own agentStop (end_turn) under its
own sessionId. B replied B with its own agentStop. A successor's start does not cut off its
predecessor.

### P10 (partial): jq is available to hooks (seen)
The probe hook used `jq` to read `sessionId` on every event and worked. The hook cwd is the
workspace root (P2 payload `cwd`).

### Not run in s1
- P5 (sessionEnd on close/delete): the design does not rely on it; idle and the stall
  signal cover user-closed chats.
- P11 (WSL) and P12 (Linux desktop): need those machines; document as unverified until run.

### Gate status
P1 ✓, P2 ✓, P8 ✓ (with the scrub + bound-file fallback) → slice 1 may start.
P3 ✓ (JSON block; exit 2 broken → slice 7), P4 ✓ → slice 3 may start.
P7 ✓ → slice 6 may start.

### P14 (s2): which committed hook config runs in agent-host chats — BOTH (seen)
Both shims temporarily logged to a scratch file (reverted after); VS Code already running
(no cold start); `code chat -r -m agent "… PONG … [ide-session:probe:whichhook]"`. Log:
`copilot sessionStart`, `copilot-vscode SessionStart`, `copilot agentStop`,
`copilot-vscode Stop`, all within about 2 s, in that order (CLI-format entry first).
So every VS Code 1.149 chat runs **both** `.github/hooks/context-budget.json` (copilot row)
and `context-budget-vscode.json` (copilot-vscode row). The harness log shows only one
`hook.start` per event type, so the log alone cannot show this.
Consequences for the build: the two rows double up on register and on the turn-end
action. The copilot row's agentStop already emits the JSON block that works (P3). The
build must decide which row owns a VS Code chat and make the other a no-op there, or
make both idempotent, and pin that in a test.

### P5 (s2): sessionEnd — fires on delete and on window close, not on turn end or replace (seen)
Temporary log-only probe hook (CLI format, script outside the workspace, removed after).
- Chat P5A finished its turn: **no** sessionEnd (an ended turn is not an ended session).
- A new chat P5B started over P5A via `code chat -r`: **no** sessionEnd for P5A.
- The user deleted P5A from the sessions list: `sessionEnd {sessionId:P5A, reason:"user_exit"}`
  within seconds, **and `~/.copilot/session-state/<P5A sid>/` was removed entirely**
  (events.jsonl gone).
- The user closed the workspace window (app still running), with P5B open:
  `sessionEnd {sessionId:P5B, reason:"user_exit"}`; P5B's folder and events.jsonl kept.
Consequences: (1) `reason` is `user_exit` for both delete and close, so it cannot tell them
apart; folder existence can. (2) The driver must treat a vanished events.jsonl as "the user
deleted the chat" (a clean abort), not a crash. (3) sessionEnd is an optional extra
end signal; the design does not need to depend on it.

### P11/P12 (s2): Linux via Dev Container (proxy) — chats run in Linux, but hooks do not run and `code chat` is unavailable
Setup: temporary uncommitted `.devcontainer/` (mcr.microsoft.com/devcontainers/base:ubuntu,
linux/aarch64, jq installed), scratchpad bind-mounted at `/probe`; VS Code 1.149.0 opened from
the Dock, "Reopen in Container". All temporary files removed afterwards. Label: **Linux via
Dev Container (proxy)**. Real WSL and a Linux desktop remain unverified.
- **The agent host runs inside Linux.** The `copilot-sdk-linux-arm64` harness runs in the
  container; chat logs land in the container's `~/.copilot/session-state/<sid>/events.jsonl`
  (`HOME=/home/vscode`), cwd `/workspaces/<repo>`. A chat's tool shell reports
  `Linux aarch64` and its own `COPILOT_AGENT_SESSION_ID`. The log has the same event types as
  on macOS, including permission.requested/completed and exactly one agentStop.
- **`code chat` is unavailable from a remote terminal.** The container's remote CLI
  (`…/bin/remote-cli/code`) has no `chat` subcommand: its `--help` shows only
  `code [options] [paths...]`. `code chat -r -m agent "…"` exits 0, prints nothing, starts
  no chat, and opens stray editor windows for the arguments as file names. WSL and
  Remote-SSH use the same remote CLI, so **a driver running inside Linux/WSL cannot start a
  chat this way**.
- **Workspace hooks do NOT execute in container chats.** The harness logged
  hook.start/hook.end (success:true) for sessionStart, userPromptSubmitted,
  userPromptTransformed and agentStop, but neither the probe hook nor the two committed
  shims (temporarily instrumented to log from the container or the Mac side, then
  reverted) ran. Note: hook.start/end records appear even for event types no config
  defines, so they don't prove a hook ran. On container open, VS Code started a chat by
  itself using its built-in `migrate-customizations` skill, listing
  `context-budget-vscode.json` as a "hook (workspace)" that "needs migration" for the
  `agent-host-copilotcli` harness. The user skipped it, and the repo is unchanged. Why
  the CLI-format `.github/hooks/*.json` don't run there was not settled (the remote
  agent host may not load workspace hooks, or may need trust or a setting).
- Probe script `/probe/p11-probe.sh` worked when run by hand in the container, so the
  missing log lines are not a script or mount problem.
Consequences: on a remote (WSL / Dev Container / SSH) window the supervised runtime has
neither its start mechanism nor its hooks, so **copilot-vscode supervised chains are
macOS/local-window only in VS Code 1.149**. A Linux *desktop* VS Code (local window, not
remote) is untested and may behave like macOS. Document remote windows as unsupported,
with these findings. Do not build a workaround.

### P15 (s2): `code serve-web` on macOS (the remote IDE) — same as remote: no `code chat`, no hooks (seen)
The serve-web server was already running on this Mac with its own agent host
(`copilot-sdk-darwin-arm64` under `~/.vscode/cli/serve-web/`). Both hook shims were
temporarily instrumented to log to a scratch file (reverted after). The user opened the
remote IDE with `rcode` for this repo, in a browser on this Mac.
- In serve-web's terminal, `code chat -r -m agent "… WEB2 …"` printed `rc=0`, started no chat
  and opened stray editor tabs for the arguments, the same as the Dev Container's remote CLI.
- A new chat sent from the browser's Chat panel (WEB1) replied normally. Its log is on the Mac
  at `~/.copilot/session-state/<sid>/events.jsonl` with hook.start records for sessionStart,
  userPromptSubmitted, userPromptTransformed and agentStop, but **neither shim ran**.
Consequences: serve-web behaves like any remote window even though the server is macOS. So
the missing hooks come from the remote/server architecture, not from Linux or the container.
serve-web is unsupported for supervised chains (verified), per the s2 remote-windows decision.
**Corrected by P16 (s4):** the hooks didn't run because P15 opened the folder by a lowercase path, not because of the remote architecture. With the exact-case path, serve-web runs them. `code chat` is still unavailable.

## Live acceptance (s2, 2026-12-07) — L2 interactive and hands-off: PASS

Environment: macOS arm64, VS Code 1.149.0 started from the Dock, local window on a local clone
of `deliver/main-s02` (`~/Developer/experiments/ide-chain-live`, never pushed), scratch item
`ide-chain-probe` with `IDE_SESSION_APPROVE=all`. Supervisor started from Terminal.app.
- **L2 interactive** (`.interactive`; `--max-sessions 2 --min-lifetime 0`): sessions #1 and #2
  each opened their own chat, bound (`ide-session: bound seq=N`), and ended `reason=staged`;
  `verdict=staged … mode=interactive` then "Press Enter to start #2". Session #1 first
  stopped without staging because the scratch launcher wrongly told it to leave
  next-session.md unchanged (launcher_unchanged guard, rc 4). In interactive mode the driver
  correctly kept waiting; after the launcher was fixed and the user prompted the same chat,
  it staged. After #2: "Press Enter to start #3" was offered although the cap was reached;
  Enter then gave `verdict=cap seq=3 used=2 cap=2`. That is pre-existing session-loop
  behaviour (the pause precedes the cap check), not this build.
- **L2 hands-off** (marker removed, `--reset-cap`, same command): sessions #3 and #4 ran back
  to back (about 12 s each), each `ended reason=staged`, then `verdict=cap seq=5 used=2 cap=2`,
  exit 0.
- Across all 4 chats: 28 tool calls, **0 `permission.requested`** (the D2 hook allow covered
  every tool call); one agentStop per turn; `.ide-session/` empty after each session; record
  `chain.supervisor = null`, `chain.closed = null`; notes.md has 4 lines.
Not run live: L1 (subsumed by L2), L3–L9. L10 is covered by the remote-window decision (P11/P12/P15).

### P16 (s3–s4): why workspace hooks don't run in remote windows — serve-web: path case (seen)
Read-only: VS Code 1.149.0 shipped code (local app and serve-web server builds; their
agentHostMain.js differ) and agent-host logs. No live probe yet.
- **Hooks are gated by workspace trust in the agent host.** `discoverHooks` splits the
  hook working directories into trusted and untrusted with `Vp(dir, workspaceTrust)` —
  `isEqualOrParent(dir, parse(trustedUri))`. Hooks in untrusted folders are reported, not
  run. Trust comes from the window as the agent-host setting `workspaceTrust`
  `{enabled, trustedUris}`; trust disabled → every folder counts as trusted.
  `hooksEnabled` (from `chat.useHooks`) defaults to true.
- **H4 (trust URI mismatch) is refuted for serve-web**: its agenthost.log
  (`~/.vscode-server/data/logs/20261206T201352/`) logs "Granting the runtime 'session'
  trust for trusted working directory …" for every session, including P15's.
- **Logs don't settle whether discovery ran remotely.** Both builds carry the same
  discovery code (`discoverHooks` ×2, "Hook discovery" ×3). The local agent host's only
  "Hook discovery" lines are errors (`Failed to resolve … Invalid working directory`), so
  discovery seems to log only on failure; serve-web's silence proves nothing. A live probe
  is needed (agent-host log level Trace, or instrumented shims as in P15).
- P15's session used the path `/Users/kashif/developer/…` (lowercase d); earlier serve-web
  sessions used `Developer`. Not yet ruled out as a factor (case-sensitive string compare).
- Side finding: the agent host's protected-files list (no agent edit without approval)
  includes `**/.github/hooks/**`, `.github/copilot/settings*.json`, `.vscode/*.json`,
  `.claude/settings*.json`. A supervised opt-in kept in such a path would close the
  s3 self-approval residual (review-findings.md item 3). **Refuted by P17 (s4): the list is
  not enforced. Agent-host chats edit these paths with no prompt.**
Next (live, serve-web on this Mac, needs the user): set the agent-host log level to Trace;
open the repo by its exact-case path (`Developer`) and by the lowercase path; send a chat in
each; compare agenthost.log and whether instrumented shims ran. Then try
`security.workspace.trust.enabled: false` in serve-web settings as a control.

**Live result (s4, serve-web on this Mac, agent-host log level Trace, the three hook shims
instrumented to log, reverted after):**
- **P16A — folder opened as `/Users/kashif/Developer/…` (exact case): hooks RAN.** Both
  CLI-format shims (`context-budget-copilot-hook.sh` sessionStart/userPromptSubmitted/agentStop)
  and the Claude-format `context-budget-copilot-vscode-hook.sh` (SessionStart/UserPromptSubmit/
  Stop) logged; sessionStart hook.start→hook.end took about 1.1 s.
- **P16B — the same folder opened as `/Users/kashif/developer/…` (lowercase d): no hook ran.**
  Each hook.end landed 0–5 ms after hook.start. The session's own cwd was `Developer`; the hook
  input cwd was `developer`. agenthost.log: `[SessionCustomizationDiscovery] BUG: customization
  'file:///Users/kashif/developer/…/.claude/commands/ask-matt.md' … is outside discovered
  directories`. Trust was granted for the lowercase path, so trust is not the cause.
- **Cause (serve-web):** on macOS's case-insensitive filesystem, a folder opened by a path
  whose case differs from the on-disk name makes the agent host's customization discovery
  compare paths with different case. The workspace hooks are dropped without any error. P15 used the lowercase
  path, which is why its hooks did not run. **serve-web runs workspace hooks when the folder
  is opened by its exact-case path.** The trust-disabled control was not needed.
- **Still open:** the Dev Container failure (P11/P12) used `/workspaces/<repo>` on a
  case-sensitive Linux filesystem, so case does not explain it. Re-probe if remote
  containers or WSL matter. `code chat` remains unavailable from any remote CLI (P11/P15), so a
  serve-web chain still has no way to start a chat from a script.
- **Fix shipped (s4):** `scripts/remote-ide.sh` now resolves folders with `env pwd -P`
  (bash's built-in `pwd -P` keeps the typed case), so `rcode` sends the on-disk path.

**Dev Container re-probe plan (s4, needs the user at desktop VS Code):**
1. Recreate the temporary, uncommitted `.devcontainer/devcontainer.json` from P11
   (`mcr.microsoft.com/devcontainers/base:ubuntu`, jq installed). Instrument the three hook
   shims to append to `/workspaces/<repo>/.p16-shim.log` (the repo is bind-mounted, so the Mac
   sees the file). Revert both afterwards.
2. The user runs Reopen in Container, sets *Developer: Set Log Level → Agent Host → Trace*,
   and sends `Reply with the single word P16C. Use no tools.` in a new agent-mode chat.
3. Read inside the container (`docker exec`): `~/.copilot/session-state/<sid>/events.jsonl`
   (hook.start→hook.end gap; hook input cwd vs session cwd) and
   `~/.vscode-server/data/logs/<latest>/agenthost.log`. Grep for `outside discovered
   directories`, `Hook discovery` and `Granting … trust`. Also check the shim log.
4. Hypotheses to separate: (a) the same path-mismatch class of bug (for example a
   `vscode-remote://` URI against a `file://` root, or the `/workspaces` mount path);
   (b) workspace trust not passed into the container (`trustedUris` empty); (c) hook commands
   can't run there (a relative `scripts/hooks/…` path from another cwd, or no bash/jq).
   Control if (b): `security.workspace.trust.enabled: false` in the container's settings.

**Dev Container live result (s4; P11's container reused; VS Code 1.149.0; shims instrumented,
then reverted):**
- **P16C (trust on):** no hook ran. All paths matched (`/workspaces/ai-workspace-template` for
  the session cwd and the hook cwd), so it was not a case or path problem. The container's agenthost.log has **no**
  `Granting the runtime 'session' trust …` line, a line every macOS session (local and
  serve-web) logs. The code (`bU`/`Vp` in agentHostMain.js) grants trust only when the
  working directory is inside one of the window's `workspaceTrust.trustedUris`. So the trusted
  URIs the container window sends never contain `file:///workspaces/…`. The list itself is not
  in the info-level log (the Trace setting did not take effect).
- **P16D (`security.workspace.trust.enabled` unticked in User settings, then ticked again):**
  the agent host logged the trust grant for `/workspaces/ai-workspace-template`, and every
  shim ran inside Linux (sessionStart, userPromptSubmitted, agentStop, and the Claude-format trio).
- **Cause (Dev Container):** the agent host's workspace-trust check doesn't match the
  container folder, so it treats the folder as untrusted and skips workspace hooks.
  Hypothesis (b) is confirmed; (a) and (c) are ruled out. WSL and Remote-SSH were not run
  and may differ.
- **Workaround seen:** turning workspace trust off (a global, user-level security
  trade-off). Not tried: trusting the container folder explicitly through Manage
  Workspace Trust.

### P17 (s4): are agent-host "protected files" enforced? — No (seen)
Local window, VS Code 1.149.0, a new Copilot CLI chat (permission mode `manual`, no driver
bound, so no auto-approval from `ide-session.json`). The chat created
`.github/hooks/p17-probe.txt` and edited the existing `.github/hooks/ide-session.json` with
its `create`/`edit` tools. **Neither asked for approval.** The session log's only
permission.requested was for one file read, and the preToolUse hooks returned no decision.
Both changes were reverted. So the `sensitiveEditLocations` list (P16 side finding)
does not stop agent-host file edits in this build. Moving the IDE_SESSION_APPROVE opt-in
there would not close review-findings item 3. The terminal-write step was not run (moot).

**Upstream (s5, 2026-12-08):** reproduced on VS Code 1.149.1 in an isolated instance with
`upstream-devcontainer-trust/repro.sh` (local control: 3 hooks ran; container: none, no trust
grant; container with trust off: 3 ran). Filed as microsoft/vscode#352656, with a likely
cause from reading the source: the window forwards only stored trusted URIs, while a
Dev Container window's trust comes from the remote resolver (`options.isTrusted`).
