<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 13 (2026-12-05) (session #13: V9d run 2 Copilot CLI PASS (attended); workspace-script approvals for Copilot)

**Summary.** V9d run 2 done with the user at a terminal. False start: `--reset-cap --reopen` left run 1b's staged codex command, so `--runtime copilot-cli` launched codex (#5, user Ctrl-C'd). Real run #6 → #7 → cap, no `broken`: copilot-cli registration, threshold=2000 env (s12 fix), turn-end kill (windows closed on their own) and terminal restore (s12 fix) all confirmed live. User approved 18 Copilot prompts; transcripts showed 16 were plain "Yes" — Copilot DOES persist approvals saved as "don't ask again in this repo" (`~/.copilot/permissions-config.json`). User asked to pre-approve all workspace scripts, scoped to the workspace: (1) launcher passes `--allow-tool shell(scripts/<name>:*)` per executable in scripts/ (rules cannot glob — probed); (2) `.github/hooks/workspace-scripts.json` preToolUse hook answers `allow` for a lone `scripts/<name>` call (undocumented by Copilot; probed live with a denied control; chains stay silent). Merged to local main (`ef460ff`). run-checks 49/49.

**Repos worked on.** This repo: `scripts/launch-next-session.sh`, `scripts/hooks/copilot-allow-workspace-scripts.sh`, `.github/hooks/workspace-scripts.json`, tests `test-launch-next-session.sh` (P5b–d), `test-copilot-allow-hook.sh` (new), `docs/context-budget.md` support matrix, `work/v9d-chain-probe/results.md` ("Run 2").

**Decisions.** decisions.md s13 entries (allow-list over attended/allow-all; repo hook over seeding permissions-config.json).

**Current state.** main = local, 16 ahead of origin (push is the user's call). PR #75 untouched this session. Run 3 (live chain with the fixes) not done.

**Open questions.** `--runtime` silently ignored when a command is already staged (session-loop bootstrap only) — not fixed. launch-next-session.sh env clobber (s12 open item) unchanged.

**Suggested skills.** tdd for any fix; none for Run 3 (runbook).

Inbox: none closed.

Learnings:
- Copilot CLI: `--allow-tool` rules cannot glob a command path; preToolUse `{"permissionDecision":"allow"}` is honoured though undocumented; `copilot -p` denies unapproved tools, which makes it a cheap non-tty permission probe.

# Session Handoff — 12 (2026-12-05) (session #12: V9d codex PASS; three supervisor fixes merged to local main)

**Summary.** V9d codex session #4 closed by itself (user confirmed), `rc=143`, after staging #5 cleanly, so the `b9e9198` turn-end kill works. Its `broken staged_invalid leg=lifetime` (59s < 60s) is a toy-session artifact; re-runs pass `--min-lifetime 0`. Fixes in `c2d3c9e`: (1) `session-loop.sh` sourced `context-budget.env` over exported `CONTEXT_DUMB_ZONE_*`, now captured/restored (test V2h); (2) the killed codex TUI left the terminal in mouse/raw mode (user saw it), and the supervisor now resets the terminal after each child; (3) `supervised` on EPERM (codex seatbelt blocks `kill -0` and `/bin/ps`) says "exists but cannot be checked", still exit 2 (test T20g). The "two checks disagree" finding was wrong: `--check` calls the same `supervised` but ran unsandboxed via the "always" approval. Support matrix in `docs/context-budget.md`: codex supervised verified live. Results are in `work/v9d-chain-probe/results.md` (commit `19af975`). run-checks all PASS. `fix/runtime-pid-outermost` was fast-forwarded into local main, which is 12 ahead of origin and NOT pushed.

**Repos worked on.** This repo: scripts, tests, docs, work/v9d-chain-probe.

**Open.** Copilot CLI run 2 (next); the terminal-reset fix has no live run yet; `launch-next-session.sh` has the same env-clobber pattern for the thresholds on the unsupervised path (not changed); PR #75 push + 12 replies; artifact keep/retire question.

**Suggested skills.** `superpowers:receiving-code-review` for the PR #75 replies.

Learnings:
- Test codex sandbox behaviour directly with `codex sandbox -- bash -c '…'` (seatbelt, no model call).

Inbox: none closed
