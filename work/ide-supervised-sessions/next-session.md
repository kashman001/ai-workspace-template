# Catchup prompt — ide-supervised-sessions (paste into a new agent session)

> LAUNCHER: forward-only, replaced each rollover. History is in handoff.md.

## Mission
Find out why workspace hooks (.github/hooks) don't run in remote-window chats, to decide
whether remote support needs a VS Code extension (user decided s3: no extension until this
is understood). Probe on serve-web on this Mac (same filesystem, so not a Linux/container issue).

## First actions
1. `scripts/context-budget.sh register --project ide-supervised-sessions`
2. `scripts/inbox.sh list --project ide-supervised-sessions` — handle every pending entry
   first; a pending `steer` overrides this launcher (change your work and the next launcher).
3. Read feasibility.md "P16" and "P15" sections. Then, **with the user** (it needs their
   browser; with nobody there, prepare the probe steps/instrumentation, commit, and stop
   with the question open):
   a. Set the serve-web agent host log level to Trace; temporarily instrument both hook
      shims to log (revert after, as in P15).
   b. Open the repo in serve-web (`scripts/rcode`) by the exact-case path
      `/Users/kashif/Developer/...`, send a chat; check agenthost.log
      (`~/.vscode-server/data/logs/<latest>/agenthost.log`) and the shim logs. Repeat with the
      lowercase `developer` path P15 used.
   c. Control: `security.workspace.trust.enabled: false` in serve-web settings, repeat.
4. Record results in feasibility.md P16 and a decision note; then ask the user whether to
   pursue a fix/extension or keep remote unsupported. Also ask: move the IDE_SESSION_APPROVE
   opt-in to an agent-protected path (P16 side finding) to close the self-approval residual?

## Read these, in order
1. work/ide-supervised-sessions/feasibility.md — P15, P16
2. work/ide-supervised-sessions/decisions.md — s3 notes

## Do NOT reload
- PR #86 review findings — all fixed and merged (review-findings.md).
- Workspace-trust URI mismatch (H4) — refuted for serve-web by its agenthost.log.

## State snapshot
- main: local ahead of origin (work notes); pushing main is the user's call.
- deliver/main-s02 branch kept (merged); worktree, scratch clone, Dev Container removed.
- serve-web server running on this Mac (pid of `code-server` under ~/.vscode/cli/serve-web/).
