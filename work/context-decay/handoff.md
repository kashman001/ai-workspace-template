<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 11 (2026-12-05) (session #11: PR #75 fixes committed; V9d codex probe found and fixed two codex 0.169 bugs)

**Summary.** PR #75: fixed 11 of 12 Sourcery comments in `docs/context-budget-explainer.html` (commit `db999a1` on branch `docs/context-budget-explainer`, NOT pushed, comments NOT replied to). Comment 12 rows now say "supported by design, not yet verified live". Kit greps 0/0, links OK, fig1 render-checked, run-checks 48/48. V9d codex probe ran live: the loop logic works, but on codex 0.169 the turn-end hook SIGTERMed the `codex app-server` child instead of the TUI, so windows hung at "Reconnecting to server". Two fixes on branch `fix/runtime-pid-outermost` (off main): `7c5a790` (registry pid, `resolve_runtime_pid`, tests P1n/P1m) and `b9e9198` (kill target in `budget_hook_exit`, test X4n). Narrowed to app-server only, so a nested `claude -p` can't SIGTERM its parent session. Findings are in `work/v9d-chain-probe/results.md`.

**Repos worked on.** This repo: docs (PR branch) and scripts (fix branch).

**State at rollover.** The user was told to Ctrl+C hung session #3. Session #4 (2 of 2) runs `b9e9198` live and is the pass/fail check: its window should close by itself and the log should show `verdict=cap`. `work/v9d-chain-probe/` files are uncommitted (the live probe writes them).

**Open.** V9d #4 result; `supervised` exit-2 "not alive" inside the codex sandbox while `--check` sees the supervisor (results.md OPEN); exported `CONTEXT_DUMB_ZONE_*` didn't reach codex sessions; Copilot CLI run 2; push PR #75 + replies; merge the fix branch (push of main is the user's call).

**Suggested skills.** `superpowers:receiving-code-review` for the PR replies.

Learnings:
- The codex turn-end kill path is `kill -TERM $PPID` in `scripts/hooks/context-budget-hook-lib.sh` (`budget_hook_exit`), independent of the registry pid. Fixing one doesn't fix the other.

Inbox: none closed

# Session Handoff — 10 (2026-12-05) (session #10: explainer ported to docs/ on the kit, PR #75)

**Summary.** Ported the explainer to `docs/context-budget-explainer.html` on the shared kit (branch `docs/context-budget-explainer`, PR #75, not merged). Content kept as is. Tables are now static HTML, and the three figures were redrawn as kit diagrams at 600 wide; all 12 render-check shots were viewed. Linked from `docs/README.md` and `docs/context-budget.md`; a backlog change-log row was added. `scripts/run-checks.sh`: 48/48 pass. The user was away and asked for the work to be finished and a PR raised.

**Repos worked on.** This repo only (docs/).

**PR #75 review.** Sourcery left 12 inline comments, all about accuracy and all carried over from the original explainer (see the launcher). CI is green. The branch also carries 5 unpushed work-item commits from local main.

**V9d probe (started this session).** Comment 12 questions the Codex/Copilot CLI "unattended chains supported" wording. Searched for evidence: `docs/context-budget.md` support matrix says unverified, `work/template-improvement-review` lists V9d as planned but never passed, and there are no codex/copilot rows in the ledger on this machine. The user asked to verify it now, so I scaffolded `work/v9d-chain-probe/` (thresholds via env, `runbook.md`). Run 1 (codex): the user's first command only reset the budget, because `--reset-cap` exits after resetting; the runbook is fixed, and the user is re-running without it. Rolled over at STOP.

**Open.** V9d results (user is running them); merge PR #75 (user); artifact/local-copy decision.

