<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on
TOP. Each "# Session Handoff" block records what happened in one session.
Read the TOP block only; older blocks are in handoff-archive.md. Forward
"what to do next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 3 (2026-12-06)

**Summary.** With the user, runbook §9 line 8 passed (Rex quit on the host: iPad VS Code kept
working, Rex sessions intact, this session survived the quit and restart). Line 12 was first marked
pass, then corrected to not run: `pmset -g log` showed only DarkWake, because the server runs under
`caffeinate -s` (by design) and an old `caffeinate -msu` shell was also holding the host awake.
Lines 11, 15, 16 not run (user's choice). CI green on `5038543`; the user merged PR #80
(`b51cd83`). Local `main` merged `origin/main` (`f404a90`, README add/add conflict taken from the
PR side). Backlog L127 updated, still Open.

**Current state.** v1 on `main`. Open: §9 lines 11, 12 (closed-lid test), 15, 16; a real Linux host.
Local `main` is ahead of `origin/main` (mirror commits + this checkpoint); pushing is the user's call.

Learnings:
- To test host sleep, close the lid; Apple menu Sleep does not sleep a host running the server on power.

Suggested skills: none needed (hand checklist + runbook edits).
Inbox: none closed.


# Session Handoff — 2 (2026-12-06)

**Summary.** PR #80 CI was red (test-copilot-wrapper V1: no auto-approve rules for the two new
scripts). Fixed test-first in `fce05fc`: `rcode` gets a rule; `remote-ide.sh` joins
`copilot_no_rule` (licence acceptance and purge need a person; decisions.md). CI green after.
No review comments (Sourcery skipped: diff over its size limit). With the user: runbook §9 lines
14 (Settings Sync, Accept Remote), 10 (5 min away) and 13 (Mac mini: pairing link, plain address,
Rex attach) pass, each committed and pushed on `remote-ide-access-v1`.

**Current state.** Rolled over just before line 8 (quit the Rex app on the host), because this
session and the supervisor run inside Rex on the MacBook and may die with it. Open: line 8; lines
11, 12, 15, 16 not run. PR #80 open, green, not merged.

Learnings:
- `scripts/remote-ide.sh` is not on `main` until PR #80 merges; from the main checkout use the
  worktree path. Universal Clipboard delivered a stale item to the Mac mini; a note sent across worked.

Suggested skills: none needed (hand checklist + runbook edits).
Inbox: none closed.

# Session Handoff — 1 (2026-12-06)

**Rollover update (parent session, at STOP):** v1 is in review as PR #80
(https://github.com/kashman001/ai-workspace-template/pull/80, branch `remote-ide-access-v1`).
- iPad checklist (`docs/runbooks/remote-ide.md` §9): lines 1–7 and 9 pass; 14 partial (Copilot Chat answers).
- Added after the build: the default folder is now the workspace root (test-first; decisions.md).
- Leftover hand-test servers were stopped. The service is running on the MacBook with the iPad paired.
- The user's `~/.config/remote-ide/config.env` sets `REMOTE_IDE_DEFAULT_FOLDER` to the workspace.
Suggested skills: `superpowers:receiving-code-review` for PR comments.
Inbox: none closed.

## Build session notes (session 1, earlier)

Design written (design.html) and the go/no-go hand test passed on the iPad
(findings.md); the user's choices are in decisions.md. The v1 build (plan
steps 2–9) ran in a background agent on a worktree branch:
`scripts/remote-ide.sh`, `scripts/rcode`, `scripts/tests/test-remote-ide.sh`
(macOS + Linux container, both locales), runbook + concept page + indexes,
CONTEXT.md line, backlog card L127. Live on the MacBook: `up --accept-license`
ran, `doctor` passes all ten checks, and the service was left running for the
hand checklist (step 10), which is next. The hand-test server on :18002 and its
serve rule were removed; orphaned `server-main.js` processes from the hand tests
remain (findings.md).
