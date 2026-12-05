<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 12 (2026-12-05) (session #12: V9d codex PASS; three supervisor fixes merged to local main)

**Summary.** V9d codex session #4 closed by itself (user confirmed), `rc=143`, after staging #5 cleanly, so the `b9e9198` turn-end kill works. Its `broken staged_invalid leg=lifetime` (59s < 60s) is a toy-session artifact; re-runs pass `--min-lifetime 0`. Fixes in `c2d3c9e`: (1) `session-loop.sh` sourced `context-budget.env` over exported `CONTEXT_DUMB_ZONE_*`, now captured/restored (test V2h); (2) the killed codex TUI left the terminal in mouse/raw mode (user saw it), and the supervisor now resets the terminal after each child; (3) `supervised` on EPERM (codex seatbelt blocks `kill -0` and `/bin/ps`) says "exists but cannot be checked", still exit 2 (test T20g). The "two checks disagree" finding was wrong: `--check` calls the same `supervised` but ran unsandboxed via the "always" approval. Support matrix in `docs/context-budget.md`: codex supervised verified live. Results are in `work/v9d-chain-probe/results.md` (commit `19af975`). run-checks all PASS. `fix/runtime-pid-outermost` was fast-forwarded into local main, which is 12 ahead of origin and NOT pushed.

**Repos worked on.** This repo: scripts, tests, docs, work/v9d-chain-probe.

**Open.** Copilot CLI run 2 (next); the terminal-reset fix has no live run yet; `launch-next-session.sh` has the same env-clobber pattern for the thresholds on the unsupervised path (not changed); PR #75 push + 12 replies; artifact keep/retire question.

**Suggested skills.** `superpowers:receiving-code-review` for the PR #75 replies.

Learnings:
- Test codex sandbox behaviour directly with `codex sandbox -- bash -c '…'` (seatbelt, no model call).

Inbox: none closed

# Session Handoff — 11 (2026-12-05) (session #11: PR #75 fixes committed; V9d codex probe found and fixed two codex 0.169 bugs)

**Summary.** PR #75: fixed 11 of 12 Sourcery comments in `docs/context-budget-explainer.html` (commit `db999a1` on branch `docs/context-budget-explainer`, NOT pushed, comments NOT replied to). Comment 12 rows now say "supported by design, not yet verified live". Kit greps 0/0, links OK, fig1 render-checked, run-checks 48/48. V9d codex probe ran live: the loop logic works, but on codex 0.169 the turn-end hook SIGTERMed the `codex app-server` child instead of the TUI, so windows hung at "Reconnecting to server". Two fixes on branch `fix/runtime-pid-outermost` (off main): `7c5a790` (registry pid, `resolve_runtime_pid`, tests P1n/P1m) and `b9e9198` (kill target in `budget_hook_exit`, test X4n). Narrowed to app-server only, so a nested `claude -p` can't SIGTERM its parent session. Findings are in `work/v9d-chain-probe/results.md`.

**Repos worked on.** This repo: docs (PR branch) and scripts (fix branch).

**State at rollover.** The user was told to Ctrl+C hung session #3. Session #4 (2 of 2) runs `b9e9198` live and is the pass/fail check: its window should close by itself and the log should show `verdict=cap`. `work/v9d-chain-probe/` files are uncommitted (the live probe writes them).

**Open.** V9d #4 result; `supervised` exit-2 "not alive" inside the codex sandbox while `--check` sees the supervisor (results.md OPEN); exported `CONTEXT_DUMB_ZONE_*` didn't reach codex sessions; Copilot CLI run 2; push PR #75 + replies; merge the fix branch (push of main is the user's call).

**Suggested skills.** `superpowers:receiving-code-review` for the PR replies.

Learnings:
- The codex turn-end kill path is `kill -TERM $PPID` in `scripts/hooks/context-budget-hook-lib.sh` (`budget_hook_exit`), independent of the registry pid. Fixing one doesn't fix the other.

Inbox: none closed
