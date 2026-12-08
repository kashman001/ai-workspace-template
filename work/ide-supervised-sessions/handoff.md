<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 4 (2026-12-08) (session 4: remote-hooks causes found, rcode fix, P17, PR #87)

- P16 settled live. serve-web: hooks are skipped when the folder is opened by a wrong-case path
  (`developer`). Fixed: `scripts/remote-ide.sh` resolves folders and the default folder with
  `env pwd -P` (tests added). Dev Container: the agent host never trusts `/workspaces/<repo>`,
  so hooks are skipped; turning trust off makes them run (VS Code bug, documented).
- P17: the agent host's "protected files" are not enforced, so IDE_SESSION_APPROVE stays in
  context-budget.env; docs say it is not a security boundary.
- PR #87 (deliver/main-s04) merged 2026-12-08 (merge 6baf51b), CI green, Sourcery's 3 findings
  fixed. All tests run before the final push (macOS run-checks; Linux suites).
- Pre-existing, not from this PR: test-session-loop-vscode.sh A28a/b fail in local Linux
  Docker on origin/main too (passes in GitHub CI); check-dependencies wants a repo-local
  core.hooksPath (this Mac sets it globally).
- Not done (budget): a template-backlog card for the A28a/b local-Docker failure. A person
  should add it, or the next session should.
- Branch: main, clean; one local commit (launcher snapshot) ahead of origin. deliver/main-s04
  is merged and kept.
- Next: the user picks from next-session.md options. Suggested skills: `research` or `to-questionnaire`
  for the upstream VS Code report; `diagnosing-bugs` for A28a/b; `checkpoint` to close the item.

# Session Handoff — 3 (2026-12-07) (session 3: PR #86 review fixes, merge, cleanup, P16 desk research)

- Fixed all PR #86 review findings on deliver/main-s02, test-first (review-findings.md has
  the status line): driver never auto-approved (copilot_no_rule); a leftover driver exits on
  supervisor_gone and cleans only its own nonce (A28); pretool hook reads IDE_SESSION_APPROVE
  as text and needs a live driver (A26e-l); docs say L2 passed; weak tests strengthened and
  seen failing under mutation. Warranted suites green locally; CI green; **user merged #86**.
- Local main merged origin/main; main is ahead of origin (work notes) — push is the user's.
- Cleanup done (user-approved): ~/Developer/experiments/ide-chain-live, Dev Container
  e2971895167f, the worktree. Branch deliver/main-s02 kept (local + remote). PR comment
  not posted (moot after merge).
- Decisions (decisions.md s3): driver never auto-approved; driver runs in background;
  opt-in read as text; **no VS Code extension for now — probe remote hooks first** (user).
- P16 desk research (feasibility.md P16): hooks gated by workspace trust in the agent host;
  trust is granted in serve-web (H4 refuted); logs can't show whether discovery ran; open
  lead: lowercase `developer` path in P15. Side finding: VS Code's agent-protected file
  list includes .github/hooks/** and .vscode/*.json — a home for the opt-in that closes
  the self-approval residual.
- Learnings: bash ignores SIGINT for `&` children in a non-interactive script (probed; now
  in the session-loop.sh comment).
- Inbox: none closed.
- Suggested skills: diagnosing-bugs (probe loop), decision-log.
- Rolled over at user request (user away; next step needs the user).

# Session Handoff — 2026-12-07 (session 2: P14/P5/P11/P12/P15 probes, build, live L2, PR #86)

- P14: both hook configs run in agent-host chats. P5: sessionEnd on delete/close; delete removes
  the session-state dir. P11/P12 (Dev Container proxy) and P15 (serve-web): no `code chat`, no
  hooks in remote windows → documented unsupported (user decision).
- Opus subagent built slices 5,1,2,3,4,6,7,8 on deliver/main-s02; s2 verified the suites on disk.
- Live L2 passed interactive and hands-off (VS Code 1.149.0, macOS): 4 chats, 0 approval prompts.
  Backlog: L131 resolved, L132 filed (Enter prompt offered at the cap).
- Quick start doc + PR guide added; PR #86 opened; CI fix (copilot rule), which review finding 1
  shows is itself a bypass. Two reviews → review-findings.md. Rolled over at STOP.

