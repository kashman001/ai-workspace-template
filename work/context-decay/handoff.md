<!--
PURPOSE: This is the LEDGER (provenance log). Append-only, newest block on TOP.
Each "# Session Handoff" block records what happened in one session. Read the
TOP block only; older blocks are in handoff-archive.md. Forward "what to do
next" belongs in next-session.md, NOT here.
Convention: docs/work-directory-conventions.md.
-->

# Session Handoff — 18 (2026-12-06) (session #18: L110 freshness gate fixed; first Linux run — L111 fixed; user away, hands-off)

**Summary.** Push not done (user: skip it). VS Code relaunched from Dock; `DUMB_ZONE` env confirmed gone (new pid, no var). Fixed launcher open item 1 as backlog **L110** (`bb6f2bb`): freshness gate scanned `rev-list --all`, so VS Code checkpoint refs `refs/agents/*` tripped `launcher_stale refs=unknown`; now `--branches --remotes`, test F6. User then set a standing rule: everything must work on macOS, Linux and Windows (Windows = WSL per `docs/runbooks/dependencies.md`). First Docker Linux run of all suites found ~200 failures; fixed the two causes as **L111** (`aa1e97b`): `[—-]` em-dash bracket breaks in byte locales (now `(—|-)`), and `$USER@$(hostname -s)` aborts under `set -u` with USER unset (now `${USER:-$(id -un)}@$(uname -n | cut -d. -f1)`). Tests A8b, R8o2, R1o/p, L1m — each seen red first.

**Decisions.** L110: branches+remotes over excluding `refs/agents/*` by name (commit trailer). L111: regex alternation over forcing a locale in scripts (commit trailer).

**Current state.** main 12+ ahead of origin/main, nothing pushed. Linux (Docker ubuntu:24.04, no USER) still fails 6 cases, not yet diagnosed: context-budget-registry 2, inbox 2, sync-vendored-skills 1 (`pstack not synced`), check-workspace-structure W5 under POSIX only. Runner: `work/context-decay/linux-suites.sh <locale>` (results in its output; ~4 min per locale).

**Open questions.** Should the Linux runner be promoted to `scripts/` as a template tool (first-class addition)? Not asked yet.

**Next steps.** Diagnose the 6 remaining Linux failures test-first; then open items 2/3 in the launcher.

**Key files.** `scripts/launch-next-session.sh`, `scripts/context-budget.sh`, `scripts/fleet.sh`, `docs/operational-knowledge.md` (BSD/Linux section), backlog L110/L111 (archive).

**Suggested skills.** `diagnosing-bugs` / `tdd`.

Learnings:
- Backlog archive has two different cards both numbered L41 (pre-existing ID collision).
- macOS tar to Linux: use `COPYFILE_DISABLE=1 tar --no-mac-metadata --no-xattrs` or extraction spams xattr warnings.

Inbox: none closed

# Session Handoff — 17 (2026-12-06) (session #17: threshold=2000 leak diagnosed; VS Code User-settings rules confirmed live; setup-vscode-rules.py shipped; 9 commits undelivered)

**Summary.** User chose to push `deliver/main-s16` and open the PR themselves (not done in-session). run-checks re-run green (50/50, then 51/51 after the new suite). VS Code live test (Autopilot off, fresh chat): `scripts/plan.sh status …; printf 'rc=%s\n' "$?"` ran with NO prompt with the rules in User settings — doc noted (f7c5d92; caveat: plain always-allow entries also present). threshold=2000 root cause: the VS Code app process itself carried `CONTEXT_DUMB_ZONE_TOKENS=2000/WARN=1000` — launched via `code .` from an iTerm shell that had run the V9d runbook's `export` line; no script bug. Runbook now sets them per command (f9e6286). Built test-first `scripts/setup-vscode-rules.py` + setup.sh y/N step + `test-setup-vscode-rules.sh` (26 cases, red before) + instantiation T8 (279cf5a). User ran it on their machine: 1 rule added, dry-run now up to date.

**Decisions.** decisions.md s17 entry (setup asks y/N; rejected always-add, hint-only).

**Current state.** main 9 ahead of origin (fda7597 … 279cf5a + this rollover commit); nothing pushed. User's VS Code still running with the leaked 2000/1000 env until they Cmd+Q and reopen.

**Open questions.** (1) Did the user push + open the PR? (2) Has VS Code been restarted?

**Suggested skills.** `diagnosing-bugs` / `tdd` for the freshness-gate false positive.

Inbox: none closed

Learnings:
- An `export` in a runbook leaks into every app later started from that shell (`code .`) — set probe env per command.
- The interactive "y" path of setup.sh's VS Code step has no automated test (needs a tty).
